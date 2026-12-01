# Construction Site Supervisor Operations Management System Specification

## 1. Executive Summary & Objective

In the **INFYLE Construction & Workforce Management Platform**, the **Supervisor Operations Hub** empowers contractors, subcontractors, and project managers to manage on-site field supervisors who orchestrate day-to-day physical site execution. Field supervisors bridge the gap between upper management and labor crews (masons, carpenters, bar benders, helpers).

This module manages three foundational operational pillars:
1. **Attendance & Muster Tracking**: Live geofenced morning muster, daily shift clock-in/out, biometric/manual overrides, overtime (OT) hours, and live workforce counts.
2. **Salary & Wage Payouts**: Automated wage calculations, per-day rate billing, overtime multipliers, advance adjustments, statutory deductions (TDS, PF, ESI), and digital payout voucher approvals.
3. **End of Day (EOD) / Daily Progress Reports (DPR)**: Comprehensive site diaries logging physical work completed (e.g. sq.ft blockwork, m³ concrete poured), manpower deployed vs planned, materials consumed, equipment running hours, site safety audits, and photo evidence.

---

## 2. Core Architecture & Entity Relationships

```mermaid
erDiagram
    COMPANY ||--o{ SITE : owns
    SITE ||--o{ SUPERVISOR : assigns
    SUPERVISOR ||--o{ ATTENDANCE_LOG : records
    SUPERVISOR ||--o{ SALARY_LEDGER : earns
    SUPERVISOR ||--o{ EOD_REPORT : submits
    EOD_REPORT ||--o{ MANPOWER_DEPLOYMENT : includes
    EOD_REPORT ||--o{ MATERIAL_CONSUMPTION : logs
```

---

## 3. Database Schemas & Data Contracts

### 3.1 Supervisor Profile (`supervisors`)
| Field | Type | Description |
|---|---|---|
| `id` | UUID (PK) | Unique supervisor identifier (`SUP-001`) |
| `name` | String | Full name |
| `role` | String | Trade specialization (e.g. `Civil Lead`, `Shuttering In-charge`, `Safety Inspector`) |
| `phone` | String | Contact number with country code (`+91 98765 43210`) |
| `siteId` | UUID (FK) | Assigned construction project site |
| `siteName` | String | Project site display name |
| `experienceYears` | Integer | Total field experience years |
| `baseMonthlySalary` | Decimal (10,2) | Fixed monthly base salary in INR |
| `dailyWageRate` | Decimal (10,2) | Daily pro-rated wage (`baseSalary / 26`) |
| `otHourlyRate` | Decimal (8,2) | Overtime rate per hour (`dailyWageRate / 8 × 1.25`) |
| `status` | Enum | `active`, `on_leave`, `inactive`, `suspended` |
| `avatarUrl` | String | Asset or network image URL (`assets/manager/supervisor.png`) |

---

### 3.2 Daily Attendance Log (`supervisor_attendance`)
| Field | Type | Description |
|---|---|---|
| `id` | UUID (PK) | Attendance entry identifier |
| `supervisorId` | UUID (FK) | Reference to supervisor |
| `siteId` | UUID (FK) | Reference to project site |
| `date` | Date | Work date (`YYYY-MM-DD`) |
| `checkInTime` | Time | Shift clock-in time (`07:55 AM`) |
| `checkOutTime` | Time | Shift clock-out time (`05:30 PM`) |
| `status` | Enum | `present`, `late`, `half_day`, `on_duty_offsite`, `absent`, `on_leave` |
| `otHours` | Decimal (4,2) | Approved overtime hours |
| `workersCheckedIn` | Integer | Total workforce muster size supervised on site |
| `geoCoordinates` | LatLng | GPS verification coordinates (`12.9279° N, 77.6761° E`) |
| `isGeofenceVerified` | Boolean | True if check-in was within 100m of site perimeter |

---

### 3.3 Salary & Wage Ledger (`supervisor_salary_ledger`)
| Field | Type | Description |
|---|---|---|
| `id` | UUID (PK) | Payout voucher identifier |
| `supervisorId` | UUID (FK) | Reference to supervisor |
| `billingCycle` | String | Month/Year cycle (`November 2026`) |
| `workingDays` | Integer | Standard calendar workdays in cycle (e.g. `26`) |
| `daysPresent` | Integer | Actual days present |
| `halfDays` | Integer | Half-day attendances counted at 50% rate |
| `daysAbsent` | Integer | Unpaid absences |
| `otHours` | Decimal (5,2) | Total approved overtime hours |
| `baseEarnings` | Decimal (10,2) | Earned basic pay (`daysPresent × dailyWageRate`) |
| `otEarnings` | Decimal (10,2) | Earned overtime pay (`otHours × otHourlyRate`) |
| `advancesDeducted` | Decimal (10,2) | On-site cash advances recovered |
| `statutoryDeductions`| Decimal (10,2) | TDS, PF, ESI, uniform/equipment deductions |
| `netPayable` | Decimal (10,2) | `(baseEarnings + otEarnings) - (advances + deductions)` |
| `paymentStatus` | Enum | `draft`, `pending_approval`, `approved`, `disbursed` |
| `paymentRef` | String | Bank transaction UTR or NEFT reference |

---

### 3.4 EOD / Daily Progress Report (`supervisor_eod_reports`)
| Field | Type | Description |
|---|---|---|
| `id` | UUID (PK) | Report identifier (`EOD-20261130-001`) |
| `supervisorId` | UUID (FK) | Submitting supervisor reference |
| `siteId` | UUID (FK) | Construction site reference |
| `reportDate` | Date | Report submission date (`2026-11-30`) |
| `weather` | String | Weather condition (`Clear 29°C`, `Heavy Rain`, `Humid`) |
| `workSummary` | Text | High-level summary of work completed |
| `tasksCompleted` | Array | Detailed milestones (task, quantity, unit, floor/grid) |
| `manpowerDeployed` | Object | Crew breakdown (Masons, Carpenters, Bar Benders, Helpers) |
| `materialsConsumed`| Array | Material items used (Item name, quantity, unit) |
| `equipmentHours` | Array | Equipment utilized & active running hours |
| `safetyAudit` | Text | Daily toolbox talk details, PPE compliance, incidents |
| `delaysOrBlockers` | Text | Site delays, material shortages, power cuts, design issues |
| `approvalStatus` | Enum | `submitted`, `under_review`, `approved`, `rejected` |
| `reviewedBy` | UUID (FK) | Project Manager / Employer who approved the report |

---

## 4. Complete Dummy Dataset (5-6 Records per Module)

The following JSON dataset represents realistic construction operations across metro projects in Bengaluru, Hyderabad, and Pune.

```json
{
  "supervisors": [
    {
      "id": "SUP-001",
      "name": "Rajesh V. Verma",
      "role": "Senior Civil & Structural Lead",
      "site": "Prestige Tower B (Bengaluru)",
      "phone": "+91 98765 43210",
      "experience": "8 Years",
      "avatar": "assets/manager/supervisor.png",
      "status": "active",
      "baseMonthlySalary": 42000,
      "dailyWage": 1615,
      "otRate": 202,
      "activeSiteWorkforce": 42,
      "attendance": {
        "date": "2026-11-30",
        "checkIn": "07:55 AM",
        "checkOut": "05:30 PM",
        "status": "Present",
        "otHours": 1.5,
        "location": "12.9279° N, 77.6761° E (Within Site Perimeter)",
        "workersPresent": 42
      },
      "salary": {
        "cycle": "November 2026",
        "workingDays": 26,
        "daysPresent": 25,
        "halfDays": 0,
        "daysAbsent": 1,
        "otHours": 16.5,
        "baseEarned": 40375,
        "otEarned": 3333,
        "advances": 5000,
        "deductions": 1200,
        "netPayable": 37508,
        "status": "Approved",
        "paymentMode": "NEFT (HDFC000182749)"
      },
      "eodReport": {
        "reportId": "EOD-20261130-001",
        "date": "2026-11-30",
        "site": "Prestige Tower B, Floor 8",
        "weather": "Sunny / 28°C",
        "tasks": [
          "Completed 450 sq.ft of 200mm solid concrete block masonry on Floor 8 West Wing.",
          "Internal 1:4 cement sand plastering completed for Units 801 and 802 (320 sq.m).",
          "Electrical conduit grooving & GI box embedding verified by MEP consultant."
        ],
        "manpower": {
          "total": 42,
          "masons": 14,
          "helpers": 20,
          "barBenders": 4,
          "electricians": 4
        },
        "materials": [
          { "item": "OPC 53 Grade Cement", "qty": 48, "unit": "bags" },
          { "item": "Manufactured Sand (M-Sand)", "qty": 1.5, "unit": "brass" },
          { "item": "200mm Solid Concrete Blocks", "qty": 650, "unit": "pieces" }
        ],
        "equipment": [
          { "equipment": "Passenger & Material Hoist", "hours": 6.5 },
          { "equipment": "Concrete Pan Mixer", "hours": 4.0 }
        ],
        "safety": "Zero accidents. Morning toolbox talk conducted on edge protection & safety harnesses at 08:15 AM.",
        "blockers": "Minor delay of 40 mins due to 3-phase power tripping at 11:30 AM.",
        "status": "Approved"
      }
    },
    {
      "id": "SUP-002",
      "name": "Anand Kulkarni",
      "role": "Concrete & Shuttering In-charge",
      "site": "Infyle Logistics Park (Hyderabad)",
      "phone": "+91 98123 45678",
      "experience": "6 Years",
      "avatar": "assets/manager/supervisor.png",
      "status": "active",
      "baseMonthlySalary": 38000,
      "dailyWage": 1461,
      "otRate": 182,
      "activeSiteWorkforce": 35,
      "attendance": {
        "date": "2026-11-30",
        "checkIn": "08:05 AM",
        "checkOut": "Active on site",
        "status": "Present",
        "otHours": 0.0,
        "location": "17.3850° N, 78.4867° E (Site Main Gate)",
        "workersPresent": 35
      },
      "salary": {
        "cycle": "November 2026",
        "workingDays": 26,
        "daysPresent": 24,
        "halfDays": 0,
        "daysAbsent": 2,
        "otHours": 12.0,
        "baseEarned": 35064,
        "otEarned": 2184,
        "advances": 4000,
        "deductions": 1000,
        "netPayable": 32248,
        "status": "Pending Approval",
        "paymentMode": "Direct Bank Transfer"
      },
      "eodReport": {
        "reportId": "EOD-20261130-002",
        "date": "2026-11-30",
        "site": "Warehouse Section B - Grade Slab",
        "weather": "Humid / 31°C",
        "tasks": [
          "Erection of 12mm waterproof plywood formwork for plinth tie beams Grid 4 to 9.",
          "Application of shuttering oil and leveling checking with auto-level instrument.",
          "Pre-pour checklist cleared with client QA/QC inspector."
        ],
        "manpower": {
          "total": 35,
          "carpenters": 12,
          "helpers": 18,
          "barBenders": 5
        },
        "materials": [
          { "item": "Waterproof Shuttering Ply (12mm)", "qty": 42, "unit": "sheets" },
          { "item": "Formwork Tie Rods & Clamps", "qty": 120, "unit": "sets" },
          { "item": "Shuttering Release Oil", "qty": 35, "unit": "litres" }
        ],
        "equipment": [
          { "equipment": "Mobile Tower Scaffolding", "hours": 8.0 }
        ],
        "safety": "All carpenters wore safety helmets, safety shoes, and gloves. Scaffolding tagged green.",
        "blockers": "None. Ready for M25 concrete casting tomorrow morning at 07:00 AM.",
        "status": "Submitted"
      }
    },
    {
      "id": "SUP-003",
      "name": "Vikram Singh Rathore",
      "role": "Masonry & Finishing In-charge",
      "site": "Prestige Tower B (Bengaluru)",
      "phone": "+91 97654 32109",
      "experience": "5 Years",
      "avatar": "assets/manager/supervisor.png",
      "status": "active",
      "baseMonthlySalary": 35000,
      "dailyWage": 1346,
      "otRate": 168,
      "activeSiteWorkforce": 28,
      "attendance": {
        "date": "2026-11-30",
        "checkIn": "08:35 AM",
        "checkOut": "05:45 PM",
        "status": "Late (35 mins)",
        "otHours": 0.5,
        "location": "12.9281° N, 77.6759° E (Tower B Lobby)",
        "workersPresent": 28
      },
      "salary": {
        "cycle": "November 2026",
        "workingDays": 26,
        "daysPresent": 23,
        "halfDays": 1,
        "daysAbsent": 2,
        "otHours": 8.0,
        "baseEarned": 31631,
        "otEarned": 1344,
        "advances": 3000,
        "deductions": 800,
        "netPayable": 29175,
        "status": "Approved",
        "paymentMode": "UPI Payout"
      },
      "eodReport": {
        "reportId": "EOD-20261129-003",
        "date": "2026-11-29",
        "site": "Prestige Tower B, Floors 4 to 6 Staircases",
        "weather": "Partly Cloudy / 26°C",
        "tasks": [
          "External balcony parapet wall plastering with waterproofing compound admixture.",
          "Staircase railing MS anchor baseplates grouting with non-shrink grout.",
          "Curing ponding test for floor 5 sunken slab toilets."
        ],
        "manpower": {
          "total": 28,
          "masons": 10,
          "helpers": 14,
          "welders": 4
        },
        "materials": [
          { "item": "Fosroc GP2 Non-Shrink Grout", "qty": 12, "unit": "bags" },
          { "item": "Integral Waterproofing Liquid", "qty": 20, "unit": "litres" },
          { "item": "River Sand (Washed)", "qty": 1.0, "unit": "brass" }
        ],
        "equipment": [
          { "equipment": "Portable Welding Machine (250A)", "hours": 5.5 }
        ],
        "safety": "Hot work permit issued for baseplate welding. Fire extinguisher placed on site.",
        "blockers": "Water pressure low on 6th floor line from 02:00 PM to 03:30 PM.",
        "status": "Approved"
      }
    },
    {
      "id": "SUP-004",
      "name": "Mohammed Farooq",
      "role": "MEP & Electrical Works Lead",
      "site": "Brigade Tech Zone (Bengaluru)",
      "phone": "+91 98451 23987",
      "experience": "7 Years",
      "avatar": "assets/manager/supervisor.png",
      "status": "active",
      "baseMonthlySalary": 40000,
      "dailyWage": 1538,
      "otRate": 192,
      "activeSiteWorkforce": 18,
      "attendance": {
        "date": "2026-11-30",
        "checkIn": "08:00 AM",
        "checkOut": "Active on site",
        "status": "On Duty (Inspection)",
        "otHours": 2.0,
        "location": "12.9845° N, 77.7291° E (Server Hall Grid C)",
        "workersPresent": 18
      },
      "salary": {
        "cycle": "November 2026",
        "workingDays": 26,
        "daysPresent": 26,
        "halfDays": 0,
        "daysAbsent": 0,
        "otHours": 20.0,
        "baseEarned": 40000,
        "otEarned": 3840,
        "advances": 0,
        "deductions": 1200,
        "netPayable": 42640,
        "status": "Disbursed",
        "paymentMode": "NEFT (SBI00049281)"
      },
      "eodReport": {
        "reportId": "EOD-20261130-004",
        "date": "2026-11-30",
        "site": "Brigade Tech Zone - 2nd Floor Data Center",
        "weather": "Indoor Air Conditioned / 24°C",
        "tasks": [
          "Installed 180 meters of perforated GI cable trays (300mm x 50mm) on ceiling trapeze hangers.",
          "Earthing strip interconnection using 25x3mm copper flats with exothermically welded joints.",
          "Insulation resistance (Megger) test conducted on primary feeder cables (Result: >1000 MΩ)."
        ],
        "manpower": {
          "total": 18,
          "electricians": 8,
          "helpers": 8,
          "safetySupervisor": 2
        },
        "materials": [
          { "item": "Perforated GI Cable Tray (300mm)", "qty": 60, "unit": "meters" },
          { "item": "Copper Earthing Strip (25x3mm)", "qty": 45, "unit": "meters" },
          { "item": "M10 Threaded Rods & Drop-in Anchors", "qty": 80, "unit": "sets" }
        ],
        "equipment": [
          { "equipment": "Scissor Lift (Electric)", "hours": 7.0 },
          { "equipment": "Digital Megger Tester", "hours": 3.0 }
        ],
        "safety": "Lockout/Tagout (LOTO) protocols strictly followed for sub-station switchgear.",
        "blockers": "None. Project is 2 days ahead of master schedule.",
        "status": "Approved"
      }
    },
    {
      "id": "SUP-005",
      "name": "Pradeep Jena",
      "role": "Rebar & Bar Bending In-charge",
      "site": "Infyle Logistics Park (Hyderabad)",
      "phone": "+91 99371 88234",
      "experience": "4 Years",
      "avatar": "assets/manager/supervisor.png",
      "status": "active",
      "baseMonthlySalary": 32000,
      "dailyWage": 1230,
      "otRate": 154,
      "activeSiteWorkforce": 22,
      "attendance": {
        "date": "2026-11-30",
        "checkIn": "08:00 AM",
        "checkOut": "01:00 PM",
        "status": "Half Day",
        "otHours": 0.0,
        "location": "17.3855° N, 78.4870° E (Rebar Yard)",
        "workersPresent": 22
      },
      "salary": {
        "cycle": "November 2026",
        "workingDays": 26,
        "daysPresent": 21,
        "halfDays": 2,
        "daysAbsent": 3,
        "otHours": 6.0,
        "baseEarned": 27060,
        "otEarned": 924,
        "advances": 6000,
        "deductions": 500,
        "netPayable": 21484,
        "status": "Pending Approval",
        "paymentMode": "Direct Bank Transfer"
      },
      "eodReport": {
        "reportId": "EOD-20261128-005",
        "date": "2026-11-28",
        "site": "Rebar Fabrication Yard - Block C Columns",
        "weather": "Dry / 32°C",
        "tasks": [
          "Cut and bend 4.2 metric tonnes of 20mm & 16mm TMT Fe550D rebar per Bar Bending Schedule (BBS).",
          "Prefabricated 16 column cage units (size: 450mm x 600mm, height: 4.8m).",
          "Tied stirrups with 8mm rings at 100mm c/c spacing using double annealed binding wire."
        ],
        "manpower": {
          "total": 22,
          "barBenders": 14,
          "helpers": 8
        },
        "materials": [
          { "item": "TMT Rebar Fe550D (20mm)", "qty": 2.4, "unit": "tonnes" },
          { "item": "TMT Rebar Fe550D (16mm)", "qty": 1.8, "unit": "tonnes" },
          { "item": "GI Binding Wire (18 Gauge)", "qty": 45, "unit": "kg" }
        ],
        "equipment": [
          { "equipment": "Automatic Rebar Bending Machine", "hours": 6.5 },
          { "equipment": "Rebar Cutting Machine", "hours": 5.0 }
        ],
        "safety": "Mandatory cut-resistant gloves & face shields worn during rebar shearing.",
        "blockers": "Bending machine motor belt replaced after minor wear; 20 min downtime.",
        "status": "Approved"
      }
    },
    {
      "id": "SUP-006",
      "name": "Dinesh Chandra Pal",
      "role": "Site Safety & Quality Inspector",
      "site": "Godrej Horizon High-Rise (Pune)",
      "phone": "+91 98230 45612",
      "experience": "9 Years",
      "avatar": "assets/manager/supervisor.png",
      "status": "on_leave",
      "baseMonthlySalary": 45000,
      "dailyWage": 1730,
      "otRate": 216,
      "activeSiteWorkforce": 0,
      "attendance": {
        "date": "2026-11-30",
        "checkIn": "—",
        "checkOut": "—",
        "status": "On Leave",
        "otHours": 0.0,
        "location": "Authorized Leave (Annual Leave)",
        "workersPresent": 0
      },
      "salary": {
        "cycle": "November 2026",
        "workingDays": 26,
        "daysPresent": 20,
        "halfDays": 0,
        "daysAbsent": 6,
        "otHours": 4.0,
        "baseEarned": 34600,
        "otEarned": 864,
        "advances": 2000,
        "deductions": 1500,
        "netPayable": 31964,
        "status": "Approved",
        "paymentMode": "NEFT (ICIC0002819)"
      },
      "eodReport": {
        "reportId": "EOD-20261126-006",
        "date": "2026-11-26",
        "site": "Godrej Horizon - Site-wide Safety Audit",
        "weather": "Moderate / 25°C",
        "tasks": [
          "Comprehensive safety audit conducted across all 14 active building floors and basement.",
          "Inspected 120 perimeter safety net anchors and safety harness lifeline ropes.",
          "Conducted testing of earthing resistance across all site electrical distribution boards."
        ],
        "manpower": {
          "total": 120,
          "auditedSupervisors": 6,
          "safetyStewards": 4
        },
        "materials": [
          { "item": "Caution / Danger Barricade Tape", "qty": 4, "unit": "rolls" },
          { "item": "Safety Signage Boards (IS 9457)", "qty": 18, "unit": "pieces" }
        ],
        "equipment": [
          { "equipment": "Digital Earth Resistance Tester", "hours": 4.0 }
        ],
        "safety": "Issued 2 safety improvement notices for missing toe-boards on 11th floor staging.",
        "blockers": "None. Both non-conformances resolved and verified within 2 hours.",
        "status": "Approved"
      }
    }
  ]
}
```

---

## 5. REST API Endpoints Specification

| Method | Endpoint | Description |
|---|---|---|
| `GET` | `/api/v1/company/supervisors` | Returns list of all supervisors assigned to company sites with live stats |
| `GET` | `/api/v1/company/supervisors/attendance?date=YYYY-MM-DD` | Returns daily muster attendance for all supervisors |
| `POST` | `/api/v1/company/supervisors/:id/attendance` | Check-in / check-out / manual attendance override |
| `GET` | `/api/v1/company/supervisors/payroll?month=YYYY-MM` | Returns monthly wage ledger, OT, advances, and net payable |
| `POST` | `/api/v1/company/supervisors/:id/approve-salary` | Approves and disburses monthly salary voucher |
| `GET` | `/api/v1/company/supervisors/eod-reports?siteId=...` | Returns list of daily progress reports with tasks & manpower |
| `POST` | `/api/v1/company/supervisors/eod-reports/:id/review` | Marks report as `Approved` or requests revision |

---

## 6. Turnkey Prompt for Claude / AI Code Generation

Copy and paste the prompt below into Claude to generate or extend the full Flutter module:

````markdown
You are an expert Flutter & Mobile Systems Engineer working on the INFYLE Construction Platform.

### Task:
Build the production-ready `SupervisorManagementScreen` in Flutter located at:
`lib/screens/company/supervisor_management_screen.dart`

### Capabilities Required:
1. **AppBar**: Clean white header with title "Supervisor Operations", subtitle "Attendance • Salary • EOD Reports", back navigation, and supervisor avatar icon (`assets/manager/supervisor.png`).
2. **Search & Multi-site Filter Toolbar**:
   - Live search input matching supervisor name, trade role, or project site.
   - Filter chips: `All Sites`, `Prestige Tower B`, `Infyle Logistics Park`, `Brigade Tech Zone`, `Godrej Horizon`.
3. **Tab 1 — Daily Attendance & Muster**:
   - Header summary card: On Site count, On Duty count, Leave/Half Day count, Total Active count.
   - Cards for each supervisor showing check-in/out times, on-site status badge (`Present`, `Late`, `On Duty`, `Half Day`, `On Leave`), site name, and total workers supervised under them.
4. **Tab 2 — Salary & Wage Payouts**:
   - Dark gradient card for current monthly cycle (November 2026 Payroll) with Total Payroll amount, average wage, and disbursed vouchers count.
   - Per-supervisor wage card displaying base daily rate, days present, OT hours, advance deductions, net payable amount in INR, and payout status (`Approved`, `Pending Approval`, `Disbursed`).
   - "View Slip" bottom sheet showing the detailed pay slip breakdown with an "Approve & Pay via Bank/UPI" action.
5. **Tab 3 — EOD (End of Day / DPR) Reports**:
   - Cards showing report date, status badge (`Approved`, `Submitted`), supervisor name, site location, summary of physical work executed, and total workforce count.
   - "View Full EOD" modal bottom sheet detailing tasks completed, materials consumed, equipment utilized, safety toolbox talks, site bottlenecks, and "Approve EOD" button.
6. **Design Standards**:
   - Use `AppColors.companyPrimary` (`#1565C0`), `AppColors.dark` (`#0F172A`), `AppColors.success` (`#10B981`), `AppColors.error` (`#EF4444`).
   - Clean rounded borders (`14px - 16px`), subtle shadows, readable typography, and complete error-handling with `Image.asset('assets/manager/supervisor.png')`.
   - Embed all 6 realistic dummy data records provided in the specification JSON.
````
