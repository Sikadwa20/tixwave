# TixWave 30-day improvement roadmap

**Goal:** make TixWave easier to discover, safer to transact on, and simpler for promoters to manage. Work in priority order; security and payment correctness take precedence over visual polish.

## Repository snapshot reviewed

Reviewed the public site URL, `Sikadwa20/tixwave` default branch, homepage/event/admin/promoter/scanner/ticket pages, README, and the checked-in checkout/webhook/validation Edge Functions.

- The homepage already has a strong visual identity, responsive event discovery, text/city/date filters, category chips, and promoter entry points.
- The event page already has event details, ticket types, quantity selection, and Stripe Checkout handoff.
- Promoters can connect payments, submit events for review, upload posters, and view approved event links. This is not yet a full post-publication seller dashboard for editing/pause/quantity/sales/payout status.
- Checkout source describes database-backed inventory reservations and webhook fulfilment. Keep the Stripe integration in test mode until end-to-end tests pass.
- The README refers to a safety migration, test suite, build script, and several Edge Functions that are not present in the checked-in recursive repository tree. Reconcile the documentation and deployment inventory before relying on those steps.
- The live domain could not be independently loaded in this review environment; observations are from the current repository source, not a live browser test.

## P0 — resolve before real ticket sales or door scanning

### 1. Secure ticket validation
Current `validate-ticket` source accepts a ticket ID and an optional scanner PIN, but does not verify the incoming Supabase bearer token, does not check the selected `event_id`, and uses the service-role key to read/update tickets. The scanner UI sends a bearer token and event ID, but the function does not enforce either. If the PIN secret is absent, the endpoint can be called without staff authentication; if it is set, the current scanner does not send the PIN.

**Required fix**
- Require a valid Authorization bearer token and verify it with Supabase Auth.
- Require `event_id`; allow only platform admins or staff assigned to that exact event.
- Confirm the ticket belongs to the selected event and a paid order.
- Perform a conditional atomic update (`used=false`) and return already-used on a race.
- Return minimal attendee data to gate staff; do not expose buyer email unless operationally necessary.
- Add negative tests for unauthenticated, wrong-event, unassigned staff, unpaid ticket, and concurrent double scans.

Until this is deployed and tested, disable public scanning and do not use real tickets at a live event.

### 2. Reconcile source, migrations and deployment
- Confirm the deployed Supabase migration history and compare it with the README.
- Restore/commit the migration and test/build files that the README references, or correct the README to match what is actually deployed.
- Inventory all deployed Edge Functions and their exact commit/version; the checked-in tree currently shows checkout, webhook, and validation only.
- Verify production RLS and Storage policies independently; never apply the historical `supabase-schema.sql` prototype to production.
- Confirm Stripe is in test mode, webhook signatures are configured, and no secret keys are committed.

## Days 1–7 — Homepage and discovery

**Deliverables**
- Keep the current warm, clean design direction; avoid another full visual redesign.
- Add reliable search over event name, venue, city, and description.
- Make category filters match the category values used by promoter submissions and the database.
- Add event-card price-from and clear sold-out/low-inventory states only when derived from real ticket inventory.
- Ensure the date filter and event date display use consistent timezone/date-only handling.
- Improve empty/loading/error states and mobile search layout.
- Add event detail links with meaningful metadata for sharing (title, image, date, venue).

**Acceptance checks**
- Search, city, category, and date filters combine correctly.
- Expired and inactive events never appear.
- Mobile at 320px wide has no horizontal overflow.
- No demo records appear in public discovery.

## Days 8–14 — Ticket listing flow and promoter dashboard

**Buyer listing flow**
- Show ticket type, remaining availability, per-ticket price, fees, total, and refund terms before redirecting to Stripe.
- Validate quantity against current inventory on the server; do not rely on the browser's quantity dropdown.
- Add clear sold-out and checkout-expired recovery states.

**Promoter dashboard**
- Add a “My events” area with submission status (draft/submitted/approved/rejected), event link, and sales summary.
- Allow safe editing of approved event details and poster; edits affecting ticket price or inventory should be audited.
- Allow pause/unpublish without deleting historical orders.
- Show tickets sold, gross sales, platform fee, estimated promoter balance, payout status, and refund/dispute holds.
- Keep approval and payout release controls admin-only.

**Acceptance checks**
- Promoters can see only their own submissions/events.
- Editing an event never changes existing paid order prices.
- Pausing an event prevents new checkout while preserving purchased tickets.

## Days 15–21 — Checkout, ticket delivery and verification

- Review reservation expiry/release and webhook idempotency across success, expiration, async payment, refund, and dispute.
- Confirm amount/currency/order/session metadata on fulfilment.
- Ensure a paid order creates exactly the purchased quantity of tickets, once.
- Use private ticket assets or authenticated ticket pages; avoid exposing ticket QR codes in public URLs.
- Make QR payloads opaque and non-guessable; keep server-side validation authoritative.
- Implement the secured staff/event-scoped scanner described in P0.
- Add resend-ticket and delivery-failure recovery without issuing duplicate tickets.

**Acceptance checks**
- Parallel checkout attempts cannot oversell the final ticket.
- Replayed webhooks do not duplicate tickets or emails.
- First scan succeeds; second scan and simultaneous duplicate scans fail.
- Wrong event and unassigned staff scans fail server-side.
- Refund/dispute blocks promoter transfer until reviewed.

## Days 22–30 — QA, trust, launch readiness

- Run automated tests and a complete Stripe test purchase → email → My Tickets → scan → refund flow.
- Test desktop, iPhone Safari, Android Chrome, keyboard navigation, reduced motion, and slow/network-failure states.
- Add monitoring for webhook failures, pending orders, ticket-email failures, inventory anomalies, and payout reconciliation.
- Publish accurate marketplace terms, promoter terms, privacy notice, refund/cancellation policy, company/contact details, and fee disclosure; obtain appropriate Portugal/EU legal review before launch.
- Add trust cues only when operationally true: verified promoter, payment protection, ticket verification status, and support response commitments.
- Track funnel metrics: event view → ticket selection → checkout start → paid order; promoter submission → approval → first sale.

**Launch gate**
Do not remove the testing-preview/limited-launch messaging or enable live payments until the P0 checks, test purchase, webhook recovery, staff scan, refund, and legal/operator disclosures are all verified.

## First implementation sequence

1. Fix and test `validate-ticket` authorization/event scoping.
2. Reconcile missing migrations/functions/tests/build instructions with deployed Supabase.
3. Add a minimal promoter “My events” dashboard.
4. Improve ticket price/availability/fee clarity on event page.
5. Add homepage search/category/date tests and polish discovery based on real data.

**Definition of done:** secure checkout and admission, no overselling or duplicate ticket issuance, promoters can manage their own events, and buyers can understand the total price and access their tickets without support.
