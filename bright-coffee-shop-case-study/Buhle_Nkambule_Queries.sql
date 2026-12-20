-- ============================================================================
-- Bright Coffee Shop Sales Case Study - Databricks SQL Queries
-- Table: workspace.default.cleaned_bright_learn_raw_data
-- ============================================================================


-- ============================================================================
-- Question 1: What are the total revenue and total items sold for the period?
-- ============================================================================
SELECT
    SUM(TOTAL_REVENUE) AS total_revenue,
    SUM(NUMBER_OF_SALES) AS total_items_sold,
    ROUND(SUM(TOTAL_REVENUE) / SUM(NUMBER_OF_SALES), 2) AS avg_revenue_per_item,
    MIN(DATE(PURCHASE_DATE)) AS period_start,
    MAX(DATE(PURCHASE_DATE)) AS period_end
FROM workspace.default.cleaned_bright_learn_raw_data;


-- ============================================================================
-- Question 2: Which product categories, product types and products bring in
-- the most revenue, and which bring in the least?
-- (Includes a window function RANK() to rank products within each category
-- and overall, plus a CASE expression to flag top/bottom performers)
-- ============================================================================

-- 2A. Revenue and items sold by Product Category
SELECT
    PRODUCT_CATEGORY,
    SUM(TOTAL_REVENUE) AS total_revenue,
    SUM(NUMBER_OF_SALES) AS total_items_sold,
    ROUND(SUM(TOTAL_REVENUE) * 100.0 / SUM(SUM(TOTAL_REVENUE)) OVER (), 2) AS revenue_share_pct,
    RANK() OVER (ORDER BY SUM(TOTAL_REVENUE) DESC) AS category_rank
FROM workspace.default.cleaned_bright_learn_raw_data
GROUP BY PRODUCT_CATEGORY
ORDER BY total_revenue DESC;

-- 2B. Revenue and items sold by Product Type (ranked overall and within category)
SELECT
    PRODUCT_CATEGORY,
    PRODUCT_TYPE,
    SUM(TOTAL_REVENUE) AS total_revenue,
    SUM(NUMBER_OF_SALES) AS total_items_sold,
    RANK() OVER (PARTITION BY PRODUCT_CATEGORY ORDER BY SUM(TOTAL_REVENUE) DESC) AS rank_within_category,
    RANK() OVER (ORDER BY SUM(TOTAL_REVENUE) DESC) AS overall_rank
FROM workspace.default.cleaned_bright_learn_raw_data
GROUP BY PRODUCT_CATEGORY, PRODUCT_TYPE
ORDER BY total_revenue DESC;

-- 2C. Specific Products (PRODUCT_DETAIL) ranked overall and within each category
WITH product_summary AS (
    SELECT
        PRODUCT_CATEGORY,
        PRODUCT_TYPE,
        PRODUCT_DETAIL,
        SUM(TOTAL_REVENUE) AS total_revenue,
        SUM(NUMBER_OF_SALES) AS total_items_sold,
        RANK() OVER (PARTITION BY PRODUCT_CATEGORY ORDER BY SUM(TOTAL_REVENUE) DESC) AS rank_in_category,
        RANK() OVER (ORDER BY SUM(TOTAL_REVENUE) DESC) AS best_seller_rank,
        RANK() OVER (ORDER BY SUM(TOTAL_REVENUE) ASC) AS lowest_seller_rank
    FROM workspace.default.cleaned_bright_learn_raw_data
    GROUP BY PRODUCT_CATEGORY, PRODUCT_TYPE, PRODUCT_DETAIL
)
SELECT
    PRODUCT_CATEGORY,
    PRODUCT_TYPE,
    PRODUCT_DETAIL,
    total_revenue,
    total_items_sold,
    rank_in_category,
    best_seller_rank,
    CASE
        WHEN best_seller_rank <= 5 THEN 'Top 5 Best Seller'
        WHEN lowest_seller_rank <= 5 THEN 'Bottom 5 Lowest Seller'
        ELSE 'Mid-Tier Performer'
    END AS performance_tier
FROM product_summary
ORDER BY total_revenue DESC;


-- ============================================================================
-- Question 3: Which time bucket and which hours perform best?
-- (Includes a CASE expression to label peak vs. off-peak trading windows)
-- ============================================================================

-- 3A. Performance by Time Bucket
SELECT
    TIME_BUCKETS,
    SUM(TOTAL_REVENUE) AS total_revenue,
    SUM(NUMBER_OF_SALES) AS total_items_sold,
    ROUND(SUM(TOTAL_REVENUE) * 100.0 / SUM(SUM(TOTAL_REVENUE)) OVER (), 2) AS revenue_share_pct,
    CASE
        WHEN SUM(TOTAL_REVENUE) >= 200000 THEN 'Peak Window'
        WHEN SUM(TOTAL_REVENUE) >= 140000 THEN 'Strong Window'
        ELSE 'Low-Traffic Window'
    END AS traffic_tier
FROM workspace.default.cleaned_bright_learn_raw_data
GROUP BY TIME_BUCKETS
ORDER BY total_revenue DESC;

-- 3B. Performance by Hour of Day
SELECT
    HOUR_OF_DAY,
    TIME_BUCKETS,
    SUM(TOTAL_REVENUE) AS total_revenue,
    SUM(NUMBER_OF_SALES) AS total_items_sold,
    RANK() OVER (ORDER BY SUM(TOTAL_REVENUE) DESC) AS hourly_rank
FROM workspace.default.cleaned_bright_learn_raw_data
GROUP BY HOUR_OF_DAY, TIME_BUCKETS
ORDER BY total_revenue DESC;


-- ============================================================================
-- Question 4: How do weekdays compare with weekends, and which days of the
-- week perform best?
-- ============================================================================

-- 4A. Weekday vs. Weekend comparison (including average daily revenue)
SELECT
    DAY_CLASSIFICATION,
    COUNT(DISTINCT DATE(PURCHASE_DATE)) AS trading_days,
    SUM(TOTAL_REVENUE) AS total_revenue,
    SUM(NUMBER_OF_SALES) AS total_items_sold,
    ROUND(SUM(TOTAL_REVENUE) / COUNT(DISTINCT DATE(PURCHASE_DATE)), 2) AS avg_daily_revenue,
    ROUND(SUM(NUMBER_OF_SALES) / COUNT(DISTINCT DATE(PURCHASE_DATE)), 2) AS avg_daily_items_sold
FROM workspace.default.cleaned_bright_learn_raw_data
GROUP BY DAY_CLASSIFICATION
ORDER BY total_revenue DESC;

-- 4B. Performance by Day of the Week
SELECT
    DAY_NAME,
    DAY_CLASSIFICATION,
    SUM(TOTAL_REVENUE) AS total_revenue,
    SUM(NUMBER_OF_SALES) AS total_items_sold,
    RANK() OVER (ORDER BY SUM(TOTAL_REVENUE) DESC) AS day_rank
FROM workspace.default.cleaned_bright_learn_raw_data
GROUP BY DAY_NAME, DAY_CLASSIFICATION
ORDER BY total_revenue DESC;


-- ============================================================================
-- Question 5: How do revenue and items sold change from month to month?
-- (Uses LAG() window function to calculate Month-on-Month revenue & volume
-- growth and a CASE expression to classify growth momentum)
-- ============================================================================
WITH monthly_sales AS (
    SELECT
        MONTH_ID,
        NAME_OF_MONTH,
        SUM(TOTAL_REVENUE) AS total_revenue,
        SUM(NUMBER_OF_SALES) AS total_items_sold
    FROM workspace.default.cleaned_bright_learn_raw_data
    GROUP BY MONTH_ID, NAME_OF_MONTH
)
SELECT
    MONTH_ID,
    NAME_OF_MONTH,
    total_revenue,
    LAG(total_revenue) OVER (ORDER BY MONTH_ID) AS prev_month_revenue,
    total_revenue - LAG(total_revenue) OVER (ORDER BY MONTH_ID) AS mom_revenue_change,
    ROUND(
        (total_revenue - LAG(total_revenue) OVER (ORDER BY MONTH_ID)) * 100.0
        / NULLIF(LAG(total_revenue) OVER (ORDER BY MONTH_ID), 0),
        2
    ) AS mom_revenue_growth_pct,
    total_items_sold,
    ROUND(
        (total_items_sold - LAG(total_items_sold) OVER (ORDER BY MONTH_ID)) * 100.0
        / NULLIF(LAG(total_items_sold) OVER (ORDER BY MONTH_ID), 0),
        2
    ) AS mom_items_growth_pct,
    CASE
        WHEN LAG(total_revenue) OVER (ORDER BY MONTH_ID) IS NULL THEN 'Baseline Month'
        WHEN total_revenue > LAG(total_revenue) OVER (ORDER BY MONTH_ID) THEN 'Growth'
        ELSE 'Decline'
    END AS monthly_trend_status
FROM monthly_sales
ORDER BY MONTH_ID ASC;


-- ============================================================================
-- Question 6: How do the three stores compare?
-- ============================================================================
SELECT
    STORE_LOCATION,
    SUM(TOTAL_REVENUE) AS total_revenue,
    SUM(NUMBER_OF_SALES) AS total_items_sold,
    ROUND(SUM(TOTAL_REVENUE) / SUM(NUMBER_OF_SALES), 2) AS avg_revenue_per_item,
    ROUND(SUM(TOTAL_REVENUE) * 100.0 / SUM(SUM(TOTAL_REVENUE)) OVER (), 2) AS revenue_share_pct,
    RANK() OVER (ORDER BY SUM(TOTAL_REVENUE) DESC) AS store_rank
FROM workspace.default.cleaned_bright_learn_raw_data
GROUP BY STORE_LOCATION
ORDER BY total_revenue DESC;
