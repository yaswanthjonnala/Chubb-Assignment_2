-- Databricks notebook source
-- Bronze layer: Raw data ingestion
-- So here it Ingests all taxi trips and drops records with invalid trip_distance (≤ 0)
CREATE OR REFRESH STREAMING TABLE taxi_raw_records 
(CONSTRAINT valid_distance EXPECT (trip_distance > 0.0) ON VIOLATION DROP ROW)
AS SELECT *
FROM STREAM(samples.nyctaxi.trips);

-- Silver layer 1: Flagged rides
-- IN this it Identifies rides with unusually high fares for short distances or same pickup/dropoff location
CREATE OR REFRESH STREAMING TABLE flagged_rides 
AS SELECT
  date_trunc("week", tpep_pickup_datetime) as week,
  pickup_zip as zip, 
  fare_amount, 
  trip_distance
FROM STREAM(LIVE.taxi_raw_records)
WHERE (pickup_zip = dropoff_zip AND fare_amount > 50) 
   OR (trip_distance < 5 AND fare_amount > 50);

-- Silver layer 2: Weekly statistics (kept as materialized view)
-- In This It Calculates average fare and distance per week for comparison baseline
CREATE OR REFRESH MATERIALIZED VIEW weekly_stats
AS SELECT
  date_trunc("week", tpep_pickup_datetime) as week,
  AVG(fare_amount) as avg_amount,
  AVG(trip_distance) as avg_distance
FROM LIVE.taxi_raw_records
GROUP BY week;

-- Gold layer: Top 3 highest fare rides with context
-- Basically now it Joins flagged rides with weekly averages to show investigation targets with context
CREATE OR REFRESH MATERIALIZED VIEW top_n
AS SELECT
  flagged_rides.week,
  ROUND(weekly_stats.avg_amount, 2) as avg_amount, 
  ROUND(weekly_stats.avg_distance, 3) as avg_distance,
  flagged_rides.fare_amount, 
  flagged_rides.trip_distance, 
  flagged_rides.zip 
FROM LIVE.flagged_rides
LEFT JOIN LIVE.weekly_stats ON weekly_stats.week = flagged_rides.week
ORDER BY flagged_rides.fare_amount DESC
LIMIT 3;