-- ============================================================================
-- 03_gold_furnishings_marts.sql
-- Purpose: Build Gold marts for 24-Month Domestic vs. Global Production,
--          Raw Material Sourcing Impact, and 60-Product Variant Performance.
-- ============================================================================

-- 1. Gold Mart: Monthly Global Manufacturing & Supply Chain Performance
CREATE OR REPLACE TABLE workspace.furnishings_gold.gold_monthly_global_operations AS
SELECT
  dt.month_key,
  dt.month_start,
  dt.calendar_year,
  dt.year_month,
  dt.quarter,
  f.market_channel,
  f.destination_region,
  p.category,
  p.color_variant,
  p.size_variant,
  p.material_origin,
  p.material_sourcing_type,
  COUNT(DISTINCT f.batch_id) AS total_batches,
  SUM(f.units_produced) AS total_units_produced,
  SUM(f.defective_units) AS total_defective_units,
  SUM(f.shippable_units) AS total_shippable_units,
  SUM(f.gross_revenue_usd) AS total_revenue_usd,
  SUM(f.total_production_cogs_usd) AS total_cogs_usd,
  SUM(f.net_profit_usd) AS total_net_profit_usd
FROM workspace.furnishings_silver.fact_production_shipments f
INNER JOIN workspace.furnishings_silver.dim_date dt
  ON f.month_key = dt.month_key
INNER JOIN workspace.furnishings_silver.dim_product_variant p
  ON f.product_id = p.product_id
GROUP BY
  dt.month_key, dt.month_start, dt.calendar_year, dt.year_month, dt.quarter,
  f.market_channel, f.destination_region,
  p.category, p.color_variant, p.size_variant,
  p.material_origin, p.material_sourcing_type;

-- 2. Gold Mart: 60-Product Variant Performance Matrix (For Scatter Plot & Genie)
CREATE OR REPLACE TABLE workspace.furnishings_gold.gold_product_variant_matrix AS
WITH sku_stats AS (
  SELECT
    p.product_id,
    p.product_name,
    p.category,
    p.color_variant,
    p.size_variant,
    p.material_origin,
    p.material_sourcing_type,
    SUM(f.shippable_units) AS total_shippable_units,
    SUM(f.gross_revenue_usd) AS total_revenue_usd,
    SUM(f.net_profit_usd) AS total_profit_usd,
    ROUND(SUM(f.net_profit_usd) / NULLIF(SUM(f.shippable_units), 0), 2) AS realized_unit_profit_usd,
    ROUND((SUM(f.defective_units) / NULLIF(SUM(f.units_produced), 0)) * 100, 2) AS defect_rate_pct
  FROM workspace.furnishings_silver.dim_product_variant p
  LEFT JOIN workspace.furnishings_silver.fact_production_shipments f
    ON p.product_id = f.product_id
  GROUP BY
    p.product_id, p.product_name, p.category, p.color_variant,
    p.size_variant, p.material_origin, p.material_sourcing_type
),
benchmarks AS (
  SELECT
    AVG(total_shippable_units) AS avg_units,
    AVG(realized_unit_profit_usd) AS avg_profit
  FROM sku_stats
)
SELECT
  s.*,
  CASE
    WHEN s.total_shippable_units >= b.avg_units AND s.realized_unit_profit_usd >= b.avg_profit THEN 'Flagship Star'
    WHEN s.total_shippable_units >= b.avg_units AND s.realized_unit_profit_usd <  b.avg_profit THEN 'High-Volume Staple'
    WHEN s.total_shippable_units <  b.avg_units AND s.realized_unit_profit_usd >= b.avg_profit THEN 'Bespoke High-Margin'
    ELSE 'Review / Niche SKU'
  END AS portfolio_tier
FROM sku_stats s
CROSS JOIN benchmarks b;
