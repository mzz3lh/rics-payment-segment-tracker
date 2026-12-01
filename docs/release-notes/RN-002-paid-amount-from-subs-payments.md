# Release notes: paid amount from Subs payments (AMD-010)

| | |
|---|---|
| For | Power BI report owners (Damian) |
| Modules | MOD-033, MOD-034, MOD-035 (merged 2026-11-30, PRs #86, #87, #88) |
| Migrations | MIG-0035, MIG-0036, MIG-0037, applied in that order |
| Requirement | REQ-028 (SPEC-001 v11), from Mike's decision in `docs/answers.md` "Paid amount from Subs payments" |
| Status | Built and tested on the test database (924 tests, 0 failed); not yet deployed to production |

## In one paragraph

Until now Layercake carried only an **invoiced** amount per member-year (`invoiced_subtotal_gbp` / `subs_amount_gbp`, from `Subs.vwSubsMemberStatuses`). The business reports **paid** subscription amounts from `Subs.vwSubsPayments` ('Subs Paid GBP'), and `vwSubsMemberStatuses` has no row for some paid contact-years. From this release, Layercake lands `Subs.vwSubsPayments` and adds a new additive measure, **`paid_amount_gbp`**. It sits alongside the invoiced amount on the same events, so paid amounts can be reported by every existing segment and agree with the Subs payments figures. No existing column is renamed, retyped or removed, and no existing figure changes.

## What the paid amount is

- **Per contact and Campaign Year:** the sum of 'Subs Paid GBP' over all of that contact-year's rows in `Subs.vwSubsPayments`, as the source gives them. That's the same column the business figures sum.
  - Refunds and reversals reduce it. A negative total stays negative, with no floor at 0.
  - Rows on fully credited invoices are already 0 in the source.
  - Bad Debt Write Off rows get no special treatment. If Finance writes off by settling the invoice, the source counts that settlement as paid, and so do the business figures.
- **As at the load:** every row the source holds when the daily run reads it, with no Trans Date filter, so advance payments for next year count. A later payment updates the amount in place on the next run. No payment-date history is kept.
  - For closed Campaign Years, this gives the same figure as `Subs.vwSubsPayments_Extended`. The two can differ only for the current and future years, through advance payments.
- **Which event carries it:** the same Join, Renewal or Readmission event that carries the invoiced amount, in the same amount Campaign Year. Every other event, Change and Lapse included, has NULL.
- **NULL vs 0:**
  - NULL means the contact-year has no payment row, which includes every year before 2022, because the source starts in 2022.
  - 0 means the contact-year has payments that net to zero.
- **Payments with no invoice row:** a contact-year with payments but no `vwSubsMemberStatuses` row still gets its paid amount on its carrying event. Its invoiced amount stays NULL and `amount_status` stays 'No invoice'. This is the case that prompted the change.

## Gold tables: what changed

### `Layercake.fact_membership_events` (existing)

- **New column:** `paid_amount_gbp decimal(19,4) NULL`.
- Row count, `event_nk`, `event_id` and every existing column are unchanged.
- **Power BI:** treat it like `invoiced_subtotal_gbp`, a SUM measure. For example, `Paid GBP = SUM(fact_membership_events[paid_amount_gbp])`. It slices by every existing dimension: payment method, payer type, concession type, country/region, local group, grade, status and date.

### `Layercake.usp_report_last_full_year_totals` (existing report procedure)

It returns two more measure rows (category NULL) for the last full Campaign Year. The result shape is unchanged, and every existing measure keeps its value.

- **`paid_amount_gbp_total`**: the sum of the paid amounts on that year's events.
- **`paid_amount_gbp_no_event_total`**: the paid amounts of contact-years that have payments but no Join, Renewal or Readmission event, so no event carries them.

The two together give the Subs payments total for that year, so the second row makes the gap visible. Each is NULL when there is nothing to sum.

One caveat: the event total groups events by their own `campaign_year`, as the invoiced totals do. A Join's amounts, though, come from the amount Campaign Year, which is its first paid position's year. Where the two years differ, a small amount can fall in the neighbouring year's total.

The daily member count fact (`fact_daily_member_count_detail`) and the annual rate base are **unchanged**.

## Silver and bronze (only if anything reads them)

- **New:**
  - `Layercake.brnz_subs_payment`: `Subs.vwSubsPayments` landed one row per Rec ID, with soft deletes.
  - `Layercake.vw_silv_contact_year_paid_amount`: one row per contact and Campaign Year.
- `silv_event_amount` and `silv_membership_events` gain `paid_amount_gbp decimal(19,4) NULL`.
- The payment segment run (`usp_run_payment_segments`, also called by `usp_run_daily_load`) now has one more step, `bronze/brnz_subs_payment`, which runs after the other bronze loads. As with the other segment bronze loads, a failure stops the run and the daily count.

## Deployment checklist (for whoever deploys)

1. **Pre-deployment check, on production, counts only.** Re-run this just before deploying:
   ```sql
   SELECT COUNT(*) AS row_count, COUNT(DISTINCT [Rec ID]) AS rec_ids,
          SUM(CASE WHEN [Campaign Year] IS NULL THEN 1 ELSE 0 END) AS rows_without_year,
          SUM(CASE WHEN [Campaign Year] IS NULL THEN [Subs Paid GBP] END) AS paid_without_year
   FROM Subs.vwSubsPayments;
   ```
   - On 2026-11-30 it gave 1,140,812 rows and 1,140,812 distinct Rec IDs, with 0 rows without a Campaign Year.
   - If `row_count` differs from `rec_ids`, **stop**. The bronze load requires one row per Rec ID and would fail, and Mike needs to set a rule for repeated keys first.
2. Apply MIG-0035, MIG-0036 and MIG-0037 in order, outside the 06:00 run. Each has a tested down script.
3. Make sure the ETL login can read `Subs.vwSubsPayments`. This is a new source for Layercake. No new grants are needed for Layercake objects.
4. Let the next `Layercake.usp_run_daily_load` run. It lands the payments (about 1.1 million rows on the first run) and fills `paid_amount_gbp` on every event, history included.
5. Refresh Power BI. Then check the last full year's `paid_amount_gbp_total + paid_amount_gbp_no_event_total` against the business's Subs payments total for that year. They should agree, apart from the Join caveat above.

## First production run (checked 2026-12-01)

- Bronze, silver and gold reconcile exactly in every Campaign Year. The only source-to-bronze differences were payments that reached the source after the 06:00 load, and they land on the next run.
- The paid amount on no event is small in most years, £0.8k to £6.2k for CY2022 to CY2025.
  - For CY2026 it is about **£124k**. Of that, about £123.6k (99%) is **Bad Debt Write Off** settlements for about 300 members.
  - Most of those members lapsed in CY2026, and some were readmitted in CY2027. So they have no paid CY2026 Renewal to carry the amount.
- `Subs.vwSubsPayments` counts a write-off settlement as paid, so the business's Subs payments figures include it as well.
- In Layercake it sits in `paid_amount_gbp_no_event_total`, not on any event.
  - Event-based paid figures by segment therefore exclude it.
  - The two totals together still agree with the Subs payments total.

## Known limitations

- The paid amount is as at the load and is restated in place, with no history of when it was paid.
- There are no paid amounts before 2022, because the source doesn't cover those years.
- A paid contact-year with no Join, Renewal or Readmission event appears only in `paid_amount_gbp_no_event_total`, not on any event.
