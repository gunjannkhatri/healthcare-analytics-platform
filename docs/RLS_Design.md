# Row-Level Security (RLS) Design

## Overview

This document covers the full RLS implementation for the Healthcare Operations Intelligence Platform in Power BI Service. RLS ensures each user sees only the data appropriate for their role without maintaining separate reports.

---

## Roles Defined

| Role | Data Scope | Pages Accessible |
|---|---|---|
| `Facility_Admin` | Own facility only | All pages |
| `Regional_Director` | All facilities in their region | All pages |
| `Clinical_Lead` | Own department, all facilities | Executive, Patient Flow, Clinical Quality |
| `Finance_Team` | All facilities, financial fields only | Executive (KPIs), Revenue Cycle |
| `Executive` | All data, all facilities | All pages |
| `HR_Manager` | Staffing data only | Workforce page only |

---

## Implementation Steps in Power BI Desktop

### Step 1 — Create the Security Table

In Power Query, create a new blank query called `SecurityTable`:

```
= Table.FromRows(
    {
        {"facility_admin_user1@org.com",  "Facility_Admin",     "FAC001", "Northeast"},
        {"facility_admin_user2@org.com",  "Facility_Admin",     "FAC010", "Southeast"},
        {"regional_dir_ne@org.com",       "Regional_Director",  "ALL",    "Northeast"},
        {"regional_dir_se@org.com",       "Regional_Director",  "ALL",    "Southeast"},
        {"cmo@org.com",                   "Executive",          "ALL",    "ALL"},
        {"cfo@org.com",                   "Finance_Team",       "ALL",    "ALL"},
        {"nursing_lead@org.com",          "Clinical_Lead",      "ALL",    "ALL"},
        {"hr_director@org.com",           "HR_Manager",         "ALL",    "ALL"}
    },
    {"email", "role", "facility_id", "region"}
)
```

### Step 2 — DAX Filters per Role

Go to **Modeling > Manage Roles** and create these roles:

#### Role: Facility_Admin
Apply to table: `dim_facility`
```dax
[facility_id] = LOOKUPVALUE(
    SecurityTable[facility_id],
    SecurityTable[email], USERPRINCIPALNAME()
)
```

#### Role: Regional_Director
Apply to table: `dim_facility`
```dax
[region] = LOOKUPVALUE(
    SecurityTable[region],
    SecurityTable[email], USERPRINCIPALNAME()
)
```

#### Role: Clinical_Lead
Apply to table: `dim_facility` — no filter (sees all facilities)
Apply to table: `fact_patient_encounters` — filter to clinical columns only via a separate restricted view in SQL Server.

#### Role: Finance_Team
Apply to table: `fact_patient_encounters`
```dax
-- Finance sees financial fields but not clinical identifiers
-- Use column-level security + this DAX to limit row exposure
TRUE()  -- No row filter; rely on column-level restrictions in the report
```

#### Role: Executive
No DAX filter — full access.

#### Role: HR_Manager
Apply to table: `fact_patient_encounters`
```dax
-- Block clinical encounters from HR view
FALSE()
```
Apply to table: `fact_staffing` — no filter (full access).

---

### Step 3 — Test RLS in Power BI Desktop

1. Go to **Modeling > View as Role**
2. Select `Facility_Admin`
3. Enter test email: `facility_admin_user1@org.com`
4. Verify only FAC001 data appears across all visuals

---

### Step 4 — Assign Users in Power BI Service

After publishing the report:

1. Open the dataset in Power BI Service
2. Go to **Security**
3. For each role, add the email addresses of users who belong to that role
4. Click **Save**

> **Tip:** For large organizations, use **Azure AD Security Groups** instead of individual emails. Map the group to the role, then manage membership in Azure AD without touching Power BI.

---

## Dynamic RLS Pattern (Advanced)

For organizations where facility assignments change frequently, replace the hardcoded `SecurityTable` with a SQL Server view:

```sql
CREATE VIEW vw_UserSecurity AS
SELECT
    u.email,
    u.role_name,
    u.facility_id,
    f.region
FROM user_role_assignments u
JOIN dim_facility f ON f.facility_id = u.facility_id
WHERE u.is_active = 1;
```

Then in Power BI, connect to this view as the `SecurityTable` source. User assignments now update automatically when the underlying SQL table changes — no Power BI republish needed.

---

## RLS Validation Checklist

- [ ] Each Facility_Admin sees only their facility's encounters and claims
- [ ] Regional_Director sees all facilities in their region
- [ ] Finance_Team cannot see patient names or diagnosis codes
- [ ] HR_Manager can only access the Workforce page
- [ ] Executive sees unfiltered data across all pages
- [ ] Total numbers on Executive view match sum of all regional views
- [ ] USERPRINCIPALNAME() returns correct email in Power BI Service (not Desktop)
