# ADR-019: Where the daily gold paid amount check runs

| | |
|---|---|
| Status | accepted |
| Date | 2026-12-01 |
| Requirement IDs | REQ-031 |
| Decided by | Mike, 2026-12-01 |

## Context
REQ-031 (RULE-202 to RULE-204, Q-079 answered by ASM-019) makes every usp_run_daily_load check that the gold paid amount for each Campaign Year (fact_membership_events by amount_campaign_year plus fact_paid_amount_no_event) equals live bronze as landed in the same run, and fail and log as the existing silver-to-gold checks do. RULE-203 leaves the position to the design. The check needs both gold facts written first, so it runs after the gold event segment load and the gold no-event load. AC-031-02 and AC-031-03 replace the load of fact_paid_amount_no_event with a stand-in, so the check cannot sit inside that load and must be its own step. The question left is where that step sits. Today usp_run_daily_load runs bronze, silver and gold, then usp_run_payment_segments, then the daily count and the gold daily fact (ADR-012); a failure in any step stops the run, and the next run recovers (RULE-125). The existing event silver-to-gold check sits inside the segment block, so its failure holds back that run's daily count.

## Options
### Option A: Option A: last step of usp_run_payment_segments
A new procedure, Layercake.usp_check_gold_paid_amount, is called by usp_run_payment_segments as its last step, after the gold no-event load. A failure fails usp_run_payment_segments and so usp_run_daily_load before the daily count and the gold daily fact, which wait for the next run.

Trade-offs: Behaves exactly like the existing event silver-to-gold check, and a segment-only rerun of usp_run_payment_segments is checked too. The downside is that a paid amount mismatch, which affects no membership count, also holds back that run's daily count and gold daily fact until the next successful run.

### Option B: Option B: last step of usp_run_daily_load
The same check procedure is called by usp_run_daily_load after the gold daily fact, as the run's final step. A failure still fails the run and re-raises to the scheduler, but the daily count and gold daily fact of that run are already committed.

Trade-offs: A paid amount problem never delays the daily membership counts. But it changes the built MOD-029 usp_run_daily_load again, a segment-only usp_run_payment_segments run is not checked unless it calls the check as well, and it differs from how the existing silver-to-gold check fails.

## Recommendation
Option A: Option A: last step of usp_run_payment_segments. Mike asked for the check to 'fail and log as the existing silver-to-gold checks do', and those sit in the segment block. Option A keeps the paid amount checks in one place, covers segment-only reruns, and leaves usp_run_daily_load unchanged. The check compares gold with bronze landed in the same run, so it fails only on a real load defect, and holding the daily count back for one run in that rare case is acceptable. The runbook states which loads then do not run (RULE-204).

## Decision
Option A: Layercake.usp_check_gold_paid_amount runs as the last step of usp_run_payment_segments. A failed check fails the run before the daily count and the gold daily fact, which the next successful run brings up to date. Decided by Mike at the architecture validation gate (project thread, 2026-12-01).

## Consequences
Design: adds Layercake.usp_check_gold_paid_amount (logged as its own etl_run_log step) and makes it the last step of usp_run_payment_segments. usp_run_daily_load is unchanged. Module plan: MOD-037 builds the check with the two no-event loads, because all three are wired into usp_run_payment_segments by one change. The runbook (MOD-037's documentation update) says that a failed check fails the run before the daily count and the gold daily fact, which the next successful run brings up to date. Under Option B, the check would leave MOD-037 for a module that changes the MOD-029 usp_run_daily_load, and the runbook would say the daily counts of a failing run are complete.
