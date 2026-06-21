# DAX Measures Catalog

## Healthcare Operations Intelligence Platform

Quick reference for all measures — what they calculate, which page they appear on, and interview notes.

---

## Category 1: Volume Measures

| Measure | Formula Summary | Page Used | Interview Note |
|---|---|---|---|
| `Total Encounters` | COUNTROWS(fact_patient_encounters) | All | Baseline KPI |
| `Total Inpatient Admissions` | CALCULATE + encounter_type filter | Executive, Patient Flow | Filtered CALCULATE |
| `Total ED Visits` | CALCULATE + Emergency filter | Patient Flow | |
| `Total Unique Patients` | DISTINCTCOUNT(patient_key) | Executive | Different from encounter count |
| `Total Providers` | DISTINCTCOUNT(provider_key) | Workforce | |

---

## Category 2: Time Intelligence

| Measure | Formula Summary | Page Used | Interview Note |
|---|---|---|---|
| `Encounters YTD` | TOTALYTD() | Executive | Built-in TI function |
| `Encounters Rolling 12M` | DATESINPERIOD(-12, MONTH) | Executive | Rolling window pattern |
| `Encounters MoM % Change` | VAR pattern with DATEADD(-1, MONTH) | Executive | VAR for readability |
| `Encounters YoY % Change` | VAR pattern with DATEADD(-1, YEAR) | Executive | |
| `Revenue YTD` | TOTALYTD([Revenue Collected]) | Revenue Cycle | Reuses base measure |
| `Revenue Rolling 12M` | DATESINPERIOD on Revenue | Revenue Cycle | |

---

## Category 3: Clinical Quality

| Measure | Formula Summary | Page Used | Benchmark |
|---|---|---|---|
| `30-Day Readmission Rate` | DIVIDE(readmit count, admissions) | Clinical Quality | National avg: ~15% |
| `90-Day Readmission Rate` | Same pattern | Clinical Quality | |
| `Avg Length of Stay (Days)` | AVERAGEX with FILTER for inpatient | Patient Flow | National avg: ~4.5 days |
| `Avg ED Wait Time (Minutes)` | AVERAGEX with FILTER for ED | Patient Flow | Target: <60 min |
| `Preventable Admissions Rate` | DIVIDE(preventable, total inpatient) | Clinical Quality | Target: <5% |
| `Avg Patient Satisfaction Score` | AVERAGEX ignoring nulls | Executive | Target: ≥8.0 |
| `Patient Satisfaction ≥ 8 Rate` | DIVIDE(score≥8, total scored) | Clinical Quality | Target: >80% |
| `High Severity Case Rate` | DIVIDE(severity≥3, total) | Clinical Quality | |

---

## Category 4: Revenue Cycle

| Measure | Formula Summary | Page Used | Interview Note |
|---|---|---|---|
| `Total Billed Amount` | SUM(billed_amount) | Revenue Cycle | Top of waterfall |
| `Total Revenue Collected` | SUM(paid_amount) | All | Most important financial KPI |
| `Collection Rate` | DIVIDE(paid, billed) | Revenue Cycle | |
| `Net Collection Rate` | DIVIDE(paid, allowed) | Revenue Cycle | More meaningful than gross |
| `Claim Denial Rate` | DIVIDE(denied claims, total claims) | Revenue Cycle | Industry avg: 5-10% |
| `Clean Claim Rate` | DIVIDE(clean claims, total) | Revenue Cycle | Target: >95% |
| `AR 90+ Days Rate` | DIVIDE(90+ billed, total billed) | Revenue Cycle | Should be <10% |
| `Medical Loss Ratio (MLR)` | DIVIDE(claims paid, billed) | Revenue Cycle | Regulatory benchmark: 80-85% |
| `Avg Days to Adjudicate` | AVERAGEX ignoring nulls | Revenue Cycle | Target: <30 days |

---

## Category 5: Workforce

| Measure | Formula Summary | Page Used | Interview Note |
|---|---|---|---|
| `Staff Utilization Rate` | DIVIDE(actual hours, scheduled hours) | Workforce | Target: 85-95% |
| `Overtime Rate` | DIVIDE(OT hours, actual hours) | Workforce | Alert if >10% |
| `Agency Staff Rate` | DIVIDE(agency shifts, total shifts) | Workforce | High cost indicator |
| `Call-Off Rate` | DIVIDE(called off, total shifts) | Workforce | Alert if >5% |
| `Patients Per Provider Per Day` | DIVIDE(patients seen, shifts) | Workforce | Productivity KPI |
| `Total Labor Cost` | SUM(total_labor_cost) | Workforce | |

---

## Category 6: Patient Population

| Measure | Formula Summary | Page Used | Interview Note |
|---|---|---|---|
| `High Risk Patients` | CALCULATE(COUNTROWS, risk_score≥3.0) | Executive | Risk stratification |
| `Avg Patient Risk Score` | AVERAGE(risk_score) | Clinical Quality | |
| `Chronic Condition Prevalence` | DIVIDE(patients w/ CC, total patients) | Clinical Quality | |
| `Complex Patients (3+ Conditions)` | CALCULATE filter on cc_count | Clinical Quality | High utilizer flag |

---

## Category 7: Dynamic Labels & Traffic Lights

| Measure | What It Does | Used In |
|---|---|---|
| `Selected Facility Label` | Shows "All Facilities" or selected name | Page titles |
| `Denial Rate Traffic Light` | 🔴/🟡/🟢 based on denial rate thresholds | Revenue Cycle table |
| `Readmission Traffic Light` | 🔴/🟡/🟢 based on readmission rate | Clinical Quality scorecard |
| `LOS vs Benchmark` | Compares ALOS to 4.5-day national benchmark | Patient Flow |

---

## Key DAX Patterns Used

### 1. VAR Pattern (used in Time Intelligence)
```dax
Encounters MoM % Change =
VAR CurrentMonth = [Total Encounters]
VAR PriorMonth = CALCULATE([Total Encounters], DATEADD(...))
RETURN DIVIDE(CurrentMonth - PriorMonth, PriorMonth)
```
**Why:** VAR improves readability and prevents double-evaluation of complex expressions.

### 2. AVERAGEX with FILTER (ignoring nulls)
```dax
Avg Length of Stay =
AVERAGEX(
    FILTER(fact_patient_encounters, NOT ISBLANK([length_of_stay_days])),
    [length_of_stay_days]
)
```
**Why:** AVERAGE() would skip nulls automatically, but AVERAGEX + FILTER gives explicit control and is more performant with large fact tables.

### 3. SWITCH TRUE() for Traffic Lights
```dax
Denial Rate Traffic Light =
SWITCH(TRUE(),
    [Claim Denial Rate] > 0.15, "🔴 High",
    [Claim Denial Rate] > 0.08, "🟡 Medium",
    "🟢 Low"
)
```
**Why:** SWITCH TRUE() evaluates conditions top-to-bottom and short-circuits — more readable than nested IF().

### 4. USERELATIONSHIP (for inactive date relationships)
```dax
Revenue by Discharge Date =
CALCULATE(
    [Total Revenue Collected],
    USERELATIONSHIP(fact_patient_encounters[discharge_date_key], dim_date[date_key])
)
```
**Why:** dim_date has an active relationship on admit_date_key. To analyze by discharge date, activate the inactive relationship inline with USERELATIONSHIP().
