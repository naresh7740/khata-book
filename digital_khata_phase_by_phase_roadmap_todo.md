# Digital Khata App — Phase-by-Phase Implementation Roadmap & TODO Checklist

**Document type:** Development execution plan  
**Version:** 1.0  
**Date:** 3 December 2026  
**Project:** Digital Khata / Small Business Management App  
**Status:** Ready for project planning

> This roadmap is designed to be used alongside `digital_khata_business_app_feature_blueprint.md`. The blueprint defines what the product may include; this document defines the order in which to design, build, test, and release it. Complete and verify each phase before moving to the next.

---

# 1. How to use this roadmap

## Task status convention

Update each checkbox as work progresses:

- `[ ]` Not started
- `[~]` In progress
- `[x]` Completed
- `[!]` Blocked / needs a decision

Do not mark a task complete merely because code was written. Mark it complete only after its acceptance criteria and tests pass.

## Definition of Done (applies to every feature)

A feature is complete only when:
- [ ] Requirements and expected behaviour are documented.
- [ ] UI states are designed: loading, empty, success, validation error, network error.
- [ ] Backend authorization and validation are implemented where applicable.
- [ ] Unit and integration tests pass.
- [ ] Offline and retry behaviour are tested where relevant.
- [ ] Accessibility and language strings are reviewed.
- [ ] Logs and error handling are in place without exposing sensitive data.
- [ ] A reviewer has checked the change.
- [ ] The feature works in the staging build.
- [ ] Relevant documentation is updated.

---

# 2. Recommended build order at a glance

| Phase | Name | Main result | Priority |
|---|---|---|---|
| 0 | Product decisions & discovery | Approved scope and decisions | Critical |
| 1 | UX/UI and architecture | Screen designs and technical foundation | Critical |
| 2 | Project setup & environments | Running app, backend, database, CI | Critical |
| 3 | Authentication & business setup | User can securely create a business | Critical |
| 4 | Customer and supplier management | Business contacts are manageable | Critical |
| 5 | Core ledger engine | Correct udhar, jama, and balances | Critical |
| 6 | Ledger screens and statements | Shopkeeper can use and share Khata | Critical |
| 7 | Offline mode and synchronization | Safe use with weak/no internet | Critical |
| 8 | Dashboard, search, and basic reports | Business overview and findability | High |
| 9 | Billing and receipts | Create, share, and track bills | High |
| 10 | Product catalogue and inventory | Products and stock movements | High |
| 11 | Purchases and expenses | Track supplier purchases and costs | Medium |
| 12 | Staff and multi-device access | Team access with permissions | Medium |
| 13 | Reminders and messaging | Payment reminders through configured channels | Medium |
| 14 | Payment-provider integration | Verified digital payment collection | Later |
| 15 | Subscription and monetization | Plans, billing, and entitlements | Later |
| 16 | Advanced reports and integrations | Expanded business platform | Later |
| 17 | Security, QA, beta, and launch | Production-ready release | Critical gate |

**Suggested strategy:** Build Phases 0–8 as the first usable MVP. Add billing and inventory after the ledger is stable. Payment processing and subscriptions should come later because they add external dependencies, operational costs, and compliance work.

---

# 3. Phase 0 — Product decisions and discovery

**Goal:** Remove major uncertainties before development.

## TODO

### Product scope
- [ ] Confirm the target user: small shopkeeper, retailer, wholesaler, service provider, or a mix.
- [ ] Select the first 2–3 business categories to validate.
- [ ] Decide the initial platform: Android-first, Android + iOS, or web-first.
- [ ] Decide whether the first release is for one business per login or multiple businesses.
- [ ] Confirm MVP scope: customer, supplier, udhar, jama, ledger, statement, and basic dashboard.
- [ ] Move billing, stock, UPI, loan offers, and advanced accounting into later phases unless a validated need requires them sooner.
- [ ] Decide initial languages: Hindi, English, and Gujarati are a practical starting set.
- [ ] Choose a temporary project name and reserve final naming for a separate brand review.

### User research
- [ ] Interview at least 5 shopkeepers.
- [ ] Observe how they currently write customer credit and payments.
- [ ] Ask how they correct a wrong entry.
- [ ] Ask how they handle partial payments.
- [ ] Ask how they share balances with customers.
- [ ] Ask what happens when the phone has no internet.
- [ ] List the most common daily actions.
- [ ] Validate terminology in Hindi and Gujarati.

### Product decisions record
- [ ] Write down the decisions and their reasons.
- [ ] Record open questions and who will decide them.
- [ ] Approve the MVP feature list.
- [ ] Freeze the first milestone scope.

## Deliverables
- Product scope document.
- MVP feature list.
- User interview notes.
- Decision log.
- Prioritized backlog.

## Exit criteria
- [ ] MVP scope is agreed.
- [ ] Platform and initial languages are chosen.
- [ ] Core ledger workflows are understood.
- [ ] No unresolved decision blocks architecture.

---

# 4. Phase 1 — UX/UI design and technical architecture

**Goal:** Design the main user journeys and agree on how the system will work.

## TODO — UX/UI
- [ ] Create a simple design system: colours, typography, spacing, buttons, fields, cards, and icons.
- [ ] Design splash and onboarding screens.
- [ ] Design mobile number and OTP screens.
- [ ] Design create-business flow.
- [ ] Design home dashboard.
- [ ] Design customer list and customer detail.
- [ ] Design supplier list and supplier detail.
- [ ] Design Add Udhar form.
- [ ] Design Receive Payment / Jama form.
- [ ] Design transaction history.
- [ ] Design customer statement.
- [ ] Design search and filters.
- [ ] Design empty, loading, offline, sync-pending, and error states.
- [ ] Review designs with 2–3 target users.
- [ ] Test the main flows on a small Android screen.

## TODO — Architecture
- [ ] Choose mobile framework.
- [ ] Choose backend framework.
- [ ] Choose relational database.
- [ ] Define API conventions and versioning.
- [ ] Define user, business, and business-member relationships.
- [ ] Define tenant isolation: every business-owned record must be scoped to its business.
- [ ] Define money representation (integer paise or precise decimal; never floating-point).
- [ ] Define transaction sign convention and balance rules.
- [ ] Define transaction immutability and correction/reversal approach.
- [ ] Define unique IDs and idempotency strategy.
- [ ] Define offline sync strategy.
- [ ] Define file and attachment storage.
- [ ] Define authentication/session strategy.
- [ ] Define audit logging.
- [ ] Create a simple architecture diagram.
- [ ] Review security and backup design.

## Deliverables
- Approved wireframes and clickable prototype.
- Design system.
- Architecture diagram.
- Initial data model.
- API contract draft.

## Exit criteria
- [ ] A new user can understand the main app navigation from the prototype.
- [ ] Udhar and jama workflows are approved.
- [ ] Ledger balance rules are documented.
- [ ] Architecture and stack are approved.

---

# 5. Phase 2 — Project setup and development foundation

**Goal:** Create a reproducible development environment before implementing business features.

## TODO — Repositories and environments
- [ ] Create source-code repository.
- [ ] Add README with setup instructions.
- [ ] Add `.gitignore` and environment-variable examples.
- [ ] Never commit real passwords, API keys, signing keys, or production credentials.
- [ ] Create development environment.
- [ ] Create staging environment.
- [ ] Plan production environment.
- [ ] Configure separate environment settings.
- [ ] Set up code formatting and linting.
- [ ] Set up automated build and test pipeline.
- [ ] Set up dependency update process.

## TODO — Backend foundation
- [ ] Create backend project structure.
- [ ] Add health-check endpoint.
- [ ] Connect database.
- [ ] Add database migrations.
- [ ] Add request validation.
- [ ] Add standard API error format.
- [ ] Add structured logs with sensitive data redacted.
- [ ] Add rate-limit foundation.
- [ ] Add API documentation generation.
- [ ] Add automated backend test command.

## TODO — App foundation
- [ ] Create mobile app project.
- [ ] Configure app ID/package name.
- [ ] Configure app icon and splash placeholder.
- [ ] Add navigation framework.
- [ ] Add reusable buttons, fields, cards, dialogs, and loading indicators.
- [ ] Add network-state detection.
- [ ] Add local database foundation.
- [ ] Add secure token storage.
- [ ] Add language/resource-file structure.
- [ ] Add crash reporting in a privacy-conscious way.
- [ ] Produce a test build and install it on a real Android phone.

## Deliverables
- App starts on a real device.
- Backend starts in development.
- Database migrations run.
- Automated tests run.
- Staging build can be produced.

## Exit criteria
- [ ] A new developer can follow the README and run the project.
- [ ] Development and staging are separated.
- [ ] No secrets are stored in source control.
- [ ] A basic app-to-backend request succeeds.

---

# 6. Phase 3 — Authentication and business setup

**Goal:** A user can securely sign in and create a business workspace.

## TODO — Authentication
- [ ] Build mobile-number entry screen.
- [ ] Integrate an OTP provider or development-only OTP mock.
- [ ] Add OTP expiry and resend cooldown.
- [ ] Add request rate limits and abuse protection.
- [ ] Verify OTP on the server.
- [ ] Create secure access and refresh session flow.
- [ ] Add logout.
- [ ] Add session expiry handling.
- [ ] Add account recovery/support path.
- [ ] Do not log OTPs or authentication secrets.

## TODO — Business setup
- [ ] Create business profile form.
- [ ] Add business name and owner name.
- [ ] Add business category.
- [ ] Add phone and optional email.
- [ ] Add address and PIN code fields.
- [ ] Add preferred language.
- [ ] Add optional GST registration details.
- [ ] Add business logo upload (optional).
- [ ] Save business settings.
- [ ] Add owner membership and role.
- [ ] Add business switcher only if multiple businesses are in MVP.
- [ ] Add terms and privacy consent records.

## Tests
- [ ] Valid OTP signs in.
- [ ] Invalid/expired OTP is rejected.
- [ ] Repeated OTP requests are rate-limited.
- [ ] User cannot access another user's business.
- [ ] Business creation is not duplicated on retry.
- [ ] Logout invalidates the session as designed.

## Exit criteria
- [ ] A new user can sign in and create one business.
- [ ] Business data is protected by server-side authorization.
- [ ] User can sign out and sign back in.

---

# 7. Phase 4 — Customer and supplier management

**Goal:** The owner can maintain the people and businesses connected to the ledger.

## TODO — Customers
- [ ] Create customer database model and migration.
- [ ] Add customer API endpoints.
- [ ] Build add-customer screen.
- [ ] Build edit-customer screen.
- [ ] Build customer list.
- [ ] Add search by name and phone.
- [ ] Add customer detail screen.
- [ ] Add optional address, notes, and tags.
- [ ] Add archive/unarchive.
- [ ] Prevent accidental duplicate creation where practical.
- [ ] Add contact import only after permission explanation and consent.
- [ ] Add customer list export if in MVP.

## TODO — Suppliers
- [ ] Create supplier model and migration.
- [ ] Add supplier API endpoints.
- [ ] Build supplier list.
- [ ] Build add/edit supplier screens.
- [ ] Build supplier detail screen.
- [ ] Add search and archive.
- [ ] Add optional GSTIN and address.

## Tests
- [ ] Create, view, edit, search, and archive customer.
- [ ] Create, view, edit, search, and archive supplier.
- [ ] Validate required fields.
- [ ] Verify business data isolation.
- [ ] Verify archived records remain available to historical transactions.

## Exit criteria
- [ ] Owner can manage customers and suppliers.
- [ ] Customer/supplier IDs are stable and unique.
- [ ] Archived records do not break historical ledger records.

---

# 8. Phase 5 — Core ledger engine (highest-priority phase)

**Goal:** Implement a correct, auditable financial ledger before building advanced screens.

> Do not rush this phase. A visually polished app with incorrect balances is not safe to launch.

## TODO — Ledger design and rules
- [ ] Finalize the balance sign convention.
- [ ] Define how opening balances are represented.
- [ ] Define transaction types and allowed transitions.
- [ ] Define which transaction types increase/decrease customer balance.
- [ ] Define which transaction types increase/decrease supplier payable.
- [ ] Define partial-payment allocation rules.
- [ ] Define advance-payment handling.
- [ ] Define correction and reversal rules.
- [ ] Define date/time and timezone handling.
- [ ] Define rounding rules for money.

## TODO — Backend ledger engine
- [ ] Create ledger account model.
- [ ] Create transaction model.
- [ ] Create transaction migration and indexes.
- [ ] Create transaction posting service.
- [ ] Create customer credit transaction endpoint.
- [ ] Create customer payment-received endpoint.
- [ ] Create supplier purchase/payable endpoint.
- [ ] Create supplier payment endpoint.
- [ ] Create opening-balance workflow.
- [ ] Calculate running balances consistently.
- [ ] Add server-side amount validation.
- [ ] Add idempotency keys to financial write endpoints.
- [ ] Add audit event for every posted transaction.
- [ ] Add reversal/adjustment workflow.
- [ ] Prevent ordinary deletion of posted financial transactions.
- [ ] Add transaction list and detail endpoints.
- [ ] Add account statement endpoint.

## TODO — Ledger screens
- [ ] Add Add Udhar form.
- [ ] Add Receive Payment / Jama form.
- [ ] Add supplier payment form.
- [ ] Add opening-balance flow.
- [ ] Show current balance clearly.
- [ ] Show transaction type, amount, date, and note.
- [ ] Show running balance after each transaction.
- [ ] Show empty and error states.
- [ ] Confirm high-impact actions before posting.
- [ ] Show success confirmation with transaction details.

## Mandatory ledger test cases
- [ ] New customer with zero opening balance.
- [ ] Customer opening balance owed to business.
- [ ] Add udhar and verify balance.
- [ ] Receive full payment and verify zero balance.
- [ ] Receive partial payment and verify remaining balance.
- [ ] Receive advance payment and verify credit balance.
- [ ] Add multiple transactions on the same day.
- [ ] Reverse a wrong transaction and verify audit history.
- [ ] Retry the same request and verify no duplicate entry.
- [ ] Two devices submit transactions near-simultaneously.
- [ ] Test very small and large valid amounts.
- [ ] Test date boundaries and timezone display.
- [ ] Verify statement total equals ledger balance.
- [ ] Verify customer and supplier balance conventions separately.

## Exit criteria
- [ ] All mandatory ledger tests pass.
- [ ] Balances reconcile from transaction history.
- [ ] Duplicate writes are prevented.
- [ ] Corrections are auditable.
- [ ] No known data-loss or balance-calculation defect remains.

---

# 9. Phase 6 — Ledger usability, statements, and sharing

**Goal:** Make the ledger useful in a shopkeeper's everyday workflow.

## TODO
- [ ] Add customer ledger timeline.
- [ ] Add supplier ledger timeline.
- [ ] Add date filters.
- [ ] Add transaction-type filters.
- [ ] Add amount and note search.
- [ ] Add customer statement preview.
- [ ] Generate statement PDF.
- [ ] Add print-friendly layout.
- [ ] Add share-sheet integration.
- [ ] Add shareable statement with only the selected account's data.
- [ ] Add statement date range.
- [ ] Add opening and closing balance.
- [ ] Add transaction totals.
- [ ] Add business identity to statement.
- [ ] Add permission checks before export.
- [ ] Add export audit log.

## Tests
- [ ] Statement balance matches ledger engine.
- [ ] Date filters include correct boundary dates.
- [ ] Shared statement does not expose other customers.
- [ ] PDF works on common Android PDF viewers.
- [ ] Large statements paginate correctly.
- [ ] Export works after app restart.

## Exit criteria
- [ ] Owner can view, filter, generate, and share a customer/supplier statement.

---

# 10. Phase 7 — Offline mode and synchronization

**Goal:** Users can safely record transactions during poor connectivity.

## TODO — Local storage
- [ ] Store required customer/supplier data locally.
- [ ] Store ledger entries locally in a pending state.
- [ ] Assign a globally unique transaction ID on the device.
- [ ] Store creation time and device metadata needed for sync.
- [ ] Protect local data using platform-appropriate security.
- [ ] Show which records are pending sync.

## TODO — Sync engine
- [ ] Create sync queue.
- [ ] Add retry with backoff.
- [ ] Add idempotent server sync endpoint.
- [ ] Add server acknowledgement.
- [ ] Mark records synced only after confirmed acknowledgement.
- [ ] Handle app termination during sync.
- [ ] Handle device restart during sync.
- [ ] Handle expired authentication.
- [ ] Handle duplicate/replayed requests.
- [ ] Define conflict handling for customer profile edits.
- [ ] Never silently overwrite or drop posted financial transactions.
- [ ] Add manual sync action.
- [ ] Add sync status screen or indicator.
- [ ] Add recovery process for permanently failed sync records.

## Mandatory offline tests
- [ ] Create customer offline, then sync.
- [ ] Add udhar offline, then sync.
- [ ] Receive jama offline, then sync.
- [ ] Turn internet off during a transaction.
- [ ] Close app before sync completes.
- [ ] Restart phone before sync completes.
- [ ] Retry sync multiple times.
- [ ] Sign out while pending changes exist.
- [ ] Use two devices with separate transactions.
- [ ] Verify no duplicate or missing transactions.

## Exit criteria
- [ ] Offline entries survive app restart.
- [ ] Sync does not duplicate financial entries.
- [ ] Pending and failed states are understandable.
- [ ] Ledger balances remain correct after synchronization.

---

# 11. Phase 8 — Dashboard, global search, and basic reports

**Goal:** Give the owner a useful daily overview and quick access to records.

## TODO — Dashboard
- [ ] Show total customer receivables.
- [ ] Show total supplier payables.
- [ ] Show today's udhar entries.
- [ ] Show today's payments received.
- [ ] Show recent transactions.
- [ ] Add quick actions.
- [ ] Add date-range selector.
- [ ] Add loading, empty, and error states.
- [ ] Explain whether totals include unsynced entries.

## TODO — Search
- [ ] Search customers.
- [ ] Search suppliers.
- [ ] Search transactions.
- [ ] Search by mobile number.
- [ ] Search by note/reference.
- [ ] Add filters and sorting.
- [ ] Ensure search is scoped to the active business.

## TODO — Basic reports
- [ ] Customer balances report.
- [ ] Supplier balances report.
- [ ] Receivables summary.
- [ ] Payables summary.
- [ ] Date-range transaction report.
- [ ] Daily collection summary.
- [ ] Export basic report.
- [ ] Reconcile report totals with ledger engine.

## Exit criteria
- [ ] Dashboard figures reconcile with ledger data.
- [ ] Search results are accurate and business-scoped.
- [ ] Reports can be exported and independently checked.

---

# 12. Phase 9 — Billing and receipts

**Goal:** Create basic bills and connect them to customer accounts.

## TODO
- [ ] Define invoice numbering rules.
- [ ] Create invoice and invoice-item models.
- [ ] Build create-invoice screen.
- [ ] Add customer selection.
- [ ] Add item description, quantity, rate, and discount.
- [ ] Add subtotal and total calculation.
- [ ] Add payment status.
- [ ] Add due date.
- [ ] Generate PDF invoice.
- [ ] Add receipt generation.
- [ ] Link credit invoice to customer ledger.
- [ ] Link payment to invoice.
- [ ] Support partial payments.
- [ ] Add invoice list and filters.
- [ ] Add invoice detail and PDF preview.
- [ ] Add cancel/credit-note workflow with audit history.
- [ ] Add invoice export.

## Tests
- [ ] Verify line totals and invoice total.
- [ ] Verify partial and full payment statuses.
- [ ] Verify invoice-to-ledger balance.
- [ ] Verify invoice number uniqueness.
- [ ] Verify cancelled invoices do not disappear from audit history.
- [ ] Verify PDF output and print layout.

## Compliance gate
- [ ] Have applicable invoice and tax requirements reviewed.
- [ ] Do not label a document a compliant GST tax invoice until required rules are implemented and verified.
- [ ] Keep GST/e-invoice/e-way bill features disabled until separately validated.

## Exit criteria
- [ ] Owner can create, share, and track a basic invoice.
- [ ] Invoice and ledger totals reconcile.

---

# 13. Phase 10 — Product catalogue and inventory

**Goal:** Track products and stock movements.

## TODO
- [ ] Create product model.
- [ ] Add product name, SKU, unit, and category.
- [ ] Add purchase and selling price.
- [ ] Add opening stock.
- [ ] Build product list and product detail.
- [ ] Add product search.
- [ ] Add stock adjustment with reason.
- [ ] Create immutable stock movement records.
- [ ] Link sales invoices to stock movements.
- [ ] Add low-stock threshold.
- [ ] Add low-stock list/alert.
- [ ] Add stock movement history.
- [ ] Add stock summary report.
- [ ] Add bulk import/export.
- [ ] Add barcode scanning only after the basic catalogue works.

## Tests
- [ ] Opening stock is correct.
- [ ] Sale reduces stock once.
- [ ] Cancel/reversal restores stock correctly through a new movement.
- [ ] Purchase increases stock once.
- [ ] Duplicate invoice sync does not double-decrement stock.
- [ ] Stock report reconciles to stock movements.

## Exit criteria
- [ ] Stock quantity is derived from auditable movements.
- [ ] Sales and purchase workflows update inventory correctly.

---

# 14. Phase 11 — Purchases and expenses

**Goal:** Track money owed to suppliers and basic business costs.

## TODO — Purchases
- [ ] Create purchase entry.
- [ ] Select supplier.
- [ ] Add products and quantities.
- [ ] Add purchase rate and applicable tax fields.
- [ ] Add supplier invoice reference.
- [ ] Record paid, part-paid, or credit status.
- [ ] Link purchase to supplier ledger.
- [ ] Update stock using stock movements.
- [ ] Add purchase return workflow.
- [ ] Add purchase register and supplier report.

## TODO — Expenses
- [ ] Create expense categories.
- [ ] Add expense form.
- [ ] Record date, amount, method, and notes.
- [ ] Attach receipt image/PDF.
- [ ] Add daily/monthly expense report.
- [ ] Add category-wise report.
- [ ] Restrict sensitive expense access if staff roles exist.

## Exit criteria
- [ ] Supplier payable totals reconcile.
- [ ] Purchase stock movements reconcile.
- [ ] Expense reports match recorded expense entries.

---

# 15. Phase 12 — Staff, roles, and multiple devices

**Goal:** Allow a business owner to safely delegate work.

## TODO
- [ ] Create business-member model.
- [ ] Add staff invitation flow.
- [ ] Add invitation acceptance.
- [ ] Add roles: owner, manager, cashier, accountant.
- [ ] Define permission matrix.
- [ ] Add role assignment screen.
- [ ] Add staff list.
- [ ] Add revoke-access action.
- [ ] Add device/session list.
- [ ] Add remote logout.
- [ ] Add staff activity audit log.
- [ ] Restrict access to sensitive reports and purchase cost.
- [ ] Test multi-device sync.
- [ ] Test staff access after role changes.

## Exit criteria
- [ ] Staff can perform only permitted actions.
- [ ] Owner can revoke access.
- [ ] Sensitive actions are auditable.
- [ ] Multi-device records remain consistent.

---

# 16. Phase 13 — Payment reminders and messaging

**Goal:** Help businesses follow up on unpaid balances respectfully.

## TODO
- [ ] Create reminder templates in Hindi, English, and Gujarati.
- [ ] Add manual reminder preview.
- [ ] Add WhatsApp share action using supported platform flows.
- [ ] Add SMS provider only after provider selection and cost review.
- [ ] Add reminder history.
- [ ] Add reminder frequency controls.
- [ ] Add bulk reminder preview and confirmation.
- [ ] Add opt-out/consent handling.
- [ ] Add provider delivery status only where available.
- [ ] Add message failure handling.
- [ ] Prevent accidental repeated bulk sends.
- [ ] Show communication charges before paid sends.

## Exit criteria
- [ ] Owner can create and share a reminder.
- [ ] Only intended customer data is included.
- [ ] Opt-outs and send limits are respected.
- [ ] Provider costs and delivery limitations are disclosed.

---

# 17. Phase 14 — UPI and payment-provider integration

**Goal:** Accept and reconcile digital payments using an authorized provider.

This phase is dependent on provider onboarding, commercial terms, technical documentation, and compliance review.

## TODO
- [ ] Research eligible payment providers and their merchant onboarding.
- [ ] Compare fees, settlement time, refunds, support, and API quality.
- [ ] Complete merchant KYC/onboarding as required.
- [ ] Obtain sandbox credentials.
- [ ] Read provider API and webhook documentation.
- [ ] Implement server-side order/payment creation.
- [ ] Add QR or payment link only through supported provider features.
- [ ] Verify webhook signatures on the server.
- [ ] Handle duplicate webhooks idempotently.
- [ ] Confirm payment status from trusted server/provider data.
- [ ] Store provider reference IDs.
- [ ] Add settlement and refund tracking.
- [ ] Add reconciliation report.
- [ ] Test failed, pending, successful, and reversed payments.
- [ ] Review security and compliance before production enablement.

## Critical rules
- [ ] Never collect or store a UPI PIN.
- [ ] Never ask users to share bank passwords or OTPs.
- [ ] Never mark a payment successful from a screenshot alone.
- [ ] Never expose secret provider credentials in the app.
- [ ] Clearly distinguish a manually recorded payment from a provider-confirmed payment.

## Exit criteria
- [ ] Provider confirms successful payment server-side.
- [ ] Webhook replay does not duplicate payment entries.
- [ ] Refund and reconciliation cases are tested.
- [ ] Production approval and operational support are ready.

---

# 18. Phase 15 — Subscription and monetization

**Goal:** Introduce paid plans only after the core product delivers reliable value.

## TODO
- [ ] Estimate infrastructure and third-party service costs.
- [ ] Interview users about willingness to pay.
- [ ] Define Free, Standard, Business, and Pro entitlements.
- [ ] Decide monthly and annual pricing.
- [ ] Create plan comparison screen.
- [ ] Create subscription and entitlement data models.
- [ ] Integrate selected billing provider/store billing as appropriate.
- [ ] Validate purchases server-side.
- [ ] Handle renewal, expiry, grace period, and cancellation.
- [ ] Add upgrade/downgrade flow.
- [ ] Add restore-purchase flow where applicable.
- [ ] Add subscription invoices/receipts.
- [ ] Add transparent taxes, fees, and renewal terms.
- [ ] Add feature gating on the server, not only in the UI.
- [ ] Test failed payments and entitlement changes.
- [ ] Publish refund and cancellation policy.

## Exit criteria
- [ ] Paid access is granted only after verified payment.
- [ ] Expiry and cancellation work correctly.
- [ ] Users can see plan limits and renewal terms.
- [ ] Core user data is not silently deleted when a plan expires.

---

# 19. Phase 16 — Advanced features and integrations

Build only after measuring actual customer demand.

## Optional TODO backlog
- [ ] Advanced financial reports.
- [ ] Double-entry accounting.
- [ ] Bank statement import and reconciliation.
- [ ] GST workflow after professional review.
- [ ] E-invoice/e-way bill integration where applicable.
- [ ] Multiple branches.
- [ ] Multiple warehouses.
- [ ] Purchase orders.
- [ ] Quotations and approvals.
- [ ] Customer portal.
- [ ] Supplier portal.
- [ ] Loyalty points.
- [ ] Discounts and coupons.
- [ ] Delivery tracking.
- [ ] Barcode labels and printing.
- [ ] Scheduled reports.
- [ ] API and webhooks for third-party systems.
- [ ] AI-assisted search and summaries.
- [ ] Voice entry in supported languages.
- [ ] Demand forecasting.

**AI safety rule:** AI may suggest or prepare an entry, but a human must review and confirm before it changes a financial ledger, invoice, payment, or stock quantity.

## Exit criteria
- [ ] Each advanced feature has validated user demand.
- [ ] Cost, privacy, security, and support impact is understood.
- [ ] Feature has independent tests and documentation.

---

# 20. Phase 17 — Security, QA, beta testing, and launch

**Goal:** Release a stable product and establish a process for operating it.

## Security checklist
- [ ] Threat model completed.
- [ ] Authentication and authorization reviewed.
- [ ] Tenant/business data isolation tested.
- [ ] API input validation reviewed.
- [ ] Rate limits enabled.
- [ ] Sensitive logs redacted.
- [ ] Secrets stored in a secret manager.
- [ ] TLS configured.
- [ ] Backup encryption and access controls reviewed.
- [ ] Restore drill completed.
- [ ] Dependency and vulnerability scan completed.
- [ ] File upload restrictions tested.
- [ ] Data export and deletion workflows tested.
- [ ] Privacy policy and terms reviewed.
- [ ] Incident response contact and process documented.

## Functional QA
- [ ] New-user onboarding tested.
- [ ] Customer and supplier workflows tested.
- [ ] Every ledger transaction type tested.
- [ ] Balance calculations independently verified.
- [ ] Reversal and audit workflows tested.
- [ ] PDF statements tested.
- [ ] Offline mode tested.
- [ ] Sync recovery tested.
- [ ] Billing calculations tested if billing is enabled.
- [ ] Stock calculations tested if inventory is enabled.
- [ ] Staff permissions tested if multi-user is enabled.
- [ ] Payment-provider flows tested if enabled.
- [ ] Subscription flows tested if enabled.

## Device and usability QA
- [ ] Test on low-, mid-, and high-range Android devices.
- [ ] Test different screen sizes.
- [ ] Test slow internet and network switching.
- [ ] Test app background/foreground transitions.
- [ ] Test app upgrade without losing data.
- [ ] Test large customer and transaction lists.
- [ ] Test Hindi and Gujarati text rendering.
- [ ] Test accessibility and large font settings.
- [ ] Test battery and performance impact.

## Beta release
- [ ] Recruit 10–20 pilot shopkeepers.
- [ ] Obtain consent for beta participation and feedback.
- [ ] Provide sample/demo data separately from real business data.
- [ ] Give users a support contact.
- [ ] Monitor crashes and sync failures.
- [ ] Collect usability feedback.
- [ ] Track ledger mismatch reports as critical incidents.
- [ ] Fix critical bugs before expanding beta.
- [ ] Obtain explicit approval before using testimonials or business data in marketing.

## Production launch
- [ ] Final release build signed securely.
- [ ] Production backend and database verified.
- [ ] Backup and restore procedures ready.
- [ ] Monitoring and alerting active.
- [ ] Support process active.
- [ ] Privacy policy and terms publicly accessible.
- [ ] App store listing and screenshots prepared.
- [ ] Release notes written.
- [ ] Rollback plan prepared.
- [ ] Launch approval recorded.

## Launch gate
Do not launch publicly if there is any known critical issue involving incorrect ledger balances, cross-business data exposure, lost transactions, duplicate payments, or insecure authentication.

---

# 21. Suggested sprint plan

A sprint is assumed to be 1–2 weeks. Actual duration depends on team size, experience, and scope. Do not treat these estimates as guaranteed delivery dates.

| Sprint | Focus | Expected result |
|---|---|---|
| Sprint 1 | Product decisions, user flows, wireframes | Approved MVP and designs |
| Sprint 2 | Repository, app/backend setup, database | Running foundation |
| Sprint 3 | OTP and business setup | User can create business |
| Sprint 4 | Customer and supplier CRUD | Contact management works |
| Sprint 5 | Ledger data model and posting service | Backend ledger tests pass |
| Sprint 6 | Udhar, jama, and ledger UI | Main Khata workflow works |
| Sprint 7 | Statements, PDF, search, filters | Statements can be shared |
| Sprint 8 | Offline queue and sync | Safe offline workflow |
| Sprint 9 | Dashboard and basic reports | MVP overview and reports |
| Sprint 10 | QA, pilot feedback, bug fixing | MVP beta candidate |

After the MVP, schedule separate sprints for billing, inventory, purchases, staff, reminders, integrations, and subscriptions.

---

# 22. Project board structure

Create these columns in your task tracker:

1. Product Backlog
2. Ready for Development
3. In Progress
4. Code Review
5. QA / Testing
6. Blocked
7. Done

Each task should include:
- Task ID.
- Phase and module.
- User story.
- Acceptance criteria.
- Priority.
- Owner.
- Dependencies.
- Test cases.
- Target milestone.
- Status.

### Example user story

**Title:** Record customer credit (Udhar)

**As a** shop owner,  
**I want** to record an amount given on credit to a customer,  
**So that** the customer's outstanding balance updates correctly.

**Acceptance criteria:**
- [ ] User can select an existing customer.
- [ ] Amount must be greater than zero.
- [ ] User can add an optional note and date.
- [ ] Save creates one unique transaction.
- [ ] Customer balance updates correctly.
- [ ] Transaction appears in account history.
- [ ] Retrying the request does not create a duplicate.
- [ ] Offline save is clearly marked pending sync.
- [ ] A successful sync is confirmed by the server.

---

# 23. Release milestones

## Milestone A — Technical foundation
- [ ] App and backend run.
- [ ] Database migrations work.
- [ ] Authentication foundation works.
- [ ] Staging build is available.

## Milestone B — Digital Khata alpha
- [ ] Business setup works.
- [ ] Customer/supplier management works.
- [ ] Udhar and jama work.
- [ ] Ledger balances reconcile.
- [ ] Statements can be viewed.

## Milestone C — MVP beta
- [ ] PDF/share statements work.
- [ ] Offline entry and sync pass tests.
- [ ] Dashboard and basic reports work.
- [ ] Pilot users can complete daily tasks.

## Milestone D — Business management release
- [ ] Billing works.
- [ ] Product catalogue and stock work.
- [ ] Purchases and expenses work.
- [ ] Staff roles work if included.

## Milestone E — Commercial release
- [ ] Reminders are configured.
- [ ] Payment integration is approved and tested if offered.
- [ ] Subscriptions work if offered.
- [ ] Support and monitoring are operational.

---

# 24. First 20 tasks to start development

Work through this list in order. Do not start UPI, AI, or advanced accounting before the core ledger is reliable.

- [ ] 1. Confirm app platform and technology stack.
- [ ] 2. Confirm MVP scope and first target business category.
- [ ] 3. Choose temporary project name and package ID.
- [ ] 4. Create repository and README.
- [ ] 5. Create app and backend starter projects.
- [ ] 6. Set up development and staging environments.
- [ ] 7. Set up database and migration system.
- [ ] 8. Create user and business tables.
- [ ] 9. Implement OTP authentication in development.
- [ ] 10. Build create-business screen and API.
- [ ] 11. Create customer table and APIs.
- [ ] 12. Build customer list and add-customer screen.
- [ ] 13. Create supplier table and APIs.
- [ ] 14. Define and test ledger balance rules.
- [ ] 15. Create ledger transaction table and posting service.
- [ ] 16. Implement Add Udhar API and UI.
- [ ] 17. Implement Receive Jama API and UI.
- [ ] 18. Add transaction history and running balance.
- [ ] 19. Add statement generation and export.
- [ ] 20. Run ledger, security, and offline test suites before expanding scope.

---

# 25. Important project rules

1. **Ledger correctness before feature count.** Never trade financial accuracy for speed.
2. **No silent deletion.** Posted transactions must be corrected through auditable reversals or adjustments.
3. **No duplicate writes.** Every financial write and sync operation must be retry-safe.
4. **Server authorization is mandatory.** Hiding a button in the app is not security.
5. **Business data must be isolated.** A user must never access another business's records without explicit membership.
6. **Offline status must be honest.** Distinguish saved locally, synced, failed, and provider-confirmed.
7. **Payment records and payment processing are different.** Do not imply a payment was collected unless confirmed by the provider.
8. **No secret credentials in the app.** Keep private keys and provider secrets on the server.
9. **Test on real phones.** Emulator success alone is not enough.
10. **Release in small milestones.** Ship a dependable Khata before building a large ERP.
11. **Keep a changelog.** Record what changed in each release.
12. **Back up and test restore.** A backup that has never been restored is not proven.

---

# 26. Next action

Start with **Phase 0** and finish the product decisions. Then complete the Phase 1 prototype and architecture. Once those are approved, begin Phase 2.

The first development target should be a small, testable Android build in which a shopkeeper can:

**Sign in → Create business → Add customer → Add udhar → Receive jama → See correct balance → Share statement.**

Everything else should build on this stable foundation.

**End of roadmap.**
