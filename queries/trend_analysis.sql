-- queries/trend_analysis.sql
-- Calculate 7-day and 30-day moving averages (SMA) for daily revenue to identify trends.

WITH DailyRevenue AS (
    -- Aggregate daily revenue across all products
    SELECT 
        o.order_date::DATE as date,
        SUM(oi.quantity * oi.unit_price) as revenue
    FROM orders o
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.status = 'completed'
    GROUP BY 1
)
SELECT 
    date,
    ROUND(revenue, 2) as daily_revenue,
    -- 7-day moving average using ROWS BETWEEN
    ROUND(
        AVG(revenue) OVER(ORDER BY date ROWS BETWEEN 6 PRECEDING AND CURRENT ROW)::NUMERIC, 
    2) as moving_avg_7d,
    -- 30-day moving average using ROWS BETWEEN
    ROUND(
        AVG(revenue) OVER(ORDER BY date ROWS BETWEEN 29 PRECEDING AND CURRENT ROW)::NUMERIC, 
    2) as moving_avg_30d,
    -- Using window functions to find the peak day in the last 30 days
    ROUND(
        MAX(revenue) OVER(ORDER BY date ROWS BETWEEN 29 PRECEDING AND CURRENT ROW)::NUMERIC,
    2) as max_revenue_last_30d
FROM DailyRevenue
ORDER BY date;
