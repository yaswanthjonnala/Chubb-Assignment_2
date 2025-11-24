-- Databricks notebook source
-- Verifying the Bronze Table
SELECT *,
       CASE WHEN trip_distance <= 0 THEN 'INVALID' ELSE 'VALID' END AS distance_flag
FROM taxi_raw_records
LIMIT 10;

-- COMMAND ----------

-- Counting Bronze Records
SELECT COUNT(*) AS bronze_record_count 
FROM taxi_raw_records;

-- COMMAND ----------

-- Checking Suspicious Rides (Silver)
SELECT * 
FROM flagged_rides
ORDER BY fare_amount DESC
LIMIT 10;

-- COMMAND ----------

--  Weekly Stats (Silver)
SELECT * 
FROM weekly_stats 
ORDER BY week 
LIMIT 10;

-- COMMAND ----------

-- Gold Table - Top 3 Investigation Targets
SELECT * 
FROM top_n;