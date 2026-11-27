# Release notes: member region by local group (AMD-008, AMD-009)

| | |
|---|---|
| For | Power BI report owners (Damian) |
| Modules | MOD-030, MOD-031, MOD-032 (merged 2026-11-27, PRs #82, #83, #84) |
| Migrations | MIG-0032, MIG-0033, MIG-0034, applied in that order |
| Requirement | REQ-027 (SPEC-001), from Mike's decision in `docs/answers.md` "Member region by local group" |
| Status | Built and tested on the test database; not yet deployed to production |

## In one paragraph

Layercake used to give a member a country and region from the member's **own country** (`CE.vwContact.rics_countryid`). The business figures (Subs paid, Member Demographics) give a member a region from the member's **local group** (`rics_localgroupid` through `CE.vwLocalGroup`). About 2,000 paid members have a local group in a different region from their own country, for example UK, Indian or Sri Lankan members in Gulf local groups, so the regional figures did not match. From this release, the **existing** country and region fields carry the local group's values, history included. The values they carried before are kept in new columns. No existing column is renamed, retyped or removed, so existing reports keep working and their regional figures move to the local-group basis.

## What changes in the figures

- **Country and region figures change, for every date, including closed Campaign Years.** On the first daily run after deployment, the whole history is restated on the local-group basis.
- **Totals not split by country or region do not change.** That covers total active, paid and event counts and the annual rate base totals, and it is tested.
- Expect regional paid figures for 30 Sep 2026 to agree with the business's local-group figures to within one or two members per region. That was the result of the production check behind the decision.
- **History uses the member's current local group.** CE holds only the current one, so a member who changes local group moves their whole history to the new one on the next run, as a change of own country does today.

## Which country and region a member now gets

A member's local group is **usable** only when all of these hold:
1. The member has a local group.
2. CE holds that local group.
3. It is active (statecode 0).
4. It has a country.
5. It has both region values (world region and market reporting region, not blank).

- **Usable local group:** country = the local group's country. Region = the local group row's own regions, in the same flavours as today: `region_name` from `apuk_worldregionid_name`, and `market_reporting_region` from `Market_reporting_region`. The local group's region wins even where its country would give a different one.
- **No usable local group:** the member keeps their own country and their own country's regions, exactly as today, with local group **0 Unknown**.
- Fields are never mixed: a member's country and regions all come from the local group, or all from their own country.
- A member with no own country (country 0) and no usable local group keeps region 'N/K', as today.

## Gold tables: what changed

### `Layercake.dim_country` (existing)

- Its columns and its existing rows are **unchanged**.
- **New rows, with ids from 1000001.** Each one is a country paired with a region combination that some local group gives and that differs from that country's own row. Example: 'Gulf India' gives India with region MEA, while India's own row is APAC. Each new row carries the country's GUID and name and the local group's regions.
- A fact row's `country_id` points at one of these rows only for members in such a local group. Everyone else keeps pointing at the country's own row, as today.
- **Power BI impact:** a country can now appear in `dim_country` more than once, once per region combination.
  - Slicers and axes on `country_name`, `region_name` or `market_reporting_region` are fine.
  - Check any visual that lists `dim_country` rows, or any measure that counts countries by `id` (for example `DISTINCTCOUNT(dim_country[id])`). Count `country_name` or `country_id` (the GUID) instead.

### `Layercake.dim_local_group` (new)

- Columns: `id`, `local_group_name`, plus load audit columns.
- Reserved rows: **0 Unknown** (members with no usable local group) and **-2 Not applicable** (used only on adjustment-history rows written before deployment; no member gets it).
- Ids never change. A renamed local group keeps its id.
- Needs a grant: `src/sql/grants/MOD-030.sql` grants SELECT to the placeholder `[<reporting_role>]`. Replace it with the real reporting role and run it after MIG-0032.

### `Layercake.fact_daily_member_count_detail` (existing)

- `country_id` keeps its name and type and now holds the local-group country. Through `dim_country` it reaches the local group's regions.
- **New columns:** `local_group_id` (key of `dim_local_group`) and `contact_country_id` (key of `dim_country`, the member's own country), both int NOT NULL, with no foreign keys.
- **The grain is finer.** One row is now per `date_id, country_id, gender_id, membership_grade_id, membership_status_id, payment_method_id, payer_type_id, concession_type_id, local_group_id, contact_country_id`, and the unique clustered index covers those ten columns.
- **Power BI impact:** additive measures (SUM of ActiveMembers, PaidMembers and so on) are unaffected. Any measure that assumes one row per date, country, gender, grade, status and segment must now sum over `local_group_id` and `contact_country_id`. Examples are row counts, MAX or FIRSTNONBLANK over rows, or non-additive logic.

### `Layercake.fact_membership_events` (existing)

- Row count, `event_nk` and `event_id` are unchanged.
- `country_id` now holds the local-group country.
- **New columns:** `local_group_id` and `contact_country_id`, int NOT NULL.

### `Layercake.fact_annual_rate_base` (existing)

- `country_id` now holds the local-group country.
- **New columns:** `local_group_id` and `contact_country_id`, int NOT NULL.
- They join the grain. The unique key is now `campaign_year, grade_id, membership_status_id, country_id, gender_id, local_group_id, contact_country_id`. The same aggregation note as the daily fact applies.

## Suggested Power BI changes

Nothing is required for existing reports to keep working. To use the new attributes:

1. **Report by local group:** add `dim_local_group` and relate `fact_*[local_group_id]` → `dim_local_group[id]`, single direction, many-to-one.
2. **Report by the member's own country and region (the old basis):** add an *inactive* relationship `fact_*[contact_country_id]` → `dim_country[id]`, and use `USERELATIONSHIP` in the measures that need it. Or add a second, role-playing copy of `dim_country`. `contact_country_id` always points at a country's own row, never at a combination row.
3. Check the `dim_country` row-count and distinct-count point above.
4. Refresh and compare regional totals with the previous version. Regions should move; the grand totals should not.

## Silver (only if any report reads it)

- `silv_daily_count.region` and `silv_daily_count_detail.region` now hold the local-group region.
- `silv_daily_count_detail` gains `local_group_id`, `contact_country_id` and `contact_region` (the own-country region).
- `silv_daily_count` keeps its columns and its grain (`[date], region, grade`).
- The adjustment history, `vw_silv_daily_count_adjustment_review` and `fn_silv_daily_count_detail_as_known_at` gain the same three columns.
- Adjustment rows written before deployment carry local group -2 Not applicable. "As known at" a time before deployment is exact by own country, but not split by local group.
- The deployment restatement writes no adjustment rows.

## Deployment checklist (for whoever deploys)

1. Apply MIG-0032, MIG-0033 and MIG-0034 in order, outside the 06:00 run.
2. Run `src/sql/grants/MOD-030.sql` with the real reporting role.
3. Let the next `Layercake.usp_run_daily_load` run. It restates every stored date on the local-group basis.
4. Human step: re-baseline `reference/phase1/Scripts/Reconciliation/active-member-difference.sql` and `paid-member-difference.sql` where they compare by region. Check D2 of `pipeline-reconciliation-report.sql` now includes `local_group_id` and `contact_country_id`.
5. Then refresh Power BI.

## Known limitations

- History follows the member's current local group (above).
- Members in an inactive local group, or in one with no country or a blank region, fall back wholly to their own country and region with local group 0.
- A Renewal or Readmission event with no member-base row keeps Phase 1's country 0, and gets local group 0 and own country 0.
