-- queries/growth_analysis.sql
-- Compute month-over-month (MoM) and quarter-over-quarter (QoQ) revenue and order growth rates using LAG.

WITH MonthlyRevenue AS (
    -- Aggregate revenue and order counts by month
    SELECT 
        DATE_TRUNC('month', o.order_date)::DATE as month,
        SUM(oi.quantity * oi.unit_price) as revenue,
        COUNT(DISTINCT o.order_id) as order_count
    FROM orders o
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.status = 'completed'
    GROUP BY 1
),
MonthlyGrowth AS (
    -- Use LAG to bring previous month's revenue and order counts into the current row
    SELECT 
        month,
        revenue,
        LAG(revenue) OVER(ORDER BY month) as prev_month_revenue,
        order_count,
        LAG(order_count) OVER(ORDER BY month) as prev_month_orders
    FROM MonthlyRevenue
),
QuarterlyRevenue AS (
    -- Aggregate revenue and order counts by quarter
    SELECT 
        DATE_TRUNC('quarter', o.order_date)::DATE as quarter,
        SUM(oi.quantity * oi.unit_price) as revenue,
        COUNT(DISTINCT o.order_id) as order_count
    FROM orders o
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.status = 'completed'
    GROUP BY 1
),
QuarterlyGrowth AS (
    -- Use LAG to bring previous quarter's revenue and order counts into the current row
    SELECT 
        quarter,
        revenue,
        LAG(revenue) OVER(ORDER BY quarter) as prev_quarter_revenue,
        order_count,
        LAG(order_count) OVER(ORDER BY quarter) as prev_quarter_orders
    FROM QuarterlyRevenue
)
SELECT 
    mg.month,
    mg.revenue as monthly_revenue,
    ROUND(((mg.revenue - mg.prev_month_revenue) / mg.prev_month_revenue) * 100, 2) as mom_revenue_growth_pct,
    mg.order_count as monthly_orders,
    ROUND(((mg.order_count - mg.prev_month_orders)::NUMERIC / mg.prev_month_orders) * 100, 2) as mom_order_growth_pct,
    ROUND(qg.revenue, 2) as quarterly_revenue,
    ROUND(((qg.revenue - qg.prev_quarter_revenue) / qg.prev_quarter_revenue) * 100, 2) as qoq_revenue_growth_pct
FROM MonthlyGrowth mg
JOIN QuarterlyGrowth qg ON DATE_TRUNC('quarter', mg.month)::DATE = qg.quarter
ORDER BY mg.month;
