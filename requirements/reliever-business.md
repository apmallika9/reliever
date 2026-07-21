# Reliever Business — Requirements

Mobile app for **shop owners and managers** who need verified replacement staff on short notice.

**Related docs:** [Product vision](./req.txt) · [Reliever Worker requirements](./reliever-worker.md) · [Architecture](../docs/ARCHITECTURE.md)

---

## 1. Purpose

Reliever Business lets local retailers post shift requests, review matched workers, confirm assignments, track attendance, and pay — without calling contacts or managing fragmented WhatsApp groups.

**Positioning:** On-demand staffing for local businesses — not permanent hiring.

**Tagline (internal):** *Get a verified replacement worker in minutes.*

---

## 2. Target users

| Persona | Description |
|---------|-------------|
| **Shop owner** | Owns one or more stores; posts shifts and approves workers |
| **Store manager** | Delegated staff who posts shifts and manages day-to-day staffing on behalf of the owner |

**Initial pilot focus:** One locality, one category (e.g. grocery stores in Whitefield).

**Paying customer:** Business only. Workers use Reliever Worker for free.

---

## 3. Problems we solve

- Employee calls in sick, no-shows, or quits without notice
- Hours lost calling friends, nearby shops, or past employees
- No verification, ratings, or attendance record when hiring ad hoc
- Revenue loss when critical roles (cashier, billing, delivery) are unfilled

---

## 4. Core user flows

### 4.1 Post a shift

Owner specifies:

- Role / headcount (e.g. 1 Sales Assistant)
- Shop type (Grocery, Pharmacy, Bakery, etc.)
- Gender preference (if applicable to shop type and work)
- Date and time window (e.g. 9 AM – 7 PM)
- Experience / skills (e.g. billing preferred)
- Pay (e.g. ₹900/day) — **owner sets pay; no worker bidding**
- Location (shop address / area)
- Optional: **Emergency / Urgent** — need someone within 30–60 minutes

Action: **Post Job**

### 4.2 Receive matched workers

After posting, the platform matches workers by distance, category, skills, availability, and ratings.

Owner receives **top matched workers** (e.g. top 3), not a blind first-accept assignment.

Each candidate shows:

- Name (or display identity)
- Star rating
- Completed shift count
- Distance / ETA context
- Accept/interest status from worker side

Owner **selects** the worker to assign.

### 4.3 Manage active shift

- View assignment status (posted → matched → assigned → in progress → completed)
- **Live tracking** — worker en route (when supported)
- **QR code attendance** — check-in / check-out at shop
- Contact worker via in-app channel (no phone number exposed until policy allows)
- Cancel or request replacement if worker no-shows

### 4.4 Pay and reconcile

- Pay worker shift amount through platform (digital payment)
- Pay platform fee (per successful shift or subscription)
- View **invoices** and shift payment history
- **Repeat yesterday's worker** — rebook a trusted worker quickly

### 4.5 Emergency mode

Owner marks request as **Urgent**:

- Notifies only available workers nearby
- Highlights job with optional higher payout
- Countdown timer until shift start
- Premium placement for urgent staffing (revenue lever)

---

## 5. Functional requirements

### 5.1 Authentication and onboarding

| ID | Requirement | Phase |
|----|-------------|-------|
| B-AUTH-01 | Register / sign in (phone OTP or email) | MVP |
| B-AUTH-02 | Business profile: owner name, contact | MVP |
| B-AUTH-03 | Shop profile: name, type, address, geo location | MVP |
| B-AUTH-04 | Support multiple shops under one business account | V1+ |
| B-AUTH-05 | Manager role with limited permissions | V1+ |

### 5.2 Shop and preferences

| ID | Requirement | Phase |
|----|-------------|-------|
| B-SHOP-01 | Shop types: Grocery, Pharmacy, Bakery, Restaurant, Salon, Retail, Warehouse, etc. | MVP |
| B-SHOP-02 | Default location and service radius awareness | MVP |
| B-SHOP-03 | Preferred worker criteria saved for repeat posting | V1 |

### 5.3 Shift posting

| ID | Requirement | Phase |
|----|-------------|-------|
| B-JOB-01 | Create shift with role, date, time, pay, skills, gender preference | MVP |
| B-JOB-02 | One-tap job posting from minimal form | MVP |
| B-JOB-03 | Repeat previous shift / repeat yesterday's worker | V1 |
| B-JOB-04 | Emergency / urgent flag with countdown | V1 |
| B-JOB-05 | Increase pay if no worker accepts within configurable window (e.g. 15 min) | V1 |
| B-JOB-06 | Draft and duplicate past shifts | V1+ |
| B-JOB-07 | No bidding — workers only accept or decline at posted rate | MVP |

### 5.4 Matching and assignment

| ID | Requirement | Phase |
|----|-------------|-------|
| B-MATCH-01 | Show ranked list of interested matched workers | MVP |
| B-MATCH-02 | Display rating, completed shifts, distance per candidate | MVP |
| B-MATCH-03 | Owner confirms final assignment (not first-accept-wins) | MVP |
| B-MATCH-04 | Verified workers only in candidate list | MVP |
| B-MATCH-05 | Notify owner when new candidates express interest | MVP |
| B-MATCH-06 | Auto-escalate or widen radius if no match within timeout | V1 |

### 5.5 Shift lifecycle and attendance

| ID | Requirement | Phase |
|----|-------------|-------|
| B-SHIFT-01 | Shift statuses: Posted, Matching, Assigned, En route, Checked in, Completed, Cancelled | MVP |
| B-SHIFT-02 | QR code check-in / check-out | V1 |
| B-SHIFT-03 | Live map tracking — worker on the way | V1 |
| B-SHIFT-04 | Owner can mark no-show and trigger re-match | V1 |
| B-SHIFT-05 | Replacement guarantee workflow if assigned worker cancels | V2+ |

### 5.6 Workers and trust

| ID | Requirement | Phase |
|----|-------------|-------|
| B-TRUST-01 | View worker profile: ratings, shift history, verification badge | MVP |
| B-TRUST-02 | Rate worker after shift completion | MVP |
| B-TRUST-03 | Block or preference-list workers for future shifts | V1 |
| B-TRUST-04 | View reliability indicators (completion rate, cancellations) | V1 |

### 5.7 Payments and billing

| ID | Requirement | Phase |
|----|-------------|-------|
| B-PAY-01 | Pay worker shift amount digitally on completion | V1 |
| B-PAY-02 | Platform fee: ₹49–₹99 per successful shift **or** monthly subscription (₹999–₹2,999) | V1 |
| B-PAY-03 | View invoices and payment history | V1 |
| B-PAY-04 | Subscription management (plan, renewal, usage) | V1+ |
| B-PAY-05 | Premium fee for urgent / emergency shifts | V1+ |

### 5.8 Notifications

| ID | Requirement | Phase |
|----|-------------|-------|
| B-NOTIF-01 | Push: new worker interested in shift | MVP |
| B-NOTIF-02 | Push: worker assigned / en route / checked in | MVP |
| B-NOTIF-03 | Push: shift completed — prompt to rate and pay | V1 |
| B-NOTIF-04 | Push: no match / suggest increase pay | V1 |
| B-NOTIF-05 | SMS fallback for critical urgent shifts | V2+ |

### 5.9 History and reporting

| ID | Requirement | Phase |
|----|-------------|-------|
| B-HIST-01 | List past and upcoming shifts | MVP |
| B-HIST-02 | Filter by status, date, shop | V1 |
| B-HIST-03 | Export shift / invoice summary for accounting | V2+ |

---

## 6. Non-functional requirements

| ID | Requirement |
|----|-------------|
| B-NFR-01 | Posting a shift must complete in under 60 seconds for a returning user |
| B-NFR-02 | Match notifications to owner within seconds of worker interest |
| B-NFR-03 | App usable on mid-range Android devices (primary market) |
| B-NFR-04 | Offline-tolerant UI with clear error states; core flows require connectivity |
| B-NFR-05 | Role-based access: owner vs manager |
| B-NFR-06 | Audit trail for assignment, attendance, and payment events |

---

## 7. Revenue model (business app)

| Model | Detail |
|-------|--------|
| Per shift | ₹49–₹99 per successfully completed shift |
| Subscription | ₹999–₹2,999/month for unlimited staffing requests |
| Premium | Higher fee or subscription tier for emergency / urgent placement |

Workers are **not** charged platform fees.

---

## 8. Retention — why owners stay on-platform

Design features to reduce off-platform bypass:

- Verified worker history and ratings
- Digital attendance and payment records
- Easy rebooking of trusted workers
- Replacement support if worker cancels
- Invoices and compliance-friendly records

---

## 9. Out of scope (Business app)

| Item | Notes |
|------|--------|
| Worker job discovery feed | Reliever Worker app |
| Worker availability toggle | Reliever Worker app |
| Worker earnings and payouts UI | Reliever Worker app |
| Permanent / full-time hiring | Different product positioning |
| Worker bidding on shifts | Rejected for v1 |
| City-wide launch at start | Hyper-local pilot first |

---

## 10. Phasing summary

| Phase | Business app scope |
|-------|-------------------|
| **0 — Validation** | WhatsApp + forms; no app |
| **1 — MVP** | Auth, shop profile, post shift, view matches, assign, basic history, rate worker |
| **2 — V1** | QR attendance, live tracking, payments, invoices, emergency mode, increase pay, subscriptions |
| **3 — Scale** | Multi-shop, managers, analytics, replacement guarantee, integrations |

---

## 11. Success metrics

| Metric | Example target (pilot) |
|--------|------------------------|
| Active shops posting shifts | 25+ in pilot locality |
| Shifts posted per week | Trending up week over week |
| Time to assignment | Median under 30 minutes for urgent shifts |
| Shift completion rate | > 85% |
| Repeat usage | Owners posting 2+ shifts without manual ops support |
| Revenue | Shops paying ₹99/shift or subscribed |

---

## 12. Open questions

- Manager permissions model (who can pay, who can assign)?
- Minimum notice period for non-urgent shifts?
- Cancellation policy and fees for owner-initiated cancel?
- Insurance or payment protection — partner and scope?
