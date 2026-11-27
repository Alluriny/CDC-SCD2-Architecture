<mxGraphModel dx="1248" dy="756" grid="1" gridSize="10" guides="1" tooltips="1" connect="1" arrows="1" fold="1" page="1" pageScale="1" pageWidth="827" pageHeight="1169" math="0" shadow="0">
  <root>
    <mxCell id="0" />
    <mxCell id="1" parent="0" />
    <mxCell id="src-group" parent="1" style="swimlane;startSize=25;rounded=1;fillColor=#dae8fc;strokeColor=#6c8ebf;fontStyle=1" value="Источник (OLTP)" vertex="1">
      <mxGeometry height="300" width="220" x="40" y="300" as="geometry" />
    </mxCell>
    <mxCell id="4t4BtvcyOQAJYWwpD9vt-8" edge="1" parent="src-group" source="oltp-db" style="edgeStyle=orthogonalEdgeStyle;rounded=0;orthogonalLoop=1;jettySize=auto;html=1;defaultLabelBackgroundColor=page;labelPadding=0 4;" target="wal">
      <mxGeometry relative="1" as="geometry" />
    </mxCell>
    <mxCell id="4t4BtvcyOQAJYWwpD9vt-9" connectable="0" parent="4t4BtvcyOQAJYWwpD9vt-8" style="edgeLabel;html=1;align=center;verticalAlign=middle;resizable=0;points=[];inheritText=1;defaultLabelBackgroundColor=page;labelPadding=0 4;" value="Пишет транзакции" vertex="1">
      <mxGeometry relative="1" x="-0.6222" as="geometry">
        <mxPoint y="6" as="offset" />
      </mxGeometry>
    </mxCell>
    <mxCell id="oltp-db" parent="src-group" style="shape=cylinder3;whiteSpace=wrap;html=1;boundedLbl=1;backgroundOutline=1;size=15;fillColor=#ffffff;strokeColor=#6c8ebf;" value="PostgreSQL&#xa;(oltp-db)&#xa;client_accounts, payment_orders" vertex="1">
      <mxGeometry height="100" width="160" x="30" y="50" as="geometry" />
    </mxCell>
    <mxCell id="wal" parent="src-group" style="shape=note;whiteSpace=wrap;html=1;backgroundOutline=1;darkOpacity=0.05;fillColor=#fff2cc;strokeColor=#d6b656;" value="WAL (logical replication)&#xa;slot: scd2_cdc_slot" vertex="1">
      <mxGeometry height="80" width="160" x="30" y="180" as="geometry" />
    </mxCell>
    <mxCell id="cdc-group" parent="1" style="swimlane;startSize=25;rounded=1;fillColor=#fff2cc;strokeColor=#d6b656;fontStyle=1" value="CDC &amp; Транспорт" vertex="1">
      <mxGeometry height="300" width="280" x="320" y="300" as="geometry">
        <mxRectangle height="30" width="140" x="320" y="300" as="alternateBounds" />
      </mxGeometry>
    </mxCell>
    <mxCell id="debezium" parent="cdc-group" style="rounded=1;whiteSpace=wrap;html=1;fillColor=#ffffff;strokeColor=#d6b656;" value="Debezium Connect&#xa;(cdc-connect)&#xa;коннектор: scd2-accounts-orders-source" vertex="1">
      <mxGeometry height="80" width="220" x="30" y="50" as="geometry" />
    </mxCell>
    <mxCell id="kafka" parent="cdc-group" style="shape=cylinder3;whiteSpace=wrap;html=1;boundedLbl=1;backgroundOutline=1;size=15;fillColor=#ffffff;strokeColor=#d6b656;" value="Kafka (KRaft)&#xa;(event-broker)&#xa;топики: oltp.public.*" vertex="1">
      <mxGeometry height="90" width="220" x="30" y="170" as="geometry" />
    </mxCell>
    <mxCell id="e2" edge="1" parent="cdc-group" source="debezium" style="edgeStyle=orthogonalEdgeStyle;rounded=0;orthogonalLoop=1;jettySize=auto;html=1;" target="kafka" value="JSON-события (op=r/c/u/d)">
      <mxGeometry relative="1" as="geometry" />
    </mxCell>
    <mxCell id="proc-group" parent="1" style="swimlane;startSize=25;rounded=1;fillColor=#d5e8d4;strokeColor=#82b366;fontStyle=1" value="Обработка (SCD Type 2)" vertex="1">
      <mxGeometry height="300" width="260" x="660" y="300" as="geometry" />
    </mxCell>
    <mxCell id="consumer" parent="proc-group" style="rounded=1;whiteSpace=wrap;html=1;fillColor=#ffffff;strokeColor=#82b366;" value="Python Consumer&#xa;(scd2_consumer.py)&#xa;микробатч ~1.5с&#xa;дедуп (id, cdc_lsn)" vertex="1">
      <mxGeometry height="100" width="200" x="30" y="50" as="geometry" />
    </mxCell>
    <mxCell id="scd2-logic" parent="proc-group" style="shape=action;whiteSpace=wrap;html=1;fillColor=#ffffff;strokeColor=#82b366;" value="SCD2:&#xa;close old&#xa;open new" vertex="1">
      <mxGeometry height="80" width="160" x="50" y="180" as="geometry" />
    </mxCell>
    <mxCell id="e4" edge="1" parent="proc-group" source="consumer" style="edgeStyle=orthogonalEdgeStyle;rounded=0;orthogonalLoop=1;jettySize=auto;html=1;" target="scd2-logic" value="close old + open new">
      <mxGeometry relative="1" as="geometry" />
    </mxCell>
    <mxCell id="lake-group" parent="1" style="swimlane;startSize=25;rounded=1;fillColor=#e1d5e7;strokeColor=#9673a6;fontStyle=1" value="Lakehouse" vertex="1">
      <mxGeometry height="300" width="260" x="1050" y="300" as="geometry" />
    </mxCell>
    <mxCell id="silo" parent="lake-group" style="shape=cylinder3;whiteSpace=wrap;html=1;boundedLbl=1;backgroundOutline=1;size=15;fillColor=#ffffff;strokeColor=#9673a6;" value="Silo / MinIO&#xa;(lakehouse-storage)&#xa;S3 Parquet" vertex="1">
      <mxGeometry height="80" width="200" x="30" y="50" as="geometry" />
    </mxCell>
    <mxCell id="iceberg" parent="lake-group" style="shape=cylinder3;whiteSpace=wrap;html=1;boundedLbl=1;backgroundOutline=1;size=15;fillColor=#ffffff;strokeColor=#9673a6;" value="Iceberg Catalog&#xa;(lakehouse_catalog)&#xa;accounts_scd2, orders_scd2" vertex="1">
      <mxGeometry height="90" width="200" x="30" y="170" as="geometry" />
    </mxCell>
    <mxCell id="e7" edge="1" parent="lake-group" source="iceberg" style="edgeStyle=orthogonalEdgeStyle;rounded=0;orthogonalLoop=1;jettySize=auto;html=1;strokeColor=#9673a6;strokeWidth=2;" target="silo" value="манифесты">
      <mxGeometry relative="1" as="geometry" />
    </mxCell>
    <mxCell id="cons-group" parent="1" style="swimlane;startSize=25;rounded=1;fillColor=#ffe6cc;strokeColor=#d79b00;fontStyle=1" value="Потребление" vertex="1">
      <mxGeometry height="300" width="254" x="1400" y="300" as="geometry" />
    </mxCell>
    <mxCell id="4t4BtvcyOQAJYWwpD9vt-4" edge="1" parent="cons-group" source="query" style="edgeStyle=orthogonalEdgeStyle;rounded=0;orthogonalLoop=1;jettySize=auto;html=1;defaultLabelBackgroundColor=page;labelPadding=0 4;" target="analyst">
      <mxGeometry relative="1" as="geometry" />
    </mxCell>
    <mxCell id="query" parent="cons-group" style="rounded=1;whiteSpace=wrap;html=1;fillColor=#ffffff;strokeColor=#d79b00;" value="query.py&#xa;(PyIceberg)" vertex="1">
      <mxGeometry height="60" width="140" x="30" y="40" as="geometry" />
    </mxCell>
    <mxCell id="4t4BtvcyOQAJYWwpD9vt-1" edge="1" parent="cons-group" source="analyst" style="edgeStyle=orthogonalEdgeStyle;rounded=0;orthogonalLoop=1;jettySize=auto;html=1;exitX=0.5;exitY=0;exitDx=0;exitDy=0;defaultLabelBackgroundColor=page;labelPadding=0 4;" target="trino">
      <mxGeometry relative="1" as="geometry" />
    </mxCell>
    <mxCell id="4t4BtvcyOQAJYWwpD9vt-3" edge="1" parent="cons-group" source="analyst" style="edgeStyle=orthogonalEdgeStyle;rounded=0;orthogonalLoop=1;jettySize=auto;html=1;defaultLabelBackgroundColor=page;labelPadding=0 4;" target="query">
      <mxGeometry relative="1" as="geometry" />
    </mxCell>
    <mxCell id="analyst" parent="cons-group" style="shape=actor;whiteSpace=wrap;html=1;fillColor=#ffffff;strokeColor=#d79b00;" value="Аналитик" vertex="1">
      <mxGeometry height="40" width="80" x="60" y="240" as="geometry" />
    </mxCell>
    <mxCell id="e10" edge="1" parent="cons-group" source="analyst" style="edgeStyle=orthogonalEdgeStyle;rounded=0;orthogonalLoop=1;jettySize=auto;html=1;dashed=1;" target="query" value="SQL-запрос">
      <mxGeometry relative="1" x="-0.8571" y="-40" as="geometry">
        <mxPoint as="offset" />
      </mxGeometry>
    </mxCell>
    <mxCell id="4t4BtvcyOQAJYWwpD9vt-5" connectable="0" parent="e10" style="edgeLabel;html=1;align=center;verticalAlign=middle;resizable=0;points=[];inheritText=1;" value="Вызов" vertex="1">
      <mxGeometry relative="1" x="0.452" y="1" as="geometry">
        <mxPoint as="offset" />
      </mxGeometry>
    </mxCell>
    <mxCell id="4t4BtvcyOQAJYWwpD9vt-6" connectable="0" parent="e10" style="edgeLabel;html=1;align=center;verticalAlign=middle;resizable=0;points=[];inheritText=1;" value="Результат" vertex="1">
      <mxGeometry relative="1" x="-0.5651" y="1" as="geometry">
        <mxPoint x="-19" as="offset" />
      </mxGeometry>
    </mxCell>
    <mxCell id="trino" parent="cons-group" style="rounded=1;whiteSpace=wrap;html=1;fillColor=#ffffff;strokeColor=#d79b00;dashed=1;" value="Trino&#xa;(опционально)" vertex="1">
      <mxGeometry height="60" width="140" x="114" y="150" as="geometry" />
    </mxCell>
    <mxCell id="e9" edge="1" parent="cons-group" source="iceberg" style="edgeStyle=orthogonalEdgeStyle;rounded=0;orthogonalLoop=1;jettySize=auto;html=1;exitX=1.009;exitY=0.241;exitDx=0;exitDy=0;exitPerimeter=0;" value="получение snapshot">
      <mxGeometry relative="1" x="-0.8378" as="geometry">
        <mxPoint as="offset" />
        <Array as="points">
          <mxPoint x="-118.2" y="180" />
          <mxPoint x="70" y="180" />
        </Array>
        <mxPoint x="-170" y="180" as="sourcePoint" />
        <mxPoint x="70" y="100" as="targetPoint" />
      </mxGeometry>
    </mxCell>
    <mxCell id="4t4BtvcyOQAJYWwpD9vt-2" edge="1" parent="cons-group" source="trino" style="edgeStyle=orthogonalEdgeStyle;rounded=0;orthogonalLoop=1;jettySize=auto;html=1;entryX=0.982;entryY=0.994;entryDx=0;entryDy=0;entryPerimeter=0;defaultLabelBackgroundColor=page;labelPadding=0 4;" target="analyst">
      <mxGeometry relative="1" as="geometry" />
    </mxCell>
    <mxCell id="4t4BtvcyOQAJYWwpD9vt-7" connectable="0" parent="4t4BtvcyOQAJYWwpD9vt-2" style="edgeLabel;html=1;align=center;verticalAlign=middle;resizable=0;points=[];inheritText=1;defaultLabelBackgroundColor=page;labelPadding=0 4;" value="Результат" vertex="1">
      <mxGeometry relative="1" x="-0.3374" y="-1" as="geometry">
        <mxPoint as="offset" />
      </mxGeometry>
    </mxCell>
    <mxCell id="legend-box" parent="1" style="swimlane;startSize=25;rounded=1;fillColor=#f5f5f5;strokeColor=#666666;" value="Легенда" vertex="1">
      <mxGeometry height="150" width="300" x="40" y="650" as="geometry">
        <mxRectangle height="30" width="90" x="40" y="650" as="alternateBounds" />
      </mxGeometry>
    </mxCell>
    <mxCell id="leg1" parent="legend-box" style="rounded=0;whiteSpace=wrap;html=1;fillColor=#dae8fc;strokeColor=#6c8ebf;" value="Источник (OLTP)" vertex="1">
      <mxGeometry height="20" width="120" x="10" y="30" as="geometry" />
    </mxCell>
    <mxCell id="leg2" parent="legend-box" style="rounded=0;whiteSpace=wrap;html=1;fillColor=#fff2cc;strokeColor=#d6b656;" value="CDC и Транспорт" vertex="1">
      <mxGeometry height="20" width="120" x="10" y="60" as="geometry" />
    </mxCell>
    <mxCell id="leg3" parent="legend-box" style="rounded=0;whiteSpace=wrap;html=1;fillColor=#d5e8d4;strokeColor=#82b366;" value="Обработка (SCD2)" vertex="1">
      <mxGeometry height="20" width="120" x="10" y="90" as="geometry" />
    </mxCell>
    <mxCell id="leg4" parent="legend-box" style="rounded=0;whiteSpace=wrap;html=1;fillColor=#e1d5e7;strokeColor=#9673a6;" value="Lakehouse" vertex="1">
      <mxGeometry height="20" width="120" x="10" y="120" as="geometry" />
    </mxCell>
    <mxCell id="e1" edge="1" parent="1" source="wal" style="edgeStyle=orthogonalEdgeStyle;rounded=0;orthogonalLoop=1;jettySize=auto;html=1;exitX=1;exitY=0.5;exitDx=0;exitDy=0;entryX=0;entryY=0.5;entryDx=0;entryDy=0;" target="debezium" value="Чтение WAL">
      <mxGeometry relative="1" as="geometry" />
    </mxCell>
    <mxCell id="e5" edge="1" parent="1" source="scd2-logic" style="edgeStyle=orthogonalEdgeStyle;rounded=0;orthogonalLoop=1;jettySize=auto;html=1;" target="silo" value="Parquet">
      <mxGeometry relative="1" x="-0.4375" y="-20" as="geometry">
        <mxPoint as="offset" />
        <Array as="points">
          <mxPoint x="1030" y="520" />
          <mxPoint x="1030" y="390" />
        </Array>
      </mxGeometry>
    </mxCell>
    <mxCell id="e6" edge="1" parent="1" style="edgeStyle=orthogonalEdgeStyle;rounded=0;orthogonalLoop=1;jettySize=auto;html=1;" target="iceberg" value="метаданные + snapshot">
      <mxGeometry relative="1" x="-0.1163" y="20" as="geometry">
        <mxPoint as="offset" />
        <Array as="points">
          <mxPoint x="930" y="545" />
          <mxPoint x="930" y="540" />
        </Array>
        <mxPoint x="870.0000000000002" y="545" as="sourcePoint" />
        <mxPoint x="1060" y="540" as="targetPoint" />
      </mxGeometry>
    </mxCell>
    <mxCell id="e8" edge="1" parent="1" source="silo" style="edgeStyle=orthogonalEdgeStyle;rounded=0;orthogonalLoop=1;jettySize=auto;html=1;" target="query" value="чтение Parquet">
      <mxGeometry relative="1" as="geometry" />
    </mxCell>
    <mxCell id="4t4BtvcyOQAJYWwpD9vt-10" edge="1" parent="1" source="kafka" style="edgeStyle=orthogonalEdgeStyle;rounded=0;orthogonalLoop=1;jettySize=auto;html=1;entryX=0;entryY=0.4;entryDx=0;entryDy=0;entryPerimeter=0;defaultLabelBackgroundColor=page;labelPadding=0 4;" target="consumer">
      <mxGeometry relative="1" as="geometry" />
    </mxCell>
    <mxCell id="4t4BtvcyOQAJYWwpD9vt-11" connectable="0" parent="4t4BtvcyOQAJYWwpD9vt-10" style="edgeLabel;html=1;align=center;verticalAlign=middle;resizable=0;points=[];inheritText=1;defaultLabelBackgroundColor=page;labelPadding=0 4;" value="Poll (микробатч)" vertex="1">
      <mxGeometry relative="1" x="0.0449" y="-2" as="geometry">
        <mxPoint as="offset" />
      </mxGeometry>
    </mxCell>
  </root>
</mxGraphModel>
