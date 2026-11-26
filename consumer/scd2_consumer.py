import json
import logging
import os
import signal
import sys
from typing import Any, Dict, List, Optional

import pandas as pd
from dotenv import load_dotenv
from kafka import KafkaConsumer
from pyiceberg.catalog.sql import SqlCatalog
from pyiceberg.schema import Schema
from pyiceberg.types import (
    BooleanType, LongType, NestedField, StringType, TimestamptzType,
)

load_dotenv()

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
log = logging.getLogger("scd2_processor")

PG_HOST = os.getenv("PG_HOST", "localhost")
PG_PORT = os.getenv("PG_PORT", "5432")
PG_USER = os.getenv("PG_USER", "postgres")
PG_PASSWORD = os.getenv("PG_PASSWORD", "postgres")
PG_CATALOG_DB = os.getenv("PG_CATALOG_DB", "lakehouse_catalog")

S3_ENDPOINT = os.getenv("S3_ENDPOINT", "http://localhost:9000")
S3_ACCESS_KEY = os.getenv("S3_ACCESS_KEY", "minioadmin")
S3_SECRET_KEY = os.getenv("S3_SECRET_KEY", "minioadmin")
S3_REGION = os.getenv("S3_REGION", "us-east-1")
S3_WAREHOUSE = os.getenv("S3_WAREHOUSE", "s3://warehouse/")

KAFKA_BOOTSTRAP = os.getenv("KAFKA_BOOTSTRAP", "localhost:9092")
KAFKA_TOPICS = os.getenv("KAFKA_TOPICS", "oltp.public.client_accounts,oltp.public.payment_orders").split(",")
KAFKA_GROUP = os.getenv("KAFKA_GROUP", "scd2-lakehouse-consumer")
POLL_TIMEOUT_MS = int(float(os.getenv("POLL_TIMEOUT", "1.5")) * 1000)

ACCOUNTS_SCHEMA = Schema(
    NestedField(1, "id", LongType(), required=True),
    NestedField(2, "owner", StringType()),
    NestedField(3, "city", StringType()),
    NestedField(4, "status", StringType()),
    NestedField(5, "balance", StringType()),
    NestedField(6, "valid_from", TimestamptzType(), required=True),
    NestedField(7, "valid_to", TimestamptzType()),
    NestedField(8, "is_current", BooleanType(), required=True),
    NestedField(9, "cdc_lsn", LongType(), required=True),
)

ORDERS_SCHEMA = Schema(
    NestedField(1, "id", LongType(), required=True),
    NestedField(2, "account_id", LongType()),
    NestedField(3, "status", StringType()),
    NestedField(4, "amount", StringType()),
    NestedField(5, "currency", StringType()),
    NestedField(6, "valid_from", TimestamptzType(), required=True),
    NestedField(7, "valid_to", TimestamptzType()),
    NestedField(8, "is_current", BooleanType(), required=True),
    NestedField(9, "cdc_lsn", LongType(), required=True),
)

SCHEMAS = {
    "accounts_scd2": ACCOUNTS_SCHEMA,
    "orders_scd2": ORDERS_SCHEMA,
}

TOPIC_MAP = {
    "oltp.public.client_accounts": "accounts_scd2",
    "oltp.public.payment_orders": "orders_scd2",
}

PK_FIELD = {
    "accounts_scd2": "account_id",
    "orders_scd2": "order_id",
}


def get_catalog() -> SqlCatalog:
    catalog = SqlCatalog(
        "default",
        uri=f"postgresql+psycopg2://{PG_USER}:{PG_PASSWORD}@{PG_HOST}:{PG_PORT}/{PG_CATALOG_DB}",
        warehouse=S3_WAREHOUSE,
        **{
            "s3.endpoint": S3_ENDPOINT,
            "s3.access-key-id": S3_ACCESS_KEY,
            "s3.secret-access-key": S3_SECRET_KEY,
            "s3.region": S3_REGION,
        },
    )
    catalog.create_namespace_if_not_exists("default")
    return catalog


def ensure_table(catalog: SqlCatalog, table_name: str):
    ident = ("default", table_name)
    try:
        return catalog.load_table(ident)
    except Exception:
        log.info(f"Создание таблицы: {table_name}")
        return catalog.create_table(ident, schema=SCHEMAS[table_name])


def normalize_df(df: pd.DataFrame, table_name: str) -> pd.DataFrame:
    if df.empty:
        return df
    out = df.copy()
    out["id"] = out["id"].astype("int64")
    out["valid_from"] = pd.to_datetime(out["valid_from"], utc=True)
    out["valid_to"] = pd.to_datetime(out["valid_to"], utc=True, errors="coerce")
    out["is_current"] = out["is_current"].astype(bool)
    out["cdc_lsn"] = out["cdc_lsn"].astype("int64")
    if table_name == "orders_scd2":
        out["account_id"] = out["account_id"].astype("int64")
    return out


def extract_row(table_name: str, ev: Dict[str, Any]) -> Dict[str, Any]:
    payload = ev["after"]
    ts = pd.Timestamp(ev["ts_ms"], unit="ms", tz="UTC")

    if table_name == "accounts_scd2":
        return {
            "id": int(payload["account_id"]),
            "owner": payload.get("holder_name"),
            "city": payload.get("city"),
            "status": payload.get("status"),
            "balance": str(payload.get("balance")) if payload.get("balance") is not None else "0.00",
            "valid_from": ts,
            "valid_to": pd.NaT,
            "is_current": True,
            "cdc_lsn": int(ev["source"]["lsn"]),
        }
    else:  
        return {
            "id": int(payload["order_id"]),
            "account_id": int(payload["account_id"]),
            "status": payload.get("order_status"),
            "amount": str(payload.get("total_amount")) if payload.get("total_amount") is not None else "0.00",
            "currency": payload.get("currency", "RUB"),
            "valid_from": ts,
            "valid_to": pd.NaT,
            "is_current": True,
            "cdc_lsn": int(ev["source"]["lsn"]),
        }


def process_batch(catalog: SqlCatalog, table_name: str, events: List[Dict[str, Any]]) -> int:
    if not events:
        return 0

    tbl = ensure_table(catalog, table_name)
    df = tbl.scan().to_arrow().to_pandas()
    if df.empty:
        df = pd.DataFrame(columns=[f.name for f in SCHEMAS[table_name].fields])

    row_index: Dict[int, int] = {}
    if not df.empty:
        current = df[df["is_current"] == True]
        for idx, pk in zip(current.index, current["id"]):
            row_index[int(pk)] = int(idx)

    new_rows: List[Dict[str, Any]] = []
    closed_any = False

    for ev in events:
        op = ev["op"]
        payload = ev.get("after") or ev.get("before")
        if not payload:
            continue

        pk_val = int(payload[PK_FIELD[table_name]])
        lsn = int(ev["source"]["lsn"])

        if not df.empty and ((df["id"] == pk_val) & (df["cdc_lsn"] == lsn)).any():
            continue

        ts = pd.Timestamp(ev["ts_ms"], unit="ms", tz="UTC")

        if pk_val in row_index:
            idx = row_index[pk_val]
            df.at[idx, "valid_to"] = ts
            df.at[idx, "is_current"] = False
            del row_index[pk_val]
            closed_any = True

        if op in ("r", "c", "u"):
            new_rows.append(extract_row(table_name, ev))
            row_index[pk_val] = -1  

    if not new_rows and not closed_any:
        return 0

    if new_rows:
        df = pd.concat([df, pd.DataFrame(new_rows)], ignore_index=True)

    df = normalize_df(df, table_name)
    tbl.overwrite(df)

    added = len(new_rows)
    log.info(f"{table_name}: закрыто {int(closed_any)} версий, добавлено {added}")
    return added


def main():
    catalog = get_catalog()
    for tbl in SCHEMAS:
        ensure_table(catalog, tbl)

    consumer = KafkaConsumer(
        *KAFKA_TOPICS,
        bootstrap_servers=KAFKA_BOOTSTRAP,
        group_id=KAFKA_GROUP,
        auto_offset_reset="earliest",
        enable_auto_commit=False,
        consumer_timeout_ms=-1,
    )

    running = True

    def shutdown_handler(sig, frame):
        nonlocal running
        running = False
        log.info("Запрошено завершение работы")

    signal.signal(signal.SIGINT, shutdown_handler)
    signal.signal(signal.SIGTERM, shutdown_handler)

    log.info(f"Старт. Топики: {KAFKA_TOPICS}")

    while running:
        records = consumer.poll(timeout_ms=POLL_TIMEOUT_MS)
        if not records:
            continue

        batch: Dict[str, List[Dict[str, Any]]] = {t: [] for t in SCHEMAS}
        for tp, msgs in records.items():
            t_name = TOPIC_MAP.get(tp.topic)
            if not t_name:
                continue
            for msg in msgs:
                if msg.value is None:
                    continue
                try:
                    ev = json.loads(msg.value)
                    if isinstance(ev, dict) and "op" in ev:
                        batch[t_name].append(ev)
                except json.JSONDecodeError:
                    log.warning("Не удалось распарсить JSON-сообщение")

        for t_name, events in batch.items():
            if events:
                try:
                    process_batch(catalog, t_name, events)
                except Exception:
                    log.exception(f"Ошибка обработки {t_name}; батч будет повторён")

        consumer.commit()

    consumer.close()
    log.info("Работа завершена")


if __name__ == "__main__":
    main()