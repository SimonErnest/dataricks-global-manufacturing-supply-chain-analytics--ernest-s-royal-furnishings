# Global Manufacturing & Supply Chain Analytics Pipeline — Ernest's Royal Furnishings

An end-to-end data engineering and business intelligence project built in **Databricks SQL** using the **Medallion Architecture** (`Bronze` → `Silver` → `Gold` → `Unity Catalog Metric View` → `AI/BI Dashboard` → `Databricks Genie`).

This pipeline models **24 months** (`2025-01` through `2026-12`) of luxury furniture manufacturing and global distribution for **Ernest's Royal Furnishings**, tracking **60 products** (across multiple **color** and **size** variants), **global vs. domestic Brazil raw material sourcing**, and **domestic Brazil vs. international export** profitability.

---

## 🏗️ Architecture & Data Flow

```mermaid
flowchart LR
    A[("Raw Production, BOM and Shipments")] --> B["workspace.furnishings_bronze (Raw Ingestion)"]
    B --> C["workspace.furnishings_silver (Star Schema and Variants)"]
    C --> D1["workspace.furnishings_gold.gold_monthly_global_operations"]
    C --> D2["workspace.furnishings_gold.gold_product_variant_matrix"]
    D1 --> E["workspace.furnishings_gold.manufacturing_kpi_metrics (Metric View)"]
    E --> F1["Databricks AI/BI Dashboard"]
    D2 --> F1
    E --> F2["Ernest's Royal Furnishings Supply Chain Genie"]
    D2 --> F2
```

---

## 📂 Repository Structure

| Script | Layer / Purpose | Description |
| :--- | :--- | :--- |
| `01_bronze_furnishings_ingestion.sql` | **Bronze Layer** (`workspace.furnishings_bronze`) | Creates schemas and ingests 24 months of raw production/shipment logs (including duplicate batch IDs and null defect counts), 60 product variants, and 8 global/domestic raw material suppliers. |
| `02_silver_furnishings_star_schema.sql` | **Silver Layer** (`workspace.furnishings_silver`) | Deduplicates batches via `ROW_NUMBER()`, trims text, imputes null defects, computes unit BOM COGS, and builds a Star Schema (`dim_date`, `dim_material_source`, `dim_product_variant`, `fact_production_shipments`). |
| `03_gold_furnishings_marts.sql` | **Gold Layer** (`workspace.furnishings_gold`) | Builds pre-aggregated marts for 24-month domestic Brazil vs. global export performance and a 60-product variant portfolio classification matrix. |
| `04_semantic_bi_views.sql` | **Semantic & BI Layer** (`workspace.furnishings_gold`) | Defines the governed **Unity Catalog Metric View** (`manufacturing_kpi_metrics`) and global sourcing scorecard (`vw_bi_sourcing_region_scorecard`) for BI and Genie consumption. |

---

## 📊 Key Metrics & AI/BI Dashboard Visuals

* **Executive KPI Counters:** Tracks **Total Revenue ($)**, **Total Net Profit ($)**, **Gross Margin (%)**, and **Defect Rate (%)** across 24 months with interactive slicers for **Market Channel**, **Calendar Year**, and **Product Category**.
* **24-Month Domestic vs. Export Trend (Bar Chart):** Compares monthly revenue across `2025-01` to `2026-12` split between **Domestic (Brazil)** production and **International Export** regions.
* **Raw Material Sourcing Impact (Grouped Bar Chart):** Contrasts **Total Revenue** against **Production COGS** across domestic Brazilian suppliers (*Pará*, *São Paulo*, *Paraná*) and international origins (*Italy*, *Germany*, *Belgium*, *China*, *USA*).
* **60-Product Variant Portfolio Matrix (Scatter Plot):** Plots **Shippable Units** vs. **Realized Unit Profit** across all **60 SKUs**, segmenting variants into *Flagship Star*, *High-Volume Staple*, *Bespoke High-Margin*, and *Review / Niche SKU*.
* **Global Sourcing & Destination Scorecard (Table):** Breaks down shippable units, revenue, COGS, net profit, and margin percentage by market channel, destination region, and raw material origin.

---

## 📸 Dashboard Preview

<img width="1296" height="703" alt="P031" src="https://github.com/user-attachments/assets/12cfa75d-87ff-4557-9d87-fbe07b99cdff" />
<img width="1406" height="754" alt="P033" src="https://github.com/user-attachments/assets/e97db082-2d01-4e9a-9bfc-e1b4f393825f" />
<img width="1397" height="729" alt="P032" src="https://github.com/user-attachments/assets/6e439c99-e8a0-4ff9-a5db-16ef6e0f503f" />


---

## 🤖 Self-Service Analytics with Databricks Genie

To enable natural-language exploration without metric drift, **Ernest's Royal Furnishings Supply Chain Genie** is connected directly to both **`workspace.furnishings_gold.manufacturing_kpi_metrics`** and **`workspace.furnishings_gold.gold_product_variant_matrix`**. Operations and finance stakeholders can query domestic vs. international margins, raw material cost drivers, and color/size variant performance in plain English.

<img width="1175" height="765" alt="GP031" src="https://github.com/user-attachments/assets/f5eb75d3-d14a-49f4-a97b-72fd26c91f8f" />
<img width="1014" height="767" alt="GP032" src="https://github.com/user-attachments/assets/55493f64-5de2-4ce1-8ae3-e1252037c67c" />
<img width="1047" height="769" alt="GP033" src="https://github.com/user-attachments/assets/595ccdff-1272-42dd-a81d-d95be0ee8a6e" />
<img width="1032" height="558" alt="GP034" src="https://github.com/user-attachments/assets/d0cd5f23-18cb-49c9-9a94-dfa1ded1bf80" />
<img width="1035" height="435" alt="GP035" src="https://github.com/user-attachments/assets/f1e56cdc-745d-494b-90c4-8a19b73b64ba" />
<img width="811" height="661" alt="GP036" src="https://github.com/user-attachments/assets/860a51b6-8e5f-41de-bd79-f0620591d419" />
<img width="781" height="650" alt="GP037" src="https://github.com/user-attachments/assets/a288e6f3-3908-46ab-a0b5-3b6772e0ea1c" />








