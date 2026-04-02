-- queries/combined_analysis.sql
-- Combined advanced analysis for category performance and customer lifetime value (CLV).

-- Query 1: Category performance by month with share of total revenue and MoM growth
-- Demonstrates multiple window functions: SUM for market share and LAG for growth.
WITH CategoryMonthly AS (
    SELECT 
        p.category,
        DATE_TRUNC('month', o.order_date)::DATE as month,
        SUM(oi.quantity * oi.unit_price) as category_revenue
    FROM orders o
    JOIN order_items oi ON o.order_id = oi.order_id
    JOIN products p ON oi.product_id = p.product_id
    WHERE o.status = 'completed'
    GROUP BY 1, 2
)
SELECT 
    category,
    month,
    ROUND(category_revenue, 2) as category_revenue,
    -- Window Function 1: Share of total monthly revenue
    ROUND(
        (category_revenue / SUM(category_revenue) OVER(PARTITION BY month) * 100)::NUMERIC, 
    2) as monthly_share_pct,
    -- Window Function 2: Category MoM growth rate
    ROUND(
        ((category_revenue - LAG(category_revenue) OVER(PARTITION BY category ORDER BY month)) / 
        LAG(category_revenue) OVER(PARTITION BY category ORDER BY month) * 100)::NUMERIC, 
    2) as mom_growth_pct
FROM CategoryMonthly
ORDER BY category, month;


-- Query 2: Customer lifetime value (CLV) progress and percentile rank
-- Demonstrates multiple window functions: PERCENT_RANK for status and cumulative SUM for revenue distribution.
WITH CustomerRevenue AS (
    SELECT 
        o.customer_id,
        SUM(oi.quantity * oi.unit_price) as total_spent
    FROM orders o
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.status = 'completed'
    GROUP BY 1
)
SELECT 
    customer_id,
    ROUND(total_spent, 2) as clv,
    -- Window Function 1: Percentile rank of customers by spend (top 1% etc.)
    ROUND((PERCENT_RANK() OVER(ORDER BY total_spent DESC) * 100)::NUMERIC, 2) as clv_percentile,
    -- Window Function 2: Cumulative share of total revenue (Lorenz Curve basis)
    ROUND(
        (SUM(total_spent) OVER(ORDER BY total_spent DESC ROWS UNBOUNDED PRECEDING) / 
        SUM(total_spent) OVER() * 100)::NUMERIC, 
    2) as cumulative_revenue_share_pct
FROM CustomerRevenue
ORDER BY total_spent DESC
LIMIT 100;
