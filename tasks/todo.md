# WO-001940 (SDD01) — Class Valuation: Require Reason Code (Shortcut Dim 4) on Sales Invoices

## Requirement
On unposted Sales Invoices, require Shortcut Dimension 4 (Reason Code) on the LINE(S).
When a user tries to **post** or **release** an invoice with a line missing the Reason
Code, show a blocking popup that names the offending line(s). No UI/layout changes.

## Decisions applied (defaults — confirm with customer if needed)
- [x] **Scope:** Sales Invoices only (Document Type = Invoice).
- [x] **Triggers:** Both Post and Release.
- [x] **Lines in scope:** Lines with a real `Type` (`<> " "`) and a `No.` — blank / comment /
      description-only lines are skipped.
- [x] **Reason Code source:** Read `Shortcut Dimension 4 Code` dynamically from G/L Setup
      (not hardcoded). If unconfigured, nothing is enforced.
- [x] **Popup wording:** Lists invoice no. + missing line numbers; instructs user to add a
      Reason Code before releasing/posting. (Customer may reword.)

## Plan
- [x] Confirm exact event signatures from BC v28 symbols
      (`Sales-Post.OnBeforePostSalesDoc`, `Release Sales Document.OnBeforeReleaseSalesDoc`).
- [x] Confirm `DimensionManagement.GetShortcutDimensions` + namespaces/fields.
- [x] Implement codeunit `50100 "CV Reason Code Dim Check"` with two subscribers + shared check.
- [x] Compile locally with `alc` — zero errors / zero warnings.
- [x] Add self-documenting `brief`/`description` to app.json.
- [x] Produce uploadable `.app` artifact.

## Implementation
- `src/CVReasonCodeDimCheck.Codeunit.al` — codeunit 50100.
  - `OnBeforePostSalesDoc` subscriber → `CheckSalesInvoiceLinesHaveReasonCode`.
  - `OnBeforeReleaseSalesDoc` subscriber → same check.
  - Uses `GetShortcutDimensions(DimSetID, ShortcutDimCode)`; index `[4]` = Shortcut Dim 4.
  - `Error()` aborts the post/release and renders the popup.

## Verification
- [x] **Compiles clean** with AL compiler 17.0 against the project's v28 symbols
      (exit 0, no errors/warnings). Clean compile also validates that the event-subscriber
      signatures match the published BC events.
- [ ] **Runtime test in sandbox** — NOT done locally. Requires interactive Microsoft sign-in
      to `SB-DEV-ClassValuation-...` which cannot be completed headlessly. Needs to be run
      from VS Code (F5 / Publish) by someone with sandbox access.

### Manual test script (run in sandbox after publish)
1. Ensure G/L Setup → Shortcut Dimension 4 Code = the Reason Code dimension.
2. New Sales Invoice, add a line, leave its Reason Code (Dim 4) blank.
3. Click **Release** → expect blocking popup naming the line. ✗ release blocked.
4. Click **Post** → expect same blocking popup. ✗ post blocked.
5. Set the line's Reason Code, then Release/Post → succeeds.
6. Add a description-only line (Type blank) with no Reason Code → does NOT block.

## Deliverable
- `Default Publisher_GeneratedProject6_1.0.0.0.app` — upload to sandbox for review/approval,
  then to production per the SDD.

## Open items for customer/PM
- Estimated hours (doc says "See WO-001940" — not in the SDD).
- Confirm the 5 defaults above, especially line scope (skip zero-qty lines too?).
