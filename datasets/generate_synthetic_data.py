"""
Healthcare Operations Intelligence Platform
Synthetic Data Generator
================================================
Generates realistic synthetic CSV files for:
  - patients (10,000 rows)
  - providers (500 rows)
  - encounters (50,000 rows)
  - claims (45,000 rows)
  - staffing (12,000 rows)

Run: python generate_synthetic_data.py
Output: ../datasets/ folder
"""

import csv
import random
import os
from datetime import date, timedelta, datetime

random.seed(42)
OUTPUT_DIR = os.path.join(os.path.dirname(__file__), '..', 'datasets')
os.makedirs(OUTPUT_DIR, exist_ok=True)

# ── Helpers ────────────────────────────────────────────────────────────────────

def rand_date(start: date, end: date) -> date:
    return start + timedelta(days=random.randint(0, (end - start).days))

def date_key(d: date) -> int:
    return int(d.strftime('%Y%m%d'))

FIRST_NAMES = [
    'James','Mary','John','Patricia','Robert','Jennifer','Michael','Linda',
    'William','Barbara','David','Elizabeth','Richard','Susan','Joseph','Jessica',
    'Thomas','Sarah','Charles','Karen','Priya','Aisha','Mei','Sofia','Fatima',
    'Raj','Omar','Carlos','Yuki','Amara'
]
LAST_NAMES = [
    'Smith','Johnson','Williams','Brown','Jones','Garcia','Miller','Davis',
    'Rodriguez','Martinez','Hernandez','Lopez','Gonzalez','Wilson','Anderson',
    'Thomas','Taylor','Moore','Jackson','Martin','Patel','Kim','Nguyen','Ali',
    'Chen','Singh','Kowalski','Okafor','Ramirez','Thompson'
]

FACILITIES = [
    ('FAC001','Northeast'), ('FAC002','Northeast'), ('FAC003','Northeast'),
    ('FAC004','Northeast'), ('FAC005','Northeast'), ('FAC006','Northeast'),
    ('FAC007','Northeast'), ('FAC010','Southeast'), ('FAC011','Southeast'),
    ('FAC012','Midwest'),   ('FAC020','Northeast'), ('FAC030','Northeast'),
    ('FAC040','Northeast')
]

PAYERS = ['PAY001','PAY002','PAY003','PAY004','PAY005',
          'PAY006','PAY007','PAY008','PAY009','PAY010','PAY011','PAY012']
PAYER_WEIGHTS = [15, 8, 12, 6, 14, 10, 12, 8, 3, 7, 3, 2]

DIAGNOSES = [
    'I10','I25.10','I50.9','I21.9','I63.9',
    'E11.9','E11.65','E66.01','J44.1','J18.9',
    'J96.00','F32.9','F41.1','F10.20','C34.90',
    'C50.919','M17.11','S72.001A','N18.3','N39.0',
    'Z00.00','Z23'
]
DIAG_WEIGHTS = [12,8,7,4,3, 10,5,5,6,5, 2,7,6,3,2, 2,5,2,4,4, 3,3]

PROCEDURES = [
    '99213','99214','99215','99283','99285',
    '93000','93306','71046','80053','85025',
    '27447','27130','33533','43239','99490',
    'G0439','90686','96116'
]
PROC_WEIGHTS = [15,12,8,6,4, 8,4,6,8,8, 2,2,1,3,4, 4,5,2]

START_DATE = date(2020, 1, 1)
END_DATE   = date(2024, 12, 31)


# ── 1. PATIENTS ────────────────────────────────────────────────────────────────

def generate_patients(n=10000):
    rows = []
    for i in range(1, n + 1):
        dob_start = date(1940, 1, 1)
        dob_end   = date(2024, 1, 1)
        dob       = rand_date(dob_start, dob_end)
        age       = (date(2024,12,31) - dob).days // 365

        age_band = (
            '0-17'  if age < 18 else
            '18-34' if age < 35 else
            '35-49' if age < 50 else
            '50-64' if age < 65 else
            '65+'
        )
        # Older patients more likely to have chronic conditions
        base_prob = 0.05 if age < 35 else 0.15 if age < 50 else 0.30 if age < 65 else 0.45
        has_dm   = int(random.random() < base_prob)
        has_htn  = int(random.random() < base_prob * 1.5)
        has_copd = int(random.random() < base_prob * 0.6)
        has_chf  = int(random.random() < base_prob * 0.4)
        has_ckd  = int(random.random() < base_prob * 0.5)
        cc_count = has_dm + has_htn + has_copd + has_chf + has_ckd

        risk_score = round(
            (cc_count * 0.5) + (max(0, age - 50) * 0.02) + random.uniform(0, 0.5),
            2
        )
        risk_score = min(5.0, risk_score)

        payer = random.choices(PAYERS, weights=PAYER_WEIGHTS)[0]
        # Elderly more likely Medicare
        if age >= 65 and random.random() < 0.7:
            payer = random.choice(['PAY001', 'PAY002'])

        rows.append({
            'patient_id':            f'MRN{i:06d}',
            'first_name':            random.choice(FIRST_NAMES),
            'last_name':             random.choice(LAST_NAMES),
            'date_of_birth':         dob.isoformat(),
            'age_band':              age_band,
            'gender':                random.choices(['Male','Female','Non-Binary'],
                                                     weights=[49,49,2])[0],
            'race':                  random.choices(
                                         ['White','Black or AA','Hispanic','Asian','Other','Unknown'],
                                         weights=[60,13,18,6,2,1])[0],
            'zip_code':              f'{random.randint(10000,99999):05d}',
            'state':                 random.choice(['NY','FL','IL','TX','CA','OH','PA','NC','GA','MI']),
            'primary_payer_id':      payer,
            'risk_score':            risk_score,
            'chronic_condition_count': cc_count,
            'has_diabetes':          has_dm,
            'has_hypertension':      has_htn,
            'has_copd':              has_copd,
            'has_chf':               has_chf,
            'has_ckd':               has_ckd,
            'is_active':             1,
            'created_date':          rand_date(START_DATE, date(2022,1,1)).isoformat()
        })
    return rows

def write_csv(filename, rows):
    if not rows:
        return
    path = os.path.join(OUTPUT_DIR, filename)
    with open(path, 'w', newline='', encoding='utf-8') as f:
        writer = csv.DictWriter(f, fieldnames=rows[0].keys())
        writer.writeheader()
        writer.writerows(rows)
    print(f'  ✓ {filename} ({len(rows):,} rows)')


# ── 2. PROVIDERS ───────────────────────────────────────────────────────────────

def generate_providers(n=500):
    specialties = [
        ('Internal Medicine',      'Primary Care',    'MD'),
        ('Family Medicine',        'Primary Care',    'MD'),
        ('Emergency Medicine',     'Emergency',       'MD'),
        ('Cardiology',             'Specialty',       'MD'),
        ('Oncology',               'Specialty',       'MD'),
        ('Orthopedics',            'Surgical',        'MD'),
        ('Psychiatry',             'Mental Health',   'MD'),
        ('Nursing',                'Nursing',         'RN'),
        ('Nurse Practitioner',     'Primary Care',    'NP'),
        ('Physician Assistant',    'Primary Care',    'PA'),
        ('Radiology',              'Diagnostic',      'MD'),
        ('Pathology',              'Diagnostic',      'MD'),
        ('Obstetrics/Gynecology',  'Women\'s Health', 'MD'),
        ('Endocrinology',          'Specialty',       'MD'),
        ('Pulmonology',            'Specialty',       'MD'),
    ]
    spec_weights = [12,10,8,8,5,6,5,15,8,8,4,3,5,4,4]
    rows = []
    fac_choices = [f[0] for f in FACILITIES[:13]]

    for i in range(1, n + 1):
        spec, spec_group, cred = random.choices(specialties, weights=spec_weights)[0]
        emp_type = random.choices(
            ['Full-Time','Part-Time','Contractor','Locum'],
            weights=[70,15,10,5]
        )[0]
        hire_date = rand_date(date(2010,1,1), date(2023,1,1))
        rows.append({
            'provider_id':    f'PROV{i:04d}',
            'npi':            f'{random.randint(1000000000,9999999999)}',
            'first_name':     random.choice(FIRST_NAMES),
            'last_name':      random.choice(LAST_NAMES),
            'credential':     cred,
            'specialty':      spec,
            'specialty_group':spec_group,
            'facility_id':    random.choice(fac_choices),
            'department':     spec,
            'employment_type':emp_type,
            'hire_date':      hire_date.isoformat(),
            'is_active':      1
        })
    return rows


# ── 3. ENCOUNTERS ──────────────────────────────────────────────────────────────

def generate_encounters(patients, providers, n=50000):
    patient_ids  = [p['patient_id']  for p in patients]
    patient_map  = {p['patient_id']: p for p in patients}
    provider_ids = [p['provider_id'] for p in providers]
    fac_ids      = [f[0] for f in FACILITIES]
    enc_types    = ['Inpatient','Outpatient','Emergency','Observation','Telehealth']
    enc_weights  = [20, 45, 20, 8, 7]

    rows = []
    for i in range(1, n + 1):
        enc_id   = f'ENC{i:07d}'
        pat_id   = random.choice(patient_ids)
        pat      = patient_map[pat_id]
        prov_id  = random.choice(provider_ids)
        fac_id   = random.choice(fac_ids)
        diag     = random.choices(DIAGNOSES, weights=DIAG_WEIGHTS)[0]
        proc     = random.choices(PROCEDURES, weights=PROC_WEIGHTS)[0]
        enc_type = random.choices(enc_types, weights=enc_weights)[0]

        admit_date     = rand_date(START_DATE, END_DATE)
        los            = None
        discharge_date = None

        if enc_type == 'Inpatient':
            los = random.choices(
                [1,2,3,4,5,6,7,8,9,10,14,21],
                weights=[10,15,18,15,12,8,6,4,3,3,4,2]
            )[0]
            discharge_date = admit_date + timedelta(days=los)
        elif enc_type == 'Observation':
            los            = random.randint(1, 2)
            discharge_date = admit_date + timedelta(days=los)

        # Billed amounts vary by type
        base_charge = {
            'Inpatient': random.uniform(8000, 60000),
            'Outpatient': random.uniform(200, 5000),
            'Emergency': random.uniform(1500, 12000),
            'Observation': random.uniform(3000, 15000),
            'Telehealth': random.uniform(80, 300)
        }[enc_type]

        # Higher risk patients = higher charges
        risk = float(pat.get('risk_score', 1.0))
        billed = round(base_charge * (1 + risk * 0.1), 2)
        allowed = round(billed * random.uniform(0.55, 0.90), 2)
        paid    = round(allowed * random.uniform(0.70, 0.95), 2)
        pat_resp = round(max(0, allowed - paid), 2)

        # Readmission: ~12% within 30 days for high-risk chronic patients
        readmit_30 = int(risk > 2.0 and random.random() < 0.12)
        readmit_90 = int(not readmit_30 and risk > 1.5 and random.random() < 0.08)

        severity = random.choices([1,2,3,4], weights=[25,40,25,10])[0]

        # ED metrics
        ed_wait = ed_los = None
        if enc_type == 'Emergency':
            ed_wait = random.randint(10, 240)
            ed_los  = random.randint(60, 480)

        sat_score = random.choices(
            [None, 6, 7, 8, 9, 10],
            weights=[30, 5, 10, 20, 25, 10]
        )[0]

        rows.append({
            'encounter_id':               enc_id,
            'patient_id':                 pat_id,
            'provider_id':                prov_id,
            'facility_id':                fac_id,
            'primary_diagnosis_code':     diag,
            'primary_procedure_code':     proc,
            'encounter_type':             enc_type,
            'admit_date':                 admit_date.isoformat(),
            'discharge_date':             discharge_date.isoformat() if discharge_date else '',
            'length_of_stay_days':        los if los else '',
            'is_readmission_30day':       readmit_30,
            'is_readmission_90day':       readmit_90,
            'severity_score':             severity,
            'billed_amount':              billed,
            'allowed_amount':             allowed,
            'paid_amount':                paid,
            'patient_responsibility':     pat_resp,
            'ed_wait_minutes':            ed_wait if ed_wait else '',
            'ed_los_minutes':             ed_los if ed_los else '',
            'is_preventable_admission':   int(random.random() < 0.08),
            'patient_satisfaction_score': sat_score if sat_score else '',
            'would_recommend':            int(sat_score >= 7) if sat_score else ''
        })
    return rows


# ── 4. CLAIMS ──────────────────────────────────────────────────────────────────

def generate_claims(encounters, n=45000):
    enc_sample  = random.sample(encounters, min(n, len(encounters)))
    denial_reasons = [
        (None,    None,                              70),
        ('CO-4',  'Service/equipment is not covered',5),
        ('CO-11', 'Diagnosis is inconsistent with procedure', 4),
        ('CO-16', 'Claim lacks information needed for adjudication', 4),
        ('CO-18', 'Duplicate claim/service',         3),
        ('CO-22', 'This care may be covered by another payer', 3),
        ('CO-50', 'Not deemed a medical necessity',  5),
        ('CO-97', 'Allowed amount has been included in another payment', 3),
        ('PR-1',  'Deductible amount',               3),
    ]
    dr_codes   = [d[0] for d in denial_reasons]
    dr_descs   = [d[1] for d in denial_reasons]
    dr_weights = [d[2] for d in denial_reasons]

    rows = []
    for i, enc in enumerate(enc_sample, 1):
        service_date = date.fromisoformat(enc['admit_date'])
        sub_date     = service_date + timedelta(days=random.randint(1, 14))
        dr_idx       = random.choices(range(len(denial_reasons)), weights=dr_weights)[0]
        denied       = dr_codes[dr_idx] is not None
        status       = 'Denied' if denied else random.choices(
            ['Approved','Paid','Pending'],
            weights=[20,75,5]
        )[0]

        adj_date     = sub_date + timedelta(days=random.randint(7, 45)) if status != 'Pending' else None
        days_to_adj  = (adj_date - sub_date).days if adj_date else None
        days_in_ar   = random.randint(0, 120) if status in ['Pending','Appealed'] else \
                       (random.randint(0, 30) if status == 'Paid' else random.randint(30, 150))

        aging_bucket = (
            '0-30'  if days_in_ar <= 30 else
            '31-60' if days_in_ar <= 60 else
            '61-90' if days_in_ar <= 90 else
            '90+'
        )

        billed  = float(enc['billed_amount'])
        allowed = float(enc['allowed_amount']) if enc['allowed_amount'] else billed * 0.75
        paid    = float(enc['paid_amount']) if enc['paid_amount'] and not denied else 0.0

        rows.append({
            'claim_id':             f'CLM{i:08d}',
            'encounter_id':          enc['encounter_id'],
            'patient_id':            enc['patient_id'],
            'provider_id':           enc['provider_id'],
            'facility_id':           enc['facility_id'],
            'primary_diagnosis_code':enc['primary_diagnosis_code'],
            'primary_procedure_code':enc['primary_procedure_code'],
            'service_date':          service_date.isoformat(),
            'submission_date':        sub_date.isoformat(),
            'adjudication_date':      adj_date.isoformat() if adj_date else '',
            'claim_type':            random.choices(
                                         ['Professional','Institutional','Pharmacy'],
                                         weights=[55,35,10])[0],
            'claim_status':          status,
            'denial_reason_code':     dr_codes[dr_idx] if denied else '',
            'denial_reason_desc':     dr_descs[dr_idx] if denied else '',
            'is_appealed':           int(denied and random.random() < 0.35),
            'billed_amount':          round(billed, 2),
            'allowed_amount':         round(allowed, 2) if not denied else '',
            'paid_amount':            round(paid, 2),
            'days_to_adjudicate':     days_to_adj if days_to_adj else '',
            'days_in_ar':             days_in_ar,
            'ar_aging_bucket':        aging_bucket,
            'is_clean_claim':         int(not denied and random.random() < 0.88)
        })
    return rows


# ── 5. STAFFING ────────────────────────────────────────────────────────────────

def generate_staffing(providers, n=12000):
    fac_ids     = [f[0] for f in FACILITIES[:10]]
    shift_types = ['Day','Evening','Night','On-Call','Float']
    sw          = [50, 25, 15, 7, 3]
    rows        = []
    prov_ids    = [p['provider_id'] for p in providers]

    for i in range(n):
        shift    = random.choices(shift_types, weights=sw)[0]
        sched_h  = 8.0 if shift in ['Day','Evening','Night'] else random.choice([4.0,6.0,8.0])
        ot_h     = round(random.choices([0,1,2,3,4], weights=[65,15,10,6,4])[0] * 0.5, 1)
        actual_h = round(sched_h + ot_h, 1)
        patients = random.randint(4, 25) if shift != 'On-Call' else random.randint(0, 10)
        base_pay = random.uniform(35, 120)
        labor_c  = round((actual_h * base_pay) + (ot_h * base_pay * 0.5), 2)

        rows.append({
            'provider_id':          random.choice(prov_ids),
            'facility_id':          random.choice(fac_ids),
            'shift_date':           rand_date(START_DATE, END_DATE).isoformat(),
            'shift_type':           shift,
            'scheduled_hours':      sched_h,
            'actual_hours':         actual_h,
            'overtime_hours':       ot_h,
            'is_called_off':        int(random.random() < 0.05),
            'is_agency_staff':      int(random.random() < 0.08),
            'patients_seen':        patients,
            'encounters_completed': max(0, patients - random.randint(0,2)),
            'base_pay_rate':        round(base_pay, 2),
            'total_labor_cost':     labor_c
        })
    return rows


# ── MAIN ───────────────────────────────────────────────────────────────────────

if __name__ == '__main__':
    print('\n🏥 Healthcare Analytics Platform — Synthetic Data Generator')
    print('=' * 60)

    print('\nGenerating patients...')
    patients = generate_patients(10000)
    write_csv('patients.csv', patients)

    print('Generating providers...')
    providers = generate_providers(500)
    write_csv('providers.csv', providers)

    print('Generating encounters...')
    encounters = generate_encounters(patients, providers, 50000)
    write_csv('encounters.csv', encounters)

    print('Generating claims...')
    claims = generate_claims(encounters, 45000)
    write_csv('claims.csv', claims)

    print('Generating staffing records...')
    staffing = generate_staffing(providers, 12000)
    write_csv('staffing.csv', staffing)

    print('\n✅ All datasets generated in /datasets/')
    print('   Total rows:', sum([10000, 500, 50000, 45000, 12000]))
