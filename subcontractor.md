# Subcontractor Complete API cURL Collection & Contract Specifications

This document defines all endpoints, cURL commands, exact request payloads, and expected JSON responses for the **Subcontractor** role on the platform. Share this with backend and frontend developers to align implementation.

---

## 1. Subcontractor Role Architecture & JWT Structure

### 1.1 Decoded JWT Token Payload (`role: "subcontractor"`)
When a subcontractor logs in or sets their password, the server issues a JWT signed with the following claims:

```json
{
  "sub": "7b8c2e91-4d1a-4c22-9df3-8f0a311b93de",
  "email": "subcontractor@tudoo.in",
  "phone": "9876543210",
  "role": "subcontractor",
  "employeeId": null,
  "policy": null,
  "verified": true,
  "blocked": false,
  "emailVerified": true,
  "phoneVerified": true,
  "ver": 1,
  "iat": 1795851000,
  "exp": 1796455800
}
```

### 1.2 Claims Breakdown
| Claim | Type | Description |
|---|---|---|
| `sub` | string (UUID) | Subcontractor user ID in `users` table. |
| `email` | string | Official login email. |
| `phone` | string | Contact phone number. |
| `role` | string | `"subcontractor"` (or `"contractor"` in backward-compatible endpoints). |
| `verified` | boolean | Verification status. If `false`, tender browsing is allowed but bidding (`POST /tenders/:id/applications`) returns `403 PROFILE_NOT_VERIFIED`. |
| `blocked` | boolean | `true` if account is suspended. |
| `emailVerified` | boolean | Set to `true` after Step 2 OTP verification. |
| `ver` | number | `tokenVersion` counter. Increments on password reset or remote logout. |

---

## Environment Variables for Testing
```bash
export BASE_URL="http://localhost:3000/api/v1"
export TOKEN="YOUR_SUBCONTRACTOR_ACCESS_TOKEN"
```

---

## 2. Authentication & Onboarding (3-Step OTP Signup)

### 2.1 Subcontractor Signup — Step 1: Send Email OTP
Sends a 6-digit confirmation OTP to the subcontractor's business email.

```bash
curl -X POST "$BASE_URL/auth/signup/subcontractor/send-otp" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Tudoo Civil Infra",
    "email": "subcontractor@tudoo.in",
    "phone": "9876543210",
    "role": "subcontractor"
  }'
```

#### Expected Response (`200 OK`)
```json
{
  "success": true,
  "message": "Verification OTP sent to your email address.",
  "data": {
    "email": "subcontractor@tudoo.in",
    "otpSent": true,
    "expiresInSeconds": 600
  }
}
```

---

### 2.2 Subcontractor Signup — Step 2: Verify OTP
Verifies the 6-digit OTP and returns a short-lived `signupToken`.

```bash
curl -X POST "$BASE_URL/auth/signup/subcontractor/verify-otp" \
  -H "Content-Type: application/json" \
  -d '{
    "email": "subcontractor@tudoo.in",
    "otp": "123456"
  }'
```

#### Expected Response (`200 OK`)
```json
{
  "success": true,
  "message": "Email verified successfully.",
  "data": {
    "signupToken": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.signup_flow_token_hash",
    "email": "subcontractor@tudoo.in",
    "emailVerified": true
  }
}
```

---

### 2.3 Subcontractor Signup — Step 3: Set Password
Validates strong password rules, provisions the user account, and returns authenticated session tokens.

```bash
curl -X POST "$BASE_URL/auth/signup/subcontractor/set-password" \
  -H "Content-Type: application/json" \
  -d '{
    "signupToken": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.signup_flow_token_hash",
    "password": "Password@123",
    "confirmPassword": "Password@123"
  }'
```

#### Expected Response (`200 OK`)
```json
{
  "success": true,
  "message": "Account created successfully. Please complete your profile.",
  "data": {
    "accessToken": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiI3YjhjMmU5MS00ZDFhLTRjMjItOWRmMy04ZjBhMzExYjkzZGUiLCJyb2xlIjoic3ViY29udHJhY3RvciJ9...",
    "refreshToken": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.refresh_token_string...",
    "user": {
      "id": "7b8c2e91-4d1a-4c22-9df3-8f0a311b93de",
      "name": "Tudoo Civil Infra",
      "email": "subcontractor@tudoo.in",
      "phone": "9876543210",
      "role": "subcontractor",
      "isVerified": false,
      "emailVerified": true,
      "profileCompleted": false
    },
    "nextStep": "subcontractor_profile"
  }
}
```

---

### 2.4 Subcontractor Login (Email & Password)
Authenticates an existing subcontractor.

```bash
curl -X POST "$BASE_URL/auth/login" \
  -H "Content-Type: application/json" \
  -d '{
    "method": "email",
    "email": "subcontractor@tudoo.in",
    "password": "Password@123"
  }'
```

#### Expected Response (`200 OK`)
```json
{
  "success": true,
  "data": {
    "accessToken": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
    "refreshToken": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
    "user": {
      "id": "7b8c2e91-4d1a-4c22-9df3-8f0a311b93de",
      "companyName": "Tudoo Civil Infra",
      "email": "subcontractor@tudoo.in",
      "phone": "9876543210",
      "role": "subcontractor",
      "isVerified": true,
      "isBlocked": false,
      "profileCompleted": true
    }
  }
}
```

---

### 2.5 Current Session Claims (`/auth/me`)
```bash
curl -X GET "$BASE_URL/auth/me" \
  -H "Authorization: Bearer $TOKEN"
```

#### Expected Response (`200 OK`)
```json
{
  "id": "7b8c2e91-4d1a-4c22-9df3-8f0a311b93de",
  "email": "subcontractor@tudoo.in",
  "phone": "9876543210",
  "role": "subcontractor",
  "isVerified": true,
  "isBlocked": false,
  "emailVerified": true
}
```

---

### 2.6 Refresh Access Token
```bash
curl -X POST "$BASE_URL/auth/refresh-token" \
  -H "Content-Type: application/json" \
  -d '{
    "refreshToken": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.refresh_token_string..."
  }'
```

#### Expected Response (`200 OK`)
```json
{
  "success": true,
  "data": {
    "accessToken": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.new_access_token..."
  }
}
```

---

## 3. Subcontractor Profile & Verification Management

### 3.1 Create Subcontractor Profile
Registers business credentials, trades, team capacity, and licenses.

```bash
curl -X POST "$BASE_URL/subcontractors" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "companyName": "Tudoo Civil Infra Works",
    "registrationNumber": "REG-2023-TN-8821",
    "gstNumber": "33AAAAA0000A1Z5",
    "panNumber": "ABCDE1234F",
    "contactEmail": "subcontractor@tudoo.in",
    "contactPhone": "9876543210",
    "alternatePhone": "9876543211",
    "businessType": "Civil Contractor",
    "yearEstablished": 2018,
    "teamSizeRange": "50-100",
    "address": "14/2 Industrial Estate, Guindy",
    "city": "Chennai",
    "state": "Tamil Nadu",
    "pincode": "600032",
    "specializations": ["Masonry", "Steel Fixing", "Concrete Shuttering", "Scaffolding"],
    "operationalAreas": ["Chennai", "Kanchipuram", "Chengalpattu"],
    "description": "Specialized in structural reinforced concrete, multi-story masonry, and site labor supply.",
    "documentUrls": [
      "https://storage.neon.tech/uploads/gst_certificate.pdf",
      "https://storage.neon.tech/uploads/pan_card.pdf"
    ]
  }'
```

#### Expected Response (`201 Created`)
```json
{
  "success": true,
  "message": "Contractor profile created successfully",
  "data": {
    "id": "c1f8a84b-76b9-4d64-9a74-f2a7147a4ef3",
    "userId": "7b8c2e91-4d1a-4c22-9df3-8f0a311b93de",
    "companyName": "Tudoo Civil Infra Works",
    "verificationStatus": "pending",
    "isVerified": false,
    "specializations": ["Masonry", "Steel Fixing", "Concrete Shuttering", "Scaffolding"],
    "city": "Chennai",
    "state": "Tamil Nadu",
    "createdAt": "2026-11-28T08:00:00.000Z",
    "updatedAt": "2026-11-28T08:00:00.000Z"
  }
}
```

---

### 3.2 Get Logged-In Subcontractor Profile
```bash
curl -X GET "$BASE_URL/subcontractors/my-profile" \
  -H "Authorization: Bearer $TOKEN"
```

#### Expected Response (`200 OK`)
```json
{
  "success": true,
  "data": {
    "id": "c1f8a84b-76b9-4d64-9a74-f2a7147a4ef3",
    "userId": "7b8c2e91-4d1a-4c22-9df3-8f0a311b93de",
    "companyName": "Tudoo Civil Infra Works",
    "registrationNumber": "REG-2023-TN-8821",
    "gstNumber": "33AAAAA0000A1Z5",
    "panNumber": "ABCDE1234F",
    "contactEmail": "subcontractor@tudoo.in",
    "contactPhone": "9876543210",
    "businessType": "Civil Contractor",
    "verificationStatus": "verified",
    "isVerified": true,
    "teamSizeRange": "50-100",
    "city": "Chennai",
    "state": "Tamil Nadu",
    "specializations": ["Masonry", "Steel Fixing", "Concrete Shuttering"],
    "operationalAreas": ["Chennai", "Kanchipuram"],
    "rating": 4.8,
    "completedProjectsCount": 14,
    "activeTendersCount": 2
  }
}
```

---

### 3.3 Update Subcontractor Profile
```bash
curl -X PATCH "$BASE_URL/subcontractors/c1f8a84b-76b9-4d64-9a74-f2a7147a4ef3" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "teamSizeRange": "100-250",
    "operationalAreas": ["Chennai", "Kanchipuram", "Coimbatore"],
    "description": "Expanded crew for large-scale residential towers and commercial structural shuttering."
  }'
```

#### Expected Response (`200 OK`)
```json
{
  "success": true,
  "message": "Contractor profile updated successfully",
  "data": {
    "id": "c1f8a84b-76b9-4d64-9a74-f2a7147a4ef3",
    "teamSizeRange": "100-250",
    "updatedAt": "2026-11-28T08:30:00.000Z"
  }
}
```

---

### 3.4 Upload Document / License File
Multipart file upload for verification or bid proposals.

```bash
curl -X POST "$BASE_URL/documents/upload" \
  -H "Authorization: Bearer $TOKEN" \
  -F "file=@/path/to/contractor_license.pdf" \
  -F "type=contractor_license"
```

#### Expected Response (`201 Created`)
```json
{
  "success": true,
  "data": {
    "url": "https://storage.neon.tech/uploads/contractor_license_98a72.pdf",
    "key": "contractor_license_98a72.pdf",
    "mimeType": "application/pdf",
    "sizeBytes": 245192
  }
}
```

---

## 4. Tender Feed & Discovery (Subcontractor Perspective)

> **Gating Rule:** The backend hides the full site street address and client company direct phone/email from the public feed. Only the city, state, and verified company name are visible prior to contract award.

### 4.1 Browse Open Tenders (Feed with Filters & Pagination)
```bash
curl -X GET "$BASE_URL/tenders?page=1&limit=10&city=Chennai&trade=Masonry&search=Highrise" \
  -H "Authorization: Bearer $TOKEN"
```

#### Expected Response (`200 OK`)
```json
{
  "success": true,
  "data": {
    "items": [
      {
        "id": "tnd_89a1c244-118b-4ef9-bb99-90d34190c422",
        "title": "Tower-B Structural Masonry & Blockwork",
        "description": "Supply of skilled mason gangs and helpers for 18 floors of AAC blockwork and internal plastering.",
        "site": {
          "name": "Olympia Sapphire Highrise Site",
          "city": "Chennai",
          "state": "Tamil Nadu",
          "address": null,
          "latitude": null,
          "longitude": null
        },
        "roles": [
          {
            "trade": "Mason",
            "workersRequired": 30,
            "wagePerDay": 950,
            "minExperienceYears": 3
          },
          {
            "trade": "Mason Helper",
            "workersRequired": 20,
            "wagePerDay": 650,
            "minExperienceYears": 1
          }
        ],
        "budgetMin": 1800000,
        "budgetMax": 2400000,
        "startDate": "2026-12-15T00:00:00.000Z",
        "endDate": "2027-04-15T00:00:00.000Z",
        "durationDays": 120,
        "applicationDeadline": "2026-12-05T18:00:00.000Z",
        "requiredDocuments": ["GST Certificate", "Safety Track Record", "Past Project Completion Certificate"],
        "company": {
          "id": "comp_12345",
          "name": "Olympia Infrastructure Ltd",
          "logoUrl": "https://storage.neon.tech/uploads/olympia_logo.png",
          "isVerified": true
        },
        "applicationCount": 4,
        "hasApplied": false,
        "status": "open",
        "createdAt": "2026-11-25T10:00:00.000Z"
      }
    ],
    "meta": {
      "total": 1,
      "page": 1,
      "limit": 10,
      "totalPages": 1
    }
  }
}
```

---

### 4.2 Get Tender Details by ID
```bash
curl -X GET "$BASE_URL/tenders/tnd_89a1c244-118b-4ef9-bb99-90d34190c422" \
  -H "Authorization: Bearer $TOKEN"
```

#### Expected Response (`200 OK`)
```json
{
  "success": true,
  "data": {
    "id": "tnd_89a1c244-118b-4ef9-bb99-90d34190c422",
    "title": "Tower-B Structural Masonry & Blockwork",
    "description": "Supply of skilled mason gangs and helpers for 18 floors of AAC blockwork and internal plastering. Scaffold access and electricity provided on-site.",
    "site": {
      "name": "Olympia Sapphire Highrise Site",
      "city": "Chennai",
      "state": "Tamil Nadu",
      "pincode": "600096",
      "address": null
    },
    "roles": [
      {
        "trade": "Mason",
        "workersRequired": 30,
        "wagePerDay": 950,
        "minExperienceYears": 3
      },
      {
        "trade": "Mason Helper",
        "workersRequired": 20,
        "wagePerDay": 650,
        "minExperienceYears": 1
      }
    ],
    "budgetMin": 1800000,
    "budgetMax": 2400000,
    "startDate": "2026-12-15T00:00:00.000Z",
    "endDate": "2027-04-15T00:00:00.000Z",
    "durationDays": 120,
    "applicationDeadline": "2026-12-05T18:00:00.000Z",
    "requiredDocuments": [
      "GST Certificate",
      "Safety Track Record",
      "Past Project Completion Certificate"
    ],
    "company": {
      "id": "comp_12345",
      "name": "Olympia Infrastructure Ltd",
      "logoUrl": "https://storage.neon.tech/uploads/olympia_logo.png",
      "isVerified": true
    },
    "applicationCount": 4,
    "hasApplied": false,
    "status": "open"
  }
}
```

---

## 5. Tender Applications & Bidding Flow

### 5.1 Submit Application / Bid for a Tender
Subcontractor submits a quote and worker commitment.

```bash
curl -X POST "$BASE_URL/tenders/tnd_89a1c244-118b-4ef9-bb99-90d34190c422/applications" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "quotedAmount": 2150000,
    "proposedDurationDays": 110,
    "workersAvailable": 50,
    "coverNote": "We have 35 certified AAC block masons and 20 helpers available immediately with experience on similar 20-story towers in OMR Chennai.",
    "documents": [
      {
        "name": "Tudoo_AAC_Masonry_Proposal.pdf",
        "url": "https://storage.neon.tech/uploads/proposal_8812.pdf",
        "type": "quotation"
      },
      {
        "name": "Previous_Tower_Completion_Cert.pdf",
        "url": "https://storage.neon.tech/uploads/completion_9921.pdf",
        "type": "track_record"
      }
    ]
  }'
```

#### Expected Response (`201 Created`)
```json
{
  "success": true,
  "message": "Tender application submitted successfully.",
  "data": {
    "id": "app_92384a12-881b-46e2-9b22-ee0147a21677",
    "tenderId": "tnd_89a1c244-118b-4ef9-bb99-90d34190c422",
    "subcontractorId": "c1f8a84b-76b9-4d64-9a74-f2a7147a4ef3",
    "quotedAmount": 2150000,
    "proposedDurationDays": 110,
    "workersAvailable": 50,
    "coverNote": "We have 35 certified AAC block masons...",
    "status": "pending",
    "submittedAt": "2026-11-28T09:00:00.000Z"
  }
}
```

#### Error Response: Profile Not Verified (`403 Forbidden`)
If subcontractor's profile has not been verified by admin:
```json
{
  "success": false,
  "code": "PROFILE_NOT_VERIFIED",
  "message": "Your subcontractor profile must be verified before submitting bids for tenders."
}
```

#### Error Response: Tender Closed (`400 Bad Request`)
```json
{
  "success": false,
  "code": "TENDER_CLOSED",
  "message": "The application deadline for this tender has passed."
}
```

---

### 5.2 List My Tender Applications
Returns all applications submitted by the logged-in subcontractor with statuses: `pending`, `shortlisted`, `awarded`, `rejected`, or `withdrawn`.

```bash
curl -X GET "$BASE_URL/tenders/applications/mine" \
  -H "Authorization: Bearer $TOKEN"
```

#### Expected Response (`200 OK`)
```json
{
  "success": true,
  "data": [
    {
      "id": "app_92384a12-881b-46e2-9b22-ee0147a21677",
      "tenderId": "tnd_89a1c244-118b-4ef9-bb99-90d34190c422",
      "tenderTitle": "Tower-B Structural Masonry & Blockwork",
      "companyName": "Olympia Infrastructure Ltd",
      "city": "Chennai",
      "quotedAmount": 2150000,
      "proposedDurationDays": 110,
      "workersAvailable": 50,
      "status": "shortlisted",
      "submittedAt": "2026-11-28T09:00:00.000Z"
    }
  ]
}
```

---

### 5.3 Withdraw Tender Application
Allows a subcontractor to withdraw a pending or shortlisted application before award.

```bash
curl -X POST "$BASE_URL/tenders/applications/app_92384a12-881b-46e2-9b22-ee0147a21677/withdraw" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "reason": "Crew reallocated to another project site."
  }'
```

#### Expected Response (`200 OK`)
```json
{
  "success": true,
  "message": "Application withdrawn successfully.",
  "data": {
    "id": "app_92384a12-881b-46e2-9b22-ee0147a21677",
    "status": "withdrawn",
    "withdrawnAt": "2026-11-28T09:30:00.000Z"
  }
}
```

---

## 6. Awarded Tenders & Project Site Unmasking (Post-Award)

> **Awarded State:** Once the client company awards the tender to this subcontractor (`status: "awarded"`), the backend **unmasks** the full street address, GPS pin, and client contact person credentials.

### 6.1 Get Awarded Tenders
```bash
curl -X GET "$BASE_URL/tenders/awarded/mine" \
  -H "Authorization: Bearer $TOKEN"
```

#### Expected Response (`200 OK`)
```json
{
  "success": true,
  "data": [
    {
      "id": "tnd_89a1c244-118b-4ef9-bb99-90d34190c422",
      "applicationId": "app_92384a12-881b-46e2-9b22-ee0147a21677",
      "title": "Tower-B Structural Masonry & Blockwork",
      "awardedAmount": 2150000,
      "startDate": "2026-12-15T00:00:00.000Z",
      "endDate": "2027-04-15T00:00:00.000Z",
      "status": "awarded",
      "site": {
        "name": "Olympia Sapphire Highrise Site",
        "address": "Plot 42, Rajiv Gandhi Salai (OMR), Navalur",
        "city": "Chennai",
        "state": "Tamil Nadu",
        "pincode": "600130",
        "latitude": 12.8432,
        "longitude": 80.2269
      },
      "company": {
        "id": "comp_12345",
        "name": "Olympia Infrastructure Ltd",
        "contactPerson": "Ramesh Sundaram (Senior Site PM)",
        "phone": "9840012345",
        "email": "ramesh.pm@olympiagroup.com"
      },
      "mobilizationRequired": {
        "masons": 30,
        "helpers": 20,
        "mobilizationDate": "2026-12-12T00:00:00.000Z"
      }
    }
  ]
}
```

---

## 7. Manpower Mobilization & Hiring for Awarded Tenders

When a tender is awarded, the subcontractor hires skilled tradesmen and laborers through the workforce portal.

### 7.1 Post Manpower Job Requirement (Linked to Tender)
```bash
curl -X POST "$BASE_URL/jobs" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "tenderId": "tnd_89a1c244-118b-4ef9-bb99-90d34190c422",
    "title": "AAC Block Masons Needed",
    "trade": "Mason",
    "description": "Urgent requirement of 25 AAC block masons for 18-floor tower site in Navalur. Daily meal allowance provided.",
    "vacancies": 25,
    "wagePerDay": 950,
    "wageType": "daily",
    "workLocation": "Navalur, OMR, Chennai",
    "city": "Chennai",
    "startDate": "2026-12-15T00:00:00.000Z",
    "durationMonths": 4,
    "foodProvided": true,
    "accommodationProvided": true
  }'
```

#### Expected Response (`201 Created`)
```json
{
  "success": true,
  "message": "Job requirement posted successfully.",
  "data": {
    "id": "job_331a9802-cc91-44aa-9911-3012984aa912",
    "tenderId": "tnd_89a1c244-118b-4ef9-bb99-90d34190c422",
    "title": "AAC Block Masons Needed",
    "vacancies": 25,
    "wagePerDay": 950,
    "status": "active",
    "applicantsCount": 0,
    "createdAt": "2026-11-28T10:00:00.000Z"
  }
}
```

---

### 7.2 Get Applications for Subcontractor's Job
```bash
curl -X GET "$BASE_URL/applications/job/job_331a9802-cc91-44aa-9911-3012984aa912?page=1&limit=20" \
  -H "Authorization: Bearer $TOKEN"
```

#### Expected Response (`200 OK`)
```json
{
  "success": true,
  "data": {
    "items": [
      {
        "id": "app_5561a011-8812-4aa1-901b-cce011421788",
        "jobId": "job_331a9802-cc91-44aa-9911-3012984aa912",
        "worker": {
          "id": "usr_99812",
          "fullName": "Murugan Selvam",
          "phone": "9876501234",
          "trade": "Mason",
          "experienceYears": 5,
          "city": "Chennai",
          "rating": 4.7,
          "isVerified": true
        },
        "status": "applied",
        "appliedAt": "2026-11-28T10:30:00.000Z"
      }
    ],
    "meta": {
      "total": 1,
      "page": 1,
      "limit": 20
    }
  }
}
```

---

### 7.3 Shortlist or Hire Worker
```bash
curl -X PATCH "$BASE_URL/applications/app_5561a011-8812-4aa1-901b-cce011421788/status" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "status": "hired",
    "joiningDate": "2026-12-15T08:00:00.000Z",
    "assignedSite": "Olympia Sapphire Highrise Site"
  }'
```

#### Expected Response (`200 OK`)
```json
{
  "success": true,
  "message": "Candidate status updated to hired.",
  "data": {
    "id": "app_5561a011-8812-4aa1-901b-cce011421788",
    "status": "hired",
    "updatedAt": "2026-11-28T11:00:00.000Z"
  }
}
```

---

## 8. Site Attendance & Daily Progress Reports

### 8.1 Mark Worker Attendance at Awarded Site
```bash
curl -X POST "$BASE_URL/attendance/check-in" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "tenderId": "tnd_89a1c244-118b-4ef9-bb99-90d34190c422",
    "workerId": "usr_99812",
    "date": "2026-12-15",
    "status": "present",
    "shift": "day",
    "wageDay": 950,
    "overtimeHours": 2
  }'
```

#### Expected Response (`200 OK`)
```json
{
  "success": true,
  "message": "Attendance recorded successfully.",
  "data": {
    "id": "att_88192a00-11ba-4491-bba1-89712a14bb66",
    "workerId": "usr_99812",
    "status": "present",
    "checkInTime": "2026-12-15T08:05:00.000Z",
    "calculatedWage": 1187.5
  }
}
```

---

### 8.2 Submit Daily Site Progress Report
```bash
curl -X POST "$BASE_URL/reports/daily-log" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "tenderId": "tnd_89a1c244-118b-4ef9-bb99-90d34190c422",
    "date": "2026-12-15",
    "masonsDeployed": 28,
    "helpersDeployed": 19,
    "tasksCompleted": "Completed 450 sq. meters of AAC blockwork on 4th floor Tower-B.",
    "issuesOrDelays": "None. Mortar supply received on time.",
    "photoUrls": [
      "https://storage.neon.tech/uploads/site_work_4th_floor_01.jpg"
    ]
  }'
```

#### Expected Response (`201 Created`)
```json
{
  "success": true,
  "message": "Daily progress report logged successfully.",
  "data": {
    "id": "rep_99820-11ac-4e99-8812-7721894aa123",
    "tenderId": "tnd_89a1c244-118b-4ef9-bb99-90d34190c422",
    "date": "2026-12-15",
    "masonsDeployed": 28,
    "helpersDeployed": 19,
    "status": "submitted",
    "createdAt": "2026-12-15T18:00:00.000Z"
  }
}
```

---

## 9. In-App Messaging & Notifications

### 9.1 List Conversations
Retrieves conversations between the subcontractor and client companies or job applicants.

```bash
curl -X GET "$BASE_URL/conversations" \
  -H "Authorization: Bearer $TOKEN"
```

#### Expected Response (`200 OK`)
```json
{
  "success": true,
  "data": [
    {
      "id": "conv_9901-11ba-4411-bba2-887192aa1123",
      "participantName": "Olympia Infrastructure Ltd",
      "participantRole": "company",
      "lastMessage": "Your AAC masonry bid has been shortlisted. Can we discuss mobilization timelines?",
      "lastMessageTimestamp": "2026-11-28T11:15:00.000Z",
      "unreadCount": 1
    }
  ]
}
```

---

### 9.2 Send Chat Message
```bash
curl -X POST "$BASE_URL/conversations/conv_9901-11ba-4411-bba2-887192aa1123/messages" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "content": "Yes, we are ready to mobilize 50 masons and helpers by December 12th."
  }'
```

#### Expected Response (`201 Created`)
```json
{
  "success": true,
  "data": {
    "id": "msg_88192a01-4412-99ab-c112-987162551aa2",
    "conversationId": "conv_9901-11ba-4411-bba2-887192aa1123",
    "senderId": "7b8c2e91-4d1a-4c22-9df3-8f0a311b93de",
    "content": "Yes, we are ready to mobilize 50 masons and helpers by December 12th.",
    "createdAt": "2026-11-28T11:20:00.000Z"
  }
}
```

---

### 9.3 Get Notifications
```bash
curl -X GET "$BASE_URL/notifications" \
  -H "Authorization: Bearer $TOKEN"
```

#### Expected Response (`200 OK`)
```json
{
  "success": true,
  "data": [
    {
      "id": "notif_001",
      "type": "TENDER_AWARDED",
      "title": "Tender Awarded!",
      "message": "Congratulations! Olympia Infrastructure has awarded you Tower-B Structural Masonry.",
      "referenceId": "tnd_89a1c244-118b-4ef9-bb99-90d34190c422",
      "isRead": false,
      "createdAt": "2026-11-28T11:00:00.000Z"
    },
    {
      "id": "notif_002",
      "type": "WORKER_APPLICATION",
      "title": "New Worker Application",
      "message": "Murugan Selvam applied for AAC Block Masons Needed.",
      "referenceId": "job_331a9802-cc91-44aa-9911-3012984aa912",
      "isRead": false,
      "createdAt": "2026-11-28T10:30:00.000Z"
    }
  ]
}
```

---

### 9.4 Mark Notification as Read
```bash
curl -X PATCH "$BASE_URL/notifications/notif_001/read" \
  -H "Authorization: Bearer $TOKEN"
```

#### Expected Response (`200 OK`)
```json
{
  "success": true,
  "message": "Notification marked as read."
}
```
