-- queries/cohort_analysis.sql
-- Define customer cohorts by first-purchase month using ROW_NUMBER.
-- Analyze repeat-purchase behavior and retention patterns across cohorts.

WITH RankedOrders AS (
    -- Identify the sequence of orders for each customer to find their first purchase
    SELECT 
        customer_id,
        order_date,
        ROW_NUMBER() OVER(PARTITION BY customer_id ORDER BY order_date) as order_rank
    FROM orders
    WHERE status = 'completed'
),
FirstOrders AS (
    -- Extract the first order date and define the cohort month for each customer
    SELECT 
        customer_id,
        order_date as first_order_date,
        DATE_TRUNC('month', order_date)::DATE as cohort_month
    FROM RankedOrders
    WHERE order_rank = 1
),
CohortActivity AS (
    -- Track active customers in subsequent months for each cohort
    SELECT 
        fo.cohort_month,
        DATE_TRUNC('month', o.order_date)::DATE as activity_month,
        COUNT(DISTINCT o.customer_id) as active_customers
    FROM orders o
    JOIN FirstOrders fo ON o.customer_id = fo.customer_id
    WHERE o.status = 'completed'
    GROUP BY 1, 2
),
CohortSizes AS (
    -- Calculate the total number of customers in each cohort
    SELECT 
        cohort_month,
        COUNT(customer_id) as cohort_size
    FROM FirstOrders
    GROUP BY 1
)
SELECT 
    ca.cohort_month,
    cs.cohort_size,
    ca.activity_month,
    ca.active_customers,
    ROUND(ca.active_customers::NUMERIC / cs.cohort_size * 100, 2) as retention_rate,
    -- Use LAG to see how retention changes month-over-month for each cohort
    ROUND(
        (ca.active_customers::NUMERIC / cs.cohort_size * 100) - 
        LAG(ca.active_customers::NUMERIC / cs.cohort_size * 100) OVER(PARTITION BY ca.cohort_month ORDER BY ca.activity_month), 
    2) as retention_change_pct
FROM CohortActivity ca
JOIN CohortSizes cs ON ca.cohort_month = cs.cohort_month
ORDER BY ca.cohort_month, ca.activity_month;
