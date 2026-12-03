# Data quality guide: RICS Payment Segment Tracker

## What the checks are for

The solution keeps tables that record how its loads ran and what they changed, so that the people who look after the data, such as a support analyst, a report owner or a data steward, can see whether the figures are complete and up to date, and when and how far they moved. This guide so far covers the load log, the two tables that record changes to the daily member counts, which the daily count correction (MOD-022) writes or changes, and the count of corporate subscription rows that the corporate subscription load does not land because they repeat a row it already lands (MOD-024). The data problems found in the source data are recorded separately, in the anomaly table Layercake.silv_data_anomaly; its anomaly types are explained in the Glossary and Known limitations.

| Table | What it is for |
|---|---|
| Layercake.etl_run_log (the load log) | One row for each run of each load: whether it succeeded, how many rows it added, changed and removed, and the error if it failed |
| Layercake.silv_daily_count_adjustment (the adjustment history), read through the review view Layercake.vw_silv_daily_count_adjustment_review | Every change a run made to daily member counts already loaded, so you can see how far past figures moved, in which run and when |
| Layercake.etl_daily_count_pending_rebuild (pending daily rebuilds) | A note, written by some Phase 1 loads, that a change reaches back into daily counts already loaded; since MOD-022 a record for information only |
| Layercake.etl_progress_log (the progress log), sub-step 'repeated_key_rows_not_landed' | For each run of the corporate subscription load, how many source rows it did not land because they repeat a contact, scheme and Campaign Year it already lands |

<!-- evidence: docs/design/DES-001.json#load logging; docs/dev/CN-MOD-002.json#with status 'Success' or 'Failed'; docs/specs/SPEC-001.json#REQ-019; docs/specs/SPEC-001.json#so that the numbers on a particular day can be worked out when needed; docs/answers.md#so the size of the drift up to now can be read from it; docs/design/DES-001.json#Layercake.silv_daily_count_adjustment; docs/design/DES-001.json#Layercake.vw_silv_daily_count_adjustment_review; src/sql/Layercake/Tables/Layercake.etl_daily_count_pending_rebuild.sql#RETROSPECTIVE CHANGE LOG; docs/design/adr/ADR-007-how-the-daily-load-finds-the-past-dates-to-correct.md#etl_daily_count_pending_rebuild stays as a diagnostic; docs/design/MP-001.json#Daily count correction of every changed past date, with adjustment history; src/sql/Layercake/Tables/Layercake.silv_data_anomaly.sql#Rows where the data does not match the agreed rules; docs/specs/SPEC-001.json#RULE-129; docs/design/DES-001.json#ADR-010 etl_progress_log sub-step 'repeated_key_rows_not_landed'; docs/design/adr/ADR-010-how-the-corporate-subscription-load-logs-rows-not-landed-as-.md#Option A: Sub-step row in etl_progress_log; docs/design/MP-001.json#MOD-024 -->

## Data quality tables

### Load log (Layercake.etl_run_log)

The load log is the record of every load run. One row is one run of one load step; the loads that run together in one daily run share one run identifier.

| Column | What it tells you |
|---|---|
| log_id | The number of this row; other tables point to it, for example the adjustment history's load_id |
| run_id | The run the step belongs to; every step of one daily run has the same run_id |
| layer, step_name | Which load ran. The daily count load is recorded under layer 'silver' and step 'silv_daily_count' |
| status | 'Success' when the step finished, 'Failed' when it stopped with an error |
| rows_inserted, rows_updated, rows_deleted | How many rows the step added, changed and removed (for bronze tables, marked as deleted) |
| error_message | For a failed step, the error that stopped it |

Since MOD-022, the counts on the daily count step are the differences it actually wrote to the two daily count tables, Layercake.silv_daily_count_detail and Layercake.silv_daily_count: cells added, changed and removed, including corrections to past dates. In Phase 1 the step counted every row it wrote again and never an update. So 0, 0 and 0 on that step means the daily counts did not change at all in that run.

<!-- evidence: docs/answers.md#Layercake.etl_run_log.log_id (bigint identity, one row per step); docs/specs/SPEC-001.json#Layercake.etl_run_log.run_id; docs/dev/CN-MOD-016.json#every step logs under that one run_id; docs/test/TCS-MOD-022.json#step 'silv_daily_count', Phase 1 statuses 'Success' and 'Failed'; docs/assumptions.md#(layer, step_name, status, rows_inserted, rows_updated, rows_deleted); docs/test/TCS-MOD-002.json#non-NULL error_message; docs/dev/CN-MOD-002.json#with status 'Success' or 'Failed'; docs/design/DES-001.json#Layercake.etl_run_log.log_id of the daily count step that wrote the row; docs/dev/CN-MOD-022.json#rows_inserted, rows_updated and rows_deleted in the step's etl_run_log row now count the differences actually written to both daily tables, where Phase 1 logged every re-inserted row and always 0 updated; docs/dev/CN-MOD-022.json#test a rerun on unchanged data logs 0 inserted 0 updated 0 deleted after a first load of 9 rows -->

### Daily count adjustment history (Layercake.silv_daily_count_adjustment)

The adjustment history records how the stored daily member counts changed after they were first loaded. One row is one daily count cell (a date, region, country, gender, grade and membership status) whose figures one run changed. It shows the change, not the figure: the current figures are always in the daily count tables, and the history lets you see how far, when and in which run they moved.

| Column | What it tells you |
|---|---|
| adjustment_id | A row number given in the order rows are written |
| run_id | The run that made the change (see the load log) |
| load_id | The load log entry (log_id) of the daily count step that wrote the row |
| written_at | When the row was written, in the database server's local time, the clock the load log uses |
| date, region, country_id, gender_id, grade, membership_status_id | The cell that changed. grade holds 'enrolment', 'election' or 'lapse'; membership_status_id is Practising or Retired, or not applicable |
| active_count_change, paid_count_change, paid_count_event_change | The change, new minus old, in active members, paid members and paid members by event; 0 where that figure did not change |
| event_join_count_change, event_renewal_count_change, event_readmission_count_change, event_lapse_count_change | The change, new minus old, in the numbers of Joins, Renewals, Readmissions and Lapses on that day; 0 where that figure did not change |

What goes in: every change the daily count load makes to a date already loaded, whichever way the run was started: the daily run, including the first run after deployment, which records the drift built up before it, or a manual rebuild with @RebuildFrom or @FullRebuild. A later run on the same day that changes today's figures is recorded too. A cell with no stored row before or after the change counts as 0 on that side, so a cell that appears or disappears shows its whole figure as the change.

What does not go in: the first load of a date never loaded before; a cell whose seven figures did not change; changes to the segment or amount columns of events, which are not daily count inputs; and any change that was undone because its run failed. Nothing is set aside from the results: the history only records movement.

Rows are only ever added, never changed or removed, and the history is kept indefinitely; nothing purges it.

The review view, Layercake.vw_silv_daily_count_adjustment_review, shows the same rows one measure at a time: one row for each adjustment row and measure whose change is not 0, with the adjustment_id, run_id, written_at, the cell, measure_name (the daily count column that changed, for example active_count) and change_value (new minus old). It does not add rows up, so changes that cancel out across cells stay visible, for example Practising -1 and Retired +1 when a member's status changes.

<!-- evidence: docs/specs/SPEC-001.json#REQ-019; docs/specs/SPEC-001.json#RULE-112; docs/specs/SPEC-001.json#RULE-113; docs/specs/SPEC-001.json#RULE-114; docs/specs/SPEC-001.json#RULE-115; docs/specs/SPEC-001.json#RULE-116; docs/specs/SPEC-001.json#RULE-117; docs/specs/SPEC-001.json#RULE-118; docs/specs/SPEC-001.json#RULE-122; docs/design/DES-001.json#Layercake.silv_daily_count_adjustment; docs/design/DES-001.json#technical key in write order; docs/design/DES-001.json#Layercake.etl_run_log.log_id of the daily count step that wrote the row; docs/answers.md#Q-049: "written at" and T use the database server's local time (SYSDATETIME(), as Layercake.etl_run_log does); docs/answers.md#silv_daily_count_detail and silv_daily_count hold the grades 'enrolment', 'election' and 'lapse'; docs/design/DES-001.json#The table is insert-only: no load updates or deletes a row, and nothing purges it (RULE-117); docs/dev/CN-MOD-021.json#CK_..._any_change rejects a row whose seven changes are all 0; docs/design/DES-001.json#Layercake.vw_silv_daily_count_adjustment_review; docs/dev/CN-MOD-021.json#The review view uses CROSS APPLY VALUES to give one row per non-zero measure; docs/answers.md#Q-051; docs/test/TCS-MOD-022.json#TC-022-013; docs/test/TCS-MOD-022.json#TC-022-014; docs/test/TCS-MOD-022.json#TC-022-015; docs/test/TCS-MOD-022.json#TC-022-017; docs/test/TCS-MOD-022.json#TC-022-018; docs/test/TCS-MOD-022.json#TC-022-019; docs/test/TCS-MOD-022.json#TC-022-020; docs/test/TCS-MOD-022.json#TC-022-021; docs/test/TCS-MOD-022.json#TC-022-024; src/sql/Layercake/Tables/Layercake.silv_member_state_ranges.sql -->

### Pending daily rebuilds (Layercake.etl_daily_count_pending_rebuild)

A pending daily rebuild is a note, written by some Phase 1 loads, that a change they made reaches back into daily counts already loaded. One row stands for one source of such changes; there is at most one open row per source, holding the earliest affected date seen since the row was last applied.

| Column | What it tells you |
|---|---|
| source | Which kind of change was recorded: 'state_ranges' (the member state ranges), 'payments' (the paid positions), 'member_profile' (the member profile, for example retirement dates) or 'enrol_exception' (the enrolment exceptions) |
| affected_from | The earliest day already loaded that the change affects, never earlier than 1 October 2020 |
| first_detected_at, last_detected_at | When a change was first and last recorded on this row |
| last_run_id | The run that last recorded a change on this row |
| applied_at | When a daily count correction covered the row's date; empty while the row is open |

In Phase 1 these rows were the only sign that daily history needed a rebuild, and a person had to apply them with a manual rebuild. Since MOD-022 the daily count load finds and corrects every changed past date by itself, whatever the cause, and marks a row as applied when its correction covers the row's date. The table is kept as a record for diagnosis only: nothing depends on a person applying it.

<!-- evidence: src/sql/Layercake/Tables/Layercake.etl_daily_count_pending_rebuild.sql#RETROSPECTIVE CHANGE LOG; src/sql/Layercake/Tables/Layercake.etl_daily_count_pending_rebuild.sql#At most ONE OPEN row per source; src/sql/Layercake/Tables/Layercake.etl_daily_count_pending_rebuild.sql#state_ranges | payments | member_profile | enrol_exception; src/sql/Layercake/Tables/Layercake.etl_daily_count_pending_rebuild.sql#earliest ALREADY-LOADED date affected; src/sql/Layercake/Tables/Layercake.etl_daily_count_pending_rebuild.sql#first_detected_at; src/sql/Layercake/Tables/Layercake.etl_daily_count_pending_rebuild.sql#last_run_id; src/sql/Layercake/Tables/Layercake.etl_daily_count_pending_rebuild.sql#set when a rebuild covered it; src/sql/Layercake/Procedures/Layercake.usp_etl_log_pending_rebuild.sql#affected_from to the spine start (2020-10-01), write nothing unless the date; docs/design/adr/ADR-007-how-the-daily-load-finds-the-past-dates-to-correct.md#The producers of silv_member_state_ranges, silv_payment_events, silv_member_profile and the enrolment exceptions log an earliest affected date in etl_daily_count_pending_rebuild, but nothing applies it; docs/design/adr/ADR-007-how-the-daily-load-finds-the-past-dates-to-correct.md#etl_daily_count_pending_rebuild stays as a diagnostic; docs/specs/SPEC-001.json#RULE-110; docs/dev/CN-MOD-022.json#stamps open pending rows with affected_from >= start as applied; docs/test/TCS-MOD-022.json#TC-022-007 -->

### Corporate subscription rows not landed as repeats (Layercake.etl_progress_log)

The corporate subscription source, Subs.vwCorpSubscriptions, holds one row for each subscription user, so the same contact, scheme and Campaign Year can appear on several rows, for example when a member was removed from a scheme in one round and added again in a later one (Q-033, answered 2026-11-18). Since MOD-024 the corporate subscription load lands one of those rows and does not land the others (see Known limitations for which one it keeps). Each run of the load records how many source rows it did not land in this way, as one row of the progress log. The progress log also holds timed steps that other loads record; only the row described here is part of the data quality checks so far.

| Column | What it tells you |
|---|---|
| substep | 'repeated_key_rows_not_landed' for this count |
| log_id | The load log entry (Layercake.etl_run_log) of the corporate subscription load's run that recorded it, layer 'bronze', step 'brnz_corporate_subscription'; use it to find the run, its date and its outcome |
| rows_affected | The number of source rows not landed: all the source rows less the number of different contact, scheme and Campaign Year combinations among them. 0 when nothing repeats |
| started_at, finished_at | When the step was recorded |

What goes in: one row for every run of the load that gets past its check for missing values, whether or not anything repeats. What it counts: source rows that are extra copies of a contact, scheme and Campaign Year the load already lands. Such a row is not lost from the results in the sense that matters to the readers: the combination itself is still landed, once, and the loads and reports that read the table only ask whether a live row with both statuses 'Active' exists for it, which the load lands whenever the source holds one. What is not kept is the extra copies' own subscription-user details. A repeat is not an error and not a data anomaly: no anomaly row is written for it (RULE-129).

What does not go in: a run that fails because a source row has no contact number, scheme number or Campaign Year records no count (see the Runbook, Error handling).

<!-- evidence: docs/answers.md#Q-033 is answered: No; docs/answers.md#Subs.vwCorpSubscriptions is at subscription-user grain (CE.vwRicsv2Subscription joined to CE.vwSubscriptionUser); docs/answers.md#for example removed in one round and added again in a later one; docs/specs/SPEC-001.json#RULE-128; docs/specs/SPEC-001.json#RULE-129; docs/specs/SPEC-001.json#RULE-131; docs/specs/SPEC-001.json#Count of Subs.vwCorpSubscriptions rows that have a Sub Campaign Year minus the count of their distinct (Contact No, Scheme No, Sub Campaign Year) keys; docs/design/adr/ADR-010-how-the-corporate-subscription-load-logs-rows-not-landed-as-.md#Option A: Sub-step row in etl_progress_log; docs/design/adr/ADR-010-how-the-corporate-subscription-load-logs-rows-not-landed-as-.md#Phase 1 loads write timed sub-steps with a row count into Layercake.etl_progress_log (log_id, substep, rows_affected); src/sql/Layercake/Tables/Layercake.etl_progress_log.sql#-> etl_run_log.log_id (the parent step); src/sql/Layercake/Tables/Layercake.etl_progress_log.sql#started_at; src/sql/Layercake/Tables/Layercake.etl_progress_log.sql#finished_at; docs/dev/CN-MOD-024.json#The sub-step 'repeated_key_rows_not_landed' (source rows minus distinct keys) is written under the load's log_id once staging passes and before the sync transaction; docs/dev/CN-MOD-024.json#A run that fails on a NULL key writes no sub-step row; docs/test/TCS-MOD-024.json#TC-024-002; docs/test/TCS-MOD-024.json#TC-024-010; docs/test/TCS-MOD-024.json#TC-024-017; docs/test/TCS-MOD-024.json#TC-024-020; docs/test/TCS-MOD-024.json#bronze/brnz_subs_invoice, brnz_subs_invoice_line, brnz_corporate_subscription; docs/answers.md#Unchanged: a NULL Contact No, Scheme No or Sub Campaign Year still fails the load (2026-10-26) -->

## How and when they are filled

All four tables are filled during the daily run, Layercake.usp_run_daily_load. Its Phase 1 silver step runs the member base, membership events and member profile loads before the daily count load. After its Phase 1 gold step it runs the run procedure, Layercake.usp_run_payment_segments, whose first group of loads, the four bronze loads, includes the corporate subscription load. When the daily run happens is still to be confirmed (see the Runbook, Scheduling).

| Table | Written by | When in the run | New rows or replaced |
|---|---|---|---|
| Load log | Every load, for its own step | One row per step, as each load runs | A run adds new rows; earlier rows are kept |
| Adjustment history | The daily count load | In the silver step, with each batch of dates it corrects, in the same step as the change to the daily count tables | Rows are only added, never replaced |
| Pending daily rebuilds | The Phase 1 loads that record such changes, for example the member profile load; the daily count load marks rows as applied | The Phase 1 loads write a row before the daily count load runs; the daily count load marks covered rows as applied in its last step, after every corrected date is saved | An open row keeps the earliest affected date; a row once applied stays as it is |
| Progress log, repeated corporate subscription rows | The corporate subscription load | In the run procedure's bronze group, once the load has checked the source for missing values and before it saves its changes to the table | Each run adds a new row under its own load log entry |

The daily count load also runs when someone starts a manual rebuild (Layercake.usp_load_silver with @RebuildFrom or @FullRebuild = 1); it then writes to the same tables in the same way, under that call's run identifier. The corporate subscription load also writes its count when the run procedure is run on its own, for a segment-only rerun, under that call's run identifier.

What a failed run leaves behind:

- Load log: the failed step's row shows 'Failed' and its error message. The rows of the steps that finished before it show 'Success'.
- Adjustment history: the rows of every batch the daily count load finished before the failure, and none from the batch that failed, so the history never holds a change that was undone. The next run adds the rows for the dates still to be corrected.
- Pending daily rebuilds: rows stay open, because they are marked as applied only after the last batch; the next successful run marks them.
- Progress log: a corporate subscription run that fails on a missing contact number, scheme number or Campaign Year records no count; the next run that gets past that check records it.

<!-- evidence: src/sql/Layercake/Procedures/Layercake.usp_run_daily_load.sql#usp_load_silver; src/sql/Layercake/Procedures/Layercake.usp_load_silver.sql#exec Layercake.usp_load_silv_member_base; src/sql/Layercake/Procedures/Layercake.usp_load_silver.sql#exec Layercake.usp_load_silv_membership_events; src/sql/Layercake/Procedures/Layercake.usp_load_silver.sql#exec Layercake.usp_load_silv_member_profile; docs/dev/CN-MOD-023.json#after usp_load_gold it calls EXEC Layercake.usp_run_payment_segments @run_id = @run_id; docs/dev/CN-MOD-016.json#It runs the 17 loads in DES-001 order: 4 bronze, 3 silver lists, 4 gold dimensions, attributes, event amounts, segment then invoice anomalies, silver event columns, then gold fact columns.; docs/dev/CN-MOD-022.json#usp_load_silver passes @run_id, @FullRebuild, @RebuildFrom and @DailyCountBatchDays straight to usp_load_silv_daily_count; docs/dev/CN-MOD-002.json#with status 'Success' or 'Failed'; docs/dev/CN-MOD-016.json#every step logs under that one run_id; docs/design/MP-001.json#In the same batch transaction, the load writes one silv_daily_count_adjustment row per changed cell of a date already marked loaded; docs/design/MP-001.json#The basis is advanced only after the last batch commits, and covered open etl_daily_count_pending_rebuild rows are marked applied; docs/design/DES-001.json#The table is insert-only: no load updates or deletes a row, and nothing purges it (RULE-117); docs/assumptions.md#Layercake.usp_load_silv_member_profile does it; src/sql/Layercake/Tables/Layercake.etl_daily_count_pending_rebuild.sql#holding the EARLIEST affected date since it was last applied; docs/specs/SPEC-001.json#RULE-115; docs/specs/SPEC-001.json#RULE-116; docs/dev/CN-MOD-022.json#On failure: committed chunks stay, the basis is untouched, the step logs 'Failed' with the error, and the error is re-raised.; docs/test/TCS-MOD-022.json#TC-022-018; docs/test/TCS-MOD-016.json#TC-016-007; docs/specs/SPEC-001.json#RULE-126; docs/dev/CN-MOD-024.json#The sub-step 'repeated_key_rows_not_landed' (source rows minus distinct keys) is written under the load's log_id once staging passes and before the sync transaction; docs/dev/CN-MOD-024.json#A run that fails on a NULL key writes no sub-step row; docs/test/TCS-MOD-024.json#TC-024-008; src/sql/Layercake/Procedures/Layercake.usp_etl_log_progress.sql#insert into Layercake.etl_progress_log -->

## Reading and acting on them

### Load log

- **A normal day:** every step of the run shows 'Success'. The daily count step (layer 'silver', step 'silv_daily_count') shows only the cells it changed, or 0, 0 and 0 when nothing changed. The first daily run after MIG-0024 is deployed is the exception: it corrects every date from 1 October 2020, so its counts can be large.
- **A problem:** a step shows 'Failed'. Its error_message gives the cause, and the steps after it in that run did not run.
- **What to do:** deal with the cause, then run the Phase 1 run again. A failed daily count run needs no clean-up: the next run finishes the correction where it is needed (see the Runbook, Recovery and reruns). Where the cause lies in a source the solution does not own, the fix goes to that source's owner.

<!-- evidence: docs/dev/CN-MOD-002.json#with status 'Success' or 'Failed'; docs/test/TCS-MOD-022.json#step 'silv_daily_count', Phase 1 statuses 'Success' and 'Failed'; docs/dev/CN-MOD-022.json#rows_inserted, rows_updated and rows_deleted in the step's etl_run_log row now count the differences actually written to both daily tables; docs/dev/CN-MOD-022.json#test a rerun on unchanged data logs 0 inserted 0 updated 0 deleted after a first load of 9 rows; docs/specs/SPEC-001.json#RULE-109; src/sql/Layercake/Procedures/Layercake.usp_run_daily_load.sql#Any layer failure stops the run; src/sql/Layercake/Procedures/Layercake.usp_run_daily_load.sql#recovery is simply re-running this; docs/specs/SPEC-001.json#RULE-111; docs/test/TCS-MOD-022.json#TC-022-009; PROJECT_STANDARDS.md#Objects owned by other systems (external) -->

### Daily count adjustment history

- **A normal day:** rows only for the cells whose figures that day's run changed, under that run's identifier. A run that changed nothing adds no rows.
- **How to read it:** use the review view, Layercake.vw_silv_daily_count_adjustment_review, filtered by run or by date, to see which figures moved and by how much. To see the daily counts as they stood at a given time, for example as they were reported on a past date, use the two as-known-at functions, Layercake.fn_silv_daily_count_detail_as_known_at and Layercake.fn_silv_daily_count_as_known_at. The first run after deployment records the drift built up before it, so its rows show how far the stored history had moved from the silver data up to then.
- **A problem:** the specification and design set no threshold for what counts as an unusual amount of change, and give no action for a change that looks wrong; how to respond to an unexpectedly large or old adjustment is still to be agreed. The history itself is never edited: a figure is corrected only by correcting its inputs, after which the next run corrects the counts and records that change too.

<!-- evidence: docs/specs/SPEC-001.json#RULE-112; docs/specs/SPEC-001.json#RULE-114; docs/design/DES-001.json#Layercake.vw_silv_daily_count_adjustment_review; docs/specs/SPEC-001.json#RULE-119; docs/specs/SPEC-001.json#RULE-120; docs/design/DES-001.json#Layercake.fn_silv_daily_count_detail_as_known_at; docs/design/DES-001.json#Layercake.fn_silv_daily_count_as_known_at; docs/answers.md#so the size of the drift up to now can be read from it; docs/test/TCS-MOD-022.json#TC-022-016; docs/test/TCS-MOD-022.json#TC-022-019; docs/design/DES-001.json#The table is insert-only: no load updates or deletes a row, and nothing purges it (RULE-117); docs/specs/SPEC-001.json#RULE-106; docs/specs/SPEC-001.json#RULE-115 -->

### Pending daily rebuilds

- **A normal day:** a row written earlier in the run has an applied_at time after the run, because the daily count load's correction covered its date.
- **What it means:** an open row is a record only. It needs no action: since MOD-022 the daily count load corrects every changed past date by itself, and nothing depends on a person applying these rows. A manual rebuild with @RebuildFrom or @FullRebuild is still available but is not needed for this.

<!-- evidence: docs/specs/SPEC-001.json#RULE-110; docs/design/adr/ADR-007-how-the-daily-load-finds-the-past-dates-to-correct.md#etl_daily_count_pending_rebuild stays as a diagnostic; docs/dev/CN-MOD-022.json#stamps open pending rows with affected_from >= start as applied; docs/test/TCS-MOD-022.json#TC-022-007; docs/test/TCS-MOD-018.json#derived date reaches loaded daily history on the next plain run; docs/test/TCS-MOD-022.json#TC-022-011 -->

### Repeated corporate subscription rows

- **A normal day:** each run of the corporate subscription load (layer 'bronze', step 'brnz_corporate_subscription' in the load log) has one progress log row 'repeated_key_rows_not_landed' under its log_id. A count above 0 is expected: production counts on 2026-11-18 found repeated rows in every Campaign Year from 2022 to 2027. On unchanged source data the count is the same from run to run, while the load's inserted, updated and deleted counts are 0.
- **What it means:** the count is not an error and not a data anomaly. It says how many extra subscription-user copies the source held; each contact, scheme and Campaign Year is still landed once.
- **A problem:** no count row for a run of the load means that run stopped before it, most likely on a source row with no contact number, scheme number or Campaign Year; the load log row for that run shows 'Failed' with the error (see the Runbook, Error handling and Recovery and reruns). The specification and design set no threshold for an unusual count and give no action for one, so how to respond to a sudden change in the count is still to be agreed.

<!-- evidence: docs/design/DES-001.json#ADR-010 etl_progress_log sub-step 'repeated_key_rows_not_landed'; docs/test/TCS-MOD-024.json#bronze/brnz_subs_invoice, brnz_subs_invoice_line, brnz_corporate_subscription; docs/answers.md#repeated keys in every Campaign Year from 2022 to 2027; docs/test/TCS-MOD-024.json#TC-024-008; docs/specs/SPEC-001.json#RULE-129; docs/answers.md#They are not a data anomaly; docs/specs/SPEC-001.json#RULE-128; docs/dev/CN-MOD-024.json#A run that fails on a NULL key writes no sub-step row; docs/answers.md#Unchanged: a NULL Contact No, Scheme No or Sub Campaign Year still fails the load (2026-10-26); docs/test/TCS-MOD-024.json#TC-024-018 -->
