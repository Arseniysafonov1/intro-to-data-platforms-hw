DROP EXTERNAL TABLE IF EXISTS team25_arevsafonov_taxi_ext;
DROP TABLE IF EXISTS team25_arevsafonov_taxi_int;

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

CREATE TABLE team25_arevsafonov_taxi_int (LIKE team25_arevsafonov_taxi_ext INCLUDING DEFAULTS)
DISTRIBUTED BY (pickup_zone_id);

INSERT INTO team25_arevsafonov_taxi_int SELECT * FROM team25_arevsafonov_taxi_ext;

ANALYZE team25_arevsafonov_taxi_int;

DROP EXTERNAL TABLE IF EXISTS team25_arevsafonov_taxi_ext;
