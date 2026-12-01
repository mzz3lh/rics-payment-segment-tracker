# ADR-018: How the paid amount on no event reaches gold

| | |
|---|---|
| Status | accepted |
| Date | 2026-12-01 |
| Requirement IDs | REQ-029, REQ-030 |
| Decided by | Mike, 2026-12-01 |

## Context
REQ-029 (RULE-193 to RULE-195, Q-076, Q-077 answered by ASM-019) adds a gold fact, Layercake.fact_paid_amount_no_event, at contact-year grain. It holds the paid amount that no Join, Renewal or Readmission event carries, its Bad Debt Write Off part (REQ-030, RULE-199, RULE-200) and the existing segment keys. Working out a row involves real business rules: the set is the contact-years in vw_silv_contact_year_paid_amount with no silv_event_amount row for that contact and amount Campaign Year; payment method, payer type and concession come from silv_member_year_attributes (0 where there is none); country, local group and own country come from vw_silv_contact_local_group; grade and membership status follow the Phase 1 event rules as at the Campaign Year's start; and the gold country_id follows the gold country by local group pattern (ADR-015). RULE-193 leaves it to the design whether a silver table sits behind the fact, and AC-029-06 checks the rerun counts of the fact load 'and of any silver table behind it'. Every other gold fact in the solution copies a silver table (ADR-001: segment keys and amounts are worked out in silver and copied to gold by key).

## Options
### Option A: Option A: silver table behind the gold fact
A new Layercake.silv_paid_amount_no_event, at the same grain, holds the set, the two amounts and the silver segment ids, loaded by its own procedure after silv_event_amount. A second procedure copies it to fact_paid_amount_no_event, mapping country_id to the gold country by local group and copying everything else. Both apply only differences.

Trade-offs: One more table and one more load to build, test and run, and the rows are stored twice (a few thousand contact-years a year, so negligible). In return the business rules live in silver as for every other fact, gold is a plain copy with the same gold country mapping as fact_membership_events, the silver result can be tested on its own, and the layering matches ADR-001, so the Developer and Tester follow an established pattern.

### Option B: Option B: gold fact loaded directly from silver sources
A single procedure works out the set, amounts and segments from vw_silv_contact_year_paid_amount, silv_event_amount, silv_member_year_attributes, vw_silv_contact_local_group, silv_member_base and ref_campaign_year_config, maps country_id to gold, and writes fact_paid_amount_no_event directly. No silver table.

Trade-offs: Fewer objects, one load step and no stored copy. But a gold load then holds silver business rules (the no-event set, the 1 October grade and status, the segment fallbacks), unlike every other gold load in the solution; silver has no record of the no-event contact-years for other silver readers or tests; and a change to a rule means changing the gold load.

## Recommendation
Option A: Option A: silver table behind the gold fact. It keeps the layering every other fact in the solution follows (ADR-001): rules in silver, gold a copy with the shared gold country mapping. The extra table is small, and AC-029-06 already expects a silver table may sit behind the fact. The cost is one more load in the segment run, which is a few seconds at this volume.

## Decision
Option A: a silver table, Layercake.silv_paid_amount_no_event, sits behind the gold fact Layercake.fact_paid_amount_no_event, which is a plain copy with the gold country by local group mapping. Decided by Mike at the architecture validation gate (project thread, 2026-12-01). Mike also confirmed that gender is not added as a key to the no-event fact.

## Consequences
Design: adds Layercake.silv_paid_amount_no_event and Layercake.usp_load_silv_paid_amount_no_event, plus Layercake.fact_paid_amount_no_event and Layercake.usp_load_fact_paid_amount_no_event, both run by usp_run_payment_segments (silver after silv_event_amount, gold after the gold event segment load). Module plan: MOD-037 builds all four and changes usp_run_payment_segments. Under Option B the silver table and its load would be dropped from MOD-037, the gold load would take over the silver rules, and AC-029-06's silver counts would not apply.
