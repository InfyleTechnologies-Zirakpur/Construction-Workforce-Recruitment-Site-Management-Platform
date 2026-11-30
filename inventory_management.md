# Construction Inventory & Materials Management System Specification

## 1. Executive Summary

In the **INFYLE Construction Platform**, the **Inventory & Materials Management Feature** provides end-to-end tracking of physical construction supplies across all active project sites. It eliminates material wastage, tracks on-site consumption, enforces role-based approvals for requisitions, and automatically calculates real-time material expenses that feed into daily project cost and profitability reports.

The feature bridges **Site Operations (Site Engineers)** with **Procurement & Accounting (Contractors / Subcontractors / Admins)** through live stock tracking, invoice reconciliation, and built-in civil engineering calculators.

---

## 2. Core Architecture & Database Models

The system is built on an **Event-Sourced / Ledger-Based Inventory Model** where current stock is not an arbitrary number in a database row, but rather a mathematically verifiable balance derived from immutable transaction entries.

```mermaid
flowchart TD
    Admin([Admin / Procurement]) -->|Defines Catalog| Master[Master Materials Catalog]
    SiteEng([Site Engineer]) -->|Raises| Req[Material Request: pending]
    Contractor([Contractor / Subcontractor]) -->|Reviews & Approves| Req
    Vendor[(Suppliers / Vendors)] -->|Delivers Supplies| Purchase[Purchase Entry]
    Purchase --> Stock[(Site Inventory Stock)]
    Stock --> Issue[Material Issue to Site]
    Issue --> Consumption[Daily Site Consumption]
    Consumption --> CostEng[Daily Project Cost & Profit Engine]
    Stock --> Return[Return to Store / Supplier]
```

---

### 2.1 Master Material Catalog (`materials`)
Maintains the centralized catalogue of standard construction materials across the platform.

| Field | Type | Description | Example |
|---|---|---|---|
| `id` | UUID (PK) | Unique material ID | `b3f8...` |
| `name` | String | Material item name | `OPC 53 Grade Cement` |
| `unit` | String (50) | Measurement unit | `bag`, `kg`, `cft`, `m³`, `piece`, `tonne`, `litre` |
| `category` | String (100) | Classification category | `cement`, `sand`, `steel`, `aggregate`, `paint`, `bricks`, `tiles` |
| `defaultRate`| Decimal (12,2)| Base price per unit (INR) | `380.00` |
| `description`| Text | Technical specs / IS codes | `IS 12269 compliant high strength cement` |
| `isActive` | Boolean | Catalog visibility flag | `true` |
| `createdAt` | Timestamp | Created timestamp | `2026-11-30T...` |
| `updatedAt` | Timestamp | Updated timestamp | `2026-11-30T...` |

---

### 2.2 Material Transactions & Ledger (`material_transactions`)
Records every physical or requisition movement of a material on a specific site.

| Field | Type | Description |
|---|---|---|
| `id` | UUID (PK) | Transaction identifier |
| `siteId` | UUID (FK) | Target project site reference |
| `materialId` | UUID (FK) | Material catalogue item reference |
| `type` | Enum / String | Transaction type: `purchase`, `request`, `issue`, `consumption`, `return` |
| `date` | Date (`YYYY-MM-DD`) | Date of transaction / delivery / usage |
| `quantity` | Decimal (12,3) | Quantity transacted (3 decimal places for precision) |
| `rate` | Decimal (12,2) | Price per unit applied |
| `totalCost` | Decimal (12,2) | Auto-calculated: `quantity × rate` |
| `supplier` | String (200) | Vendor / supplier name (for purchases) |
| `referenceNumber` | String (100) | Invoice, Delivery Challan (DC), or PO number |
| `remarks` | Text | Location on site, specific pour, or notes |
| `requestStatus` | String (20) | Only for `type = 'request'`: `pending` → `approved` → `fulfilled` \| `rejected` |
| `createdById` | UUID (FK) | User who entered the transaction |
| `createdAt` | Timestamp | Record creation timestamp |

---

## 3. Stock Derivation & Business Rules

### 3.1 Stock Balance Formula
Instead of allowing manual edits to stock balances, stock on any site is derived on the fly:

$$\text{Current Stock Balance} = \sum(\text{Purchased} + \text{Issued}) - \sum(\text{Consumed} + \text{Returned})$$

* **`purchase`**: Materials procured, delivered, and received directly on site ($+\Delta$).
* **`issue`**: Materials transferred from a central store/warehouse to the site ($+\Delta$).
* **`consumption`**: Materials mixed, poured, laid, or installed in construction works ($-\Delta$).
* **`return`**: Excess or defective materials sent back to vendor or central depot ($-\Delta$).
* **`request`**: Requisition ticket raised from the field. It carries **zero stock weight** until approved and marked `fulfilled` (which triggers a `purchase` or `issue`).

### 3.2 Site Isolation & Multi-Tenancy Security
1. **Contractor / Subcontractor Access**: A contractor can only query or record materials on project sites belonging to their registered projects.
2. **Site Engineer Access**: A site engineer must have an active assignment (`site_engineer_assignments`) linked to that specific site. Unauthorized attempts return `403 Forbidden`.
3. **Server-Side Pricing Computation**: The client cannot tamper with `totalCost`. The backend calculates `totalCost = quantity × rate` to prevent accounting discrepancies.

---

## 4. Complete API Specifications & cURLs

Base URL: `http://localhost:3000/api/v1` (or your production VPS host)  
Headers: `Authorization: Bearer <JWT_TOKEN>`

### 4.1 Master Material Catalog Endpoints

#### A. List All Materials in Catalog
- **Method**: `GET /materials`
- **Roles**: `admin`, `contractor`, `subcontractor`, `site_engineer`
- **Query Params**: `page=1`, `limit=20`, `category=cement`

```bash
curl -X GET "$BASE_URL/materials?page=1&limit=20&category=cement" \
  -H "Authorization: Bearer $TOKEN"
```

##### Sample Response (`200 OK`)
```json
{
  "success": true,
  "data": {
    "data": [
      {
        "id": "7b8a1c20-4e31-4a11-8f2e-0a1294829101",
        "name": "Ultratech OPC 53 Grade",
        "unit": "bag",
        "category": "cement",
        "defaultRate": 385.00,
        "description": "50kg bag suitable for RCC works",
        "isActive": true
      }
    ],
    "total": 1,
    "page": 1,
    "limit": 20
  }
}
```

#### B. Create New Material (Admin)
- **Method**: `POST /materials`
- **Roles**: `admin`

```bash
curl -X POST "$BASE_URL/materials" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Tata Tiscon TMT Rebar 12mm",
    "unit": "tonne",
    "category": "steel",
    "defaultRate": 64500.00,
    "description": "Fe-550D grade high ductile earthquake resistant rebars"
  }'
```

---

### 4.2 Site Inventory & Transaction Endpoints

#### A. Record Material Movement (Purchase / Issue / Consumption / Return / Request)
- **Method**: `POST /sites/:siteId/materials`
- **Roles**: `admin`, `contractor`, `subcontractor`, `site_engineer`

##### Scenario 1: Record Purchase (Material Inward from Supplier)
```bash
curl -X POST "$BASE_URL/sites/0c634db8-1111-4444-9999-9876543210ab/materials" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "materialId": "7b8a1c20-4e31-4a11-8f2e-0a1294829101",
    "type": "purchase",
    "date": "2026-11-30",
    "quantity": 250,
    "rate": 380.00,
    "supplier": "Apex Building Supplies Ltd",
    "referenceNumber": "INV-2026-8812",
    "remarks": "Received at Tower A unloading bay in good condition"
  }'
```

##### Response (`201 Created`)
```json
{
  "success": true,
  "message": "Material transaction recorded",
  "data": {
    "id": "e4a2d1f9-90bc-47cd-9b6a-843817451234",
    "siteId": "0c634db8-1111-4444-9999-9876543210ab",
    "materialId": "7b8a1c20-4e31-4a11-8f2e-0a1294829101",
    "type": "purchase",
    "date": "2026-11-30",
    "quantity": 250,
    "rate": 380.00,
    "totalCost": 95000.00,
    "supplier": "Apex Building Supplies Ltd",
    "referenceNumber": "INV-2026-8812",
    "remarks": "Received at Tower A unloading bay in good condition",
    "requestStatus": null,
    "createdById": "7b8c2e91-4d1a-4c22-9df3-8f0a311b93de",
    "createdAt": "2026-11-30T11:30:00.000Z"
  }
}
```

##### Scenario 2: Record Daily Site Consumption (Outward to Work)
```bash
curl -X POST "$BASE_URL/sites/0c634db8-1111-4444-9999-9876543210ab/materials" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "materialId": "7b8a1c20-4e31-4a11-8f2e-0a1294829101",
    "type": "consumption",
    "date": "2026-11-30",
    "quantity": 60,
    "rate": 380.00,
    "remarks": "Used for 3rd Floor column casting (Grid C1-C6)"
  }'
```

##### Scenario 3: Raise Requisition Ticket from Site
```bash
curl -X POST "$BASE_URL/sites/0c634db8-1111-4444-9999-9876543210ab/materials" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "materialId": "7b8a1c20-4e31-4a11-8f2e-0a1294829101",
    "type": "request",
    "date": "2026-11-30",
    "quantity": 150,
    "rate": 380.00,
    "remarks": "Urgent requirement for upcoming slab casting on Thursday"
  }'
```

---

#### B. Get Real-Time Site Stock Balance
- **Method**: `GET /sites/:siteId/materials/stock`
- **Roles**: `admin`, `contractor`, `subcontractor`, `site_engineer`
- **Query Params**: `materialId` (optional filter)

```bash
curl -X GET "$BASE_URL/sites/0c634db8-1111-4444-9999-9876543210ab/materials/stock" \
  -H "Authorization: Bearer $TOKEN"
```

##### Sample Response (`200 OK`)
```json
{
  "success": true,
  "data": {
    "items": [
      {
        "materialId": "7b8a1c20-4e31-4a11-8f2e-0a1294829101",
        "materialName": "Ultratech OPC 53 Grade",
        "unit": "bag",
        "purchased": 500,
        "issued": 50,
        "consumed": 210,
        "returned": 10,
        "balance": 330,
        "totalCost": 190000.00
      },
      {
        "materialId": "91a84f32-72dc-4391-bb21-998877665544",
        "materialName": "Tata Tiscon TMT Rebar 12mm",
        "unit": "tonne",
        "purchased": 15.5,
        "issued": 0,
        "consumed": 6.2,
        "returned": 0,
        "balance": 9.3,
        "totalCost": 999750.00
      }
    ]
  }
}
```

---

#### C. List Material Transactions & Filter Audit
- **Method**: `GET /sites/:siteId/materials`
- **Query Filters**: `type` (`purchase`, `consumption`, etc.), `materialId`, `date`

```bash
curl -X GET "$BASE_URL/sites/0c634db8-1111-4444-9999-9876543210ab/materials?type=consumption&date=2026-11-30" \
  -H "Authorization: Bearer $TOKEN"
```

##### Sample Response (`200 OK`)
```json
{
  "success": true,
  "data": {
    "items": [
      {
        "id": "f5b3c2e1-8899-44aa-99bb-112233445566",
        "type": "consumption",
        "date": "2026-11-30",
        "quantity": 60,
        "rate": 380.00,
        "totalCost": 22800.00,
        "remarks": "Used for 3rd Floor column casting (Grid C1-C6)",
        "material": {
          "id": "7b8a1c20-4e31-4a11-8f2e-0a1294829101",
          "name": "Ultratech OPC 53 Grade",
          "unit": "bag"
        }
      }
    ],
    "summary": {
      "totalRecords": 1,
      "totalCost": 22800.00
    }
  }
}
```

---

#### D. Approve, Fulfill, or Reject Requisitions
- **Method**: `PATCH /materials/transactions/:id/status`
- **Roles**: `admin`, `contractor`, `subcontractor`

```bash
curl -X PATCH "$BASE_URL/materials/transactions/e4a2d1f9-90bc-47cd-9b6a-843817451234/status" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "requestStatus": "approved"
  }'
```

*Valid values*: `approved`, `fulfilled`, `rejected`

---

## 5. Ecosystem Synergy with Other Modules

The Inventory & Materials Management module is tightly coupled with three adjacent platform systems:

### 5.1 Civil Estimation Calculators (`/api/v1/calculators/*`)
Before raising requisitions or purchases, users can use the built-in engineering calculation engine to determine exact material requirements without manual error:
- **Concrete Mixes**: Mix grades (M5, M7.5, M10, M15, M20, M25), dry factor conversion ($1.54$), cement bags, river sand (cft/m³), coarse aggregate, and reinforcement steel ($80\text{ kg/m}^3$).
- **Masonry**: Standard modular bricks ($500\text{ bricks/m}^3$) and mortar volume.
- **Plastering**: Cement bags and sand with dry factor ($1.27$).
- **Tiles & Flooring**: Carpet area, tile dimensions, wastage margin ($5\%$), and tile adhesive ($4.5\text{ kg/m}^2$).
- **Paint**: Double-coat volume calculation based on coverage rates ($12\text{ m}^2/\text{L}$).

### 5.2 Daily Operational Reports & Financial Feeds
When site engineers submit the **Daily Site Report** (`daily_reports`):
$$\text{Total Daily Project Cost} = \text{Labour Cost} + \mathbf{Material\ Cost} + \text{Site Expenses} + \text{Other Costs}$$
$$\text{Estimated Daily Profit} = \text{Daily Revenue} - \text{Total Daily Project Cost}$$
The backend calls `materialsService.getSiteMaterialCost(siteId, date)` which sums all `purchase` and `consumption` transactions for that day.

### 5.3 Site Expenses & Invoice Attachments (`expenses`)
Physical invoices, delivery challans, and weighbridge slips uploaded alongside material transactions link into the cloud storage CDN for tax and payment audits.

---

## 6. Role-Based Access Control (RBAC) Matrix

| Action | Admin | Contractor / Subcontractor | Site Engineer | Worker |
|---|:---:|:---:|:---:|:---:|
| **Create / Update Master Catalog** | :white_check_mark: | :x: | :x: | :x: |
| **Browse Master Catalog** | :white_check_mark: | :white_check_mark: | :white_check_mark: | :x: |
| **View Site Stock Balance** | :white_check_mark: (All) | :white_check_mark: (Owned Sites) | :white_check_mark: (Assigned Sites) | :x: |
| **Record Material Delivery (Purchase)** | :white_check_mark: | :white_check_mark: | :white_check_mark: | :x: |
| **Record Daily Material Consumption** | :white_check_mark: | :white_check_mark: | :white_check_mark: | :x: |
| **Raise Material Requisition** | :white_check_mark: | :white_check_mark: | :white_check_mark: | :x: |
| **Approve / Reject Requisitions** | :white_check_mark: | :white_check_mark: | :x: | :x: |
| **Run Engineering Calculators** | :white_check_mark: | :white_check_mark: | :white_check_mark: | :white_check_mark: |
| **Audit Material Costs in Daily Reports**| :white_check_mark: | :white_check_mark: | :white_check_mark: | :x: |

---

## 7. Recommended Mobile UI Implementation (Flutter)

To expose this capability in the mobile application, the following screen flow is recommended:

```
[Site Management Hub]
   │
   ├── [Live Stock Balance Tab]
   │     ├── Total Material Value (₹ Summary)
   │     ├── Search & Filter by Category (Cement, Steel, Aggregates)
   │     └── Stock Balance Card (Current, Inward, Consumed, Low Stock Alert Badge)
   │
   ├── [Material Requisitions Tab]
   │     ├── Pending Requests
   │     ├── "Raise Request" Bottom Sheet (Material, Qty, Date Needed, Reason)
   │     └── Contractor Approval Action (Approve / Reject)
   │
   ├── [Inward Material Entry (Goods Receipt Note - GRN)]
   │     ├── Vendor / Supplier Picker
   │     ├── Quantity Received + Invoice Number
   │     └── Camera Photo of Delivery Challan (Upload)
   │
   └── [Daily Consumption Entry]
         ├── Select Pour / Task Location
         └── Record Bags / Tonnes Consumed Today
```
