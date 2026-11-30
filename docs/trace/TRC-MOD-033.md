# Traceability: MOD-033

Checked by the Product Owner before the pre-merge review: requirement, acceptance criteria, test conditions, latest results.

**Result:** no gaps; 4 review flag(s).

| Requirement | Title | Acceptance criteria | Test conditions | Results | Status |
|---|---|---|---|---|---|
| REQ-028 | Paid subscription amount from Subs payments, alongside the invoiced amount | AC-028-01 | TC-033-001, TC-033-002, TC-033-003, TC-033-004, TC-033-005, TC-033-006, TC-033-007, TC-033-008, TC-033-009, TC-033-010, TC-033-011, TC-033-012, TC-033-013 | pass | met |

## Review flags

- deviation: Q-075 (is Rec ID unique in Subs.vwSubsPayments) is still open. Built on the working default (ASM-017, MP-001): one bronze row per Rec ID. A repeated Rec ID fails the load with 2627 at the primary key of the staging table, logs Failed, re-raises and leaves bronze unchanged. Rows with a NULL Campaign Year are landed. Before production, a human must run the count-only check on Subs.vwSubsPayments (rows against distinct Rec ID, and rows and Subs Paid GBP with no Campaign Year). MOD-035's runbook lists that check.
- deviation: TC-033-013 failed in loop 1 with error 451 because of a test defect: sys.indexes.type_desc was compared without COLLATE DATABASE_DEFAULT (ASM-018). The test design was reopened for that select only and approved. The table and load were not changed for it.
- assumptions the Product Owner made for MOD-033: ASM-018 (docs/assumptions.md)
- handover documentation deferred to the handover (po.py handover)

Sources: docs/specs/SPEC-001.json, docs/design/MP-001.json, docs/test/TCS-MOD-033.json, docs/dev/CN-MOD-033.json, docs/test/TR-MOD-033-1.json
