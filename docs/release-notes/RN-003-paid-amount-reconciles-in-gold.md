# Release notes: paid amount reconciles to Subs payments in gold (AMD-011)

| | |
|---|---|
| For | Power BI report owners (Damian) |
| Modules | MOD-036, MOD-037, MOD-038 (merged 2026-12-02, PRs #90, #91, #92) |
| Migrations | MIG-0038, MIG-0039, MIG-0040, applied in that order |
| Requirements | REQ-029 to REQ-032 (SPEC-001 v12), from Mike's decision in `docs/answers.md` "Paid amount reconciles to Subs payments in gold" |
| Builds on | RN-002 (AMD-010, paid amount from Subs payments) |
| Status | Built and tested on the test database (997 tests, 0 failed); not yet deployed to production |

## In one paragraph

After AMD-010, a sum of `fact_membership_events.paid_amount_gbp` always sat a little below the Subs payments figure: in CY2025 by £770, and in CY2026 by about £124k. The difference was the paid amount that no Join, Renewal or Readmission event carries. Most of it was **Bad Debt Write Off** for members who lapsed, which Subs counts as paid. That amount reached only the last-full-year totals report. From this release, **every paid pound is in gold**:
- On events, as before.
- In a new fact for the contact-years that no event carries.
- With the Bad Debt Write Off part shown separately, so a report can show it or leave it out.

A daily check fails the run if gold and the landed payments ever disagree. A read-only reconciliation lets report owners check any figure. No existing column changes value, and nothing existing is renamed or removed.

## How to show the full paid figure in Power BI

For any Campaign Year:

**Total paid** = `SUM(fact_membership_events[paid_amount_gbp])` by `amount_campaign_year` **+** `SUM(fact_paid_amount_no_event[paid_amount_gbp])` by `campaign_year`

That equals the Subs payments total for the year (`Subs.vwSubsPayments`, all rows, 'Subs Paid GBP') as landed by the morning run.

1. **Relate `fact_membership_events[amount_campaign_year]` to `dim_campaign_year` for paid measures.** It is the Campaign Year the paid amount belongs to.
   - `campaign_year` on the event is the event's own year, and stays as it is for every other measure.
   - The two differ only for a Join, whose amount belongs to its first paid position's year.
   - `amount_campaign_year` is NULL on Change and Lapse, which never carry an amount.
   - An inactive relationship with `USERELATIONSHIP` in the paid measures is the simplest way.
2. **Add `fact_paid_amount_no_event`** with many-to-one, single-direction relationships to the existing dimensions:
   - `payment_method_id` → `dim_payment_method`
   - `payer_type_id` → `dim_payer_type`
   - `concession_type_id` → `dim_concession_type`
   - `country_id` → `dim_country` (region by local group, as on events)
   - `local_group_id` → `dim_local_group`
   - `contact_country_id` → `dim_country` (own country; inactive or role-playing, as on events)
   - `grade_id` → `dim_membership_grade`
   - `membership_status_id` → `dim_membership_status`
   - `campaign_year` → `dim_campaign_year`
3. **Write the paid measures as the sum of both facts.**
   - Paid excluding write-off = total paid − (`paid_bad_debt_write_off_gbp` on both facts).
   - Keep the default total *including* write-off if it must agree with the Subs payments figures.

## What changed in gold

### `Layercake.fact_membership_events` (existing)

New columns:
- **`paid_bad_debt_write_off_gbp decimal(19,4) NULL`**: the part of `paid_amount_gbp` that comes from 'Bad Debt Write Off' payment rows.
  - It is NULL where `paid_amount_gbp` is NULL.
  - It is 0.00 where the year has payments but none written off.
  - It is 0.00 on almost every event. In CY2026 only about £7k of the £131k written off sits on events. The rest is on lapsed members, in the new fact.
- **`amount_campaign_year int NULL`**: see above.

Row count, `event_id`, and every existing column and value are unchanged.

### `Layercake.fact_paid_amount_no_event` (new)

- **Grain:** one row per contact and Campaign Year that has payments but no Join, Renewal or Readmission event for that contact and year. These are mostly lapsed members, plus firm or other accounts with no membership event.
- **Measures:**
  - `paid_amount_gbp`: the year's paid amount; may be 0.00 or negative where payments net to that.
  - `paid_bad_debt_write_off_gbp`: its Bad Debt Write Off part.
  - Both are NOT NULL.
- **Segments:**
  - **Payment method, payer type and concession type** come from the contact's attributes for that year, or 0 Unknown when there are none.
  - **Country (region by local group), local group and own country** follow the same rules as events, or the reserved 0 rows when the contact is unknown.
  - **Grade and membership status** are as at **1 October**, the Campaign Year's start, under the Phase 1 event rules:
    - Qualified if elected by then, otherwise Candidate if enrolled, otherwise N/A.
    - Retired or Practising only if elected by then, otherwise N/A.
    - So a member not yet elected on 1 October shows status N/A.
- **No gender, event type, assessment route, RPQ variant or HPB keys**, by decision. A slice by any of these leaves the no-event amount out of the sliced rows. It still counts in the totals and in every segment listed above.
- A contact-year moves out of this fact automatically if an event later appears for it, and its amount then sits on that event.
- **Needs a grant:** `src/sql/grants/MOD-037.sql` grants SELECT to the placeholder `[<reporting_role>]`.

### `Layercake.usp_report_last_full_year_totals` (existing)

Unchanged. Its `paid_amount_gbp_total` and `paid_amount_gbp_no_event_total` rows keep their values.

## Checking a figure: the reconciliation

`EXEC Layercake.usp_report_paid_amount_reconciliation;`

It returns one row per Campaign Year, read-only and aggregates only, with these columns:

| Column | Meaning |
|---|---|
| `campaign_year` | Campaign Year, plus a NULL row only if landed payments have no year |
| `source_as_landed` | Subs payments as landed by the last run (live bronze) |
| `carried_on_events` | `fact_membership_events.paid_amount_gbp` by `amount_campaign_year` |
| `carried_by_no_event` | `fact_paid_amount_no_event.paid_amount_gbp` |
| `bad_debt_write_off` | The Bad Debt Write Off part of `source_as_landed` |

- After a successful run, `carried_on_events + carried_by_no_event = source_as_landed` for every year.
- It reads Layercake tables only, so report owners need no rights on the Subs or Ext source objects.
- **Needs a grant:** `src/sql/grants/MOD-038.sql` grants EXECUTE to the placeholder `[<reporting_role>]`.

## The daily check

- `Layercake.usp_check_gold_paid_amount` runs as the **last step of the payment segment run**, logged as `gold/gold_paid_amount_check`.
- For every Campaign Year it compares gold (events plus no-event) with the payments landed in the same run, exactly.
- On any difference it logs Failed, names each year with its gold and bronze figures, and fails the run.
- **A failed check holds back that run's daily member count and gold daily fact.** The next successful run brings them up to date.
- Payments that reach the source after the morning load are in neither side, so they cannot fail the check. They land on the next run.

The segment run now logs three more steps:
- `silver/silv_paid_amount_no_event`
- `gold/fact_paid_amount_no_event`
- `gold/gold_paid_amount_check`

## Deployment checklist (for whoever deploys)

1. Apply MIG-0038, MIG-0039 and MIG-0040 in order, outside the 06:00 run. Each has a tested down script.
2. Replace `[<reporting_role>]` with the real reporting role in `src/sql/grants/MOD-037.sql` (SELECT on `fact_paid_amount_no_event`) and `src/sql/grants/MOD-038.sql` (EXECUTE on the reconciliation), then run both.
3. Let the next `Layercake.usp_run_daily_load` run. It fills `paid_bad_debt_write_off_gbp` and `amount_campaign_year` on every event, history included, builds the no-event fact for every year, and runs the check.
4. Run the reconciliation. Every year should show `carried_on_events + carried_by_no_event = source_as_landed`.
   - Expect `carried_by_no_event` for CY2026 to be about £124k, nearly all Bad Debt Write Off, and under £7k in earlier years.
5. Refresh Power BI. Add the new fact and the `amount_campaign_year` relationship as described above, then compare total paid with the Subs payments figure for each year.

## Known limitations

- The no-event fact has no gender, event type, assessment route, RPQ variant or HPB key (above).
- Grade and status on the no-event fact are as at 1 October. A member who changes grade or retires during a year with no event keeps their 1 October values for that year.
- The paid amount is still as at the load, restated in place, with no payment-date history and nothing before 2022 (as in RN-002).
- Excluding Bad Debt Write Off from the default totals is not decided. The amounts let a report do either.
- Bad Debt Write Off is as Subs marks it. `Subs.usp_Refresh_SubsInvoices` sets the 'Bad Debt Write Off' payment status only for invoices that have a CRM task with a 'Bad Debt ... Subscription' subject. That logic dates from September 2026, so in practice only CY2026 has any (931 rows, £130,633.17 at deployment).
  - Earlier write-offs, if any, show under the invoice's other payment status and are not identified.
  - Identifying them would need a change in Subs or CRM, not in RPST.

## First production run (checked 2026-12-02)

After deployment, gold total paid equalled the landed payments and the client's Subs payments figure for every Campaign Year, CY2022 to CY2027, with a 0.00 difference throughout. The gold paid check logged Success.
