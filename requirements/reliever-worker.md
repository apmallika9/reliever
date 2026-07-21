# Reliever Worker — Requirements

Mobile app for **shift workers** who want nearby, same-day work at local shops — with clear pay, fast notifications, and trusted ratings.

**Related docs:** [Product vision](./req.txt) · [Reliever Business requirements](./reliever-business.md) · [Architecture](../docs/ARCHITECTURE.md)

---

## 1. Purpose

Reliever Worker connects verified workers to last-minute shift openings at grocery stores, pharmacies, bakeries, and similar local businesses. Workers receive relevant job alerts, accept or decline at the posted rate, navigate to the shop, complete the shift, and get paid.

**Positioning:** Real-time shift marketplace — not a permanent job portal.

**Workers use the platform for free** to maximize supply.

---

## 2. Target users

| Persona | Description |
|---------|-------------|
| **Shift worker** | Seeks flexible, local, same-day or short-notice work |
| **Part-time / gig worker** | Supplements income with recurring shifts in preferred categories |
| **Substitute specialist** | Experienced in billing, pharmacy assist, bakery, delivery, etc. |

**Initial pilot focus:** Workers within ~5 km of pilot locality, registered for pilot category (e.g. grocery).

---

## 3. Problems we solve

- Fragmented WhatsApp groups with slow, unstructured responses
- No visibility into fair, upfront pay or shop reputation
- No single place for availability, earnings, and shift history
- Unreliable informal arrangements without ratings or verification

---

## 4. Core user flows

### 4.1 Onboard and set preferences

Worker registers and sets:

- Skills and experience (e.g. billing, inventory, delivery)
- **Preferred shop categories** (Grocery, Pharmacy, Bakery, etc.)
- Gender (for matching where shop type requires)
- Home / current location for distance matching
- **Availability status** — available now, available today, unavailable
- Verification documents (phase-dependent)

### 4.2 Receive job notifications

When a matching shift is posted, worker gets a push notification (SMS fallback later if needed).

Notification shows essentials:

- Shop type (e.g. Grocery Store)
- Pay (e.g. ₹900/day)
- Distance (e.g. 2 km)
- Time window (e.g. 9 AM – 7 PM)
- Urgent badge and countdown if emergency shift

Only workers matching **distance, category, skills, availability, and ratings** receive the alert.

### 4.3 Accept or decline

Worker reviews job detail and chooses:

- **Accept** — expresses interest; owner sees worker in ranked candidate list
- **Decline / Ignore** — no further action

**No bidding in v1** — pay is fixed by owner. Worker accepts or declines only.

### 4.4 Assignment confirmation

If owner selects the worker:

- Worker receives confirmation notification
- Shift appears in **My Shifts** (upcoming)
- Navigation opens to shop location

Until owner confirms, shift remains tentative from worker perspective.

### 4.5 Complete shift

- Navigate to shop (maps integration)
- **QR code check-in** at arrival
- **QR code check-out** at end
- Shift marked completed
- Rate shop / owner (optional mutual rating)

### 4.6 Earnings

- View earnings per shift and running totals
- **Weekly payouts** to bank / UPI (when payments enabled)
- History of completed shifts with pay and dates

---

## 5. Functional requirements

### 5.1 Authentication and onboarding

| ID | Requirement | Phase |
|----|-------------|-------|
| W-AUTH-01 | Register / sign in (phone OTP) | MVP |
| W-AUTH-02 | Profile: name, photo, contact | MVP |
| W-AUTH-03 | Skills and experience tags | MVP |
| W-AUTH-04 | Preferred shop categories (multi-select) | MVP |
| W-AUTH-05 | Gender for matching rules | MVP |
| W-AUTH-06 | Identity / work verification (ID, references) | V1 |
| W-AUTH-07 | Verification badge visible to owners after approval | V1 |

### 5.2 Availability and location

| ID | Requirement | Phase |
|----|-------------|-------|
| W-AVAIL-01 | Availability toggle: Available / Unavailable | MVP |
| W-AVAIL-02 | "Available now" for emergency shift matching | V1 |
| W-AVAIL-03 | Set default work radius (e.g. within 5 km) | MVP |
| W-AVAIL-04 | Background location for en-route tracking (with consent) | V1 |
| W-AVAIL-05 | Schedule availability by day / time window | V1+ |

### 5.3 Job discovery and notifications

| ID | Requirement | Phase |
|----|-------------|-------|
| W-JOB-01 | Push notification for new matching shifts | MVP |
| W-JOB-02 | Job detail: shop type, pay, distance, time, skills, urgency | MVP |
| W-JOB-03 | **Jobs near you** browse list (in addition to push) | V1 |
| W-JOB-04 | Filter browse list by category, distance, pay | V1 |
| W-JOB-05 | Emergency jobs highlighted with countdown and boosted pay | V1 |
| W-JOB-06 | Only receive jobs matching registered categories and skills | MVP |

### 5.4 Accept and decline

| ID | Requirement | Phase |
|----|-------------|-------|
| W-ACCEPT-01 | One-tap accept | MVP |
| W-ACCEPT-02 | Decline / ignore without penalty (tracked for analytics only in v1) | MVP |
| W-ACCEPT-03 | Withdraw interest before owner assigns | MVP |
| W-ACCEPT-04 | No bidding — cannot counter-offer pay in v1 | MVP |
| W-ACCEPT-05 | Accept limit / concurrent pending accepts policy (TBD) | V1 |

### 5.5 Assignment and shifts

| ID | Requirement | Phase |
|----|-------------|-------|
| W-SHIFT-01 | My Shifts: upcoming, in progress, completed, cancelled | MVP |
| W-SHIFT-02 | Assignment confirmation notification from owner | MVP |
| W-SHIFT-03 | Shift status: Interested → Assigned → En route → Checked in → Completed | MVP |
| W-SHIFT-04 | Cancel with reason; cancellation affects reliability score | V1 |
| W-SHIFT-05 | Owner contact via in-app messaging (masked) | V1 |

### 5.6 Navigation and attendance

| ID | Requirement | Phase |
|----|-------------|-------|
| W-NAV-01 | Open directions to shop (Google Maps / Mapbox) | MVP |
| W-NAV-02 | Share en-route status with owner | V1 |
| W-ATT-01 | Scan shop QR for check-in | V1 |
| W-ATT-02 | Scan shop QR for check-out | V1 |
| W-ATT-03 | Manual check-in fallback with owner approval | V2+ |

### 5.7 Ratings and trust

| ID | Requirement | Phase |
|----|-------------|-------|
| W-RATE-01 | View own rating and completed shift count | MVP |
| W-RATE-02 | Rate shop / owner after shift | MVP |
| W-RATE-03 | View shop rating before accepting | V1 |
| W-RATE-04 | Reliability score based on completion and cancellation history | V1 |

### 5.8 Earnings and payouts

| ID | Requirement | Phase |
|----|-------------|-------|
| W-PAY-01 | View posted pay before accept | MVP |
| W-PAY-02 | Earnings history per shift | V1 |
| W-PAY-03 | Weekly payout to bank / UPI | V1 |
| W-PAY-04 | Payout status: pending, processing, paid | V1 |
| W-PAY-05 | No platform fee charged to worker | MVP |

### 5.9 Notifications

| ID | Requirement | Phase |
|----|-------------|-------|
| W-NOTIF-01 | Push: new matching job | MVP |
| W-NOTIF-02 | Push: owner selected you — shift confirmed | MVP |
| W-NOTIF-03 | Push: shift starting soon reminder | V1 |
| W-NOTIF-04 | Push: payout processed | V1 |
| W-NOTIF-05 | Push: pay increased on open job you viewed | V1 |

---

## 6. Non-functional requirements

| ID | Requirement |
|----|-------------|
| W-NFR-01 | Job notification delivery within seconds of post (urgent shifts critical) |
| W-NFR-02 | Accept flow completable in under 10 seconds from notification |
| W-NFR-03 | App usable on mid-range Android devices; low data usage where possible |
| W-NFR-04 | Background push reliable on Android (FCM); iOS APNs when supported |
| W-NFR-05 | Location permissions clearly explained; tracking only when en route |
| W-NFR-06 | Worker data privacy — phone not exposed to owner until policy allows |

---

## 7. Matching rules (worker side)

Worker receives a job notification only when **all** applicable criteria match:

| Criterion | Rule |
|-----------|------|
| Distance | Within configured radius (default ~5 km) |
| Shop category | In worker's registered preferred categories |
| Skills | Meets posted experience requirements |
| Availability | Available (or "available now" for urgent) |
| Gender | Matches preference when specified |
| Verification | Verified-only jobs require approved worker status |
| Rating | Minimum rating threshold if owner enables filter (V1+) |

---

## 8. Long-term vision (worker app)

Browse-first experience — open app and see live nearby shifts:

```
Jobs Available Near You

🍞 Bakery      ₹850   1.2 km
💊 Pharmacy    ₹1200  3 km
🥦 Grocery     ₹900   800 m
☕ Coffee Shop  ₹1000  2 km
```

One-tap accept from list — similar to driver/rider marketplace apps.

---

## 9. Out of scope (Worker app)

| Item | Notes |
|------|--------|
| Posting shifts | Reliever Business app |
| Selecting among workers | Reliever Business app |
| Invoicing shops | Reliever Business app |
| Bidding / counter-offers | Rejected for v1 |
| Permanent job listings | Different product positioning |
| Cross-city job alerts at launch | Hyper-local pilot first |

---

## 10. Phasing summary

| Phase | Worker app scope |
|-------|------------------|
| **0 — Validation** | WhatsApp groups + forms; manual matching |
| **1 — MVP** | Auth, profile, categories, availability, push jobs, accept/decline, my shifts, basic rating |
| **2 — V1** | Job browse feed, QR attendance, navigation, en-route, verification, earnings, weekly payout |
| **3 — Scale** | Scheduled availability, advanced reliability, in-app chat, multi-category expansion |

**Note:** In pilot, Worker app may ship **slightly before** Business app to build supply ([ADR 0008](../docs/adr/0008-rollout-phasing-strategy.md)).

---

## 11. Success metrics

| Metric | Example target (pilot) |
|--------|------------------------|
| Registered workers in locality | 150+ |
| Workers with availability on weekly | > 40% of registered |
| Median time to accept urgent shift | Under 5 minutes |
| Shift completion rate | > 90% of assigned |
| Worker repeat rate | Workers completing 3+ shifts |
| App retention | Workers returning after first completed shift |

---

## 12. Open questions

- Penalty for worker no-show after assignment?
- Maximum concurrent accepted-but-unassigned interests?
- Minimum rating to remain on platform?
- Document verification requirements per shop type (e.g. pharmacy)?
- Tipping or bonus pay from owner outside posted rate?
