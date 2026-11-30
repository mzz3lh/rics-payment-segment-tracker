# ADR-017: Where the paid amount is derived and how it reaches the events

| | |
|---|---|
| Status | proposed |
| Date | 2026-11-30 |
| Requirement IDs | REQ-028, REQ-008, REQ-014 |
| Decided by | pending: a human decides at the architecture validation gate |

## Context
REQ-028 (AMD-010) adds a paid subscription amount in GBP from Subs.vwSubsPayments 'Subs Paid GBP', landed in a new bronze table. A contact-year's paid amount is the sum of its live rows' subs_paid_gbp, with no floor and no date filter (RULE-184, RULE-189). It must sit on the same event that carries the invoiced amount, chosen by RULE-098's order alone and never from amount_status (RULE-185, Q-070), and be null on every other event and where the contact-year has no payment row (RULE-186). It is copied to gold as an additive measure (RULE-190), and the last full Campaign Year totals gain a total paid amount and a paid amount on no event: the contact-years with payments but no Join, Renewal or Readmission event in that contact and amount Campaign Year (RULE-187, RULE-191, Q-071). The invoiced amount and amount_status must not change (RULE-188). Today the carrier is decided in one place, Layercake.usp_load_silv_event_amount (MOD-010), which writes silv_event_amount; usp_load_silv_membership_events_segments and usp_load_fact_membership_events_segments (MOD-012) copy its values to silver and gold events (ADR-001). The contact-year paid amount is needed by two readers: the event amounts and the paid-on-no-event total. There is more than one sound way to place the derivation and the carrier.

## Options
### Option A: Option A: on silv_event_amount, from a shared contact-year view
A new view, Layercake.vw_silv_contact_year_paid_amount, gives one row per contact and Campaign Year that has live brnz_subs_payment rows, with the RULE-184 sum. usp_load_silv_event_amount puts that value on the event it already chooses as the amount event, in a new silv_event_amount.paid_amount_gbp column, and null elsewhere. The existing segment loads copy it to silv_membership_events and fact_membership_events like the invoiced amount, and the gold check gains the paid amount. usp_report_last_full_year_totals reads the view and silv_event_amount for the paid-on-no-event total.

Trade-offs: The carrier stays defined once, in the load that already applies RULE-098, so the paid and invoiced amounts can never land on different events, and the contact-year rule is defined once in the view for both readers. The data flow follows the existing invoiced-amount path, so the Developer and Tester reuse known structures. Changes three built procedures and three built tables (one nullable column each) as well as the report and the run. The view is recomputed on each read; at the expected volume (low millions of payment rows) that is cheap with an index on the bronze table.

### Option B: Option B: a persisted contact-year paid amount table with its own load
A new silver table, one row per contact and Campaign Year with its paid amount and a flag for whether a Join, Renewal or Readmission event carries it, loaded by its own procedure after the event amounts. The events segment load joins it to the carrier event, and the report reads the table directly.

Trade-offs: The paid amount and the no-event flag are stored and easy to inspect and test on their own, and silv_event_amount and its load are left untouched. But the carrier has to be identified again outside usp_load_silv_event_amount (or exposed from it), so RULE-098's order lives in two places and the two amounts could drift onto different events if one is changed. Adds a table, a load, a run step and its logging, so more objects to build, roll back and run every day.

### Option C: Option C: derive it in the silver events segment load
usp_load_silv_membership_events_segments sums the bronze rows itself and places the result on the carrier, worked out again there from event type, date and event_id; silv_event_amount is unchanged. The report computes the no-event total from bronze and the events.

Trade-offs: Fewest objects changed (no change to silv_event_amount or its load). But RULE-098's order is coded twice, the contact-year sum is coded twice (load and report), and the paid amount is not visible in silv_event_amount beside the invoiced amount it must sit with, which makes tracing and testing the pairing harder.

## Recommendation
Option A: Option A: on silv_event_amount, from a shared contact-year view. RULE-185 requires the paid amount to sit on exactly the event that carries the invoiced amount, chosen by RULE-098's order alone. Option A keeps that choice in the one load that already makes it, so the two amounts cannot diverge, and keeps the RULE-184 sum in one view used by both the events and the paid-on-no-event total. It reuses the invoiced-amount path end to end (silv_event_amount, the two segment loads, the gold check), which keeps the change small per object and familiar to build and test. Option B's stored table buys little at this volume and duplicates the carrier rule; Option C duplicates both rules.

## Decision
Pending: filled in by a human at the architecture validation gate.

## Consequences
Design: new entities Layercake.brnz_subs_payment, Layercake.usp_load_brnz_subs_payment and Layercake.vw_silv_contact_year_paid_amount; paid_amount_gbp decimal(19,4) null added to Layercake.silv_event_amount, Layercake.silv_membership_events and Layercake.fact_membership_events through change scripts; usp_load_silv_event_amount, usp_load_silv_membership_events_segments and usp_load_fact_membership_events_segments changed to write and check it; usp_report_last_full_year_totals gains 'paid_amount_gbp_total' and 'paid_amount_gbp_no_event_total'; usp_run_payment_segments gains the bronze payment load. Module plan: MOD-033 lands the bronze table; MOD-034 builds the view and carries the paid amount through silv_event_amount to silver and gold events; MOD-035 changes the report and the run and completes the handover. Under Option B the plan would instead add a silver table and load in MOD-034 and leave usp_load_silv_event_amount unchanged; under Option C, MOD-034 would change only the silver and gold segment loads and the event tables. In every option the invoiced amount, amount_status and the daily counts are unchanged, because paid_amount_gbp is not a daily count input.
