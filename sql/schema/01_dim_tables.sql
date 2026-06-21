-- ============================================================
-- Healthcare Operations Intelligence Platform
-- Schema Script 01 — Dimension Tables
-- Run this FIRST before seed_data or fact tables
-- ============================================================

USE HealthcareAnalyticsDB;
GO

-- ============================================================
-- DIM_DATE — 5-year date spine (2020-01-01 to 2024-12-31)
-- ============================================================
CREATE TABLE dim_date (
    date_key          INT           NOT NULL PRIMARY KEY,  -- YYYYMMDD format
    full_date         DATE          NOT NULL,
    day_of_week       TINYINT       NOT NULL,              -- 1=Sunday
    day_name          VARCHAR(10)   NOT NULL,
    day_of_month      TINYINT       NOT NULL,
    day_of_year       SMALLINT      NOT NULL,
    week_of_year      TINYINT       NOT NULL,
    month_num         TINYINT       NOT NULL,
    month_name        VARCHAR(10)   NOT NULL,
    month_short       CHAR(3)       NOT NULL,
    quarter_num       TINYINT       NOT NULL,
    quarter_label     CHAR(2)       NOT NULL,              -- Q1, Q2, Q3, Q4
    year_num          SMALLINT      NOT NULL,
    fiscal_year       SMALLINT      NOT NULL,              -- Fiscal year starts July 1
    fiscal_quarter    TINYINT       NOT NULL,
    is_weekend        BIT           NOT NULL DEFAULT 0,
    is_holiday        BIT           NOT NULL DEFAULT 0,
    holiday_name      VARCHAR(50)   NULL,
    year_month        CHAR(7)       NOT NULL,              -- YYYY-MM
    year_quarter      CHAR(7)       NOT NULL               -- YYYY-QN
);

-- ============================================================
-- DIM_PATIENT — Patient demographics and risk profile
-- ============================================================
CREATE TABLE dim_patient (
    patient_key           INT           NOT NULL PRIMARY KEY IDENTITY(1,1),
    patient_id            VARCHAR(20)   NOT NULL UNIQUE,   -- MRN
    first_name            VARCHAR(50)   NOT NULL,
    last_name             VARCHAR(50)   NOT NULL,
    date_of_birth         DATE          NOT NULL,
    age_band              VARCHAR(20)   NOT NULL,          -- 0-17, 18-34, 35-49, 50-64, 65+
    gender                VARCHAR(10)   NOT NULL,
    race                  VARCHAR(50)   NULL,
    ethnicity             VARCHAR(50)   NULL,
    zip_code              CHAR(5)       NULL,
    state                 CHAR(2)       NULL,
    primary_payer_id      INT           NULL,              -- FK to dim_payer
    secondary_payer_id    INT           NULL,
    risk_score            DECIMAL(5,2)  NULL,              -- 0.0 to 5.0 composite risk
    chronic_condition_count TINYINT     NOT NULL DEFAULT 0,
    has_diabetes          BIT           NOT NULL DEFAULT 0,
    has_hypertension      BIT           NOT NULL DEFAULT 0,
    has_copd              BIT           NOT NULL DEFAULT 0,
    has_chf               BIT           NOT NULL DEFAULT 0,
    has_ckd               BIT           NOT NULL DEFAULT 0,
    is_active             BIT           NOT NULL DEFAULT 1,
    created_date          DATE          NOT NULL DEFAULT GETDATE(),
    CONSTRAINT chk_gender CHECK (gender IN ('Male', 'Female', 'Non-Binary', 'Unknown')),
    CONSTRAINT chk_risk_score CHECK (risk_score BETWEEN 0.0 AND 5.0)
);

-- ============================================================
-- DIM_PROVIDER — Clinical providers
-- ============================================================
CREATE TABLE dim_provider (
    provider_key      INT           NOT NULL PRIMARY KEY IDENTITY(1,1),
    provider_id       VARCHAR(20)   NOT NULL UNIQUE,
    npi               CHAR(10)      NULL,                  -- National Provider Identifier
    first_name        VARCHAR(50)   NOT NULL,
    last_name         VARCHAR(50)   NOT NULL,
    full_name         AS (first_name + ' ' + last_name),
    credential        VARCHAR(20)   NULL,                  -- MD, DO, NP, PA, RN, etc.
    specialty         VARCHAR(100)  NULL,
    specialty_group   VARCHAR(50)   NULL,                  -- Primary Care, Surgical, Mental Health, etc.
    facility_id       INT           NULL,                  -- FK to dim_facility
    department        VARCHAR(100)  NULL,
    employment_type   VARCHAR(20)   NULL,                  -- Full-Time, Part-Time, Contractor, Locum
    hire_date         DATE          NULL,
    is_active         BIT           NOT NULL DEFAULT 1,
    CONSTRAINT chk_employment_type CHECK (employment_type IN ('Full-Time', 'Part-Time', 'Contractor', 'Locum', NULL))
);

-- ============================================================
-- DIM_FACILITY — Hospital facilities and departments
-- ============================================================
CREATE TABLE dim_facility (
    facility_key      INT           NOT NULL PRIMARY KEY IDENTITY(1,1),
    facility_id       VARCHAR(20)   NOT NULL UNIQUE,
    facility_name     VARCHAR(100)  NOT NULL,
    facility_type     VARCHAR(50)   NOT NULL,              -- Hospital, Clinic, Lab, Pharmacy, Home Health
    department_name   VARCHAR(100)  NOT NULL,
    department_code   VARCHAR(20)   NOT NULL,
    service_line      VARCHAR(50)   NULL,                  -- Cardiology, Oncology, Orthopedics, etc.
    region            VARCHAR(50)   NOT NULL,
    state             CHAR(2)       NOT NULL,
    city              VARCHAR(50)   NOT NULL,
    bed_capacity      SMALLINT      NULL,                  -- NULL for non-inpatient
    is_inpatient      BIT           NOT NULL DEFAULT 0,
    is_outpatient     BIT           NOT NULL DEFAULT 0,
    is_emergency      BIT           NOT NULL DEFAULT 0,
    is_active         BIT           NOT NULL DEFAULT 1
);

-- ============================================================
-- DIM_DIAGNOSIS — ICD-10 diagnosis codes
-- ============================================================
CREATE TABLE dim_diagnosis (
    diagnosis_key     INT           NOT NULL PRIMARY KEY IDENTITY(1,1),
    icd10_code        VARCHAR(10)   NOT NULL UNIQUE,
    icd10_description VARCHAR(300)  NOT NULL,
    category_code     VARCHAR(10)   NOT NULL,              -- ICD-10 chapter code
    category_name     VARCHAR(100)  NOT NULL,              -- e.g. Diseases of the Circulatory System
    subcategory       VARCHAR(100)  NULL,
    is_chronic        BIT           NOT NULL DEFAULT 0,
    is_preventable    BIT           NOT NULL DEFAULT 0,
    drg_weight        DECIMAL(6,4)  NULL                   -- Diagnosis Related Group weight
);

-- ============================================================
-- DIM_PAYER — Insurance payers and plan types
-- ============================================================
CREATE TABLE dim_payer (
    payer_key         INT           NOT NULL PRIMARY KEY IDENTITY(1,1),
    payer_id          VARCHAR(20)   NOT NULL UNIQUE,
    payer_name        VARCHAR(100)  NOT NULL,
    payer_type        VARCHAR(30)   NOT NULL,              -- Commercial, Medicare, Medicaid, Self-Pay, Tricare
    plan_type         VARCHAR(30)   NULL,                  -- HMO, PPO, EPO, POS, HDHP
    is_government     BIT           NOT NULL DEFAULT 0,
    reimbursement_rate DECIMAL(5,4) NULL,                  -- avg % of billed charges paid
    avg_days_to_pay   TINYINT       NULL,
    CONSTRAINT chk_payer_type CHECK (payer_type IN ('Commercial', 'Medicare', 'Medicaid', 'Self-Pay', 'Tricare', 'Other'))
);

-- ============================================================
-- DIM_PROCEDURE — CPT procedure codes
-- ============================================================
CREATE TABLE dim_procedure (
    procedure_key     INT           NOT NULL PRIMARY KEY IDENTITY(1,1),
    cpt_code          VARCHAR(10)   NOT NULL UNIQUE,
    cpt_description   VARCHAR(300)  NOT NULL,
    procedure_type    VARCHAR(50)   NOT NULL,              -- Evaluation, Surgery, Diagnostic, Therapy
    service_category  VARCHAR(50)   NULL,                  -- Preventive, Inpatient, Outpatient, Emergency
    avg_charge        DECIMAL(10,2) NULL,
    avg_duration_mins SMALLINT      NULL
);

PRINT 'Dimension tables created successfully.';
GO
