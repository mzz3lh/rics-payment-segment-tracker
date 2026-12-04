# At a glance: RICS Payment Segment Tracker

## What it is for

The RICS Payment Segment Tracker extends the existing membership reporting (the Layercake solution) to show how members pay and how much. Every membership event, paid member and daily member count can be split by payment method, payer type (Individual or Corporate) and concession type. Joins, Renewals and Readmissions carry the amount invoiced and the amount paid, in GBP, and the paid amount in gold adds up to the Subs payments figures. Members' country and region follow their local group, as the business's regional figures do.

<!-- evidence: docs/specs/SPEC-001.json#Adds financial segments and invoiced amounts; docs/specs/SPEC-001.json#REQ-005; docs/specs/SPEC-001.json#REQ-006; docs/specs/SPEC-001.json#REQ-008; docs/specs/SPEC-001.json#REQ-026; docs/specs/SPEC-001.json#REQ-027; docs/specs/SPEC-001.json#REQ-028; docs/specs/SPEC-001.json#REQ-029 -->

## What it contains

The main flows:

- Subscription invoices, invoice lines, corporate subscriptions and CRM concession types give each member a payment method, payer type and concession per Campaign Year, which reach every event and the daily counts.
- Member invoice statuses give the invoiced amount on events, and the derived retirement date that sets Practising / Retired.
- Subs payments give the paid amount, on events or on no event.
- CRM local groups give each member's country and region.

| Object | What it holds or does |
|---|---|
| Layercake.silv_member_year_attributes | Each member's payment method, payer type and concession per Campaign Year |
| Layercake.fact_membership_events | The gold event fact, with segments, invoiced and paid amounts |
| Layercake.fact_daily_member_count_detail | The gold daily member counts, by segment and local group |
| Layercake.fact_paid_amount_no_event | The paid amount of member-years with no Join, Renewal or Readmission |
| Gold dimensions | Labels for payment method, payer type, concession type, currency and local group |
| Bronze tables and silver lists | Copies of the sources, and the lists that map their codes |
| Adjustment history and as-known-at functions | Every change to past daily counts, and the counts as they stood at any time |
| Read-only reports | Profiling, coverage, retirement comparison, employer findings, totals and the paid amount reconciliation |

<!-- evidence: docs/design/DES-001.json#Layercake.silv_member_year_attributes; docs/design/DES-001.json#Layercake.silv_event_amount; docs/design/DES-001.json#Layercake.vw_silv_derived_retirement_date; docs/design/DES-001.json#Layercake.silv_daily_count_adjustment; docs/design/DES-001.json#Layercake.fn_silv_daily_count_detail_as_known_at; docs/specs/SPEC-001.json#REQ-002; docs/specs/SPEC-001.json#REQ-003; docs/specs/SPEC-001.json#REQ-007; docs/specs/SPEC-001.json#REQ-010; docs/specs/SPEC-001.json#REQ-014; docs/specs/SPEC-001.json#REQ-017; docs/specs/SPEC-001.json#REQ-019; docs/specs/SPEC-001.json#REQ-020; docs/specs/SPEC-001.json#REQ-026; docs/specs/SPEC-001.json#REQ-027; docs/specs/SPEC-001.json#REQ-028; docs/specs/SPEC-001.json#RULE-193; docs/specs/SPEC-001.json#REQ-032; docs/dev/CN-MOD-037.json#Layercake.fact_paid_amount_no_event; docs/dev/CN-MOD-030.json#objects_changed -->

## How it runs

One procedure is scheduled: the daily run, Layercake.usp_run_daily_load. It runs the Phase 1 steps, then the segment run (Layercake.usp_run_payment_segments), which ends by checking that the gold paid amount matches the payments landed, then the daily member counts. When and how often it runs is still to be confirmed. A failed step changes nothing, so once the cause shown in the load log is dealt with, the daily run is simply run again, with no clean-up.

<!-- evidence: docs/specs/SPEC-001.json#RULE-123; docs/specs/SPEC-001.json#RULE-125; docs/specs/SPEC-001.json#RULE-158; docs/specs/SPEC-001.json#RULE-202; docs/dev/CN-MOD-029.json#usp_run_daily_load now runs, under one run_id and in this order; docs/design/MP-001.json#and the check as its last step; src/sql/Layercake/Procedures/Layercake.usp_run_daily_load.sql#recovery is simply re-running this -->

## Data quality checks

The daily run writes all of these.

- **Load log** (Layercake.etl_run_log): one row per step of every run; 'Failed' means that step stopped and later steps did not run. It also holds the daily gold paid amount check, whose 'Failed' row names the Campaign Years where gold and the payments differ.
- **Anomaly table** (Layercake.silv_data_anomaly): one row per case where source data breaks an agreed rule, for example an invoice with no event. Figures are not changed; the source needs correcting.
- **Adjustment history** (Layercake.silv_daily_count_adjustment), with its review view: each change a run made to past daily counts.
- **Pending daily rebuilds**: a record only; no action needed.
- **Progress log counts**: corporate subscription rows not landed, as repeats or for having no Campaign Year (check after each run), and how many members the daily count worked out again.

When one shows a problem, read the error or the case, deal with the cause in its source, and let the next daily run correct the figures.

<!-- evidence: docs/dev/CN-MOD-002.json#with status 'Success' or 'Failed'; src/sql/Layercake/Procedures/Layercake.usp_check_gold_paid_amount.sql#gold_paid_amount_check; docs/specs/SPEC-001.json#RULE-203; src/sql/Layercake/Tables/Layercake.silv_data_anomaly.sql#Rows where the data does not match the agreed rules; docs/specs/SPEC-001.json#RULE-043; docs/specs/SPEC-001.json#RULE-112; docs/specs/SPEC-001.json#RULE-122; docs/specs/SPEC-001.json#RULE-110; docs/specs/SPEC-001.json#RULE-129; docs/specs/SPEC-001.json#RULE-135; docs/specs/SPEC-001.json#RULE-139; docs/specs/SPEC-001.json#RULE-153; docs/specs/SPEC-001.json#RULE-125; docs/design/DES-001.json#inserts new cases, deletes cases that no longer apply -->

## What is still open

- Working answers on the paid amount (Q-070 to Q-081) and the decision on Q-082 await Mike's review.
- Open questions on payment method, payer type, concessions and amounts (for example Q-001, Q-002, Q-008, Q-011, Q-012, Q-027) rest on stated assumptions.
- Steps for a person at handover: role grants, the Subs payments count check, mapping item codes, the reconciliation scripts for the local group, the speed check on production and the employer data quality note.
- The run schedule and who deploys are still to be confirmed.

See Known limitations.

<!-- evidence: docs/answers.md#ASM-017 (Q-070 to Q-074) accepted as working answers for Mike's end review; docs/answers.md#ASM-019 (Q-076 to Q-081) accepted as working answers for Mike's end review; docs/assumptions.md#ASM-020; docs/specs/SPEC-001.json#Q-001; docs/specs/SPEC-001.json#Q-002; docs/specs/SPEC-001.json#Q-008; docs/specs/SPEC-001.json#Q-011; docs/specs/SPEC-001.json#Q-012; docs/specs/SPEC-001.json#Q-027; docs/dev/CN-MOD-038.json#A human replaces the placeholder and runs the script at handover; docs/specs/SPEC-001.json#RULE-192; docs/answers.md#Q-034 line-type mapping seed; docs/specs/SPEC-001.json#AC-027-14; docs/specs/SPEC-001.json#RULE-142; docs/answers.md#MOD-014 employer data quality note; docs/setup/ENVIRONMENTS.md#Humans deploy -->

## Where to find the detail

- [Solution overview](01-solution-overview.md): purpose, scope, the modules and what each requirement delivers
- [Architecture and data model](02-architecture.md): every table, view and procedure, and its rules
- [Data lineage](03-data-lineage.md): where each value comes from and how it is derived
- [Operational runbook](04-runbook.md): how to run, monitor, recover and deploy the loads
- [Test summary](05-test-summary.md): how the solution was tested and every test result
- [Known limitations](06-known-limitations.md): open questions, assumptions, gaps and next steps
- [Glossary](07-glossary.md): the terms and codes used in the pack
- [Data quality guide](08-data-quality.md): the tables that record the health of the data and runs, and what to do about them
