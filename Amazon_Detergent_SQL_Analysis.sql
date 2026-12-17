CREATE DATABASE IF NOT EXISTS amazon_Detergent_analysis;
USE amazon_detergent_analysis;
SHOW VARIABLES LIKE 'local_infile';
SET GLOBAL local_infile = ON;
CREATE TABLE IF NOT EXISTS detergent_products (
    observation_date VARCHAR(20),
    asin VARCHAR(15) PRIMARY KEY,
    brand VARCHAR(100),
    manufacturer VARCHAR(150),
    product_name VARCHAR(255),
    scent VARCHAR(100),
    package_size_fl_oz VARCHAR(30),
    number_of_loads VARCHAR(30),
    pack_quantity VARCHAR(30),
    original_price VARCHAR(30),
    current_price VARCHAR(30),
    coupon VARCHAR(30),
    subscription_price VARCHAR(30),
    monthly_purchase_threshold VARCHAR(30),
    customer_rating VARCHAR(30),
    rating_count VARCHAR(30),
    category_sales_rank VARCHAR(30),
    household_sales_rank VARCHAR(30),
    item_weight_lbs VARCHAR(30),
    standard_delivery_days VARCHAR(30),
    prime_delivery_days VARCHAR(30),
    availability VARCHAR(100),
    seller VARCHAR(150),
    amazon_choice VARCHAR(50),
    sponsored_status VARCHAR(50),
    product_url VARCHAR(500),
    duplicate_check VARCHAR(30),
    missing_value_count VARCHAR(30),
    price_per_load VARCHAR(30),
    price_per_fluid_ounce VARCHAR(30),
    loads_per_fluid_ounce VARCHAR(30),
    weight_per_load VARCHAR(30),
    discount_percentage VARCHAR(30),
    monthly_revenue_proxy VARCHAR(30)
);
LOAD DATA LOCAL INFILE
"C:/Users/HP/Downloads/Amazon_Liquid_Detergent_Analysis(Cleaned_Data).csv"
INTO TABLE detergent_products
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS;
SET GLOBAL local_infile = OFF;
SELECT * FROM detergent_products;
SELECT
    COUNT(*) AS total_products,
    COUNT(DISTINCT asin) AS unique_products,
    COUNT(DISTINCT brand) AS total_brands
FROM detergent_products;
SELECT
    asin,
    brand,
    current_price,
    price_per_load,
    monthly_purchase_threshold,
    customer_rating,
    monthly_revenue_proxy
FROM detergent_products;
SELECT
    asin,
    brand,
    CAST(NULLIF(TRIM(current_price), '')
        AS DECIMAL(10,2)) AS price_cleaned,
    CAST(NULLIF(TRIM(REPLACE(price_per_load, '$', '')), '')
        AS DECIMAL(10,2)) AS price_per_load_cleaned
FROM detergent_products;
SELECT
    asin,
    brand,
    CAST(NULLIF(TRIM(REPLACE(
        monthly_purchase_threshold, ',', '')), '')
        AS UNSIGNED) AS monthly_purchases,
    CAST(NULLIF(TRIM(customer_rating), '')
        AS DECIMAL(3,2)) AS rating_cleaned,
    CAST(NULLIF(TRIM(REPLACE(
        rating_count, ',', '')), '')
        AS UNSIGNED) AS rating_count_cleaned
FROM detergent_products;
SELECT
    asin,
    brand,
    CAST(NULLIF(TRIM(REPLACE(REPLACE(
        monthly_revenue_proxy, '$', ''), ',', '')), '')
        AS DECIMAL(15,2)) AS revenue_cleaned,
    CAST(NULLIF(TRIM(REPLACE(
        discount_percentage, '%', '')), '')
        AS DECIMAL(5,2)) AS discount_cleaned
FROM detergent_products;
CREATE OR REPLACE VIEW detergent_cleaned AS
SELECT
    asin,
    brand,
    product_name,

    CAST(NULLIF(TRIM(current_price), '')
        AS DECIMAL(10,2)) AS price,

    CAST(NULLIF(TRIM(REPLACE(
        price_per_load, '$', '')), '')
        AS DECIMAL(10,2)) AS cost_per_load,

    CAST(NULLIF(TRIM(REPLACE(
        monthly_purchase_threshold, ',', '')), '')
        AS UNSIGNED) AS monthly_purchases,

    CAST(NULLIF(TRIM(customer_rating), '')
        AS DECIMAL(3,2)) AS rating,

    CAST(NULLIF(TRIM(REPLACE(
        rating_count, ',', '')), '')
        AS UNSIGNED) AS total_ratings,

    CAST(NULLIF(TRIM(REPLACE(REPLACE(
        monthly_revenue_proxy, '$', ''), ',', '')), '')
        AS DECIMAL(15,2)) AS revenue_proxy,

    CAST(NULLIF(TRIM(REPLACE(
        discount_percentage, '%', '')), '')
        AS DECIMAL(5,2)) AS discount_pct

FROM detergent_products;
SELECT
    COUNT(*) AS total_products,
    COUNT(DISTINCT brand) AS total_brands,
    ROUND(AVG(price), 2) AS average_price,
    ROUND(AVG(cost_per_load), 2) AS average_cost_per_load,
    ROUND(AVG(rating), 2) AS average_rating,
    SUM(monthly_purchases) AS total_purchase_threshold,
    SUM(revenue_proxy) AS total_revenue_proxy,
    SUM(total_ratings) AS total_rating_counts
FROM detergent_cleaned;
SELECT
    brand,
    COUNT(*) AS product_count,
    COUNT(monthly_purchases) AS products_with_demand_data,
    SUM(monthly_purchases) AS total_monthly_purchases,
    SUM(revenue_proxy) AS total_revenue_proxy
FROM detergent_cleaned
GROUP BY brand
ORDER BY total_monthly_purchases DESC;
SELECT
    brand,
    SUM(revenue_proxy) AS total_revenue,
    ROUND(
        SUM(revenue_proxy) * 100 /
        SUM(SUM(revenue_proxy)) OVER (), 2
    ) AS revenue_share_pct,
    DENSE_RANK() OVER (
        ORDER BY SUM(revenue_proxy) DESC
    ) AS revenue_rank
FROM detergent_cleaned
GROUP BY brand
ORDER BY revenue_rank;
SELECT
    brand,
    COUNT(*) AS product_count,
    ROUND(AVG(price), 2) AS average_price,
    ROUND(AVG(cost_per_load), 2) AS average_cost_per_load,
    ROUND(AVG(rating), 2) AS average_rating,
    DENSE_RANK() OVER (
        ORDER BY AVG(cost_per_load) ASC
    ) AS affordability_rank
FROM detergent_cleaned
GROUP BY brand
HAVING COUNT(cost_per_load) > 0
ORDER BY affordability_rank;
SELECT
    asin,
    brand,
    product_name,
    monthly_purchases,
    CASE
        WHEN monthly_purchases IS NULL THEN 'Unknown'
        WHEN monthly_purchases >= 20000 THEN 'Very High'
        WHEN monthly_purchases >= 10000 THEN 'High'
        WHEN monthly_purchases >= 1000 THEN 'Moderate'
        ELSE 'Low'
    END AS demand_segment
FROM detergent_cleaned
ORDER BY monthly_purchases DESC;
WITH demand_analysis AS (
    SELECT
        asin,
        monthly_purchases,
        revenue_proxy,
        CASE
            WHEN monthly_purchases IS NULL THEN 'Unknown'
            WHEN monthly_purchases >= 20000 THEN 'Very High'
            WHEN monthly_purchases >= 10000 THEN 'High'
            WHEN monthly_purchases >= 1000 THEN 'Moderate'
            ELSE 'Low'
        END AS demand_segment
    FROM detergent_cleaned
)
SELECT
    demand_segment,
    COUNT(*) AS product_count,
    ROUND(COUNT(*) * 100.0 / 30, 2) AS product_share_pct,
    SUM(monthly_purchases) AS purchase_threshold,
    SUM(revenue_proxy) AS total_revenue_proxy
FROM demand_analysis
GROUP BY demand_segment
ORDER BY purchase_threshold DESC;
SELECT
    CASE
        WHEN discount_pct > 0 THEN 'Discount Recorded'
        ELSE 'No Discount Recorded'
    END AS promotion_status,
    COUNT(*) AS product_count,
    COUNT(monthly_purchases) AS products_with_demand_data,
    ROUND(AVG(price), 2) AS average_price,
    ROUND(AVG(discount_pct), 2) AS average_discount_pct,
    ROUND(AVG(monthly_purchases), 2) AS average_monthly_purchases,
    ROUND(AVG(revenue_proxy), 2) AS average_revenue_proxy
FROM detergent_cleaned
GROUP BY promotion_status;
WITH abc_analysis AS (
    SELECT
        asin,
        brand,
        product_name,
        revenue_proxy,
        SUM(revenue_proxy) OVER (
            ORDER BY revenue_proxy DESC, asin
            ROWS UNBOUNDED PRECEDING
        ) * 100.0 /
        SUM(revenue_proxy) OVER ()
        AS cumulative_revenue_pct
    FROM detergent_cleaned
    WHERE revenue_proxy IS NOT NULL
)
SELECT
    asin,
    brand,
    product_name,
    revenue_proxy,
    ROUND(cumulative_revenue_pct, 2)
        AS cumulative_pct,
    CASE
        WHEN cumulative_revenue_pct <= 80 THEN 'A'
        WHEN cumulative_revenue_pct <= 95 THEN 'B'
        ELSE 'C'
    END AS abc_class
FROM abc_analysis
ORDER BY revenue_proxy DESC, asin;
WITH abc_analysis AS (
    SELECT
        asin,
        revenue_proxy,
        SUM(revenue_proxy) OVER (
            ORDER BY revenue_proxy DESC, asin
            ROWS UNBOUNDED PRECEDING
        ) * 100.0 /
        SUM(revenue_proxy) OVER ()
        AS cumulative_pct
    FROM detergent_cleaned
    WHERE revenue_proxy IS NOT NULL
),
classified_products AS (
    SELECT
        revenue_proxy,
        CASE
            WHEN cumulative_pct <= 80 THEN 'A'
            WHEN cumulative_pct <= 95 THEN 'B'
            ELSE 'C'
        END AS abc_class
    FROM abc_analysis
)
SELECT
    abc_class,
    COUNT(*) AS product_count,
    ROUND(COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (), 2)
        AS product_share_pct,
    SUM(revenue_proxy) AS total_revenue,
    ROUND(SUM(revenue_proxy) * 100.0 /
        SUM(SUM(revenue_proxy)) OVER (), 2)
        AS revenue_share_pct
FROM classified_products
GROUP BY abc_class
ORDER BY abc_class;
SELECT
    brand,
    product_name,
    price,
    cost_per_load,
    rating,
    monthly_purchases,
    revenue_proxy
FROM detergent_cleaned
WHERE cost_per_load <= 0.22
    AND rating >= 4.60
    AND monthly_purchases >= 10000
ORDER BY revenue_proxy DESC;
WITH pricing_analysis AS (
    SELECT
        price,
        cost_per_load,
        rating,
        monthly_purchases,
        revenue_proxy,
        CASE
            WHEN cost_per_load IS NULL THEN 'Unknown'
            WHEN cost_per_load <= 0.15 THEN 'Budget'
            WHEN cost_per_load <= 0.30 THEN 'Mid-range'
            ELSE 'Premium'
        END AS pricing_segment
    FROM detergent_cleaned
)
SELECT
    pricing_segment,
    COUNT(*) AS product_count,
    COUNT(monthly_purchases) AS products_with_demand_data,
    ROUND(AVG(cost_per_load), 2) AS avg_cost_per_load,
    ROUND(AVG(rating), 2) AS avg_rating,
    ROUND(AVG(monthly_purchases), 2) AS avg_demand,
    SUM(revenue_proxy) AS total_revenue_proxy
FROM pricing_analysis
GROUP BY pricing_segment
ORDER BY avg_demand DESC;
SELECT
    asin,
    brand,
    standard_delivery_days,
    prime_delivery_days,
    availability
FROM detergent_products;
SELECT
    COUNT(*) AS comparable_products,
    ROUND(AVG(CAST(standard_delivery_days
        AS DECIMAL(5,2))), 2) AS avg_standard_days,
    ROUND(AVG(CAST(prime_delivery_days
        AS DECIMAL(5,2))), 2) AS avg_prime_days,
    ROUND(AVG(
        CAST(standard_delivery_days AS DECIMAL(5,2)) -
        CAST(prime_delivery_days AS DECIMAL(5,2))
    ), 2) AS avg_days_saved
FROM detergent_products
WHERE TRIM(standard_delivery_days) REGEXP '^[0-9]+$'
    AND TRIM(prime_delivery_days) REGEXP '^[0-9]+$';
    SELECT
    availability,
    COUNT(*) AS product_count,
    ROUND(COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (), 2)
        AS product_share_pct
FROM detergent_products
GROUP BY availability
ORDER BY product_count DESC;