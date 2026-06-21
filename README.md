# 🏥 Healthcare Operations Intelligence Platform

> **End-to-end Power BI analytics solution** for multi-facility healthcare organizations — covering patient flow, clinical quality, revenue cycle, and workforce operations in a single governed data model.

![Power BI](https://img.shields.io/badge/Power%20BI-Advanced-F2C811?logo=powerbi&logoColor=black)
![SQL Server](https://img.shields.io/badge/SQL%20Server-2019-CC2927?logo=microsoftsqlserver&logoColor=white)
![Azure Data Factory](https://img.shields.io/badge/Azure%20Data%20Factory-Pipeline-0078D4?logo=microsoftazure&logoColor=white)
![DAX](https://img.shields.io/badge/DAX-Advanced-F2C811)
![Status](https://img.shields.io/badge/Status-Complete-brightgreen)

---

## 📌 What This Project Covers

This platform is designed to serve **any type of healthcare organization**:

| Organization Type | How They Use This |
|---|---|
| 🏥 Hospitals & Health Systems | Patient flow, bed utilization, readmission tracking |
| 💊 Pharmacy Chains | Prescription fill rates, drug utilization, inventory |
| 🩺 Clinics & Outpatient Centers | Appointment adherence, provider productivity |
| 🏢 Health Insurance / Payers | Claims processing, denial rates, member health |
| 🧪 Diagnostic Labs | Turnaround time, test volume, quality metrics |
| 👩‍⚕️ Home Health Agencies | Visit compliance, staff utilization, outcomes |

---

## 📊 Dashboard Pages (5 Pages)

### Page 1 — Executive Summary
- Total patients served, revenue collected, avg length of stay
- KPI cards with MoM and YoY comparison
- Facility-level performance heatmap

### Page 2 — Patient Flow & Operations
- Daily admissions vs discharges
- Bed occupancy rate by department
- Average Length of Stay (ALOS) by condition category
- ED wait time trends

### Page 3 — Clinical Quality
- 30-day readmission rate
- Preventive care compliance (screenings, vaccinations)
- Medication error rate
- Patient satisfaction score trend

### Page 4 — Revenue Cycle
- Gross vs net revenue
- Claims denial rate by payer and reason
- AR aging buckets (0-30, 31-60, 61-90, 90+ days)
- Collection rate by department

### Page 5 — Workforce & Staffing
- Staff-to-patient ratio by shift
- Overtime hours trend
- Department headcount vs budget
- Provider productivity (patients per provider per day)

---

## 🗄️ Data Architecture

### Star Schema Model

```
                    ┌─────────────────┐
                    │   fact_patient   │
                    │   encounters    │
                    └────────┬────────┘
                             │
          ┌──────────────────┼──────────────────┐
          │                  │                  │
   ┌──────▼──────┐   ┌───────▼──────┐   ┌──────▼──────┐
   │ dim_patient │   │ dim_provider │   │ dim_facility│
   └─────────────┘   └──────────────┘   └─────────────┘
          │                  │                  │
   ┌──────▼──────┐   ┌───────▼──────┐   ┌──────▼──────┐
   │dim_diagnosis│   │  dim_payer   │   │  dim_date   │
   └─────────────┘   └──────────────┘   └─────────────┘
```

### Tables Overview

| Table | Type | Rows (Synthetic) | Description |
|---|---|---|---|
| `fact_patient_encounters` | Fact | ~50,000 | Core clinical + financial encounter data |
| `fact_claims` | Fact | ~45,000 | Insurance claims and adjudication |
| `fact_staffing` | Fact | ~12,000 | Daily staffing and shift records |
| `dim_patient` | Dimension | ~10,000 | Patient demographics and risk profile |
| `dim_provider` | Dimension | ~500 | Provider specialty and credentials |
| `dim_facility` | Dimension | ~20 | Facility/department reference |
| `dim_diagnosis` | Dimension | ~1,500 | ICD-10 diagnosis codes |
| `dim_payer` | Dimension | ~50 | Insurance payer and plan info |
| `dim_date` | Dimension | 1,826 | 5-year date spine |

---

## 🛠️ Tech Stack

| Layer | Technology |
|---|---|
| Visualization | Power BI Desktop / Power BI Service |
| Data Modeling | Star Schema, DAX calculated tables |
| ETL/ELT | Azure Data Factory (3 pipelines) |
| Transformations | Power Query / M Code |
| Database | SQL Server 2019 |
| Data Source Simulation | CSV files → ADF → SQL Server → Power BI |
| Access Control | Row-Level Security (RLS) |
| Automation | Power Automate (alert workflow) |

---

## 🔐 Row-Level Security Design

| Role | Data Access |
|---|---|
| `Facility_Admin` | Own facility only |
| `Regional_Director` | All facilities in their region |
| `Clinical_Lead` | Own department, all facilities |
| `Finance_Team` | Revenue Cycle page only (no clinical detail) |
| `Executive` | Full access, all pages |

See `/docs/RLS_Design.md` for full implementation guide.

---

## 📁 Repository Structure

```
healthcare-analytics-platform/
│
├── sql/
│   ├── schema/              # CREATE TABLE scripts
│   ├── seed_data/           # INSERT scripts for synthetic data
│   └── stored_procedures/   # SP for data refresh logic
│
├── dax/                     # All DAX measures organized by category
│
├── power_query/             # M code for each table transformation
│
├── adf_pipelines/           # JSON pipeline definitions
│
├── datasets/                # CSV source files (synthetic)
│
├── docs/
│   ├── RLS_Design.md
│   ├── Data_Dictionary.md
│   ├── DAX_Catalog.md
│   └── Build_Guide.md
│
└── README.md
```

---

## 🚀 How to Set Up

1. **Database** — Run scripts in `/sql/schema/` in order, then `/sql/seed_data/`
2. **ADF** — Import pipeline JSONs from `/adf_pipelines/` into your Azure Data Factory
3. **Power BI** — Open `.pbix` file, update connection strings to your SQL Server
4. **RLS** — Follow `/docs/RLS_Design.md` to assign roles in Power BI Service
5. **Power Automate** — Import the flow for low-bed-capacity alerts

---

## 📈 Key Business Questions This Answers

- Which departments have the highest 30-day readmission rates?
- What is the primary reason for claims denials by payer?
- Are staffing levels aligned with patient volume by shift?
- Which providers generate the highest revenue per patient encounter?
- Where is AR aging exceeding 90 days and what is the root cause?
- What is the trend in ED wait times over the last 12 months?

---

## 👩‍💻 Author

**Gunjan** | Data Analyst & Power BI Developer  
📍 Surat, India (Remote)  
🔗 [LinkedIn](https://linkedin.com/in/your-profile) | [GitHub](https://github.com/gunjan-data)

---

*This is a portfolio project using 100% synthetic data. No real patient information is used.*
