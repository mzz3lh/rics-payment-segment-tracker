# Traceability: MOD-038

Checked by the Product Owner before the pre-merge review: requirement, acceptance criteria, test conditions, latest results.

**Result:** no gaps; 4 review flag(s).

| Requirement | Title | Acceptance criteria | Test conditions | Results | Status |
|---|---|---|---|---|---|
| REQ-032 | Paid amount reconciliation by Campaign Year for report owners | AC-032-01, AC-032-02, AC-032-03, AC-032-04 | TC-038-001, TC-038-006, TC-038-002, TC-038-003, TC-038-004, TC-038-005, TC-038-007, TC-038-008, TC-038-009 | pass | met |
| REQ-029 | Full paid amount in gold, including the amount no event carries | AC-029-10 | TC-038-010 | pass | met |

## Review flags

- deviation: Grant script src/sql/grants/MOD-038.sql uses the placeholder role [<reporting_role>] for EXECUTE on Layercake.usp_report_paid_amount_reconciliation, because the design names the existing reporting role but not its name. A human replaces the placeholder and runs the script at handover (RULE-208).
- deviation: TC-038-010 (test_MOD038) could not pass on any build. It filtered tSQLt.Private_RenamedObjectLog on PARSENAME(r.OriginalName, 2) = N'Layercake', but tSQLt stores only the bracketed object name there. The question was raised (ASM-022 to ASM-024), and the test design was reopened for TC-038-010 only to delete that one filter line (decided under Mike's delegation, 2026-12-02). This was a defect in the test. No code was changed for it.
- assumptions the Product Owner made for MOD-038: ASM-022, ASM-023, ASM-024 (docs/assumptions.md)
- handover documentation deferred to the handover (po.py handover)

Sources: docs/specs/SPEC-001.json, docs/design/MP-001.json, docs/test/TCS-MOD-038.json, docs/dev/CN-MOD-038.json, docs/test/TR-MOD-038-2.json
