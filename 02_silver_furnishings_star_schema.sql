-- ============================================================================
-- 02_silver_furnishings_star_schema.sql
-- Purpose: Deduplicate, standardize, and build Star Schema Dimension and Fact
--          tables for Ernest's Royal Furnishings in Silver.
-- ============================================================================

-- 1. Dimension: Date (24 Months: Jan 2025 - Dec 2026)
CREATE OR REPLACE TABLE workspace.furnishings_silver.dim_date AS
WITH months AS (
  SELECT explode(sequence(DATE '2025-01-01', DATE '2026-12-01', INTERVAL 1 MONTH)) AS month_start
)
SELECT
  CAST(DATE_FORMAT(month_start, 'yyyyMM') AS INT) AS month_key,
  month_start,
  YEAR(month_start) AS calendar_year,
  DATE_FORMAT(month_start, 'yyyy-MM') AS year_month,
  DATE_FORMAT(month_start, 'MMM yyyy') AS month_label,
  CONCAT('Q', QUARTER(month_start)) AS quarter
FROM months;

-- 2. Dimension: Raw Material Sources (Domestic Brazil vs. Global Imports)
CREATE OR REPLACE TABLE workspace.furnishings_silver.dim_material_source AS
SELECT
  TRIM(material_id) AS material_id,
  TRIM(material_name) AS material_name,
  TRIM(origin_country) AS origin_country,
  TRIM(sourcing_type) AS sourcing_type,
  avg_lead_time_days,
  CAST(base_material_cost_usd AS DECIMAL(10,2)) AS base_material_cost_usd
FROM workspace.furnishings_bronze.raw_material_sources;

-- 3. Dimension: Product Variants (60 Products with Color, Size & Unit COGS)
CREATE OR REPLACE TABLE workspace.furnishings_silver.dim_product_variant AS
SELECT
  TRIM(p.product_id) AS product_id,
  TRIM(p.product_name) AS product_name,
  TRIM(p.category) AS category,
  TRIM(p.color_variant) AS color_variant,
  TRIM(p.size_variant) AS size_variant,
  p.primary_material_id,
  m.material_name AS primary_material_name,
  m.origin_country AS material_origin,
  m.sourcing_type AS material_sourcing_type,
  p.unit_selling_price_usd,
  CAST(m.base_material_cost_usd + p.labor_overhead_cost_usd AS DECIMAL(10,2)) AS unit_cogs_usd,
  CAST(p.unit_selling_price_usd - (m.base_material_cost_usd + p.labor_overhead_cost_usd) AS DECIMAL(10,2)) AS unit_gross_profit_usd
FROM workspace.furnishings_bronze.raw_product_catalog p
LEFT JOIN workspace.furnishings_silver.dim_material_source m
  ON TRIM(p.primary_material_id) = m.material_id;

-- 4. Fact: Deduplicated Production & Shipment Batches
CREATE OR REPLACE TABLE workspace.furnishings_silver.fact_production_shipments AS
WITH dedup AS (
  SELECT
    *,
    ROW_NUMBER() OVER (PARTITION BY batch_id ORDER BY _ingested_at DESC) AS rn
  FROM workspace.furnishings_bronze.raw_production_shipments
)
SELECT
  d.batch_id,
  d.production_date,
  CAST(DATE_FORMAT(d.production_date, 'yyyyMM') AS INT) AS month_key,
  d.product_id,
  TRIM(d.destination_region) AS destination_region,
  TRIM(d.market_channel) AS market_channel,
  d.units_produced,
  COALESCE(d.defective_units, 0) AS defective_units,
  (d.units_produced - COALESCE(d.defective_units, 0)) AS shippable_units,
  CAST((d.units_produced - COALESCE(d.defective_units, 0)) * p.unit_selling_price_usd AS DECIMAL(12,2)) AS gross_revenue_usd,
  CAST(d.units_produced * p.unit_cogs_usd AS DECIMAL(12,2)) AS total_production_cogs_usd,
  CAST(((d.units_produced - COALESCE(d.defective_units, 0)) * p.unit_selling_price_usd) - (d.units_produced * p.unit_cogs_usd) AS DECIMAL(12,2)) AS net_profit_usd
FROM dedup d
INNER JOIN workspace.furnishings_silver.dim_product_variant p
  ON d.product_id = p.product_id
WHERE d.rn = 1;
