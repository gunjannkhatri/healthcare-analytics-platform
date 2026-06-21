-- ============================================================
-- Healthcare Operations Intelligence Platform
-- Stored Procedures — Data Load & Utility
-- ============================================================

USE HealthcareAnalyticsDB;
GO

-- ============================================================
-- SP 1: Load dim_patient from staging
-- ============================================================
CREATE OR ALTER PROCEDURE dbo.usp_Load_dim_patient
AS
BEGIN
    SET NOCOUNT ON;

    -- UPSERT: Update existing, insert new
    MERGE dim_patient AS target
    USING (
        SELECT
            patient_id,
            first_name,
            last_name,
            CAST(date_of_birth AS DATE)    AS date_of_birth,
            age_band,
            gender,
            race,
            zip_code,
            state,
            primary_payer_id,
            CAST(risk_score AS DECIMAL(5,2)) AS risk_score,
            CAST(chronic_condition_count AS TINYINT) AS chronic_condition_count,
            CAST(has_diabetes    AS BIT) AS has_diabetes,
            CAST(has_hypertension AS BIT) AS has_hypertension,
            CAST(has_copd        AS BIT) AS has_copd,
            CAST(has_chf         AS BIT) AS has_chf,
            CAST(has_ckd         AS BIT) AS has_ckd,
            CAST(is_active       AS BIT) AS is_active,
            CAST(created_date    AS DATE) AS created_date
        FROM stg_patients
        WHERE patient_id IS NOT NULL
    ) AS source ON target.patient_id = source.patient_id

    WHEN MATCHED THEN
        UPDATE SET
            first_name              = source.first_name,
            last_name               = source.last_name,
            age_band                = source.age_band,
            primary_payer_id        = source.primary_payer_id,
            risk_score              = source.risk_score,
            chronic_condition_count = source.chronic_condition_count,
            has_diabetes            = source.has_diabetes,
            has_hypertension        = source.has_hypertension,
            has_copd                = source.has_copd,
            has_chf                 = source.has_chf,
            has_ckd                 = source.has_ckd,
            is_active               = source.is_active

    WHEN NOT MATCHED BY TARGET THEN
        INSERT (
            patient_id, first_name, last_name, date_of_birth, age_band,
            gender, race, zip_code, state, primary_payer_id, risk_score,
            chronic_condition_count, has_diabetes, has_hypertension,
            has_copd, has_chf, has_ckd, is_active, created_date
        )
        VALUES (
            source.patient_id, source.first_name, source.last_name,
            source.date_of_birth, source.age_band, source.gender,
            source.race, source.zip_code, source.state,
            source.primary_payer_id, source.risk_score,
            source.chronic_condition_count, source.has_diabetes,
            source.has_hypertension, source.has_copd, source.has_chf,
            source.has_ckd, source.is_active, source.created_date
        );

    DECLARE @rows INT = @@ROWCOUNT;
    PRINT 'dim_patient MERGE complete. Rows affected: ' + CAST(@rows AS VARCHAR);
END;
GO

-- ============================================================
-- SP 2: Load fact_patient_encounters from staging
-- ============================================================
CREATE OR ALTER PROCEDURE dbo.usp_Load_fact_patient_encounters
AS
BEGIN
    SET NOCOUNT ON;

    -- Remove encounters that already exist (idempotent reload)
    DELETE f
    FROM fact_patient_encounters f
    WHERE f.encounter_id IN (SELECT encounter_id FROM stg_encounters);

    -- Insert with key lookups
    INSERT INTO fact_patient_encounters (
        encounter_id, patient_key, provider_key, facility_key,
        primary_diagnosis_key, primary_procedure_key,
        admit_date_key, discharge_date_key,
        encounter_type, length_of_stay_days,
        is_readmission_30day, is_readmission_90day,
        severity_score, billed_amount, allowed_amount,
        paid_amount, patient_responsibility,
        ed_wait_minutes, ed_los_minutes,
        is_preventable_admission, patient_satisfaction_score,
        would_recommend
    )
    SELECT
        e.encounter_id,
        p.patient_key,
        pv.provider_key,
        f.facility_key,
        d.diagnosis_key,
        pr.procedure_key,
        CAST(FORMAT(CAST(e.admit_date AS DATE), 'yyyyMMdd') AS INT)     AS admit_date_key,
        CASE WHEN e.discharge_date IS NOT NULL AND e.discharge_date != ''
             THEN CAST(FORMAT(CAST(e.discharge_date AS DATE), 'yyyyMMdd') AS INT)
             ELSE NULL END                                                AS discharge_date_key,
        e.encounter_type,
        CASE WHEN e.length_of_stay_days = '' THEN NULL
             ELSE CAST(e.length_of_stay_days AS SMALLINT) END,
        CAST(e.is_readmission_30day AS BIT),
        CAST(e.is_readmission_90day AS BIT),
        CAST(e.severity_score AS TINYINT),
        CAST(e.billed_amount  AS DECIMAL(12,2)),
        CAST(e.allowed_amount AS DECIMAL(12,2)),
        CAST(e.paid_amount    AS DECIMAL(12,2)),
        CAST(e.patient_responsibility AS DECIMAL(12,2)),
        CASE WHEN e.ed_wait_minutes = '' THEN NULL
             ELSE CAST(e.ed_wait_minutes AS SMALLINT) END,
        CASE WHEN e.ed_los_minutes = '' THEN NULL
             ELSE CAST(e.ed_los_minutes AS SMALLINT) END,
        CAST(e.is_preventable_admission AS BIT),
        CASE WHEN e.patient_satisfaction_score = '' THEN NULL
             ELSE CAST(e.patient_satisfaction_score AS TINYINT) END,
        CASE WHEN e.would_recommend = '' THEN NULL
             ELSE CAST(e.would_recommend AS BIT) END
    FROM stg_encounters e
    JOIN dim_patient   p  ON p.patient_id   = e.patient_id
    JOIN dim_provider  pv ON pv.provider_id = e.provider_id
    JOIN dim_facility  f  ON f.facility_id  = e.facility_id
    JOIN dim_diagnosis d  ON d.icd10_code   = e.primary_diagnosis_code
    LEFT JOIN dim_procedure pr ON pr.cpt_code = e.primary_procedure_code
    WHERE e.encounter_id IS NOT NULL;

    DECLARE @rows INT = @@ROWCOUNT;
    PRINT 'fact_patient_encounters loaded. Rows inserted: ' + CAST(@rows AS VARCHAR);
END;
GO

-- ============================================================
-- SP 3: Enrich claims AR aging buckets
-- ============================================================
CREATE OR ALTER PROCEDURE dbo.usp_Enrich_Claims_ARBuckets
    @as_of_date DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @as_of_date IS NULL SET @as_of_date = CAST(GETDATE() AS DATE);

    UPDATE stg_claims
    SET
        days_in_ar = DATEDIFF(DAY, CAST(submission_date AS DATE), @as_of_date),
        ar_aging_bucket = CASE
            WHEN DATEDIFF(DAY, CAST(submission_date AS DATE), @as_of_date) <= 30  THEN '0-30'
            WHEN DATEDIFF(DAY, CAST(submission_date AS DATE), @as_of_date) <= 60  THEN '31-60'
            WHEN DATEDIFF(DAY, CAST(submission_date AS DATE), @as_of_date) <= 90  THEN '61-90'
            ELSE '90+'
        END
    WHERE claim_status IN ('Pending', 'Appealed', 'Submitted');

    PRINT 'AR aging buckets updated as of ' + CAST(@as_of_date AS VARCHAR);
END;
GO

-- ============================================================
-- SP 4: Load fact_claims from staging
-- ============================================================
CREATE OR ALTER PROCEDURE dbo.usp_Load_fact_claims
AS
BEGIN
    SET NOCOUNT ON;

    DELETE f
    FROM fact_claims f
    WHERE f.claim_id IN (SELECT claim_id FROM stg_claims);

    INSERT INTO fact_claims (
        claim_id, encounter_id, patient_key, provider_key, facility_key,
        payer_key, diagnosis_key, service_date_key, submission_date_key,
        claim_type, claim_status, denial_reason_code, denial_reason_desc,
        is_appealed, billed_amount, allowed_amount, paid_amount,
        days_to_adjudicate, days_in_ar, ar_aging_bucket, is_clean_claim
    )
    SELECT
        c.claim_id,
        NULLIF(c.encounter_id, ''),
        p.patient_key,
        pv.provider_key,
        f.facility_key,
        py.payer_key,
        d.diagnosis_key,
        CAST(FORMAT(CAST(c.service_date AS DATE), 'yyyyMMdd') AS INT),
        CAST(FORMAT(CAST(c.submission_date AS DATE), 'yyyyMMdd') AS INT),
        c.claim_type,
        c.claim_status,
        NULLIF(c.denial_reason_code, ''),
        NULLIF(c.denial_reason_desc, ''),
        CAST(c.is_appealed  AS BIT),
        CAST(c.billed_amount AS DECIMAL(12,2)),
        CASE WHEN c.allowed_amount = '' THEN NULL
             ELSE CAST(c.allowed_amount AS DECIMAL(12,2)) END,
        CAST(c.paid_amount   AS DECIMAL(12,2)),
        CASE WHEN c.days_to_adjudicate = '' THEN NULL
             ELSE CAST(c.days_to_adjudicate AS SMALLINT) END,
        CAST(c.days_in_ar   AS SMALLINT),
        c.ar_aging_bucket,
        CAST(c.is_clean_claim AS BIT)
    FROM stg_claims c
    JOIN dim_patient  p  ON p.patient_id   = c.patient_id
    JOIN dim_provider pv ON pv.provider_id = c.provider_id
    JOIN dim_facility f  ON f.facility_id  = c.facility_id
    JOIN dim_payer    py ON py.payer_id    = c.payer_id
    JOIN dim_diagnosis d ON d.icd10_code   = c.primary_diagnosis_code
    WHERE c.claim_id IS NOT NULL;

    DECLARE @rows INT = @@ROWCOUNT;
    PRINT 'fact_claims loaded. Rows inserted: ' + CAST(@rows AS VARCHAR);
END;
GO

-- ============================================================
-- SP 5: Pipeline run logging
-- ============================================================
CREATE TABLE IF NOT EXISTS dbo.pipeline_run_log (
    log_id        INT           IDENTITY(1,1) PRIMARY KEY,
    pipeline_name VARCHAR(100)  NOT NULL,
    run_id        VARCHAR(100)  NOT NULL,
    status        VARCHAR(20)   NOT NULL,
    rows_loaded   INT           NULL,
    run_timestamp DATETIME      NOT NULL DEFAULT GETDATE()
);
GO

CREATE OR ALTER PROCEDURE dbo.usp_Log_PipelineRun
    @pipeline_name VARCHAR(100),
    @run_id        VARCHAR(100),
    @status        VARCHAR(20),
    @rows_loaded   INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.pipeline_run_log (pipeline_name, run_id, status, rows_loaded)
    VALUES (@pipeline_name, @run_id, @status, @rows_loaded);
END;
GO

PRINT 'All stored procedures created successfully.';
GO
