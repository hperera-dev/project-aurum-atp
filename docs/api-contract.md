# Project Aurum — Week 1 API Contract

## 2. Locked Shared Enum Constants (Must Match SQL, Python, TypeScript & Dart)

- **Roles (`OrganisationMember.role` / User Role):** `CUSTOMER`, `SALES_STAFF`, `MANAGER`, `ADMIN`
- **Provenance (`JewelleryItem.provenance_type`):** `RETAILER_VERIFIED`, `OWNER_REPORTED`
- **Tier Type (`PhysicalCode.tier_type`):** `TIER_1_DIGITAL`, `TIER_2_LASER`
- **Item Status (`JewelleryItem.status`):** `IN_STOCK`, `PENDING_HANDOVER`, `ACTIVE_OWNED`, `PENDING_TRANSFER_HOLD`, `REPORTED_STOLEN`, `RETIRED_MELTED`
- **Physical Code Status (`PhysicalCode.status`):** `ACTIVE`, `WORN_REVOKED`, `REPLACED`
- **Audit Event Types (`AuditEvent.event_type`):** `REGISTERED`, `SOLD`, `WEIGHT_AUDITED`, `CODE_REPLACED`, `UNAUTHORIZED_SCAN_BLOCKED`, `ORG_VERIFIED`, `RETIRED_MELTED`
- **Handover Modes (`SaleTransaction.handover_mode`):** `LIVE_APP`, `CLAIM_LATER_OTP`, `OFFLINE_BUYER`, `REVERSE_RETURN`
- **Visual Fingerprint Vector Dimension (`JewelleryItem.visual_fingerprint_vector`):** `vector(768)` (Locked for `facebook/dinov2-base`)

---

## 3. Week 1 Endpoints (Dec 18 – Dec 24)

### 3.1 Admin — Verify Retailer Organisation (Owner: Senuthi)

`PATCH /api/v1/admin/orgs/{org_id}/verify` | Auth: `ADMIN`

**Request:**

```json
{
  "is_verified": true,
  "ngja_license_no": "NGJA-COL-4410"
}
```

**Response (200 OK):**

```json
{
  "org_id": "550e8400-e29b-41d4-a716-446655440000",
  "org_name": "Vogue Jewellers Pvt Ltd",
  "ngja_license_no": "NGJA-COL-4410",
  "is_verified": true,
  "verified_at": "2026-12-21T08:00:00Z"
}
```

---

### 3.2 Customer — Profile & Zero-Knowledge Vault Setup (Owner: Kajendran)

`POST /api/v1/auth/profile` | Auth: `CUSTOMER` (Zero home street address accepted or stored!)

**Request:**

```json
{ "email": "kavindi@example.com", "phone_number": "+94771234567", "display_name": "Kavindi Ranasinghe" }
```

**Response (200 OK):**

```json
{ "user_id": "uuid", "email": "kavindi@example.com", "phone_number": "+94771234567", "role": "CUSTOMER" }
```

`POST /api/v1/auth/vault-setup` | Auth: `CUSTOMER`

**Request:**

```json
{
  "nic_sha256_hash": "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855",
  "encrypted_vault_dek": "base64-encoded-aes-gcm-wrapped-key",
  "recovery_key_hash": "8f434346648f6b96df89dda901c5176b10a6d83961dd3c1ac88b59b2dc327aa4"
}
```

**Response (200 OK):**

```json
{ "user_id": "uuid", "vault_initialized": true }
```

---

### 3.3 Retailer — Back-Office Registration & Blind Stock List (Owner: Hiruka — R03 & R01)

`POST /api/v1/items` | Auth: `SALES_STAFF` or `MANAGER` (Header: `Idempotency-Key`)

**Request:**

```json
{
  "issuer_branch_id": "uuid",
  "stock_sku": "#BG-9981",
  "category": "Bangle",
  "fineness": 916,
  "gross_weight_g": "15.000",
  "net_gold_weight_g": "12.450",
  "tier_type": "TIER_2_LASER",
  "studio_photo_path": "org_uuid/items/bg-9981.jpg"
}
```

**Rules:** Reject (`422 INVALID_WEIGHT_RANGE`) if `net_gold_weight_g > gross_weight_g` or `<= 0`. Reject (`409 DUPLICATE_SKU`) if `stock_sku` already exists in the same `org_id`. Writes `REGISTERED` to SHA-256 `AuditEvent`.

**Response (201 Created):**

```json
{
  "asset_uuid": "AU-000452",
  "issuer_org_id": "uuid",
  "issuer_branch_id": "uuid",
  "stock_sku": "#BG-9981",
  "physical_code_token": "AUR-BLIND-9F4A2C8E",
  "tier_type": "TIER_2_LASER",
  "status": "IN_STOCK",
  "created_at": "2026-12-21T09:15:00Z"
}
```

`GET /api/v1/items/shop` | Auth: `SALES_STAFF` or `MANAGER` (Powers Blind Dashboard R01)

**Query Params (Optional):** `?status=IN_STOCK&limit=50&offset=0`

**Hard Security Rule:** NEVER return `current_owner_id`, customer name, customer phone, rupee price, or invoice URLs!

**Response (200 OK):**

```json
{
  "kpi": {
    "in_stock_count": 12,
    "handovers_accepted_today": 3,
    "pending_buyer_count": 1
  },
  "items": [
    {
      "asset_uuid": "AU-000452",
      "stock_sku": "#BG-9981",
      "category": "Bangle",
      "fineness": 916,
      "gross_weight_g": "15.000",
      "net_gold_weight_g": "12.450",
      "status": "IN_STOCK",
      "created_at": "2026-12-21T09:15:00Z"
    }
  ]
}
```

---

### 3.4 Security — Zero-Knowledge Scan Lookup (Owner: Kajendran — R05 State A)

`POST /api/v1/scan/lookup` | Auth: Optional (Public / Competing Shop / Issuing Org / Owner)

**Request:**

```json
{ "code_token": "AUR-BLIND-9F4A2C8E" }
```

If Unauthenticated OR Competing Shop (different `org_id`) OR Token Does Not Exist:
- Writes `UNAUTHORIZED_SCAN_BLOCKED` to `AuditEvent` (if token matches an existing asset).
- ALWAYS returns identical `403 Forbidden` (RFC 9457 — zero existence oracle!):

```json
{
  "type": "https://aurum.lk/errors/access-denied",
  "title": "Access Denied",
  "status": 403,
  "detail": "You do not have permission to view or verify this identifier.",
  "error_code": "SCAN_ACCESS_DENIED"
}
```

If Issuing Organisation (`org_id` matches) OR Current Owner:
- **Response (200 OK):** Returns permitted `JewelleryItem` record (respecting `is_customer_present_locked` on documents).

---

### 3.5 Customer — Multi-Retailer Vault & Private Notes (Owner: Inuthi — C02 & C03)

`GET /api/v1/vault/items` | Auth: `CUSTOMER`

**Query Params (Optional):** `?provenance_type=RETAILER_VERIFIED`

**Response (200 OK):**

```json
{
  "rate_date": "2026-12-21",
  "daily_cbsl_24k_gram_lkr": "34050.75",
  "daily_cbsl_22k_gram_lkr": "31213.25",
  "total_net_gold_g": "28.850",
  "live_metal_value_lkr": "900502.26",
  "valuation_disclaimer": "Indicative metal value based on daily CBSL reference rate (excludes making charges and gemstones).",
  "items": [
    {
      "asset_uuid": "AU-000452",
      "issuer_org_name": "Vogue Jewellers Pvt Ltd",
      "issuer_branch_name": "Colombo 03",
      "stock_sku": "#BG-9981",
      "provenance_type": "RETAILER_VERIFIED",
      "category": "Bangle",
      "fineness": 916,
      "gross_weight_g": "15.000",
      "net_gold_weight_g": "12.450",
      "status": "ACTIVE_OWNED",
      "private_note": "Gift from Amma - Dec 2026",
      "studio_photo_url": null
    }
  ]
}
```

`PATCH /api/v1/vault/items/{asset_uuid}/notes` | Auth: `CUSTOMER` (Owner only; strictly invisible to retailers!)

**Request:**

```json
{ "private_note": "Kept in BOC Kollupitiya locker" }
```

**Response (200 OK):**

```json
{ "asset_uuid": "AU-000452", "private_note": "Kept in BOC Kollupitiya locker", "updated_at": "2026-12-21T10:00:00Z" }
```

---

### 3.6 Audit — SHA-256 Hash-Chain Verification (Owner: Abhisheak)

`GET /api/v1/audit/{asset_uuid}/verify-chain` | Auth: Current Owner, Issuing Org, or `ADMIN`

**Response (200 OK):**

```json
{
  "asset_uuid": "AU-000452",
  "events_checked": 3,
  "chain_valid": true,
  "latest_hash": "a94a8fe5ccb19ba61c4c0873d391e987982fbbd3...",
  "verified_at": "2026-12-21T10:05:00Z"
}
```

---

## 4. Week 2 Preview Contract (So Abhisheak’s 001 Tables Match Handover & Docs Day 1!)

- **`POST /api/v1/handovers/initiate`** (Owner: Hiruka — R02): `{ "asset_uuids": ["AU-000452"], "batch_invoice_ref": "#VG-2026-0421", "buyer_phone_bound": "+94771234567", "handover_mode": "LIVE_APP", "invoice_doc_id": "uuid" }` → returns `{ "transaction_id", "counter_pin": "4829", "expires_at" }`.
- **`POST /api/v1/handovers/{transaction_id}/respond`** (Owner: Hiruka — C04): `{ "action": "ACCEPT", "counter_pin": "4829" }` → atomic commit sets `status = ACTIVE_OWNED` and `AssetDocument.is_customer_present_locked = TRUE`.
- **`POST /api/v1/documents/upload` & `GET /api/v1/documents/{doc_id}/signed-url`** (Owner: Kajendran): Returns 60-second signed URL for AES-256 private bucket only when caller is Owner or issuing shop with active 15-min C06 session.
