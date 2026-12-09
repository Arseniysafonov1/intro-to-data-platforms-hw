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

DROP TABLE IF EXISTS team25_arevsafonov_daily;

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

ANALYZE team25_arevsafonov_daily;
