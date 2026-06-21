// ============================================================
// Healthcare Operations Intelligence Platform
// Power Query / M Code — All Table Transformations
// Paste each query into Power BI Desktop > Transform Data
// ============================================================


// ────────────────────────────────────────────────────────────
// TABLE: dim_date  (load from SQL Server)
// ────────────────────────────────────────────────────────────
let
    Source = Sql.Database("YOUR_SERVER", "HealthcareAnalyticsDB"),
    dim_date = Source{[Schema="dbo", Item="dim_date"]}[Data],

    // Cast types explicitly
    #"Typed" = Table.TransformColumnTypes(dim_date, {
        {"date_key",       Int32.Type},
        {"full_date",      type date},
        {"day_of_week",    Int8.Type},
        {"month_num",      Int8.Type},
        {"quarter_num",    Int8.Type},
        {"year_num",       Int16.Type},
        {"fiscal_year",    Int16.Type},
        {"is_weekend",     type logical},
        {"is_holiday",     type logical}
    }),

    // Add a friendly sort column for month
    #"AddMonthSort" = Table.AddColumn(#"Typed", "month_sort_key",
        each [year_num] * 100 + [month_num], Int32.Type)
in
    #"AddMonthSort"


// ────────────────────────────────────────────────────────────
// TABLE: dim_patient  (load from CSV)
// ────────────────────────────────────────────────────────────
let
    Source = Csv.Document(
        File.Contents("C:\Projects\healthcare-analytics-platform\datasets\patients.csv"),
        [Delimiter=",", Columns=19, Encoding=65001, QuoteStyle=QuoteStyle.None]
    ),
    #"PromoteHeaders" = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),

    #"TypedCols" = Table.TransformColumnTypes(#"PromoteHeaders", {
        {"patient_id",               type text},
        {"first_name",               type text},
        {"last_name",                type text},
        {"date_of_birth",            type date},
        {"age_band",                 type text},
        {"gender",                   type text},
        {"race",                     type text},
        {"zip_code",                 type text},
        {"state",                    type text},
        {"primary_payer_id",         type text},
        {"risk_score",               type number},
        {"chronic_condition_count",  Int8.Type},
        {"has_diabetes",             type logical},
        {"has_hypertension",         type logical},
        {"has_copd",                 type logical},
        {"has_chf",                  type logical},
        {"has_ckd",                  type logical},
        {"is_active",                type logical},
        {"created_date",             type date}
    }),

    // Add risk tier label
    #"AddRiskTier" = Table.AddColumn(#"TypedCols", "risk_tier",
        each
            if [risk_score] >= 4.0 then "Critical"
            else if [risk_score] >= 3.0 then "High"
            else if [risk_score] >= 2.0 then "Moderate"
            else if [risk_score] >= 1.0 then "Low"
            else "Minimal",
        type text),

    // Add age calculated from DOB
    #"AddAge" = Table.AddColumn(#"AddRiskTier", "current_age",
        each Date.Year(Date.From(DateTime.LocalNow())) - Date.Year([date_of_birth]),
        Int32.Type),

    // Replace nulls in race
    #"ReplaceNulls" = Table.ReplaceValue(#"AddAge", null, "Unknown",
        Replacer.ReplaceValue, {"race"})
in
    #"ReplaceNulls"


// ────────────────────────────────────────────────────────────
// TABLE: dim_provider  (load from CSV)
// ────────────────────────────────────────────────────────────
let
    Source = Csv.Document(
        File.Contents("C:\Projects\healthcare-analytics-platform\datasets\providers.csv"),
        [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.None]
    ),
    #"PromoteHeaders" = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),

    #"TypedCols" = Table.TransformColumnTypes(#"PromoteHeaders", {
        {"provider_id",     type text},
        {"npi",             type text},
        {"first_name",      type text},
        {"last_name",       type text},
        {"credential",      type text},
        {"specialty",       type text},
        {"specialty_group", type text},
        {"facility_id",     type text},
        {"department",      type text},
        {"employment_type", type text},
        {"hire_date",       type date},
        {"is_active",       type logical}
    }),

    // Full name column
    #"AddFullName" = Table.AddColumn(#"TypedCols", "full_name",
        each [first_name] & " " & [last_name] & ", " & [credential],
        type text),

    // Years of experience
    #"AddTenure" = Table.AddColumn(#"AddFullName", "years_at_org",
        each Date.Year(Date.From(DateTime.LocalNow())) - Date.Year([hire_date]),
        Int32.Type)
in
    #"AddTenure"


// ────────────────────────────────────────────────────────────
// TABLE: fact_patient_encounters  (load from CSV)
// ────────────────────────────────────────────────────────────
let
    Source = Csv.Document(
        File.Contents("C:\Projects\healthcare-analytics-platform\datasets\encounters.csv"),
        [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.None]
    ),
    #"PromoteHeaders" = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),

    #"TypedCols" = Table.TransformColumnTypes(#"PromoteHeaders", {
        {"encounter_id",               type text},
        {"patient_id",                 type text},
        {"provider_id",                type text},
        {"facility_id",                type text},
        {"primary_diagnosis_code",     type text},
        {"primary_procedure_code",     type text},
        {"encounter_type",             type text},
        {"admit_date",                 type date},
        {"discharge_date",             type date},
        {"length_of_stay_days",        Int16.Type},
        {"is_readmission_30day",       type logical},
        {"is_readmission_90day",       type logical},
        {"severity_score",             Int8.Type},
        {"billed_amount",              Currency.Type},
        {"allowed_amount",             Currency.Type},
        {"paid_amount",                Currency.Type},
        {"patient_responsibility",     Currency.Type},
        {"ed_wait_minutes",            Int16.Type},
        {"ed_los_minutes",             Int16.Type},
        {"is_preventable_admission",   type logical},
        {"patient_satisfaction_score", Int8.Type},
        {"would_recommend",            type logical}
    }),

    // Add date keys for relationship to dim_date
    #"AddAdmitDateKey" = Table.AddColumn(#"TypedCols", "admit_date_key",
        each if [admit_date] = null then null
             else Date.Year([admit_date]) * 10000
                + Date.Month([admit_date]) * 100
                + Date.Day([admit_date]),
        Int32.Type),

    #"AddDischDateKey" = Table.AddColumn(#"AddAdmitDateKey", "discharge_date_key",
        each if [discharge_date] = null then null
             else Date.Year([discharge_date]) * 10000
                + Date.Month([discharge_date]) * 100
                + Date.Day([discharge_date]),
        Int32.Type),

    // Add LOS tier for grouping
    #"AddLOSTier" = Table.AddColumn(#"AddDischDateKey", "los_tier",
        each
            if [length_of_stay_days] = null then "N/A (Outpatient)"
            else if [length_of_stay_days] <= 1  then "1 Day"
            else if [length_of_stay_days] <= 3  then "2-3 Days"
            else if [length_of_stay_days] <= 7  then "4-7 Days"
            else if [length_of_stay_days] <= 14 then "8-14 Days"
            else "15+ Days",
        type text),

    // Add ED wait tier
    #"AddWaitTier" = Table.AddColumn(#"AddLOSTier", "ed_wait_tier",
        each
            if [ed_wait_minutes] = null then "N/A"
            else if [ed_wait_minutes] <= 30  then "≤30 min"
            else if [ed_wait_minutes] <= 60  then "31-60 min"
            else if [ed_wait_minutes] <= 120 then "61-120 min"
            else "120+ min",
        type text),

    // Replace nulls in numeric fields
    #"FillNulls" = Table.ReplaceValue(#"AddWaitTier", null, 0,
        Replacer.ReplaceValue,
        {"length_of_stay_days", "ed_wait_minutes", "ed_los_minutes"})
in
    #"FillNulls"


// ────────────────────────────────────────────────────────────
// TABLE: fact_claims  (load from CSV)
// ────────────────────────────────────────────────────────────
let
    Source = Csv.Document(
        File.Contents("C:\Projects\healthcare-analytics-platform\datasets\claims.csv"),
        [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.None]
    ),
    #"PromoteHeaders" = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),

    #"TypedCols" = Table.TransformColumnTypes(#"PromoteHeaders", {
        {"claim_id",              type text},
        {"encounter_id",          type text},
        {"patient_id",            type text},
        {"provider_id",           type text},
        {"facility_id",           type text},
        {"primary_diagnosis_code",type text},
        {"primary_procedure_code",type text},
        {"service_date",          type date},
        {"submission_date",       type date},
        {"adjudication_date",     type date},
        {"claim_type",            type text},
        {"claim_status",          type text},
        {"denial_reason_code",    type text},
        {"denial_reason_desc",    type text},
        {"is_appealed",           type logical},
        {"billed_amount",         Currency.Type},
        {"allowed_amount",        Currency.Type},
        {"paid_amount",           Currency.Type},
        {"days_to_adjudicate",    Int16.Type},
        {"days_in_ar",            Int16.Type},
        {"ar_aging_bucket",       type text},
        {"is_clean_claim",        type logical}
    }),

    // Add service date key
    #"AddDateKey" = Table.AddColumn(#"TypedCols", "service_date_key",
        each Date.Year([service_date]) * 10000
           + Date.Month([service_date]) * 100
           + Date.Day([service_date]),
        Int32.Type),

    // Add is_denied flag
    #"AddDenied" = Table.AddColumn(#"AddDateKey", "is_denied",
        each [claim_status] = "Denied", type logical),

    // Fill empty denial fields
    #"FillDenialNulls" = Table.ReplaceValue(#"AddDenied", null, "N/A",
        Replacer.ReplaceValue, {"denial_reason_code", "denial_reason_desc"})
in
    #"FillDenialNulls"


// ────────────────────────────────────────────────────────────
// TABLE: fact_staffing  (load from CSV)
// ────────────────────────────────────────────────────────────
let
    Source = Csv.Document(
        File.Contents("C:\Projects\healthcare-analytics-platform\datasets\staffing.csv"),
        [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.None]
    ),
    #"PromoteHeaders" = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),

    #"TypedCols" = Table.TransformColumnTypes(#"PromoteHeaders", {
        {"provider_id",          type text},
        {"facility_id",          type text},
        {"shift_date",           type date},
        {"shift_type",           type text},
        {"scheduled_hours",      type number},
        {"actual_hours",         type number},
        {"overtime_hours",       type number},
        {"is_called_off",        type logical},
        {"is_agency_staff",      type logical},
        {"patients_seen",        Int16.Type},
        {"encounters_completed", Int16.Type},
        {"base_pay_rate",        Currency.Type},
        {"total_labor_cost",     Currency.Type}
    }),

    // Add date key
    #"AddDateKey" = Table.AddColumn(#"TypedCols", "shift_date_key",
        each Date.Year([shift_date]) * 10000
           + Date.Month([shift_date]) * 100
           + Date.Day([shift_date]),
        Int32.Type),

    // Add overtime flag
    #"AddOTFlag" = Table.AddColumn(#"AddDateKey", "has_overtime",
        each [overtime_hours] > 0, type logical)
in
    #"AddOTFlag"
