# Lyra Health — High-Volume Provider Verification Engine

A scalable, decoupled provider credentialing system built on Salesforce, using enterprise Apex design patterns to handle 200+ concurrent provider applications.

---

## Using this repo in a new Salesforce org

Follow these steps once per target org (sandbox, scratch org, or production).

### 1. Authenticate and deploy metadata

Use the Salesforce CLI with API access to the org:

```bash
sf org login web --alias lyra-health
sf project deploy start --manifest manifest/package.xml --target-org lyra-health
```

The manifest deploys Apex, custom objects, tabs, the **Lyra Health** Lightning app (`Lyra_Health`), list views, the three custom-object **page layouts**, permission sets, and related metadata. Resolve any deploy errors in the order shown (missing dependencies are usually FlexiPages or profiles—in this repo, custom record **FlexiPage** references on objects and the app are intentionally set to **Default** so a clean org does not need org-specific Lightning pages checked in).

### 2. See **Lyra Health** in the App Launcher

Custom Lightning apps are **not** visible to every user until the app is assigned.

- **Recommended:** Assign the **Credentialing Workbench Access** permission set to your user (or integration identity). That permission set includes **`applicationVisibilities`** for **Lyra_Health**, tab visibility for every tab on that app (custom objects plus **Account** and **Contact**), and matching object permissions so the app’s navigation is valid for the user.
  - *Setup → Permission Sets → Credentialing Workbench Access → Manage Assignments → Add Assignments*

- **If you use System Administrator and do not use that permission set:** enable the app for the profile. *Setup → Apps → App Manager → Lyra Health →* (dropdown) **Edit** → under **User Profiles** (or equivalent), enable **System Administrator** (labels vary slightly by Salesforce release). Alternatively, assign the permission set to the admin user for consistency.

After assignment, open the **App Launcher** (waffle), search for **Lyra**, and select **Lyra Health**. A browser refresh or new login may be required.

#### If Lyra Health still does not appear in the App Launcher

1. **Redeploy the permission set from this repo** — assigning a permission set in the UI does not add metadata that only exists in git (for example `applicationVisibilities` and standard tab settings). Run `sf project deploy start --manifest manifest/package.xml`, or redeploy only the permission set for a faster check:
   ```bash
   sf project deploy start --source-dir force-app/main/default/permissionsets --target-org lyra-health
   ```
   Then in the org: *Setup → Permission Sets → Credentialing Workbench Access* — open **App Access** or **Assigned Apps** (wording varies by release) and ensure **Lyra Health** is listed and enabled.

2. **Confirm the Lightning app is allowed in the org** — *Setup → Apps → App Manager* → find **Lyra Health** → open details. Ensure it is a **Lightning** app and, if you see an option such as **Visible in Lightning Experience** / **Show in App Launcher**, it is turned on.

3. **Assign the permission set to the same user you are logged in as** — *Setup → Users → [your user] → Permission Set Assignments* and verify **Credentialing Workbench Access** appears. Remove and re-add the assignment if you are unsure; then **log out and back in** (or try a private browser window).

4. **Profiles that hide all custom apps** — rare, but if the user’s profile only allows a fixed list of apps and ignores add-on permission sets in your org’s policy, use **App Manager → Lyra Health → Edit** and assign the app directly to that **profile**, or clone the profile with the app enabled.

5. **Search in the launcher** — type **Lyra** in the App Launcher search box; the tile may not appear in the default “favorites” row until opened once.

**What the permission set grants for the app:** **Lyra_Health** app access, visible tabs for Provider Application, Compliance Task, Exception Log, Account, and Contact, plus **read-only** `Account` and `Contact` object access so those standard tabs load. Custom-object access remains as defined in the permission set XML; adjust in a fork if your org should not grant Account/Contact read to workbench users.

**Contributor note:** Permission set `<description>` in metadata must be **255 characters or fewer** or deploy fails with “data value too large.”

### 3. Credentialing API vs mock (before you load real data)

Real HTTP verification requires a **Named Credential** and **Remote Site**; see **Named Credential Setup (Required Before Production Use)** later in this document. Until those exist, callouts fail and errors are logged to `Exception_Log__c`.

For a **pilot or demo** without an external API, bind **`MockCredentialingService`** in `Application.cls` (see the same section). Even/odd last digit of the 10-character NPI drives Low vs High risk in the mock.

### 4. Run tests (optional but recommended)

```bash
sf apex run test --test-level RunLocalTests --target-org lyra-health --wait 10
```

---

## Part 2: AI-Augmented Development

This section captures how AI tools were used on this assignment: what worked, what failed, and how results were validated against real Salesforce behavior—not the model’s confidence.

### Provide an example of a complex prompt you used during this assignment to solve a specific Salesforce hurdle

**Context:** Apex tests for the async verification path (`ProviderVerificationQueueable`, platform events, `Application.Service` mocks) had to follow existing fflib patterns and avoid false positives from duplicate async work.

**Example prompt (composite of what was actually iterated in chat):**

> I’m extending a Salesforce DX repo that uses fflib’s `Application` factory, `ProviderVerificationQueueable`, `ComplianceTaskService`, and `MockCredentialingService`. Add or fix unit tests for the new verification flow.  
> **Constraints:** inserting `Provider_Application__c` already enqueues `ProviderVerificationQueueable` from the domain—don’t double-enqueue in the same test unless you mean to. Explain why I might see **5 vs 10** `Compliance_Task__c` rows when mixing `Test.stopTest()` and `Test.getEventBus().deliver()`. For a verify-failure test, the picklist default for `Status__c` is **New**, not null. A self-chain test with 21 records throws **Maximum stack depth** at `enqueueJob`—diagnose (duplicate jobs vs chained queueables vs org automation) and suggest the smallest fix (e.g. `@TestVisible` batch override vs dropping the test). NPI literals must stay under Apex’s integer limit. **Deliver:** concrete test changes and the `sf apex run test --tests ...` command to run.

**Why it was “complex”:** It bundled architecture (trigger + queueable + events), governor and test-framework ordering, data assertions, and numeric limits—so the assistant couldn’t hand-wave; each constraint mapped to a real failure we had already seen in deploy or test runs.

---

### Describe a time during this project where an AI tool suggested a Salesforce feature or syntax that doesn’t actually exist—or behaves that way in practice. How did you catch it?

**What happened:** When sketching metadata for a **required lookup** from `Compliance_Task__c` to `Provider_Application__c`, a draft looked like valid XML in the editor but **failed on deploy** with a field-integrity style error. The suggestion was effectively **platform-incomplete**: it didn’t align with what Metadata API expects for lookup delete behavior and integrity (e.g. omitting or mis-specifying `deleteConstraint` and related rules for a required relationship).

**How it was caught:** **`sf project deploy start`** against a real org—not “does it parse in VS Code.” The deploy error message was the source of truth; then the **Metadata API reference** for `CustomField` / lookup fields was checked to confirm required elements and allowed enum values. The fix was to set **`deleteConstraint`** explicitly to **`Restrict`**, matching the product decision to preserve compliance rows and avoid silent cascades when parent applications are constrained.

**Framing:** This wasn’t always a *made-up* API name; more often it was **syntactically fine XML that Salesforce still rejects**—same outcome for the team: the platform says no, and only deploy + docs explain why.

---

### In a professional environment, what are your top three rules for ensuring AI-generated code meets enterprise security and “clean code” standards?

**1. Same bar as human code.** AI output is treated as untrusted until it passes review, tests, and the same security checks (SAST, dependency policy, secrets hygiene). No production credentials or dumps in prompts.

**2. Small diffs, explicit ownership.** Models like to refactor or add “helpful” logging and cross-cutting behavior. In enterprise work that’s where security and maintainability drift. Keep changes scoped, match existing patterns, and if something touches auth, PII, or integration contracts, a human owns that in the PR—not the chat transcript.

**3. Write for the on-call reader.** PRs should say what was generated, what was changed, and why. If you can’t explain a line in review without reopening the model, it shouldn’t ship. **One line:** AI is a fast typist, not a bypass for review, least privilege, or accountability.

---

## Architecture Overview

```
Provider_Application__c (insert)
        │
        ▼
ProviderApplicationTrigger
        │
        ▼
ProviderApplicationDomain (fflib)
        │
        ▼
ProviderVerificationQueueable  ◄─── callout happens here (outside trigger context)
        │
        ├── [Low Risk]  ──────────────────────────────────────────────────────────►
        │                    ProviderApplicationService                            │
        │                    UnitOfWork.registerNew(Account)                       │
        │                    UnitOfWork.registerNew(Contact → Account)             │
        │                    UnitOfWork.registerRelationship(                      │
        │                        Provider_Application__c.Account__c → Account)    │
        │                    UnitOfWork.commitWork()                               │
        │                    Provider_Application__c → Status: Verified            │
        │                                           → Account__c: [new Account]   │
        │
        └── [High Risk] ──────────────────────────────────────────────────────────►
                             EventBus.publish(Verification_Event__e)               │
                                    │                                              │
                                    ▼                                              │
                             VerificationEventTrigger                              │
                                    │                                              │
                                    ▼                                              │
                             ComplianceTaskService                                 │
                             Creates Compliance_Task__c records (manual audit)     │
                             Update Provider_Application__c → Status: Verified     │

        [Any path — on failure]
        ExceptionLogger → publishes Exception_Event__e → ExceptionEventsTrigger → Exception_Log__c
```

---

## Design Patterns Used

### fflib Enterprise Framework
All core logic is built on the [fflib Apex Common](https://github.com/apex-enterprise-patterns/fflib-apex-common) library:

- **Domain Layer** (`ProviderApplicationDomain`) — encapsulates business rules on `Provider_Application__c`, prevents logic leaking into triggers
- **Service Layer** (`ProviderApplicationService`, `ComplianceTaskService`) — stateless, reusable orchestration logic
- **Unit of Work** (`fflib_SObjectUnitOfWork`) — batches all DML into a single transaction, eliminating scattered `insert`/`update` calls and keeping bulk operations safe
- **Selector Layer** — all SOQL queries go through selectors; no inline queries in business logic

### Trigger Framework
One trigger per object, one handler class. The trigger itself contains zero logic — it delegates immediately to the domain class.

### Queueable for Callouts
The NPI credentialing API call is made inside a `Queueable` class, not directly in the trigger. This is required because:
- Callouts are not allowed in triggers with uncommitted DML
- Queueable supports passing typed objects (unlike `@future` which only accepts primitives)
- Queueable can be chained for retry logic if needed

### Interface-Driven Mocking
The credentialing service implements `ICredentialingService`, allowing unit tests to inject a mock without making real HTTP calls. This follows the same pattern already used by `IExceptionLogger` in this project.

---

## Architectural Decision: Why Platform Events Only for High Risk?

This is an intentional asymmetry worth explaining.

### Low Risk — Direct DML
The Low Risk path creates a Contact and an Account. This is a **bounded, predictable action** — two records, no downstream complexity. Doing it directly in the Queueable via `fflib_SObjectUnitOfWork` is straightforward, testable, and has no meaningful downside.

### High Risk — Platform Event
The High Risk path publishes a `Verification_Event__e` Platform Event instead of directly inserting `Compliance_Task__c` records. The reasons:

1. **Decoupling** — The verification engine should not own compliance task creation logic. Publishing an event means the Queueable doesn't know or care what happens next. The compliance workflow can evolve independently.

2. **Governor limit isolation** — Platform Event consumers run in a separate execution context. With 200+ high-risk records, this prevents the Queueable from exhausting DML or CPU limits on task creation on top of the callout work it already did.

3. **Extensibility** — A Platform Event is a broadcast. In the future, compliance tasks, Slack notifications, case creation, or an external audit system can all subscribe to `Verification_Event__e` without changing the verification engine.

4. **"At-least-once" delivery** — Salesforce guarantees Platform Event delivery. A direct DML call that fails is just lost; an event that fails can be replayed.

---

## Data Model

### Provider_Application__c → Account (Low Risk path)

When a provider is verified as Low Risk, the system provisions an `Account` and `Contact` and links the Account back to the originating `Provider_Application__c` via the `Account__c` lookup field.

```
Provider_Application__c
  ├── Account__c ──────────────────────► Account
  │                                          │
  │                                       Contact (AccountId)
  ├── Status__c = "Verified"
  ├── Risk_Tier__c = "Low"
  └── Verification_ID__c = "VER-xxx"
```

**Why this matters:**
- **Traceability** — from any provider application you can navigate directly to the provisioned Account
- **Duplicate prevention (Account)** — before creating a new Account, check if `Account__c` is already populated (distinct from **NPI uniqueness** on the application row; see *Data validation assumptions* below)
- **Audit trail** — the Account's related list shows all Provider Applications that created it via the `Provider_Applications` relationship

The relationship is wired using fflib's `registerRelationship()` which resolves the Account Id after insert within the same `commitWork()` call — no second DML statement needed.

### High Risk path

```
Provider_Application__c
  ├── Status__c = "Verified"
  ├── Risk_Tier__c = "High"
  └── Compliance_Task__c (5 records via Provider_Application__c lookup)
        ├── Verify NPI with NPPES Registry
        ├── Confirm State License Validity
        ├── Review Malpractice History
        ├── Validate DEA Registration
        └── Confirm Board Certifications
```

### Data validation assumptions (`Provider_Application__c`)

These rules reflect how we expect real-world credentialing data to behave and what we enforce in Salesforce versus what we leave flexible.

| Field | Enforcement today | Rationale |
|-------|-------------------|-----------|
| **NPI_Number__c** | **Unique** (field-level unique index) | In the U.S. provider context, an NPI identifies a provider (individual or organization) for verification and audit. Treating the NPI as a natural key on the application record prevents duplicate concurrent applications for the same identifier and matches how downstream verification is keyed. |
| **NPI format** | Length 10 (text); no Luhn/checksum in metadata | Consider validation rules or normalizing input (digits only, no truncation) before callouts—depends on how dirty upstream data is. |
| **Email__c** | **Not** globally unique | One mailbox can represent **multiple** providers (shared practice email, billing coordinator, locum office). Global email uniqueness would reject legitimate cases. |
| **Same email, different NPIs** | **Allowed** | Common and expected; do not assume a 1:1 email ↔ NPI mapping unless the product is explicitly a single-user portal. |
| **When to tighten email rules** | Optional business rules | If duplicate *open* applications are a problem, consider **scoped** rules (e.g. a duplicate rule or validation only for `Status__c = 'New'` / in-progress), or uniqueness **in combination** with another key (e.g. Account or portal user)—not a blanket unique email on every row. |
| **Name fields** | **Validation rules** + optional layout “Required” | First name, last name, email, and NPI are enforced by **`Require_Identity_And_Npi`** on `Provider_Application__c` (same effective rule as schema-required, but fields stay **not** schema-required so **Credentialing Workbench Access** can grant **field-level security** for Lightning record pages). |

| **`Compliance_Task__c`** | **`Require_Application_And_Subject`** | Lookup and subject are enforced the same way so the workbench permission set can include FLS for both fields. |

**Lightning record pages and FLS:** If fields appear on a **page layout** but not on the **record** page, the usual cause is **no read access** at field level for the running user. Object CRUD alone is not enough; assign **Credentialing Workbench Access** (or mirror its `fieldPermissions` on a profile) after deploy.

**Relationship to provisioning (Low risk):** NPI uniqueness stops two application rows from claiming the same NPI. Checking `Account__c` before provisioning avoids creating a second Account when the same application is reprocessed or updated—that is a separate concern from NPI uniqueness.

---

### The honest trade-off
The asymmetry is architecturally defensible but not mandatory. A fully consistent design would either:
- Do both paths with direct DML (simpler, perfectly fine for contained requirements), or
- Do both paths via Platform Events (maximum decoupling, more infrastructure)

The mixed approach is a pragmatic middle ground: keep simple things simple, add decoupling where the action is open-ended and likely to grow.

---

## Credentialing API Integration — Open Questions & Risks

Before finalising the async architecture, the following questions should be raised with the credentialing service provider. The answers directly change how the Queueable is designed.

### 1. Does the provider support a bulk verification endpoint?

The current design makes **one HTTP callout per Provider_Application__c record**. This is the worst-case scenario for both sides — N records means N round trips.

The first question to ask the provider:

> *"Do you support a bulk NPI verification endpoint where we can submit an array of NPI numbers in a single request and receive all results in one response?"*

If yes, the architecture simplifies dramatically:

```
// Current (one callout per record — worst case)
for (Provider_Application__c app : applications) {
    CredentialingApiResponse r = service.verify(app.NPI_Number__c);
}

// Bulk endpoint (one callout for all records — ideal)
List<String> npiNumbers = collectNPIs(applications);
List<CredentialingApiResponse> results = service.verifyBulk(npiNumbers);
```

A bulk endpoint eliminates the need for Queueable chaining entirely, reduces total callout time from `N × avg_response_time` to a single request, and removes all the governor limit concerns below. **This should be the first conversation to have with the provider.**

### 2. What are the provider's rate limits?

Even with a bulk endpoint, the provider likely enforces rate limits — requests per second, requests per minute, or a max payload size. Without knowing these:

- You may get `429 Too Many Requests` silently swallowed as a successful HTTP response
- You have no basis for deciding how many records to send per job

Questions to ask:
- Max requests per minute / per hour?
- Max NPI numbers per bulk request (if bulk is supported)?
- Retry policy — do they support `Retry-After` headers on 429s?
- SLA on response time — p50 / p99 latency?

### 3. Safe callout count per Queueable job (if no bulk endpoint)

If the provider only supports one NPI per request, do **not** assume you can safely make 100 callouts per Queueable job just because Salesforce allows it. The real ceiling is lower:

| Async limit | Value |
|---|---|
| Max callouts per transaction | 100 |
| **Total callout time per transaction** | **120 seconds** |
| CPU time limit (async) | 60 seconds |
| Per-callout default timeout | 10 seconds (configurable) |

The binding constraint is **total callout time: 120 seconds**. At a conservative estimate of 3–5 seconds per credentialing API response:

| Callouts per job | Avg response time | Total callout time | Safe? |
|---|---|---|---|
| 100 | 2s | 200s | No — exceeds 120s |
| 100 | 1s | 100s | Marginal — no buffer |
| 50 | 2s | 100s | Marginal |
| 20 | 2s | 40s | Yes — comfortable |
| 10 | 5s | 50s | Yes — comfortable |

**Recommendation: cap at 20 callouts per Queueable job** until actual p99 latency from the provider is measured. This leaves headroom for slow responses and JSON parsing CPU time. Self-chain for remaining records.

If the provider's p99 latency is consistently under 500ms, increase to 50. Never go to 100 without measured data.

### 4. Timeout and retry strategy

Each callout should set an explicit timeout — do not rely on the 120-second Salesforce default:

```apex
HttpRequest req = new HttpRequest();
req.setTimeout(8000); // 8 seconds — fail fast, don't burn the 120s budget on one slow call
```

On timeout or 5xx response, log via `ExceptionLogger` and re-queue the failed record for retry rather than failing the entire batch.

---

## Platform Event Limitations at Scale

While Platform Events provide decoupling and governor limit isolation, they introduce their own constraints that matter in a high-volume credentialing context.

### Publishing Limits

| Edition | Max events/hour | Daily allocation |
|---|---|---|
| Enterprise | 25,000 | ~600,000 |
| Performance / Unlimited | 250,000 | ~6,000,000 |
| With High-Volume add-on | +25,000 | +100,000 |

A single `EventBus.publish()` call can deliver up to **100 events per Apex transaction**. For a batch of 200+ high-risk records, this means the publish must be chunked or handled across multiple Queueable executions.

If the org processes sustained high-volume applications — say, thousands of high-risk records per hour — the 25,000/hour cap on Enterprise edition becomes a real ceiling. Hitting it causes events to be dropped silently unless monitored.

### What happens when the limit is hit

Salesforce does **not** throw an exception when the hourly event limit is exceeded — it silently drops events. This means:
- No `Compliance_Task__c` records get created for those providers
- No error is surfaced unless you explicitly monitor `EventBusSubscriber` or set up a limit alert

**Mitigation in this implementation:** All publish failures are checked via the `SaveResult` returned by `EventBus.publish()` and routed through `ExceptionLogger`. Any dropped event writes an `Exception_Log__c` record, which gives the compliance team visibility to manually intervene.

### The 72-Hour Replay Window

High-volume Platform Events are retained in the Salesforce Event Bus for **72 hours**. This is useful for recovery — a failed subscriber can replay missed events using a Replay ID. However, this retention window has significant implications when the event payload contains personal data (see Data Privacy section below).

### Alternative for True High-Volume Scale

For sustained throughput beyond 250,000 events/hour, the architectural alternative is to replace Platform Events with a **Batch Apex + Custom Object queue** pattern:

```
High Risk result → insert Queue__c record (persistent)
                        │
                        ▼
               Scheduled Batch Apex → processes queue in chunks → creates Compliance_Task__c
```

This removes the event bus entirely, gives full control over retry logic, and has no hourly cap beyond standard DML limits. The trade-off is losing the pub/sub decoupling and "at-least-once" delivery guarantee.

---

## Data Privacy & Compliance — India DPDP Act 2023

> **Disclaimer:** This section reflects general architectural guidance, not legal advice. Consult qualified legal counsel for compliance decisions.

India's **Digital Personal Data Protection (DPDP) Act 2023** applies to any processing of personal data of Indian residents, including provider NPI numbers, names, and contact information flowing through this system.

### The Core Problem: PII in the Event Bus

When `Verification_Event__e` is published, its payload is retained in the Salesforce Event Bus for **72 hours** for replay purposes. If the event contains personal data fields — provider ID, NPI, risk tier — that data sits in an intermediate store beyond the immediate processing window.

Under **Section 8(7) of the DPDP Act**, personal data must be erased once the purpose for which it was collected is fulfilled. If the purpose of the event is to trigger `Compliance_Task__c` creation, that purpose is fulfilled the moment the subscriber processes it — not 72 hours later.

This creates a direct tension: **Salesforce's default 72-hour replay retention may violate the DPDP storage limitation principle** for data processed after the purpose is complete.

### How This Implementation Addresses It

**Principle: minimize PII in the event payload.**

`Verification_Event__e` is designed to carry only:
- `Provider_Application_Id__c` — a Salesforce record ID (not personal data)
- `Risk_Tier__c` — a classification value (not personal data)

The subscriber trigger looks up the actual provider details from `Provider_Application__c` at processing time. This means:
- No name, NPI, email, or other PII ever enters the event bus
- The 72-hour retained payload contains only opaque identifiers
- Actual personal data stays in `Provider_Application__c` where it is subject to proper data governance, field-level security, and audit trails

### DPDP Key Obligations for This System

| Obligation | DPDP Reference | Implementation |
|---|---|---|
| Data minimization | Section 6 | Event payload contains only record IDs, no PII |
| Storage limitation | Section 8(7) | PII stays in SObject records, not in the event bus |
| Purpose limitation | Section 8 | Event published solely to trigger compliance workflow |
| Cross-border transfers | Section 16 | Salesforce data residency must be verified — India DC preferred for Indian provider data |

### Cross-Border Data Transfer

Section 16 of the DPDP Act restricts transfers of personal data to countries on a government-maintained restricted list (effective ~May 2027). If this system is deployed on a Salesforce instance hosted outside India, the `Provider_Application__c` records containing provider PII may constitute a restricted cross-border transfer.

**Recommended mitigation:** Deploy on Salesforce's India region (`IN` data center) or implement a data residency policy that keeps Indian provider records on India-hosted infrastructure.

### Penalties for Non-Compliance

| Violation | Maximum Penalty |
|---|---|
| Storage limitation breach (Section 8) | INR 50 crore (~$6M USD) per instance |
| Cross-border transfer violation (Section 16) | INR 250 crore (~$30M USD) per instance |

For a healthcare credentialing platform handling sensitive provider data, these are material risks.

---

## Bulk Safety (200+ Records via Data Loader)

| Concern | How it's handled |
|---|---|
| Callout per record | Queueable chains one job per record; no per-record callout in a loop |
| DML in loops | All DML goes through `fflib_SObjectUnitOfWork.commitWork()` — one DML statement per SObject type |
| SOQL in loops | All queries go through Selector classes, called once before loops |
| Heap size | JSON parsing in the callout mock is scoped to the Queueable; no large payloads held in trigger context |
| Platform Event publish limits | `EventBus.publish(List<Verification_Event__e>)` — bulk publish in one call |

---

## Error Handling Framework

The project includes a pre-built exception framework:

- `IExceptionLogger` / `ExceptionLogger` — interface + implementation for logging errors
- `Exception_Event__e` — Platform Event that carries error context (class, method, line number, stack trace, payload)
- `ExceptionEventsTrigger` — consumes the event and writes a persistent `Exception_Log__c` record
- All errors in the verification engine are caught and routed through `ExceptionLogger` — no failure silently drops

This means an API timeout or DML error on one record does not fail the entire batch.

---

## Project Structure

```
force-app/main/default/
├── classes/
│   ├── Application.cls                           # fflib Application factory (service / UoW bindings)
│   ├── ProviderApplicationDomain.cls             # fflib domain (trigger delegates here)
│   ├── ProviderApplicationSelector.cls           # SOQL for Provider_Application__c
│   ├── ProviderApplicationService.cls            # Low risk orchestration
│   ├── ProviderVerificationQueueable.cls         # Async callout + routing
│   ├── VerificationEventHandler.cls              # fflib domain for Verification_Event__e subscriber
│   ├── CredentialingService.cls                  # API callout implementation
│   ├── ICredentialingService.cls                 # Interface for mocking
│   ├── CredentialingApiMock.cls                  # HttpCalloutMock for tests
│   ├── ComplianceTaskService.cls                 # High risk task creation
│   ├── ExceptionLogger.cls                       # Error logging
│   ├── IExceptionLogger.cls                      # Error logging interface
│   └── fflib_*/                                  # fflib framework (70 classes)
├── triggers/
│   ├── ProviderApplicationTrigger.trigger        # Delegates to ProviderApplicationDomain
│   ├── VerificationEventTrigger.trigger          # Consumes Verification_Event__e
│   └── ExceptionEventsTrigger.trigger            # Consumes Exception_Event__e
├── layouts/                                      # Page layouts for Provider Application, Compliance Task, Exception Log
└── objects/
    ├── Provider_Application__c/                  # Core object (NPI, Status, Risk_Tier)
    ├── Compliance_Task__c/                       # Manual audit tasks
    ├── Verification_Event__e/                    # High risk platform event
    ├── Exception_Event__e/                       # Error platform event
    └── Exception_Log__c/                         # Persistent error log
```

---

## Test Coverage

Test classes target the verification engine, services, and platform-event paths with explicit field assertions (not just DML success). Tests use:
- `Application.Service` mocks (`ICredentialingService`, `IExceptionLogger`) and `@TestVisible` hooks where needed for isolated scenarios
- `CredentialingApiMock` implementing `HttpCalloutMock` when exercising HTTP callout code paths
- `fflib_ApexMocks` where service doubles are built with the fflib mocking toolkit

---

## Deployment

For first-time setup (App Launcher, permission set, credentialing choice), start with [Using this repo in a new Salesforce org](#using-this-repo-in-a-new-salesforce-org) above.

```bash
# Authenticate to your org
sf org login web --alias lyra-health

# Deploy all metadata
sf project deploy start --manifest manifest/package.xml --target-org lyra-health

# Run all tests
sf apex run test --test-level RunLocalTests --target-org lyra-health --wait 10
```

---

## Named Credential Setup (Required Before Production Use)

`CredentialingService` makes its callout via a Salesforce Named Credential rather than a hardcoded URL. This keeps the endpoint and authentication out of code and allows different credentials per environment (sandbox vs production) without any code changes.

### Step-by-step

1. **Setup → Security → Named Credentials → New Legacy**

   | Field | Value |
   |---|---|
   | Label | `Credentialing API` |
   | Name | `Credentialing_API` ← must match exactly — this is what `callout:Credentialing_API` resolves to |
   | URL | Base URL of the credentialing provider e.g. `https://api.credentialing-provider.com` |
   | Identity Type | Named Principal or Per User depending on provider auth model |
   | Authentication Protocol | As required by provider (Basic, OAuth 2.0, JWT, etc.) |

2. **Setup → Security → Remote Site Settings → New**

   Add the base URL of the credentialing provider. Salesforce blocks all outbound callouts to URLs not listed here.

   | Field | Value |
   |---|---|
   | Remote Site Name | `Credentialing_API` |
   | Remote Site URL | Same base URL as the Named Credential |
   | Active | ✅ |

3. **Swap the service binding** in `Application.cls` from `MockCredentialingService.class` back to `CredentialingService.class`:

   ```apex
   ICredentialingService.class => CredentialingService.class
   ```

### Local / Manual Testing Without a Real Endpoint

Without a Named Credential configured, the Queueable callout will throw a `CalloutException` which is caught and written to `Exception_Log__c`. The `Provider_Application__c` record will not be updated.

To test the full flow end-to-end without a real credentialing service, `MockCredentialingService` is included in this project. It simulates the API locally — no HTTP calls are made:

- **Even NPI number** (e.g. `1234567890`) → returns `Low` risk → creates Contact + Account
- **Odd NPI number** (e.g. `1234567891`) → returns `High` risk → creates 5 `Compliance_Task__c` records

To activate it, set `Application.cls` to:

```apex
ICredentialingService.class => MockCredentialingService.class
```

Since the Queueable runs asynchronously, wait 5–10 seconds after inserting the record then refresh to see the results.