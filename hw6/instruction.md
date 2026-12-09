# Загрузка данных в Cloudberry через gpfdist — команда 25

## 0. Подключение к ВМ

```bash
ssh team25@171.22.73.82
```

## 1. Подключение к psql

```bash
psql -h team-05-nn -U team25 -d idp
```

## 2. Подготовка файла

```bash
mkdir -p /srv/gpfdist/team25
cp /srv/gpfdist/taxi_small.csv /srv/gpfdist/team25/taxi_small.csv
wc -l /srv/gpfdist/team25/taxi_small.csv
```

Не считая файла с заголовками: **100000**

## 3. Внешняя таблица

```sql
CREATE EXTERNAL TABLE team25_arevsafonov_taxi_ext (
    pickup_day DATE,
    pickup_zone_id INT,
    passenger_count DOUBLE PRECISION,
    trip_distance DOUBLE PRECISION,
    amount_cents INT,
    vendor_id INT,
    pickup_at TIMESTAMP,
    dropoff_at TIMESTAMP
)
LOCATION ('gpfdist://team-05-en:8081/taxi_small.csv')
FORMAT 'CSV' (HEADER DELIMITER ',');

SELECT COUNT(*) FROM team25_arevsafonov_taxi_ext; -- 100000
```

## 4. Внутренняя таблица

```sql
CREATE TABLE team25_arevsafonov_taxi_int (LIKE team25_arevsafonov_taxi_ext INCLUDING DEFAULTS)
DISTRIBUTED BY (pickup_zone_id);
```

Выбрал этот ключ, так как `passenger_count`, `amount_cents`, `trip_distance` — количественные величины, `pickup_at`, `dropoff_at` — не дискретны, а у `pickup_day`, `vendor_id` — слишком мало уникальных значений.

```sql
INSERT INTO team25_arevsafonov_taxi_int SELECT * FROM team25_arevsafonov_taxi_ext;
```

## 5. Проверка распределения

```sql
SELECT gp_segment_id, count(*) AS rows
FROM team25_arevsafonov_taxi_int
GROUP BY gp_segment_id
ORDER BY gp_segment_id;
```

Присутствуют оба сегмента:

```
 gp_segment_id | rows
---------------+-------
             0 | 45385
             1 | 54615
```

Перекос ~ 1.2 < 2

## 6. Аналитические запросы

Статистика по дням: общая выручка, число пассажиров, средний чек на пассажира.

```sql
SELECT
    pickup_day,
    SUM(amount_cents) / 100.0 AS amount_usd,
    SUM(passenger_count) AS passenger_count,
    SUM(amount_cents) / 100.0 / SUM(passenger_count) AS avg_price
FROM
    team25_arevsafonov_taxi_int
GROUP BY
    pickup_day
ORDER BY
    pickup_day
;
```

```
 pickup_day |       amount_usd       | passenger_count |     avg_price
------------+------------------------+-----------------+--------------------
 2002-12-31 | 0.00000000000000000000 |               2 |                  0
 2009-01-01 |     9.4000000000000000 |               1 |                9.4
 2023-12-31 |   224.6200000000000000 |              19 | 11.822105263157894
 2024-01-01 |   2142721.650000000000 |          109339 | 19.597048171283806
 2024-01-02 |    861406.750000000000 |           40462 | 21.289277593791706
 2024-01-03 |    18.0000000000000000 |               6 |                  3
```

Кол-во путешествий по районам:

```sql
SELECT
    borough,
    COUNT(*) AS trip_cnt
FROM
    team25_arevsafonov_taxi_int AS t1
INNER JOIN
    public.taxi_zones AS t2
ON
    t1.pickup_zone_id = t2.location_id
GROUP BY
    borough
ORDER BY
    trip_cnt DESC
;
```

```
    borough    | trip_cnt
---------------+----------
 Manhattan     |    84717
 Queens        |    13464
 Brooklyn      |     1087
 Unknown       |      390
 Bronx         |      191
               |      118
 EWR           |       29
 Staten Island |        4
```

## 7. Агрегат

```sql
CREATE TABLE team25_arevsafonov_daily AS
SELECT
    pickup_day,
    SUM(amount_cents) / 100.0 AS amount_usd,
    SUM(passenger_count) AS passenger_count,
    SUM(amount_cents) / 100.0 / SUM(passenger_count) AS avg_price,
    AVG(trip_distance) AS avg_trip_distance,
    AVG(EXTRACT(SECOND FROM (dropoff_at - pickup_at))) AS avg_duration_seconds,
    COUNT(*) AS trip_cnt
FROM
    team25_arevsafonov_taxi_int
GROUP BY
    pickup_day
ORDER BY
    pickup_day
DISTRIBUTED BY (pickup_day);
```

```sql
SELECT * FROM team25_arevsafonov_daily ORDER BY pickup_day;
```

```
 pickup_day |       amount_usd       | passenger_count |     avg_price      | avg_trip_distance |  avg_duration_seconds  | trip_cnt
------------+------------------------+-----------------+--------------------+-------------------+------------------------+----------
 2002-12-31 | 0.00000000000000000000 |               2 |                  0 |              0.63 |     2.0000000000000000 |        2
 2009-01-01 |     9.4000000000000000 |               1 |                9.4 |              0.46 | 0.00000000000000000000 |        1
 2023-12-31 |   224.6200000000000000 |              19 | 11.822105263157894 |             2.601 |    27.5000000000000000 |       10
 2024-01-01 |   2142721.650000000000 |          109339 | 19.597048171283806 | 4.226508404851446 |    29.2690687282786013 |    70495
 2024-01-02 |    861406.750000000000 |           40462 | 21.289277593791706 |  4.15228137397849 |    29.4039876572513648 |    29491
 2024-01-03 |    18.0000000000000000 |               6 |                  3 |              1.41 |    59.0000000000000000 |        1
```

## 8. Статистика и уборка

```sql
ANALYZE team25_arevsafonov_taxi_int;
ANALYZE team25_arevsafonov_daily;

DROP EXTERNAL TABLE team25_arevsafonov_taxi_ext;
```

```bash
rm /srv/gpfdist/team25/taxi_small.csv
```

## 9. Финальная проверка

```sql
SELECT tablename FROM pg_tables WHERE schemaname = 'team25' ORDER BY 1;
```

```
          tablename
-----------------------------
 team25_arevsafonov_daily
 team25_arevsafonov_taxi_int
 team25_daily
 team25_taxi
(4 rows)
```
