-- ============================================================================
-- 01_bronze_furnishings_ingestion.sql
-- Purpose: Create schemas and ingest 24 months (2025-2026) of raw product
--          variants (60 SKUs), global raw material sourcing, and domestic
--          Brazil vs. international production/shipment logs.
-- ============================================================================

CREATE SCHEMA IF NOT EXISTS workspace.furnishings_bronze;
CREATE SCHEMA IF NOT EXISTS workspace.furnishings_silver;
CREATE SCHEMA IF NOT EXISTS workspace.furnishings_gold;

-- 1. Bronze Global Raw Material Suppliers (8 Global & Domestic Brazil Sources)
CREATE OR REPLACE TABLE workspace.furnishings_bronze.raw_material_sources AS
SELECT * FROM VALUES
  ('MAT-01', 'Certified Brazilian Jatoba & Mahogany', 'Brazil (Para)',        'Domestic',      14, 180.00),
  ('MAT-02', 'Full-Grain Tuscan Leather',             'Italy (Florence)',     'International', 45, 320.00),
  ('MAT-03', 'Precision Soft-Close Hinges & Rails',   'Germany (Bavaria)',    'International', 35,  95.00),
  ('MAT-04', 'Belgian Heritage Linen & Velvet',       'Belgium (Flanders)',   'International', 40, 140.00),
  ('MAT-05', 'High-Density Eco Cushion Foam',         'Brazil (Sao Paulo)',   'Domestic',      10,  75.00),
  ('MAT-06', 'Tempered Architectural Glass & Brass',  'China (Guangdong)',    'International', 50, 110.00),
  ('MAT-07', 'Kiln-Dried American Walnut Veneer',     'USA (North Carolina)', 'International', 30, 160.00),
  ('MAT-08', 'Low-VOC Royal Lacquer & Stain',         'Brazil (Parana)',      'Domestic',      12,  55.00)
AS m(material_id, material_name, origin_country, sourcing_type, avg_lead_time_days, base_material_cost_usd);

-- 2. Bronze Product Catalog (60 Products with Color & Size Variants)
CREATE OR REPLACE TABLE workspace.furnishings_bronze.raw_product_catalog AS
WITH prod_seq AS (
  SELECT explode(sequence(1, 60)) AS p_num
)
SELECT
  CONCAT('ERF-', LPAD(CAST(p_num AS STRING), 3, '0')) AS product_id,
  CASE MOD(p_num, 5)
    WHEN 1 THEN CONCAT('Imperial Chesterfield Sofa #', p_num)
    WHEN 2 THEN CONCAT('Sovereign Dining Table #', p_num)
    WHEN 3 THEN CONCAT('Regency Canopy Bed #', p_num)
    WHEN 4 THEN CONCAT('Monarch Executive Desk #', p_num)
    ELSE        CONCAT('Veranda Teak Lounge #', p_num)
  END AS product_name,
  CASE MOD(p_num, 5)
    WHEN 1 THEN 'Living Room'
    WHEN 2 THEN 'Dining'
    WHEN 3 THEN 'Bedroom'
    WHEN 4 THEN 'Home Office'
    ELSE        'Outdoor'
  END AS category,
  CASE MOD(p_num, 6)
    WHEN 0 THEN 'Royal Walnut'
    WHEN 1 THEN 'Espresso Leather'
    WHEN 2 THEN 'Ivory Linen'
    WHEN 3 THEN 'Emerald Velvet'
    WHEN 4 THEN 'Matte Ebony'
    ELSE        'Natural Jatoba'
  END AS color_variant,
  CASE MOD(p_num, 4)
    WHEN 0 THEN 'Standard'
    WHEN 1 THEN 'Large / King'
    WHEN 2 THEN 'Compact / Apartment'
    ELSE        'Grand Estate'
  END AS size_variant,
  CONCAT('MAT-0', CAST(MOD(p_num, 8) + 1 AS STRING)) AS primary_material_id,
  CAST(850.00 + (MOD(p_num * 137, 2400)) AS DECIMAL(10,2)) AS unit_selling_price_usd,
  CAST(180.00 + (MOD(p_num * 43, 420)) AS DECIMAL(10,2)) AS labor_overhead_cost_usd
FROM prod_seq;

-- 3. Bronze 24-Month Production & Global Distribution Logs (2025-01 to 2026-12)
CREATE OR REPLACE TABLE workspace.furnishings_bronze.raw_production_shipments AS
WITH batch_seq AS (
  SELECT explode(sequence(1, 2400)) AS seq_id
),
raw_batches AS (
  SELECT
    CONCAT('BATCH-', LPAD(CAST(seq_id AS STRING), 5, '0')) AS batch_id,
    DATE_ADD(DATE '2025-01-01', CAST(MOD(seq_id * 19, 730) AS INT)) AS production_date,
    CONCAT('ERF-', LPAD(CAST(MOD(seq_id * 11, 60) + 1 AS STRING), 3, '0')) AS product_id,
    CASE MOD(seq_id, 6)
      WHEN 0 THEN '  Brazil - Domestic '
      WHEN 1 THEN 'North America'
      WHEN 2 THEN 'Europe'
      WHEN 3 THEN 'Middle East'
      WHEN 4 THEN 'South America (Ex-Brazil)'
      ELSE        'Asia-Pacific'
    END AS destination_region,
    CASE 
      WHEN MOD(seq_id, 6) = 0 THEN 'Domestic (Brazil)'
      ELSE 'International Export'
    END AS market_channel,
    CAST(MOD(seq_id * 3, 18) + 2 AS INT) AS units_produced,
    CASE 
      WHEN MOD(seq_id, 13) = 0 THEN NULL
      WHEN MOD(seq_id, 9) = 0 THEN 1
      ELSE 0
    END AS defective_units,
    CURRENT_TIMESTAMP() AS _ingested_at
  FROM batch_seq
)
SELECT * FROM raw_batches
UNION ALL
-- Inject 20 duplicate batch logs to clean in Silver
SELECT * FROM raw_batches WHERE batch_id <= 'BATCH-00020';
