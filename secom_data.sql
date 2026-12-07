CREATE DATABASE secom_manufacturing;

USE secom_manufacturing;

select * from secom_cleaned;


-- Overall Manufacturing Performance ------

WITH quality_metrics AS (
    SELECT
        COUNT(*) AS total_units,
        SUM(CASE WHEN Pass_Fail = 1 THEN 1 ELSE 0 END) AS passed_units,
        SUM(CASE WHEN Pass_Fail = -1 THEN 1 ELSE 0 END) AS failed_units
    FROM secom_cleaned
)
SELECT
    total_units,
    passed_units,
    failed_units,
    ROUND(passed_units * 100.0 / total_units, 2) AS pass_percentage,
    ROUND(failed_units * 100.0 / total_units, 2) AS failure_percentage
FROM quality_metrics;


-- Rank the Worst Production Days ----------

WITH daily_quality AS (
    SELECT
        DATE(Date) AS production_day,
        COUNT(*) AS total_units,
        SUM(CASE WHEN Pass_Fail = -1 THEN 1 ELSE 0 END) AS failed_units,
        ROUND(
            SUM(CASE WHEN Pass_Fail = -1 THEN 1 ELSE 0 END)
            * 100.0 / COUNT(*), 2
        ) AS failure_rate
    FROM secom_cleaned
    GROUP BY DATE(Date)
)
SELECT
    production_day,
    total_units,
    failed_units,
    failure_rate,
    RANK() OVER (
        ORDER BY failure_rate DESC
    ) AS failure_rank
FROM daily_quality
ORDER BY failure_rank;


-- Analyze the 7-day rolling failure trend

WITH daily_quality AS (
    SELECT
        DATE(Date) AS production_day,
        COUNT(*) AS total_units,
        SUM(CASE WHEN Pass_Fail = -1 THEN 1 ELSE 0 END) AS failed_units
    FROM secom_cleaned
    GROUP BY DATE(Date)
)
SELECT
    production_day,
    failed_units,
    SUM(failed_units) OVER (
        ORDER BY production_day
        ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
    ) AS rolling_7_day_failures
FROM daily_quality
ORDER BY production_day;



-- Compare failures with the previous production day -----------------

WITH daily_quality AS (
    SELECT
        DATE(Date) AS production_day,
        COUNT(*) AS total_units,
        SUM(CASE WHEN Pass_Fail = -1 THEN 1 ELSE 0 END) AS failed_units,
        ROUND(
            SUM(CASE WHEN Pass_Fail = -1 THEN 1 ELSE 0 END)
            * 100.0 / COUNT(*), 2
        ) AS failure_rate
    FROM secom_cleaned
    GROUP BY DATE(Date)
)
SELECT
    production_day,
    failed_units,
    failure_rate,
    LAG(failed_units) OVER (
        ORDER BY production_day
    ) AS previous_day_failures,
    failed_units - LAG(failed_units) OVER (
        ORDER BY production_day
    ) AS failure_change
FROM daily_quality
ORDER BY production_day;


-- Compare sensor readings between Pass and Fail products -------

SELECT
    Pass_Fail,
    COUNT(*) AS total_records,
    ROUND(AVG(Sensor_1), 4) AS avg_sensor_1,
    ROUND(AVG(Sensor_2), 4) AS avg_sensor_2,
    ROUND(AVG(Sensor_3), 4) AS avg_sensor_3,
    ROUND(AVG(Sensor_4), 4) AS avg_sensor_4,
    ROUND(AVG(Sensor_5), 4) AS avg_sensor_5,
    ROUND(AVG(Sensor_7), 4) AS avg_sensor_7,
    ROUND(AVG(Sensor_8), 4) AS avg_sensor_8,
    ROUND(AVG(Sensor_9), 4) AS avg_sensor_9,
    ROUND(AVG(Sensor_10), 4) AS avg_sensor_10
FROM secom_cleaned
GROUP BY Pass_Fail;


-- Rank sensors by Pass/Fail average difference ------------

WITH sensor_comparison AS (

    SELECT
        'Sensor_1' AS sensor_name,
        AVG(CASE WHEN Pass_Fail = 1 THEN Sensor_1 END) AS pass_avg,
        AVG(CASE WHEN Pass_Fail = -1 THEN Sensor_1 END) AS fail_avg
    FROM secom_cleaned

    UNION ALL

    SELECT
        'Sensor_2',
        AVG(CASE WHEN Pass_Fail = 1 THEN Sensor_2 END),
        AVG(CASE WHEN Pass_Fail = -1 THEN Sensor_2 END)
    FROM secom_cleaned

    UNION ALL

    SELECT
        'Sensor_3',
        AVG(CASE WHEN Pass_Fail = 1 THEN Sensor_3 END),
        AVG(CASE WHEN Pass_Fail = -1 THEN Sensor_3 END)
    FROM secom_cleaned

    UNION ALL

    SELECT
        'Sensor_4',
        AVG(CASE WHEN Pass_Fail = 1 THEN Sensor_4 END),
        AVG(CASE WHEN Pass_Fail = -1 THEN Sensor_4 END)
    FROM secom_cleaned

    UNION ALL

    SELECT
        'Sensor_5',
        AVG(CASE WHEN Pass_Fail = 1 THEN Sensor_5 END),
        AVG(CASE WHEN Pass_Fail = -1 THEN Sensor_5 END)
    FROM secom_cleaned
)
SELECT
    sensor_name,
    ROUND(pass_avg, 4) AS pass_avg,
    ROUND(fail_avg, 4) AS fail_avg,
    ROUND(fail_avg - pass_avg, 4) AS mean_difference,
    ROUND(ABS(fail_avg - pass_avg), 4) AS absolute_difference,
    RANK() OVER (
        ORDER BY ABS(fail_avg - pass_avg) DESC
    ) AS sensor_rank
FROM sensor_comparison
ORDER BY sensor_rank;