-- ============================================================================
-- 04_semantic_bi_views.sql
-- Purpose: Create governed Unity Catalog Metric View and BI Scorecard View
--          for Ernest's Royal Furnishings AI/BI Dashboard and Genie Space.
-- ============================================================================

-- 1. Governed Unity Catalog Metric View
CREATE OR REPLACE VIEW workspace.furnishings_gold.manufacturing_kpi_metrics
WITH METRICS
LANGUAGE YAML
AS $$
  version: 1.1
  source: workspace.furnishings_gold.gold_monthly_global_operations
  dimensions:
    - name: Year Month
      expr: year_month
    - name: Calendar Year
      expr: calendar_year
    - name: Quarter
      expr: quarter
    - name: Market Channel
      expr: market_channel
    - name: Destination Region
      expr: destination_region
    - name: Product Category
      expr: category
    - name: Color Variant
      expr: color_variant
    - name: Size Variant
      expr: size_variant
    - name: Material Origin
      expr: material_origin
    - name: Material Sourcing Type
      expr: material_sourcing_type
  measures:
    - name: Total Revenue
      expr: SUM(total_revenue_usd)
    - name: Total Production COGS
      expr: SUM(total_cogs_usd)
    - name: Total Net Profit
      expr: SUM(total_net_profit_usd)
    - name: Gross Margin Pct
      expr: (SUM(total_net_profit_usd) / NULLIF(SUM(total_revenue_usd), 0)) * 100
    - name: Shippable Units
      expr: SUM(total_shippable_units)
    - name: Defect Rate Pct
      expr: (SUM(total_defective_units) / NULLIF(SUM(total_units_produced), 0)) * 100
$$;

-- 2. BI View: Global Sourcing & Destination Scorecard
CREATE OR REPLACE VIEW workspace.furnishings_gold.vw_bi_sourcing_region_scorecard AS
SELECT
  market_channel AS `Market Channel`,
  destination_region AS `Destination Region`,
  material_sourcing_type AS `Material Sourcing`,
  material_origin AS `Supplier Origin`,
  SUM(total_shippable_units) AS `Shippable Units`,
  SUM(total_revenue_usd) AS `Total Revenue ($)`,
  SUM(total_cogs_usd) AS `Production COGS ($)`,
  SUM(total_net_profit_usd) AS `Net Profit ($)`,
  ROUND((SUM(total_net_profit_usd) / NULLIF(SUM(total_revenue_usd), 0)) * 100, 1) AS `Margin (%)`
FROM workspace.furnishings_gold.gold_monthly_global_operations
GROUP BY market_channel, destination_region, material_sourcing_type, material_origin
ORDER BY `Total Revenue ($)` DESC;
