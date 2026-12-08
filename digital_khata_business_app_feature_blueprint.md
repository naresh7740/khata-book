# Digital Khata & Business Management App — Product Requirements Blueprint

**Document type:** Product requirements / feature specification  
**Version:** 1.0  
**Date:** 3 December 2026  
**Working name:** `BizKhata` (placeholder — rename before development)

> This document is an original product blueprint for building an Indian small-business ledger and management application inspired by common digital-khata workflows. It is not a copy of OkCredit's proprietary software, code, branding, UI, or private systems. Features, integrations, pricing, and legal requirements must be validated before release.

---

## 1. Product vision

Build a simple, reliable, mobile-first business application for Indian shopkeepers, retailers, wholesalers, service providers, and small businesses.

The app should help a business owner:
- Maintain customer and supplier accounts digitally.
- Record money given (udhar/credit) and money received (jama/payment).
- Create and share bills and receipts.
- Track pending payments and send reminders.
- Manage products, purchases, and stock.
- Review business activity through reports.
- Work in low-connectivity environments and synchronize safely.
- Use the app in familiar Indian languages.

### Product principles
1. **Simple first:** common tasks should take very few taps.
2. **Trustworthy ledger:** every balance must be traceable to transactions.
3. **Offline-tolerant:** allow safe local entry and later synchronization.
4. **Transparent:** clearly show fees, subscription limits, and payment status.
5. **Privacy by design:** collect only necessary data and protect it.
6. **Accessible:** readable text, clear labels, and regional-language support.

---

## 2. Target users and business types

### Primary users
- Owner-operated shops.
- Retailers and wholesalers.
- Small distributors.
- Service businesses.
- Businesses that sell on credit.
- Businesses that need basic billing and inventory.

### Example business categories
- Kirana and grocery.
- Mobile and electronics.
- Medical and pharmacy (subject to applicable rules).
- Garments and footwear.
- Hardware and building materials.
- Dairy and milk suppliers.
- Restaurants and food outlets.
- Salons and beauty services.
- Auto parts and repair.
- Stationery and books.
- Agriculture-input and general stores.
- Freelancers and local service providers.

The category should configure terminology and optional workflows, not restrict ordinary ledger use.

---

## 3. User roles and permissions

### Roles
1. **Business owner:** full access to business settings, users, reports, billing, and data export.
2. **Manager:** access granted by owner; may manage customers, suppliers, products, and transactions.
3. **Staff/cashier:** limited access to sales, bills, and permitted payments.
4. **Accountant:** read/export access to selected ledgers and reports; no access to unrelated settings unless granted.
5. **Customer (optional portal):** can view only their own shared account statement or bill through a secure link.
6. **Supplier (optional portal):** can view only information explicitly shared with them.
7. **Platform administrator:** support and platform operations with strict audited access; never silently edits business financial records.

### Permission controls
- Role-based access control.
- Per-feature permissions.
- Restrict viewing purchase cost or profit.
- Restrict deleting, editing, or backdating transactions.
- Require owner approval for sensitive actions.
- Maintain audit history of staff activity.
- Revoke a staff device/session.

---

## 4. Core feature modules

## 4.1 Onboarding and business setup
- Sign up using mobile number and OTP.
- Verify mobile number.
- Create business profile.
- Business name, owner name, phone, email (optional).
- Business category and address.
- State, district, city, PIN code.
- Preferred language.
- Currency (INR initially).
- Financial year and date format.
- GST registration status and GSTIN (optional).
- Invoice prefix and starting number.
- Business logo and signature (optional).
- Opening balances for customers and suppliers.
- Import contacts with explicit permission.
- Import customers/products from CSV or spreadsheet.
- Guided demo data / sample account.
- Terms, privacy notice, and consent capture.

## 4.2 Customer management
- Add, edit, archive, and search customers.
- Customer name, mobile, address, email, GSTIN (optional), notes.
- Customer groups/tags.
- Opening balance.
- Individual customer ledger.
- Total amount receivable.
- Total amount received.
- Last transaction date.
- Customer-specific credit limit (optional).
- Customer-specific due date/credit period.
- Attach documents or transaction photos (optional).
- Call or message customer using device apps.
- Share customer statement securely.
- Export customer list with permission.
- Merge duplicate records with confirmation and audit log.
- Block/archive a customer without deleting financial history.

## 4.3 Supplier management
- Add, edit, archive, and search suppliers.
- Supplier contact and business details.
- GSTIN and address (optional).
- Opening payable balance.
- Supplier ledger.
- Purchase history.
- Amount payable and amount paid.
- Due dates and payment notes.
- Attach supplier invoices.
- Share/export supplier statement.
- Supplier tags and categories.

## 4.4 Digital khata / ledger
This is the financial source of truth for the app.

### Transaction types
- Credit sale / udhar given.
- Payment received / jama.
- Purchase on credit.
- Payment made to supplier.
- Cash sale.
- Bank/UPI/card payment record.
- Advance received.
- Advance paid.
- Opening balance.
- Sales return / credit note.
- Purchase return / debit note.
- Discount or adjustment (permission-controlled).
- Expense or income entry (optional basic module).

### Transaction fields
- Unique transaction ID.
- Business ID and account/customer/supplier ID.
- Transaction type.
- Amount and currency.
- Transaction date and time.
- Payment method.
- Reference number / UPI reference (where applicable).
- Description and notes.
- Linked invoice or receipt.
- Created by / device.
- Creation timestamp and last-updated timestamp.
- Attachment (optional).
- Status: draft, pending sync, completed, reversed, or disputed.

### Ledger capabilities
- Running balance after every entry.
- Chronological transaction history.
- Filter by date, type, amount, and status.
- Search notes and reference numbers.
- Add transaction with minimal steps.
- Edit permitted entries with an audit trail.
- Reverse/cancel an entry using a compensating transaction; do not silently erase posted financial history.
- Prevent duplicate submissions using idempotency keys.
- Customer and supplier statements.
- Share statement as PDF or secure link.
- Opening and closing balance.
- Reconciliation view.
- Optional transaction approval workflow.
- Optional multi-currency support in a later phase.

### Balance rule
Define one consistent sign convention in the product. For example:
- Positive customer balance = customer owes the business.
- Negative customer balance = business owes/refund due to customer.
- Positive supplier payable = business owes supplier.

Show this convention clearly in the UI and reports.

## 4.5 Payments and collections
- Record cash received.
- Record bank transfer.
- Record UPI received.
- Record card or other payment received as an external record.
- Record payment made to supplier.
- Split one payment across multiple invoices/transactions.
- Partial payments.
- Advance payments.
- Payment allocation and unallocated-credit handling.
- Payment receipt generation.
- Payment reference/UTR field.
- Payment status tracking.
- Reconciliation with bank/payment-provider data only through approved integrations.
- Refund and reversal workflow.
- Payment dispute notes.
- Cash, bank, and UPI collection summaries.

**Important integration boundary:** recording a payment is not the same as processing one. Actual UPI collection, payment links, QR generation, refunds, or settlement status require an authorized bank/payment-service-provider integration and compliance review. Never claim a payment succeeded based only on a user-entered record.

## 4.6 UPI and payment-provider integration (optional, gated)
- Merchant onboarding with a regulated payment partner.
- Merchant QR code supplied by the partner.
- UPI intent/deep link where supported.
- Payment links through approved provider.
- Provider webhook verification.
- Server-side payment-status confirmation.
- Settlement and refund status.
- Reconciliation report.
- Idempotent webhook processing.
- Fraud and duplicate-payment checks.
- Clearly disclose provider charges and settlement timelines.

Do not store UPI PINs, banking passwords, card PINs, or OTPs.

## 4.7 Payment reminders and communication
- Manual reminder from a customer account.
- Reminder templates in selected language.
- WhatsApp share using approved share/deep-link flows.
- SMS using a compliant SMS provider.
- In-app notification.
- Reminder amount and due date.
- Reminder history.
- Reminder schedule and frequency controls.
- Bulk reminders with preview and confirmation.
- Exclude customers who opted out.
- Avoid excessive or harassing reminders.
- Track sent/delivered status only when the provider supports it.
- Payment link/QR attachment only when supported by a valid provider integration.
- Custom message templates.
- Business identity in outgoing messages.
- Customer communication consent and opt-out records.

**Cost note:** SMS, WhatsApp Business messaging, and payment-provider services may have per-message or other fees. Show estimated charges before enabling paid communication.

## 4.8 Billing and invoicing
- Create estimate/quotation.
- Create sales invoice.
- Create cash memo / receipt.
- Create non-GST invoice where legally appropriate.
- GST invoice when business configuration and applicable law permit.
- Sales return / credit note.
- Discount at item or invoice level.
- Multiple line items.
- Product/service name, SKU, HSN/SAC where relevant.
- Quantity and unit.
- Rate, tax, discount, and line total.
- Invoice-level charges.
- Round-off.
- Customer details.
- Invoice number and date.
- Due date and payment terms.
- Payment status: unpaid, part-paid, paid, overdue, cancelled.
- Add logo and business details.
- Configurable invoice templates.
- PDF generation.
- Print support.
- Share through supported apps.
- Duplicate/copy invoice.
- Convert quotation to invoice.
- Link invoice to ledger.
- Record payment against invoice.
- Invoice search and filters.
- Sequential invoice numbering and audit controls.
- Tax summary report.

**Compliance note:** GST invoice fields, e-invoicing, e-way bills, tax calculations, invoice numbering, and return requirements must be reviewed against current Indian rules and the business's eligibility. Do not advertise statutory compliance until implemented and independently validated.

## 4.9 Inventory and product catalogue
- Add products and services.
- Product name, SKU/barcode, category, unit.
- Purchase cost and selling price.
- Tax rate and HSN (where applicable).
- Opening stock.
- Current stock.
- Minimum stock threshold.
- Product image (optional).
- Variants such as size, colour, or pack (later phase).
- Stock adjustment with reason.
- Purchase entry.
- Sales entry.
- Sales return and purchase return.
- Stock movement history.
- Low-stock alert.
- Out-of-stock warning.
- Stock valuation method (define and validate).
- Inventory report.
- Product-wise sales report.
- Profit estimate based on configured cost data.
- Barcode scanning (device camera or scanner, later phase).
- Bulk import/export.
- Stock count and reconciliation.
- Multiple warehouses/locations (later phase).

## 4.10 Purchase management
- Create purchase entry.
- Supplier invoice number and date.
- Add items and quantities.
- Purchase price, tax, discount, and total.
- Paid, part-paid, or credit purchase.
- Attach supplier bill.
- Update stock.
- Link purchase to supplier ledger.
- Purchase return.
- Purchase register.
- Supplier-wise purchase report.
- Due payable report.

## 4.11 Expenses and income (basic accounts)
- Add expense categories.
- Record rent, electricity, salary, transport, repairs, and other expenses.
- Record other income.
- Payment method and reference.
- Date, amount, notes, attachment.
- Daily/monthly expense summary.
- Category-wise report.
- Cash/bank account selection.
- Optional recurring expense.
- Restrict access to sensitive expense data.

This is a basic business record feature, not a substitute for a complete accounting package unless double-entry accounting and statutory workflows are added.

## 4.12 Reports and dashboard
### Dashboard
- Today's sales.
- Today's collections.
- Today's payments.
- Total receivables.
- Total payables.
- Overdue amount.
- Cash/bank/UPI totals (based on recorded or reconciled data).
- Low-stock items.
- Recent transactions.
- Quick actions: add customer, add udhar, receive payment, create bill.

### Reports
- Customer-wise ledger.
- Supplier-wise ledger.
- Receivables and payables.
- Overdue / ageing report.
- Daily, weekly, monthly, and custom date reports.
- Sales register.
- Purchase register.
- Payment collection report.
- Expense report.
- Product-wise sales.
- Stock report.
- Stock movement report.
- Tax summary.
- Invoice register.
- Cash/bank/UPI collection summary.
- Staff activity/audit report.
- Export to PDF and CSV/XLSX (format support depends on implementation).
- Print and share reports.
- Filters and sorting.
- Report totals must reconcile with underlying transactions.

## 4.13 Notifications and tasks
- Payment due alerts.
- Overdue alerts.
- Low-stock alerts.
- Invoice status alerts.
- Sync failure alerts.
- Login on new device alerts.
- Staff invitation and access alerts.
- Subscription renewal alerts.
- Optional daily business summary.
- User-controlled notification preferences.
- Quiet hours and frequency controls.

## 4.14 Search and navigation
- Global search for customer, supplier, invoice, product, and transaction.
- Search by name, mobile, invoice number, SKU, and reference.
- Recent searches.
- Filters and sort.
- Fast action buttons.
- Clear empty states and helpful errors.
- Hindi/English and regional-language labels.
- Accessible font scaling and contrast.

## 4.15 Data backup, sync, and offline mode
- Local encrypted database on device.
- Create ledger entries offline.
- Queue pending changes.
- Sync automatically when connection returns.
- Manual sync option.
- Sync status per record.
- Conflict detection.
- Deterministic conflict-resolution rules.
- Server-side backups.
- Restore process.
- Device migration.
- Export business data.
- Data-retention policy.
- User-initiated account and data deletion workflow.
- Backup monitoring and restore tests.

**Critical design rule:** do not rely on last-write-wins for financial transactions. Use immutable transaction IDs, idempotency, audit events, and conflict handling that prevents duplicate or lost entries.

## 4.16 Security and privacy
- OTP authentication with rate limits.
- Optional app PIN/biometric lock.
- Secure session management.
- Device/session list and remote logout.
- Role-based authorization.
- Encryption in transit (TLS).
- Encryption at rest where appropriate.
- Secure secret/key management.
- Server-side authorization for every business record.
- Audit log for sensitive actions.
- Rate limiting and abuse protection.
- Secure file upload and malware checks.
- Data minimization.
- Privacy policy and clear consent.
- Data export and deletion request.
- Incident response and breach handling.
- No storage of UPI PINs, card PINs, bank passwords, or customer OTPs.
- Periodic security testing and dependency updates.

Review applicable Indian privacy, consumer, tax, payment, messaging, and cybersecurity obligations with qualified professionals before launch.

## 4.17 Multi-device and multi-user business
- Owner login on supported devices.
- Invite staff by mobile number.
- Accept/revoke invitations.
- Role and permission assignment.
- Device/session management.
- Live or near-real-time synchronization.
- Staff-wise activity log.
- Restrict concurrent sessions if required by plan.
- Business switcher for users who manage multiple businesses.
- Branch/warehouse support in a later phase.

## 4.18 Language and accessibility
Initial language priorities:
1. Hindi
2. English
3. Gujarati

Possible later additions:
- Marathi
- Bengali
- Telugu
- Tamil
- Kannada
- Malayalam
- Punjabi
- Other languages based on demand

Requirements:
- Localized date, number, and currency formatting.
- Clear translations for credit/debit terms.
- Avoid machine-only translation for financial/legal labels.
- Screen-reader labels.
- Large text support.
- Colour must not be the only indicator of payment status.

## 4.19 Help and customer support
- In-app help centre.
- FAQs and short tutorials.
- Contact support.
- Support ticket number and status.
- Attach screenshot/document to ticket.
- Call/email/WhatsApp support only through configured official channels.
- App version and diagnostic information in support request, with consent.
- Feedback and feature request form.
- Service status page (later phase).

---

## 5. Subscription and monetization system

Use configurable plans rather than hard-coding prices. Example plan structure:

### Free
- One business.
- Basic customer/supplier ledger.
- Limited or fair-use transactions.
- Basic reports.
- Local/offline entry with sync.
- Standard support.
- Clear limits shown in app.

### Standard
- Higher or unlimited transaction allowance.
- Billing and PDF statements.
- Payment reminders.
- Basic inventory.
- More report filters.

### Business
- Multi-device access.
- Staff accounts and permissions.
- Advanced inventory and purchase management.
- Advanced reports.
- Custom invoice branding.
- Priority support.

### Pro / Premium
- Multiple branches (if supported).
- Advanced exports and integrations.
- Advanced role controls.
- Higher support level.
- Optional communication credits or add-ons.

### Subscription requirements
- Monthly and annual billing.
- Trial period (optional).
- In-app plan comparison.
- Upgrade/downgrade.
- Renewal and expiry notifications.
- Grace period.
- Cancellation and refund policy.
- Payment receipt and tax invoice.
- Restore purchases.
- Server-side entitlement validation.
- Feature gating by plan.
- No deceptive auto-renewal or hidden charges.
- Pricing and taxes clearly displayed.

Do not assume any third-party app's current prices or limits. Decide our own pricing after cost modelling and user research.

---

## 6. Optional advanced modules (future roadmap)

These are not required for the first release:
- Customer self-service portal.
- Supplier portal.
- Loyalty points and rewards.
- Discount/coupon engine.
- Salesperson commissions.
- Delivery and order tracking.
- Purchase orders.
- Quotation approval.
- Barcode label printing.
- Multiple branches and warehouses.
- Advanced accounting / double-entry bookkeeping.
- Bank statement import and reconciliation.
- Approved accounting/GST integrations.
- E-commerce catalogue and online orders.
- API and webhooks for business integrations.
- WhatsApp Business API automation, subject to approval and pricing.
- AI-assisted search and natural-language business summaries.
- Voice entry in supported languages.
- Demand forecasting and stock suggestions.
- Customer segmentation.
- Data analytics and scheduled reports.

AI must not silently create or alter financial entries. Require user review and confirmation before posting.

---

## 7. Suggested app screens

### Authentication
1. Splash screen.
2. Mobile number entry.
3. OTP verification.
4. Create business.
5. Choose language.
6. Permissions explanation.

### Main navigation
Suggested bottom tabs:
1. **Home**
2. **Khata**
3. **Bills**
4. **Stock**
5. **More**

### Home
- Business summary cards.
- Add Udhar.
- Receive Payment.
- Create Bill.
- Add Customer.
- Recent activity.
- Due reminders.
- Low-stock alerts.

### Khata
- Customer list.
- Supplier list.
- Search and filters.
- Account detail.
- Add Udhar / Jama.
- Statement and share.

### Account detail
- Name and contact.
- Current balance.
- Call/message actions.
- Transaction timeline.
- Add credit.
- Receive payment.
- Statement export.

### Bills
- Invoice list.
- Create invoice.
- Quotation.
- Receipts.
- Returns/credit notes.
- Invoice detail and PDF preview.

### Stock
- Product list.
- Add product.
- Stock adjustment.
- Purchases.
- Low-stock list.
- Inventory report.

### More
- Reports.
- Expenses.
- Staff and permissions.
- Business profile.
- Subscription.
- Language.
- Backup and sync.
- Help and support.
- Privacy and security.

---

## 8. Recommended technical architecture

Choose the stack based on team skills and expected scale. One practical option:

### Mobile app
- Flutter for Android and iOS from one codebase.
- Responsive layouts for phones and tablets.
- Local SQLite database.
- Secure storage for tokens and sensitive local settings.

### Web/admin
- React for web dashboard and internal admin panel.
- Responsive design.
- Shared API contracts with mobile app.

### Backend
- Node.js with NestJS/Express, or another maintainable backend.
- REST API initially.
- PostgreSQL relational database.
- Redis for queues/cache where needed.
- Object storage for invoices and attachments.
- Background worker for reminders, PDF jobs, and reports.

### Infrastructure
- Cloud hosting in a suitable region.
- Automated backups.
- Monitoring, logs, and alerting.
- Separate development, staging, and production environments.
- CI/CD pipeline.
- Secrets manager.
- Database migration tooling.

### Integrations
- OTP/SMS provider.
- WhatsApp Business Platform if approved and needed.
- Payment gateway/UPI partner.
- Email provider.
- Crash and performance monitoring.

All external services require account setup, credentials, approval, and usage-cost review. Do not put secret API keys in the mobile app or source repository.

---

## 9. Initial database model

A starting relational model (not final schema):

| Table | Purpose |
|---|---|
| users | Login identity and profile |
| businesses | Business profile and settings |
| business_members | User-to-business membership and role |
| devices | Registered devices and sessions |
| customers | Customer master records |
| suppliers | Supplier master records |
| accounts | Ledger account metadata |
| transactions | Immutable financial transaction headers |
| transaction_lines | Debit/credit or allocation lines |
| payment_allocations | Payment-to-invoice/transaction mapping |
| invoices | Invoice header |
| invoice_items | Invoice line items |
| products | Product/service catalogue |
| stock_movements | Inventory movement history |
| purchases | Purchase header |
| purchase_items | Purchase line items |
| expenses | Expense entries |
| attachments | File metadata and ownership |
| reminders | Reminder schedule and status |
| message_logs | Communication attempts and provider IDs |
| audit_logs | Sensitive action history |
| subscriptions | Plan and entitlement status |
| payment_events | Verified provider payment events |
| sync_events | Device/server synchronization state |
| support_tickets | Customer support requests |

### Data modelling rules
- Every business-owned record has a `business_id`.
- Use UUIDs or similarly safe unique identifiers.
- Store money as integer minor units (paise) or a precise decimal type; never use floating-point for money.
- Store timestamps consistently in UTC and display local time.
- Keep original transaction records and audit corrections.
- Add indexes for business, account, date, invoice number, and search fields.
- Enforce tenant isolation at API and database layers.
- Define deletion/retention rules for each data type.

---

## 10. API areas (illustrative)

Example REST resource groups:
- `/auth`
- `/businesses`
- `/business-members`
- `/customers`
- `/suppliers`
- `/accounts`
- `/transactions`
- `/payments`
- `/invoices`
- `/products`
- `/stock-movements`
- `/purchases`
- `/expenses`
- `/reports`
- `/reminders`
- `/notifications`
- `/subscriptions`
- `/attachments`
- `/sync`
- `/support`

API requirements:
- Authentication and authorization on every private endpoint.
- Validate all inputs server-side.
- Pagination and filtering.
- Idempotency for financial writes and provider webhooks.
- Consistent error codes.
- Versioned APIs.
- Rate limits.
- Audit logging.
- Automated API tests.

---

## 11. Critical business rules and acceptance criteria

1. A customer ledger balance must equal its opening balance plus all valid posted movements.
2. A supplier balance must reconcile with supplier purchases and payments.
3. A partial payment must reduce the outstanding balance by exactly the allocated amount.
4. Retrying the same request must not create duplicate financial entries.
5. A posted transaction cannot disappear through an ordinary delete action.
6. Any correction must create an auditable reversal or adjustment.
7. An invoice total must equal the sum of its line totals, taxes, discounts, charges, and round-off under the configured rules.
8. Stock must update through recorded stock movements, not by silently overwriting quantity.
9. Offline entries must retain a unique ID and sync without duplication.
10. Users must never see another business's data.
11. Staff must not perform actions outside their assigned permissions.
12. Payment success must be confirmed by a trusted provider response/webhook, not by a screenshot or client-side claim.
13. Reports must reconcile to the underlying ledger.
14. Exports must respect business permissions and record who initiated the export.
15. The app must clearly show pending sync and failed sync states.
16. Users must be able to request a copy of their data and request deletion under the applicable policy.

---

## 12. Development roadmap

### Phase 0 — Discovery and design
- Confirm target customer segment.
- Interview 5–10 shopkeepers.
- Validate the daily workflow and terminology.
- Decide Android-first vs Android+iOS.
- Finalize MVP screens and design system.
- Confirm privacy, tax, and payment requirements.

### Phase 1 — MVP (build this first)
- Mobile OTP login.
- Business setup.
- Customer and supplier management.
- Digital ledger: udhar and jama.
- Transaction history and running balance.
- Basic customer statement.
- Manual WhatsApp/share reminder.
- Offline local entry and reliable sync.
- Basic dashboard.
- Data export and backup.
- Basic role: owner only.
- Hindi, English, and Gujarati UI.

### Phase 2 — Billing and reports
- Product catalogue.
- Basic invoice and receipt.
- PDF bill sharing.
- Invoice-to-ledger linking.
- Sales and collection reports.
- Customer/supplier statements.
- Expense records.

### Phase 3 — Inventory and team
- Stock movements.
- Purchase management.
- Low-stock alerts.
- Staff accounts and permissions.
- Multi-device synchronization.
- Audit logs and advanced reports.

### Phase 4 — Integrations and monetization
- Payment-provider/UPI integration.
- Verified payment webhooks.
- SMS provider integration.
- WhatsApp Business integration if approved.
- Subscription plans and entitlement system.
- Customer support tools.

### Phase 5 — Advanced business platform
- Multi-branch support.
- Advanced accounting.
- GST/e-invoice integrations after compliance review.
- Customer/supplier portals.
- API integrations.
- Optional AI assistance with human confirmation.

---

## 13. MVP release checklist

### Product
- [ ] A shopkeeper can create a business.
- [ ] Owner can add a customer and supplier.
- [ ] Owner can add credit and receive payment.
- [ ] Ledger balance is correct and explainable.
- [ ] Owner can view and share a statement.
- [ ] Owner can search and filter transactions.
- [ ] Offline transaction sync is reliable.
- [ ] Duplicate transaction protection works.
- [ ] User can export business data.

### Security
- [ ] OTP rate limiting is enabled.
- [ ] Business data isolation is tested.
- [ ] Permissions are tested.
- [ ] Sensitive actions are audited.
- [ ] Backups and restore are tested.
- [ ] Privacy policy and terms are published.
- [ ] No secrets are embedded in the app.

### Quality
- [ ] Unit tests for balance calculations.
- [ ] Integration tests for ledger workflows.
- [ ] Offline/online synchronization tests.
- [ ] Low-network and app-restart tests.
- [ ] Android device compatibility tests.
- [ ] Accessibility and localization checks.
- [ ] Crash and performance monitoring enabled.

---

## 14. Decisions to make before coding

These are product decisions, not blockers to understanding the blueprint:

1. **Platform:** Android-only first, or Android + iOS + web?
2. **Business model:** one business per account, or multiple businesses?
3. **Offline:** which screens and actions must work fully offline?
4. **Billing:** basic bills first, or GST billing in the first release?
5. **Payments:** record payments only in MVP, or integrate a payment provider later?
6. **Inventory:** include in MVP or Phase 2/3?
7. **Languages:** start with Hindi, English, and Gujarati?
8. **Subscription:** free MVP first, or paid plans at launch?
9. **Business identity:** final app name, logo, and domain.
10. **Development stack:** Flutter, React Native, or a web-first React app.

---

## 15. Recommended starting scope

Do not try to build every module at once. First deliver a stable digital khata:

**Login → Business setup → Add customer → Add udhar → Receive jama → View balance → Share statement → Backup/sync.**

Once the ledger is accurate, add billing, inventory, reports, staff, integrations, and subscriptions. Financial correctness, data safety, and ease of use are more important than a large feature count.

**End of specification.**
