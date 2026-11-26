import sys
import pandas as pd
from consumer.scd2_consumer import get_catalog


def get_snapshot_at(table_name: str, moment: pd.Timestamp) -> pd.DataFrame:
    catalog = get_catalog()
    table = catalog.load_table(f"default.{table_name}")
    df = table.scan().to_arrow().to_pandas()

    if df.empty:
        return df

    df["valid_from"] = pd.to_datetime(df["valid_from"], utc=True)
    df["valid_to"] = pd.to_datetime(df["valid_to"], utc=True, errors="coerce")

    is_valid = (df["valid_from"] <= moment) & (
        (df["valid_to"] > moment) | df["valid_to"].isna()
    )
    return df.loc[is_valid].reset_index(drop=True)


def main():
    if len(sys.argv) < 2:
        print("Использование: python -m consumer.query <timestamp>", file=sys.stderr)
        sys.exit(1)

    query_time = pd.Timestamp(sys.argv[1])
    if query_time.tz is None:
        query_time = query_time.tz_localize("UTC")

    print(f"=== Снимок данных на {query_time.isoformat()} ===")
    for table_name in ("accounts_scd2", "orders_scd2"):
        print(f"\n--- {table_name} ---")
        result = get_snapshot_at(table_name, query_time)
        if result.empty:
            print("<нет записей>")
        else:
            print(result.to_string(index=False))


if __name__ == "__main__":
    main()