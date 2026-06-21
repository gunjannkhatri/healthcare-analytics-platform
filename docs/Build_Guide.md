# Power BI Build Guide

## Healthcare Operations Intelligence Platform

Step-by-step instructions to build the full dashboard from scratch.

---

## Prerequisites

- Power BI Desktop (latest version)
- SQL Server 2019 (or SQL Server Express)
- Datasets generated from `/datasets/generate_synthetic_data.py`
- SQL schema and seed data scripts executed

---

## Step 1 — Connect Data Sources

### Option A: Connect to CSV files (quickest)
1. Open Power BI Desktop → **Get Data → Text/CSV**
2. Load each file from `/datasets/`:
   - `patients.csv`
   - `providers.csv`
   - `encounters.csv`
   - `claims.csv`
   - `staffing.csv`
3. Also connect to SQL Server for the dimension lookup tables (dim_date, dim_facility, dim_payer, dim_diagnosis, dim_procedure)

### Option B: Connect to SQL Server (recommended for production)
1. **Get Data → SQL Server**
2. Server: `YOUR_SERVER_NAME`
3. Database: `HealthcareAnalyticsDB`
4. Import mode (not DirectQuery for this portfolio)
5. Select all `dim_*` and `fact_*` tables

---

## Step 2 — Apply Power Query Transformations

1. Open **Transform Data**
2. For each table, paste the M code from `/power_query/all_transformations.pq`
3. Key transformations applied:
   - Type casting all columns explicitly
   - Adding `date_key` integer columns for relationships
   - Adding derived columns: `risk_tier`, `los_tier`, `ed_wait_tier`, `full_name`
   - Replacing nulls in categorical fields with "Unknown" or "N/A"
4. Click **Close & Apply**

---

## Step 3 — Build the Data Model

Go to **Model View** and create these relationships:

| From Table | From Column | To Table | To Column | Cardinality | Direction |
|---|---|---|---|---|---|
| fact_patient_encounters | patient_key | dim_patient | patient_key | Many-to-One | Single |
| fact_patient_encounters | provider_key | dim_provider | provider_key | Many-to-One | Single |
| fact_patient_encounters | facility_key | dim_facility | facility_key | Many-to-One | Single |
| fact_patient_encounters | primary_diagnosis_key | dim_diagnosis | diagnosis_key | Many-to-One | Single |
| fact_patient_encounters | primary_procedure_key | dim_procedure | procedure_key | Many-to-One | Single |
| fact_patient_encounters | admit_date_key | dim_date | date_key | Many-to-One | Single |
| fact_claims | patient_key | dim_patient | patient_key | Many-to-One | Single |
| fact_claims | provider_key | dim_provider | provider_key | Many-to-One | Single |
| fact_claims | facility_key | dim_facility | facility_key | Many-to-One | Single |
| fact_claims | payer_key | dim_payer | payer_key | Many-to-One | Single |
| fact_claims | diagnosis_key | dim_diagnosis | diagnosis_key | Many-to-One | Single |
| fact_claims | service_date_key | dim_date | date_key | Many-to-One | Single |
| fact_staffing | provider_key | dim_provider | provider_key | Many-to-One | Single |
| fact_staffing | facility_key | dim_facility | facility_key | Many-to-One | Single |
| fact_staffing | shift_date_key | dim_date | date_key | Many-to-One | Single |

> **Note:** dim_date connects to fact_patient_encounters via `admit_date_key`. Use inactive relationships + USERELATIONSHIP() in DAX for discharge date analysis.

---

## Step 4 — Create a Measures Table

1. **Modeling → New Table**
2. Formula: `_Measures = ROW("x", 1)`
3. Delete the auto-created column
4. Paste all measures from `/dax/all_measures.dax` into this table
5. Organize into display folders:
   - `01 Volume`
   - `02 Time Intelligence`
   - `03 Clinical Quality`
   - `04 Revenue Cycle`
   - `05 Workforce`
   - `06 Patient Population`
   - `07 Formatting`

---

## Step 5 — Build Dashboard Pages

### Page 1: Executive Summary

**Layout:** 4 KPI cards across top, 2 charts middle row, 1 table bottom

| Visual | Type | Measure / Field |
|---|---|---|
| Total Encounters | Card | `[Total Encounters]` |
| Revenue Collected | Card | `[Total Revenue Collected]` |
| 30-Day Readmission Rate | Card | `[30-Day Readmission Rate]` (% format) |
| Avg Satisfaction Score | Card | `[Avg Patient Satisfaction Score]` |
| Encounters by Month | Line Chart | X: `dim_date[year_month]`, Y: `[Total Encounters]` |
| Revenue by Facility Type | Donut Chart | Legend: `dim_facility[facility_type]`, Value: `[Total Revenue Collected]` |
| Top 10 Diagnoses by Volume | Bar Chart | Y: `dim_diagnosis[icd10_description]`, X: `[Total Encounters]` |
| Encounter Type Breakdown | Stacked Bar | X: `dim_date[year_num]`, Legend: `encounter_type` |

**Slicer Panel (right side):**
- `dim_date[year_num]` — Dropdown
- `dim_facility[region]` — Dropdown
- `dim_facility[facility_type]` — Multi-select

---

### Page 2: Patient Flow & Operations

| Visual | Type | Fields |
|---|---|---|
| Daily Admissions vs Discharges | Line Chart | 2 lines: `[Total Inpatient Admissions]`, `[Total Encounters]` by date |
| Avg Length of Stay by Dept | Bar Chart | `dim_facility[department_name]` vs `[Avg Length of Stay (Days)]` |
| Bed Utilization by Facility | Table | Facility, Encounters, ALOS, LOS Tier breakdown |
| ED Wait Time Trend | Area Chart | `[Avg ED Wait Time (Minutes)]` by month |
| ED Volume by Hour (simulated) | Bar Chart | Distribute encounters across hours |
| Readmission Rate Trend | Line Chart | `[30-Day Readmission Rate]` by month, with benchmark reference line at 15% |

---

### Page 3: Clinical Quality

| Visual | Type | Fields |
|---|---|---|
| Readmission Rate by Diagnosis | Bar Chart | `dim_diagnosis[category_name]` vs `[30-Day Readmission Rate]` |
| Preventable Admissions | KPI | `[Preventable Admissions Rate]` vs 5% target |
| Patient Satisfaction Distribution | Histogram (bar) | Score buckets: 1-4, 5-6, 7-8, 9-10 |
| High Severity Cases by Month | Line Chart | `[High Severity Case Rate]` trend |
| Top Chronic Conditions | Treemap | `dim_diagnosis[subcategory]` by patient count |
| Quality Scorecard | Table | Metric, Value, Benchmark, Traffic Light DAX column |

---

### Page 4: Revenue Cycle

| Visual | Type | Fields |
|---|---|---|
| Revenue Waterfall | Waterfall | Billed → Allowed → Collected → Patient Resp |
| Claim Denial Rate by Payer | Bar Chart | `dim_payer[payer_name]` vs `[Claim Denial Rate]` |
| Denial Reasons Breakdown | Donut | `denial_reason_desc` by count |
| AR Aging Buckets | Stacked Bar | `ar_aging_bucket` by `[Total Claims Billed]` |
| Collection Rate by Dept | Matrix | Rows: `dim_facility[department_name]`, Values: Billed, Collected, Rate |
| Revenue YoY | Clustered Bar | Year comparison: `[Revenue YTD]` |
| MLR Trend | Line Chart | `[Medical Loss Ratio (MLR)]` by month |

---

### Page 5: Workforce & Staffing

| Visual | Type | Fields |
|---|---|---|
| Staff Utilization Rate | Gauge | `[Staff Utilization Rate]` — target 90% |
| Overtime Rate Trend | Line Chart | `[Overtime Rate]` by month |
| Agency Staff % | Card | `[Agency Staff Rate]` |
| Labor Cost by Dept | Bar Chart | `dim_facility[department_name]` vs `[Total Labor Cost]` |
| Patients per Provider | Card | `[Patients Per Provider Per Day]` |
| Call-Off Rate by Shift | Bar Chart | `dim_staffing[shift_type]` vs `[Call-Off Rate]` |
| Headcount by Specialty | Table | Specialty, Active Providers, Avg Patients/Day, Labor Cost |

---

## Step 6 — Formatting & Design

**Color Theme:**
- Primary: `#1E5FA8` (Healthcare Blue)
- Secondary: `#2ECC71` (Healthy Green)
- Alert: `#E74C3C` (Red for KPIs exceeding threshold)
- Neutral: `#F5F6FA` (Background)
- Text: `#2C3E50` (Dark Navy)

**Typography:**
- Title: Segoe UI Semibold, 14pt
- KPI value: Segoe UI Bold, 28pt
- Body: Segoe UI, 11pt

**Best Practices:**
- All pages have a logo placeholder top-left
- Dynamic title using `[Selected Facility Label]` measure
- Tooltip pages for diagnosis drill-through
- Bookmark buttons for show/hide slicer panel
- Navigation buttons between pages

---

## Step 7 — Publish & Set Up RLS

1. **File → Publish to Power BI Service**
2. Select your workspace
3. In Power BI Service → Dataset → Security
4. Follow `/docs/RLS_Design.md` to assign roles
5. Schedule refresh: Daily at 6:00 AM local time

---

## Step 8 — Configure Scheduled Refresh (ADF + Power BI)

1. In Azure Data Factory, activate trigger `TR_Daily_2AM_EST`
2. ADF pipeline runs and loads SQL Server by 2:30 AM
3. Power BI scheduled refresh runs at 6:00 AM
4. Alternatively, ADF triggers Power BI refresh via REST API at end of pipeline (see `PL_Master_HealthcareRefresh.json`)

---

## Interview Talking Points

**"Walk me through your data model"**
> "I designed a star schema with two fact tables — one for clinical encounters and one for insurance claims — connected to six dimension tables. The central fact table has 50,000 rows with both clinical and financial metrics per encounter. I separated claims into a second fact table because the granularity is different — one claim can relate to one encounter but goes through its own adjudication lifecycle."

**"How did you handle the date table?"**
> "I built a 5-year date spine in SQL Server with fiscal year support — our fiscal year starts July 1, so I calculated fiscal quarters separately. In Power BI, I connected admit_date as the active relationship and used USERELATIONSHIP() in DAX when I needed to filter by discharge date."

**"Tell me about your RLS design"**
> "I implemented five roles — Facility Admin, Regional Director, Clinical Lead, Finance Team, and Executive. The most interesting pattern was the Regional Director role, which uses LOOKUPVALUE() against a security mapping table to dynamically filter dim_facility by region based on the logged-in user's email from USERPRINCIPALNAME()."
