-- ============================================================
-- Healthcare Operations Intelligence Platform
-- Schema Script 02 — Fact Tables
-- Run AFTER 01_dim_tables.sql
-- ============================================================

USE HealthcareAnalyticsDB;
GO

-- ============================================================
-- FACT_PATIENT_ENCOUNTERS — Core clinical encounter fact
-- One row per patient visit/admission
-- ============================================================
CREATE TABLE fact_patient_encounters (
    encounter_key             INT           NOT NULL PRIMARY KEY IDENTITY(1,1),
    encounter_id              VARCHAR(20)   NOT NULL UNIQUE,

    -- Foreign Keys
    patient_key               INT           NOT NULL REFERENCES dim_patient(patient_key),
    provider_key              INT           NOT NULL REFERENCES dim_provider(provider_key),
    facility_key              INT           NOT NULL REFERENCES dim_facility(facility_key),
    primary_diagnosis_key     INT           NOT NULL REFERENCES dim_diagnosis(diagnosis_key),
    secondary_diagnosis_key   INT           NULL     REFERENCES dim_diagnosis(diagnosis_key),
    primary_procedure_key     INT           NULL     REFERENCES dim_procedure(procedure_key),
    admit_date_key            INT           NOT NULL REFERENCES dim_date(date_key),
    discharge_date_key        INT           NULL     REFERENCES dim_date(date_key),

    -- Encounter Classification
    encounter_type            VARCHAR(30)   NOT NULL, -- Inpatient, Outpatient, Emergency, Observation
    admit_source              VARCHAR(50)   NULL,     -- ER, Physician Referral, Transfer, Direct Admit
    discharge_disposition     VARCHAR(50)   NULL,     -- Home, SNF, Rehab, AMA, Expired

    -- Clinical Metrics
    length_of_stay_days       SMALLINT      NULL,     -- NULL for outpatient/ED
    icu_days                  SMALLINT      NULL DEFAULT 0,
    is_readmission_30day      BIT           NOT NULL DEFAULT 0,
    is_readmission_90day      BIT           NOT NULL DEFAULT 0,
    original_encounter_id     VARCHAR(20)   NULL,     -- Links to prior encounter if readmission
    severity_score            TINYINT       NULL,     -- 1=Minor, 2=Moderate, 3=Major, 4=Extreme
    acuity_level              VARCHAR(10)   NULL,     -- ESI 1-5 for ED visits

    -- Financial Metrics
    billed_amount             DECIMAL(12,2) NOT NULL DEFAULT 0,
    allowed_amount            DECIMAL(12,2) NULL,
    paid_amount               DECIMAL(12,2) NULL,
    patient_responsibility    DECIMAL(12,2) NULL,     -- Copay + deductible + coinsurance
    adjustment_amount         DECIMAL(12,2) NULL,
    drg_code                  VARCHAR(10)   NULL,
    drg_weight                DECIMAL(6,4)  NULL,

    -- Operational Metrics
    ed_arrival_time           DATETIME      NULL,
    ed_provider_time          DATETIME      NULL,     -- Time provider first saw patient
    ed_discharge_time         DATETIME      NULL,
    ed_wait_minutes           SMALLINT      NULL,     -- Arrival to provider time
    ed_los_minutes            SMALLINT      NULL,

    -- Quality Flags
    is_preventable_admission  BIT           NOT NULL DEFAULT 0,
    has_hospital_acquired_condition BIT     NOT NULL DEFAULT 0,
    patient_satisfaction_score TINYINT      NULL,     -- 1-10
    would_recommend           BIT           NULL,

    created_at                DATETIME      NOT NULL DEFAULT GETDATE(),

    CONSTRAINT chk_encounter_type CHECK (encounter_type IN ('Inpatient', 'Outpatient', 'Emergency', 'Observation', 'Telehealth')),
    CONSTRAINT chk_severity CHECK (severity_score BETWEEN 1 AND 4),
    CONSTRAINT chk_satisfaction CHECK (patient_satisfaction_score BETWEEN 1 AND 10)
);

-- ============================================================
-- FACT_CLAIMS — Insurance claims and adjudication
-- One row per claim (may have multiple service lines)
-- ============================================================
CREATE TABLE fact_claims (
    claim_key             INT           NOT NULL PRIMARY KEY IDENTITY(1,1),
    claim_id              VARCHAR(20)   NOT NULL UNIQUE,
    encounter_id          VARCHAR(20)   NULL,              -- Links to encounter

    -- Foreign Keys
    patient_key           INT           NOT NULL REFERENCES dim_patient(patient_key),
    provider_key          INT           NOT NULL REFERENCES dim_provider(provider_key),
    facility_key          INT           NOT NULL REFERENCES dim_facility(facility_key),
    payer_key             INT           NOT NULL REFERENCES dim_payer(payer_key),
    diagnosis_key         INT           NOT NULL REFERENCES dim_diagnosis(diagnosis_key),
    procedure_key         INT           NULL     REFERENCES dim_procedure(procedure_key),
    service_date_key      INT           NOT NULL REFERENCES dim_date(date_key),
    submission_date_key   INT           NULL     REFERENCES dim_date(date_key),
    adjudication_date_key INT           NULL     REFERENCES dim_date(date_key),

    -- Claim Details
    claim_type            VARCHAR(20)   NOT NULL,          -- Professional, Institutional, Dental, Vision
    claim_status          VARCHAR(20)   NOT NULL,          -- Submitted, Pending, Approved, Denied, Appealed, Paid
    denial_reason_code    VARCHAR(10)   NULL,
    denial_reason_desc    VARCHAR(200)  NULL,
    is_appealed           BIT           NOT NULL DEFAULT 0,
    appeal_outcome        VARCHAR(20)   NULL,              -- Approved, Denied, Partial

    -- Financial
    billed_amount         DECIMAL(12,2) NOT NULL,
    allowed_amount        DECIMAL(12,2) NULL,
    paid_amount           DECIMAL(12,2) NULL,
    adjustment_amount     DECIMAL(12,2) NULL,
    patient_copay         DECIMAL(10,2) NULL,
    patient_deductible    DECIMAL(10,2) NULL,
    patient_coinsurance   DECIMAL(10,2) NULL,

    -- Processing Metrics
    days_to_adjudicate    SMALLINT      NULL,
    days_in_ar            SMALLINT      NULL,             -- Days outstanding
    ar_aging_bucket       VARCHAR(20)   NULL,             -- 0-30, 31-60, 61-90, 90+
    is_clean_claim        BIT           NOT NULL DEFAULT 1,

    created_at            DATETIME      NOT NULL DEFAULT GETDATE(),

    CONSTRAINT chk_claim_status CHECK (claim_status IN ('Submitted', 'Pending', 'Approved', 'Denied', 'Appealed', 'Paid', 'Voided')),
    CONSTRAINT chk_claim_type CHECK (claim_type IN ('Professional', 'Institutional', 'Dental', 'Vision', 'Pharmacy'))
);

-- ============================================================
-- FACT_STAFFING — Daily staffing and productivity
-- One row per staff member per shift per day
-- ============================================================
CREATE TABLE fact_staffing (
    staffing_key          INT           NOT NULL PRIMARY KEY IDENTITY(1,1),

    -- Foreign Keys
    provider_key          INT           NOT NULL REFERENCES dim_provider(provider_key),
    facility_key          INT           NOT NULL REFERENCES dim_facility(facility_key),
    date_key              INT           NOT NULL REFERENCES dim_date(date_key),

    -- Shift Details
    shift_type            VARCHAR(20)   NOT NULL,          -- Day, Evening, Night, On-Call
    scheduled_hours       DECIMAL(4,1)  NOT NULL,
    actual_hours          DECIMAL(4,1)  NOT NULL,
    overtime_hours        DECIMAL(4,1)  NOT NULL DEFAULT 0,
    is_called_off         BIT           NOT NULL DEFAULT 0,
    is_agency_staff       BIT           NOT NULL DEFAULT 0,

    -- Productivity
    patients_seen         SMALLINT      NULL,
    encounters_completed  SMALLINT      NULL,
    procedures_performed  SMALLINT      NULL,

    -- Financial
    base_pay_rate         DECIMAL(8,2)  NULL,
    overtime_pay_rate     DECIMAL(8,2)  NULL,
    total_labor_cost      DECIMAL(10,2) NULL,

    created_at            DATETIME      NOT NULL DEFAULT GETDATE(),

    CONSTRAINT chk_shift_type CHECK (shift_type IN ('Day', 'Evening', 'Night', 'On-Call', 'Float'))
);

-- ============================================================
-- Indexes for query performance
-- ============================================================

-- Encounters
CREATE NONCLUSTERED INDEX ix_enc_patient       ON fact_patient_encounters (patient_key);
CREATE NONCLUSTERED INDEX ix_enc_admit_date    ON fact_patient_encounters (admit_date_key);
CREATE NONCLUSTERED INDEX ix_enc_facility      ON fact_patient_encounters (facility_key);
CREATE NONCLUSTERED INDEX ix_enc_encounter_type ON fact_patient_encounters (encounter_type);
CREATE NONCLUSTERED INDEX ix_enc_readmit       ON fact_patient_encounters (is_readmission_30day);

-- Claims
CREATE NONCLUSTERED INDEX ix_claim_payer       ON fact_claims (payer_key);
CREATE NONCLUSTERED INDEX ix_claim_status      ON fact_claims (claim_status);
CREATE NONCLUSTERED INDEX ix_claim_service_date ON fact_claims (service_date_key);
CREATE NONCLUSTERED INDEX ix_claim_ar_aging    ON fact_claims (ar_aging_bucket);

-- Staffing
CREATE NONCLUSTERED INDEX ix_staff_date        ON fact_staffing (date_key);
CREATE NONCLUSTERED INDEX ix_staff_facility    ON fact_staffing (facility_key);

PRINT 'Fact tables and indexes created successfully.';
GO
