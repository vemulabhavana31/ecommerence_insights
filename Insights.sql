CREATE  or REPLACE TABLE BRONZE_LAYER.RAW_DATA (
    "Order ID" VARCHAR,
    "Customer ID" VARCHAR,
    "Platform" VARCHAR,
    "Order Date & Time" VARCHAR,
    "Delivery Time (Minutes)" INT,
    "Product Category" VARCHAR,
    "Order Value (INR)" NUMERIC(10, 2),
    "Customer Feedback" VARCHAR,
    "Service Rating" INT,
    "Delivery Delay" BOOLEAN,
    "Refund Requested" BOOLEAN
);
SELECT * FROM BRONZE_LAYER.RAW_DATA  LIMIT 10;
--- Query to find the platform with the highest average service rating
SELECT "Platform", AVG("Service Rating")
FROM BRONZE_LAYER.RAW_DATA
GROUP BY "Platform"
ORDER BY AVG("Service Rating") DESC
limit 1;
--- Query to find the platform with the most refund requests
SELECT "Platform", COUNT(*) AS refund_count
FROM BRONZE_LAYER.RAW_DATA
WHERE "Refund Requested" = 'Yes'
GROUP BY "Platform"
ORDER BY refund_count DESC
limit 1;
--
SELECT distinct "Customer ID" from BRONZE_LAYER.RAW_DATA;
--- Query to find customers who have used more than one platform
SELECT "Customer ID"
FROM BRONZE_LAYER.RAW_DATA
WHERE "Platform" IN('Blinkit', 'JioMart' ,
'Swiggy Instamart')
GROUP BY "Customer ID"
HAVING count( distinct "Platform") >1 ;
--- Query to find the platform with the highest number of positive feedbacks
SELECT "Platform",
       COUNT(*) AS positive_feedback_count
FROM BRONZE_LAYER.RAW_DATA
WHERE "Customer Feedback" ILIKE '%excellent%'
   OR "Customer Feedback" ILIKE '%good%'
   OR "Customer Feedback" ILIKE '%quick%'
   OR "Customer Feedback" ILIKE '%reliable%'
   OR  "Customer Feedback" ILIKE '%loved%'
   OR "Customer Feedback" ILIKE  '%satisfied%'
   OR "Customer Feedback" ILIKE  '%fast%'
   OR "Customer Feedback" ILIKE  '%great%'
GROUP BY "Platform"
ORDER BY positive_feedback_count DESC;

--- Query to find the product category with the highest number of negative feedbacks
SELECT "Product Category",
     COUNT(*) AS negative_feedback_count
FROM BRONZE_LAYER.RAW_DATA
WHERE "Customer Feedback" ILIKE '%horrible%'
   OR "Customer Feedback" ILIKE '%bad%'
   OR "Customer Feedback" ILIKE '%late%'
   OR "Customer Feedback" ILIKE '%wrong%'
   OR  "Customer Feedback" ILIKE '%missing%'
   OR "Customer Feedback" ILIKE  '%rude%'
   OR "Customer Feedback" ILIKE  '%disappointed%'
   OR "Customer Feedback" ILIKE  '%not fresh%'
GROUP BY "Product Category"
ORDER BY negative_feedback_count DESC;
--- Average delivery time for orders with positive feedback vs. negative feedback
SELECT 
     AVG("Delivery Time (Minutes)") AS Avg_Delivery,
    CASE 
        WHEN LOWER("Customer Feedback") LIKE ANY ('%late%', '%horrible%', '%not happy%', '%disappointed%','not fresh','rude','missing')
        THEN 'Negative'
        ELSE 'Positive'
    END AS Feedback_Type
FROM BRONZE_LAYER.RAW_DATA
GROUP BY Feedback_Type;
--- Maximum delivery time for orders with positive feedback vs. negative feedback
SELECT 
     MAX("Delivery Time (Minutes)") AS Min_Delivery,
    CASE 
        WHEN LOWER("Customer Feedback") LIKE ANY ('%late%', '%horrible%', '%not happy%', '%disappointed%','not fresh','rude','missing')
        THEN 'Negative'
        ELSE 'Positive'
    END AS Feedback_Type
FROM BRONZE_LAYER.RAW_DATA
GROUP BY Feedback_Type;
--- Minimum and Maximum order value for each platform
SELECT 
    "Platform",
    MIN("Order Value (INR)") AS Min_Order_Value,
    MAX("Order Value (INR)") AS Max_Order_Value
FROM BRONZE_LAYER.RAW_DATA
GROUP BY "Platform";
--query to find how the customer feedback is affecting the refund requests
SELECT 
    "Customer Feedback",
    CASE 
        WHEN LOWER("Customer Feedback") LIKE ANY ('%excellent%', '%fast%', '%great%', '%quick%', '%satisfied%', '%happy%', '%reliable%', '%amazing%', '%good%')
            THEN 'Positive'
        WHEN LOWER("Customer Feedback") LIKE ANY ('%late%', '%horrible%', '%not happy%', '%missing%', '%disappointed%', '%rude%', '%bad%', '%never ordering%')
            THEN 'Negative'
        ELSE 'Neutral'
    END AS Feedback_Type,
    "Refund Requested"
FROM BRONZE_LAYER.RAW_DATA
ORDER BY Feedback_Type;

--- Query to convert "Order Date & Time" from "MM:SS" format to a TIME data type
with parsed as (
select
"Order ID",
"Order Date & Time",
try_to_double(split_part("Order Date & Time", ':', 1)) as min_part,
try_to_double(split_part("Order Date & Time", ':', 2)) as sec_part
from BRONZE_LAYER.RAW_DATA
),
seconds as (
select
"Order ID",
"Order Date & Time",
(min_part * 60.0) + sec_part as total_seconds
from parsed
),
as_time as (
select
"Order ID",
"Order Date & Time",
total_seconds,
dateadd(second, total_seconds, time_from_parts(0, 0, 0)) as order_time
from seconds
)
select * from as_time;
--- Query to find the number of orders placed in each minute of the hour, grouped by product category
WITH as_time AS (
    SELECT 
        "Order ID",
        "Order Date & Time",
        DATEADD(SECOND, 
                (TRY_TO_DOUBLE(SPLIT_PART("Order Date & Time", ':', 1)) * 60.0) + 
                TRY_TO_DOUBLE(SPLIT_PART("Order Date & Time", ':', 2)),
                TIME_FROM_PARTS(0, 0, 0)
        ) AS order_time,
        "Product Category",
        "Delivery Delay"
    FROM BRONZE_LAYER.RAW_DATA
)
SELECT 
    DATE_PART('MINUTE', order_time) AS Order_Minute,
    "Product Category",
    COUNT(*) AS Orders_Count
FROM as_time
GROUP BY Order_Minute, "Product Category"
ORDER BY Order_Minute, Orders_Count DESC;


