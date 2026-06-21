-- ============================================================
-- Healthcare Operations Intelligence Platform
-- Seed Data Script — Reference / Lookup Data
-- Run AFTER 02_fact_tables.sql
-- ============================================================

USE HealthcareAnalyticsDB;
GO

-- ============================================================
-- DIM_DATE — Populate 5 years (2020-2024)
-- ============================================================
DECLARE @StartDate DATE = '2020-01-01';
DECLARE @EndDate   DATE = '2024-12-31';
DECLARE @Date      DATE = @StartDate;

WHILE @Date <= @EndDate
BEGIN
    INSERT INTO dim_date (
        date_key, full_date, day_of_week, day_name, day_of_month,
        day_of_year, week_of_year, month_num, month_name, month_short,
        quarter_num, quarter_label, year_num, fiscal_year, fiscal_quarter,
        is_weekend, year_month, year_quarter
    )
    VALUES (
        CAST(FORMAT(@Date, 'yyyyMMdd') AS INT),
        @Date,
        DATEPART(WEEKDAY, @Date),
        DATENAME(WEEKDAY, @Date),
        DAY(@Date),
        DATEPART(DAYOFYEAR, @Date),
        DATEPART(WEEK, @Date),
        MONTH(@Date),
        DATENAME(MONTH, @Date),
        LEFT(DATENAME(MONTH, @Date), 3),
        DATEPART(QUARTER, @Date),
        'Q' + CAST(DATEPART(QUARTER, @Date) AS CHAR(1)),
        YEAR(@Date),
        CASE WHEN MONTH(@Date) >= 7 THEN YEAR(@Date) + 1 ELSE YEAR(@Date) END,
        CASE
            WHEN MONTH(@Date) IN (7,8,9)   THEN 1
            WHEN MONTH(@Date) IN (10,11,12) THEN 2
            WHEN MONTH(@Date) IN (1,2,3)   THEN 3
            ELSE 4
        END,
        CASE WHEN DATEPART(WEEKDAY, @Date) IN (1,7) THEN 1 ELSE 0 END,
        FORMAT(@Date, 'yyyy-MM'),
        CAST(YEAR(@Date) AS VARCHAR) + '-Q' + CAST(DATEPART(QUARTER, @Date) AS VARCHAR)
    );
    SET @Date = DATEADD(DAY, 1, @Date);
END;

-- Mark major US holidays
UPDATE dim_date SET is_holiday = 1, holiday_name = 'New Year''s Day'      WHERE month_num = 1  AND day_of_month = 1;
UPDATE dim_date SET is_holiday = 1, holiday_name = 'Independence Day'      WHERE month_num = 7  AND day_of_month = 4;
UPDATE dim_date SET is_holiday = 1, holiday_name = 'Christmas Day'         WHERE month_num = 12 AND day_of_month = 25;
UPDATE dim_date SET is_holiday = 1, holiday_name = 'Thanksgiving'
    WHERE month_num = 11 AND day_of_week = 5
    AND day_of_month BETWEEN 22 AND 28;

PRINT 'dim_date populated.';
GO

-- ============================================================
-- DIM_FACILITY
-- ============================================================
INSERT INTO dim_facility (facility_id, facility_name, facility_type, department_name, department_code, service_line, region, state, city, bed_capacity, is_inpatient, is_outpatient, is_emergency)
VALUES
-- Main Hospital
('FAC001', 'Metro General Hospital',       'Hospital', 'Emergency Department',     'ED',    'Emergency Medicine', 'Northeast', 'NY', 'New York',     NULL, 0, 0, 1),
('FAC002', 'Metro General Hospital',       'Hospital', 'Medical/Surgical',         'MEDSURG','General Medicine',  'Northeast', 'NY', 'New York',      180, 1, 0, 0),
('FAC003', 'Metro General Hospital',       'Hospital', 'Cardiology',               'CARD',  'Cardiology',         'Northeast', 'NY', 'New York',       60, 1, 0, 0),
('FAC004', 'Metro General Hospital',       'Hospital', 'Intensive Care Unit',      'ICU',   'Critical Care',      'Northeast', 'NY', 'New York',       24, 1, 0, 0),
('FAC005', 'Metro General Hospital',       'Hospital', 'Oncology',                 'ONC',   'Oncology',           'Northeast', 'NY', 'New York',       40, 1, 1, 0),
('FAC006', 'Metro General Hospital',       'Hospital', 'Orthopedics',              'ORTH',  'Orthopedics',        'Northeast', 'NY', 'New York',       30, 1, 1, 0),
('FAC007', 'Metro General Hospital',       'Hospital', 'Labor & Delivery',         'OB',    'Women''s Health',    'Northeast', 'NY', 'New York',       20, 1, 0, 0),
-- Outpatient Clinics
('FAC010', 'Westside Primary Care Clinic', 'Clinic',   'Primary Care',             'PCC',   'Primary Care',       'Southeast', 'FL', 'Miami',         NULL, 0, 1, 0),
('FAC011', 'Eastside Specialty Clinic',    'Clinic',   'Endocrinology',            'ENDO',  'Endocrinology',      'Southeast', 'FL', 'Miami',         NULL, 0, 1, 0),
('FAC012', 'Northgate Behavioral Health',  'Clinic',   'Behavioral Health',        'BH',    'Mental Health',      'Midwest',   'IL', 'Chicago',       NULL, 0, 1, 0),
-- Pharmacy
('FAC020', 'Metro Pharmacy - Main',        'Pharmacy', 'Retail Pharmacy',          'RX',    'Pharmacy',           'Northeast', 'NY', 'New York',      NULL, 0, 1, 0),
('FAC021', 'Metro Pharmacy - Downtown',    'Pharmacy', 'Specialty Pharmacy',       'SPX',   'Pharmacy',           'Southeast', 'FL', 'Miami',         NULL, 0, 1, 0),
-- Diagnostic Lab
('FAC030', 'Metro Diagnostics Lab',        'Lab',      'Clinical Laboratory',      'LAB',   'Diagnostics',        'Northeast', 'NY', 'New York',      NULL, 0, 1, 0),
-- Home Health
('FAC040', 'Metro Home Health Services',   'Home Health','Home Care',              'HH',    'Home Health',        'Northeast', 'NY', 'New York',      NULL, 0, 1, 0);

PRINT 'dim_facility populated.';
GO

-- ============================================================
-- DIM_PAYER
-- ============================================================
INSERT INTO dim_payer (payer_id, payer_name, payer_type, plan_type, is_government, reimbursement_rate, avg_days_to_pay)
VALUES
('PAY001', 'Medicare Part A/B',          'Medicare',    'FFS',  1, 0.80, 14),
('PAY002', 'Medicare Advantage - Humana','Medicare',    'HMO',  1, 0.75, 21),
('PAY003', 'Medicaid - State',           'Medicaid',    'FFS',  1, 0.60, 30),
('PAY004', 'Medicaid Managed Care',      'Medicaid',    'HMO',  1, 0.58, 28),
('PAY005', 'UnitedHealthcare PPO',       'Commercial',  'PPO',  0, 0.85, 18),
('PAY006', 'Aetna HMO',                  'Commercial',  'HMO',  0, 0.82, 20),
('PAY007', 'Blue Cross Blue Shield PPO', 'Commercial',  'PPO',  0, 0.87, 16),
('PAY008', 'Cigna HDHP',                 'Commercial',  'HDHP', 0, 0.80, 22),
('PAY009', 'Tricare',                    'Tricare',     'FFS',  1, 0.78, 25),
('PAY010', 'Self-Pay',                   'Self-Pay',    NULL,   0, 0.30, 90),
('PAY011', 'Anthem EPO',                 'Commercial',  'EPO',  0, 0.83, 19),
('PAY012', 'Kaiser Permanente',          'Commercial',  'HMO',  0, 0.88, 15);

PRINT 'dim_payer populated.';
GO

-- ============================================================
-- DIM_DIAGNOSIS — Key ICD-10 codes
-- ============================================================
INSERT INTO dim_diagnosis (icd10_code, icd10_description, category_code, category_name, subcategory, is_chronic, is_preventable, drg_weight)
VALUES
-- Cardiovascular
('I10',    'Essential (primary) hypertension',                          'I00-I99', 'Diseases of the Circulatory System', 'Hypertensive Diseases', 1, 0, 0.9200),
('I25.10', 'Atherosclerotic heart disease of native coronary artery',   'I00-I99', 'Diseases of the Circulatory System', 'Ischemic Heart Disease', 1, 0, 1.8500),
('I50.9',  'Heart failure, unspecified',                                'I00-I99', 'Diseases of the Circulatory System', 'Heart Failure',          1, 0, 1.3200),
('I21.9',  'Acute myocardial infarction, unspecified',                  'I00-I99', 'Diseases of the Circulatory System', 'Acute MI',               0, 0, 2.4500),
('I63.9',  'Cerebral infarction, unspecified',                          'I00-I99', 'Diseases of the Circulatory System', 'Stroke',                 0, 0, 2.1000),
-- Endocrine / Metabolic
('E11.9',  'Type 2 diabetes mellitus without complications',            'E00-E89', 'Endocrine/Metabolic Diseases',       'Diabetes',               1, 0, 0.7800),
('E11.65', 'Type 2 diabetes with hyperglycemia',                        'E00-E89', 'Endocrine/Metabolic Diseases',       'Diabetes',               1, 0, 0.9000),
('E66.01', 'Morbid (severe) obesity due to excess calories',            'E00-E89', 'Endocrine/Metabolic Diseases',       'Obesity',                1, 1, 0.6500),
-- Respiratory
('J44.1',  'COPD with acute exacerbation',                              'J00-J99', 'Diseases of the Respiratory System', 'COPD',                   1, 0, 1.1500),
('J18.9',  'Pneumonia, unspecified organism',                           'J00-J99', 'Diseases of the Respiratory System', 'Pneumonia',              0, 1, 0.9800),
('J96.00', 'Acute respiratory failure, unspecified',                    'J00-J99', 'Diseases of the Respiratory System', 'Respiratory Failure',    0, 0, 3.2000),
-- Mental Health
('F32.9',  'Major depressive disorder, single episode, unspecified',    'F01-F99', 'Mental and Behavioral Disorders',    'Depression',             1, 0, 0.8000),
('F41.1',  'Generalized anxiety disorder',                              'F01-F99', 'Mental and Behavioral Disorders',    'Anxiety',                1, 0, 0.7200),
('F10.20', 'Alcohol dependence, uncomplicated',                         'F01-F99', 'Mental and Behavioral Disorders',    'Substance Use',          1, 0, 0.9500),
-- Neoplasms
('C34.90', 'Malignant neoplasm of unspecified part of bronchus/lung',   'C00-D49', 'Neoplasms',                          'Lung Cancer',            1, 0, 2.8500),
('C50.919','Malignant neoplasm of unspecified site of unspecified breast','C00-D49','Neoplasms',                         'Breast Cancer',          1, 0, 1.9200),
-- Musculoskeletal
('M17.11', 'Primary osteoarthritis, right knee',                        'M00-M99', 'Musculoskeletal Diseases',           'Osteoarthritis',         1, 0, 1.3800),
('S72.001A','Fracture of unspecified part of neck of femur',            'S00-T88', 'Injury and Poisoning',               'Hip Fracture',           0, 0, 2.2000),
-- Renal
('N18.3',  'Chronic kidney disease, stage 3',                           'N00-N99', 'Genitourinary Diseases',             'Chronic Kidney Disease', 1, 0, 1.0500),
('N39.0',  'Urinary tract infection, site not specified',               'N00-N99', 'Genitourinary Diseases',             'UTI',                    0, 1, 0.6800),
-- Preventive / Wellness
('Z00.00', 'Encounter for general adult medical examination',            'Z00-Z99', 'Factors Influencing Health Status',  'Preventive',             0, 0, 0.5000),
('Z23',    'Encounter for immunization',                                 'Z00-Z99', 'Factors Influencing Health Status',  'Preventive',             0, 0, 0.3500);

PRINT 'dim_diagnosis populated.';
GO

-- ============================================================
-- DIM_PROCEDURE — Key CPT codes
-- ============================================================
INSERT INTO dim_procedure (cpt_code, cpt_description, procedure_type, service_category, avg_charge, avg_duration_mins)
VALUES
('99213', 'Office/outpatient visit, established patient, low complexity',      'Evaluation',  'Outpatient',  180.00,  20),
('99214', 'Office/outpatient visit, established patient, moderate complexity', 'Evaluation',  'Outpatient',  260.00,  30),
('99215', 'Office/outpatient visit, established patient, high complexity',     'Evaluation',  'Outpatient',  370.00,  45),
('99283', 'Emergency department visit, moderate severity',                     'Evaluation',  'Emergency',   450.00,  60),
('99285', 'Emergency department visit, high severity',                         'Evaluation',  'Emergency',   750.00,  90),
('93000', 'Electrocardiogram, routine ECG',                                    'Diagnostic',  'Outpatient',   90.00,  15),
('93306', 'Echocardiography with Doppler complete',                            'Diagnostic',  'Outpatient', 1200.00,  45),
('71046', 'Radiologic exam, chest, 2 views',                                   'Diagnostic',  'Outpatient',  180.00,  15),
('80053', 'Comprehensive metabolic panel',                                     'Diagnostic',  'Outpatient',   55.00,  10),
('85025', 'Complete blood count (CBC) with differential',                      'Diagnostic',  'Outpatient',   35.00,  10),
('27447', 'Total knee arthroplasty',                                           'Surgery',     'Inpatient', 18000.00, 120),
('27130', 'Total hip arthroplasty',                                            'Surgery',     'Inpatient', 16500.00, 110),
('33533', 'Coronary artery bypass, arterial, single',                          'Surgery',     'Inpatient', 45000.00, 240),
('43239', 'Upper GI endoscopy with biopsy',                                    'Surgery',     'Outpatient', 2200.00,  45),
('99490', 'Chronic care management, first 20 minutes',                         'Therapy',     'Outpatient',   45.00,  20),
('G0439', 'Annual wellness visit, subsequent',                                 'Evaluation',  'Preventive',  185.00,  40),
('90686', 'Influenza vaccine, quadrivalent, IM',                               'Evaluation',  'Preventive',   25.00,   5),
('96116', 'Neurobehavioral status examination',                                'Diagnostic',  'Outpatient',  350.00,  60);

PRINT 'dim_procedure populated.';
GO

PRINT 'All seed data loaded successfully.';
GO
