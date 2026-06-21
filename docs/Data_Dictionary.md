# Data Dictionary

## Healthcare Operations Intelligence Platform

---

## fact_patient_encounters

| Column | Type | Description | Example |
|---|---|---|---|
| encounter_id | VARCHAR(20) | Unique visit identifier | ENC0001234 |
| patient_key | INT | FK to dim_patient | 4521 |
| provider_key | INT | FK to dim_provider | 87 |
| facility_key | INT | FK to dim_facility | 3 |
| primary_diagnosis_key | INT | FK to dim_diagnosis (ICD-10) | 12 |
| primary_procedure_key | INT | FK to dim_procedure (CPT) | 5 |
| admit_date_key | INT | FK to dim_date (YYYYMMDD) | 20230415 |
| discharge_date_key | INT | FK to dim_date (YYYYMMDD) | 20230418 |
| encounter_type | VARCHAR(30) | Visit classification | Inpatient |
| length_of_stay_days | SMALLINT | Days admitted (inpatient only) | 3 |
| is_readmission_30day | BIT | Readmitted within 30 days of prior discharge | 0 |
| is_readmission_90day | BIT | Readmitted within 90 days of prior discharge | 1 |
| severity_score | TINYINT | 1=Minor, 2=Moderate, 3=Major, 4=Extreme | 2 |
| billed_amount | DECIMAL(12,2) | Total charges submitted to payer | 12500.00 |
| allowed_amount | DECIMAL(12,2) | Contracted allowed amount | 9800.00 |
| paid_amount | DECIMAL(12,2) | Amount actually paid by payer | 8400.00 |
| patient_responsibility | DECIMAL(12,2) | Copay + deductible + coinsurance | 1400.00 |
| ed_wait_minutes | SMALLINT | Minutes from ED arrival to provider contact | 42 |
| ed_los_minutes | SMALLINT | Total ED length of stay in minutes | 185 |
| is_preventable_admission | BIT | Flagged as potentially avoidable admission | 0 |
| patient_satisfaction_score | TINYINT | HCAHPS-style score 1–10 | 9 |
| would_recommend | BIT | Patient would recommend facility | 1 |

**Encounter Types:**
- `Inpatient` — Overnight hospital stay
- `Outpatient` — Same-day clinic or hospital visit
- `Emergency` — ED visit (may or may not result in admission)
- `Observation` — Hospital stay under observation status (not formally admitted)
- `Telehealth` — Remote virtual visit

---

## fact_claims

| Column | Type | Description | Example |
|---|---|---|---|
| claim_id | VARCHAR(20) | Unique claim identifier | CLM00001234 |
| encounter_id | VARCHAR(20) | Links to encounter (nullable) | ENC0001234 |
| patient_key | INT | FK to dim_patient | 4521 |
| payer_key | INT | FK to dim_payer | 5 |
| claim_type | VARCHAR(20) | Professional, Institutional, Pharmacy | Professional |
| claim_status | VARCHAR(20) | Current adjudication status | Paid |
| denial_reason_code | VARCHAR(10) | CARC denial code | CO-50 |
| denial_reason_desc | VARCHAR(200) | Human-readable denial reason | Not deemed medically necessary |
| is_appealed | BIT | Denial was appealed | 1 |
| billed_amount | DECIMAL(12,2) | Amount billed to payer | 8500.00 |
| allowed_amount | DECIMAL(12,2) | Payer-contracted allowed amount | 6200.00 |
| paid_amount | DECIMAL(12,2) | Amount paid | 5800.00 |
| days_to_adjudicate | SMALLINT | Days from submission to decision | 18 |
| days_in_ar | SMALLINT | Days claim has been outstanding | 45 |
| ar_aging_bucket | VARCHAR(20) | AR aging category | 31-60 |
| is_clean_claim | BIT | Submitted without errors (no rework) | 1 |

**Claim Status Values:**
- `Submitted` — Sent to payer, awaiting response
- `Pending` — Under review by payer
- `Approved` — Approved but not yet paid
- `Paid` — Payment received
- `Denied` — Rejected by payer
- `Appealed` — Denial under appeal
- `Voided` — Claim withdrawn

**Common Denial Reason Codes (CARC):**
| Code | Meaning |
|---|---|
| CO-4 | Service not covered under plan |
| CO-11 | Diagnosis inconsistent with procedure |
| CO-16 | Missing information required |
| CO-18 | Duplicate claim |
| CO-50 | Not medically necessary |
| PR-1 | Patient deductible applies |

---

## fact_staffing

| Column | Type | Description | Example |
|---|---|---|---|
| provider_key | INT | FK to dim_provider | 87 |
| facility_key | INT | FK to dim_facility | 3 |
| date_key | INT | FK to dim_date | 20230415 |
| shift_type | VARCHAR(20) | Day, Evening, Night, On-Call, Float | Day |
| scheduled_hours | DECIMAL(4,1) | Hours scheduled for shift | 8.0 |
| actual_hours | DECIMAL(4,1) | Hours actually worked | 9.5 |
| overtime_hours | DECIMAL(4,1) | Hours beyond scheduled | 1.5 |
| is_called_off | BIT | Staff called off (no-show or voluntary) | 0 |
| is_agency_staff | BIT | Contract/agency worker (not direct hire) | 0 |
| patients_seen | SMALLINT | Number of patients seen during shift | 12 |
| encounters_completed | SMALLINT | Encounters documented and closed | 11 |
| base_pay_rate | DECIMAL(8,2) | Hourly base rate | 65.00 |
| total_labor_cost | DECIMAL(10,2) | Total cost including overtime | 552.50 |

---

## dim_patient

| Column | Type | Description | Example |
|---|---|---|---|
| patient_id | VARCHAR(20) | Medical Record Number (MRN) | MRN004521 |
| date_of_birth | DATE | Patient date of birth | 1958-03-22 |
| age_band | VARCHAR(20) | Grouped age range | 65+ |
| gender | VARCHAR(10) | Male / Female / Non-Binary / Unknown | Female |
| risk_score | DECIMAL(5,2) | Composite health risk score 0.0–5.0 | 3.20 |
| chronic_condition_count | TINYINT | Number of active chronic conditions | 2 |
| has_diabetes | BIT | Type 2 diabetes diagnosis flag | 1 |
| has_hypertension | BIT | Hypertension diagnosis flag | 1 |
| has_copd | BIT | COPD diagnosis flag | 0 |
| has_chf | BIT | Congestive Heart Failure flag | 0 |
| has_ckd | BIT | Chronic Kidney Disease flag | 0 |

**Risk Score Tiers:**
| Score Range | Tier |
|---|---|
| 0.0 – 0.9 | Minimal |
| 1.0 – 1.9 | Low |
| 2.0 – 2.9 | Moderate |
| 3.0 – 3.9 | High |
| 4.0 – 5.0 | Critical |

---

## dim_provider

| Column | Type | Description | Example |
|---|---|---|---|
| provider_id | VARCHAR(20) | Internal provider ID | PROV0087 |
| npi | CHAR(10) | National Provider Identifier | 1234567890 |
| credential | VARCHAR(20) | MD, DO, NP, PA, RN, etc. | MD |
| specialty | VARCHAR(100) | Clinical specialty | Cardiology |
| specialty_group | VARCHAR(50) | Grouped specialty category | Specialty |
| employment_type | VARCHAR(20) | Full-Time / Part-Time / Contractor / Locum | Full-Time |

---

## dim_facility

| Column | Type | Description | Example |
|---|---|---|---|
| facility_id | VARCHAR(20) | Facility code | FAC003 |
| facility_type | VARCHAR(50) | Hospital / Clinic / Pharmacy / Lab / Home Health | Hospital |
| department_name | VARCHAR(100) | Department within facility | Cardiology |
| service_line | VARCHAR(50) | Clinical service line | Cardiology |
| region | VARCHAR(50) | Geographic region | Northeast |
| bed_capacity | SMALLINT | Licensed inpatient beds (NULL for outpatient) | 60 |

---

## dim_payer

| Column | Type | Description | Example |
|---|---|---|---|
| payer_id | VARCHAR(20) | Internal payer code | PAY005 |
| payer_name | VARCHAR(100) | Payer organization name | UnitedHealthcare PPO |
| payer_type | VARCHAR(30) | Commercial / Medicare / Medicaid / Self-Pay / Tricare | Commercial |
| plan_type | VARCHAR(30) | HMO / PPO / EPO / HDHP / FFS | PPO |
| reimbursement_rate | DECIMAL(5,4) | Avg % of billed charges paid | 0.8500 |
| avg_days_to_pay | TINYINT | Average days from submission to payment | 18 |

---

## dim_diagnosis

| Column | Type | Description | Example |
|---|---|---|---|
| icd10_code | VARCHAR(10) | ICD-10-CM diagnosis code | E11.9 |
| icd10_description | VARCHAR(300) | Full description | Type 2 diabetes mellitus without complications |
| category_name | VARCHAR(100) | ICD-10 chapter | Endocrine/Metabolic Diseases |
| is_chronic | BIT | Classified as chronic condition | 1 |
| is_preventable | BIT | Potentially preventable condition | 0 |
| drg_weight | DECIMAL(6,4) | Medicare DRG relative weight | 0.7800 |

---

## dim_date

| Column | Type | Description | Example |
|---|---|---|---|
| date_key | INT | Surrogate key in YYYYMMDD format | 20230415 |
| full_date | DATE | Actual date | 2023-04-15 |
| fiscal_year | SMALLINT | Fiscal year (starts July 1) | 2024 |
| fiscal_quarter | TINYINT | Fiscal quarter (1–4) | 4 |
| is_weekend | BIT | Saturday or Sunday | 1 |
| is_holiday | BIT | US public holiday | 0 |
| year_month | CHAR(7) | YYYY-MM label for charts | 2023-04 |
