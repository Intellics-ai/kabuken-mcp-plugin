---
name: funds
description: "Find a Japanese investment fund (投資信託, including ETFs) and show its fees, size, flows, holdings, allocation, distributions and filings with search_funds and get_fund, read from its EDINET filings with the source filing for each figure. Use for \"fund fees\", \"trust fee\", \"expense ratio of an index fund\", \"net assets of a fund\", \"what does the fund hold\", \"all-country index fund\"; also for 「投資信託」「信託報酬」「実質的な負担」「購入時手数料」「信託財産留保額」「純資産総額」「基準価額」「分配金」「組入銘柄」「インデックスファンド」「オルカン」「eMAXIS Slim」."
---

# Funds

Input: a fund name (Japanese or English), a management company name, a fund
code or an ETF securities code, and the question.

Example questions:

- "What are the trust fee and the net assets of eMAXIS Slim All Country?" /
  「eMAXIS Slim 全世界株式（オール・カントリー）の信託報酬と純資産総額を教えてください。」
- "Which index funds does this management company run?" /
  「この運用会社のインデックスファンドを教えてください。」

## Tool calls in order

1. Call `search_funds` with `query`: the fund name, the management company
   name, a fund code (for example `G13170`) or an ETF securities code (for
   example `1306`). Every space-separated term (at most 8, any order) must
   match; width and case are ignored. Each match has `fund_code`,
   `series_no`, `name_ja`, `name_ja_as_listed`, `name_en`, `manager`,
   `benchmark_name`, `sec_code`, `is_index`, `index_basis`, `fund_kind`,
   `coverage`, `latest_period_end` and `net_assets` (yen, with `doc_id`).
   If several funds match, ask the user to pick one.
   - The default search covers the funds whose filings are held. Pass
     `all_funds: true` to search every fund on the EDINET fund list.
   - Pass `index_only: true` to keep index funds.
2. Call `get_fund` with `fund_code` and, for a fund of a multi-fund filing,
   `series_no`. `include` selects the parts; the default is `["fees",
   "size"]`. Other values: `flows`, `holdings`, `allocation`,
   `distributions`, `filings`. `periods` (1-10, default 1) sets how many
   period ends `size`, `flows` and `distributions` return. `limit` (1-100,
   default 30) and `cursor` page the `holdings` rows with `next_cursor`.
3. Every part carries the `doc_id`, `doc_type_code` and `period_end` of the
   filing it comes from. State them with each figure.

## Reading the answer

- Figures from filings are loaded for some funds; coverage is growing. Do not say that Kabuken covers all index
  funds.
- `coverage`: `loaded` means filings of the fund are held. `not_loaded`
  means that no filing of this fund is loaded and the reply holds the data
  of the EDINET fund list only. Say "no filing loaded for this fund". Do not
  estimate any fee or size.
- `is_index` is `true`, `false` or `null`. `null` means the flag comes from
  the fund name alone (`index_basis` `name_rule`) and no filing of the fund
  is loaded. Say "not confirmed from a filing". Do not call the fund an index
  fund. A leveraged or inverse fund (`fund_kind` `leveraged_inverse`) is
  not an index fund, and `index_only` leaves it out when a filing or its
  name shows it.
- Names: `name_ja` has Latin letters, digits, spaces and the ampersand in
  half width; `name_ja_as_listed` is the name as EDINET lists it.
- Rates are annual rates in percent including tax, as filed (`0.05775` is
  0.05775%).
- `fees.trust_fee` (信託報酬): `rate_incl_pct` with `rate_incl_pct_basis`,
  which says whether the rate is the maximum the filing states (以内,
  `maximum_rate_as_filed`) or a rate (`rate_as_filed`). `current_rate`, when
  filed, is the rate in force on its `as_of` date. `split` and `tiers` are
  the filed breakdown and the table of rates by net assets. `tiers_basis` is
  `maximum` (the maximum schedule) or `current` (the schedule in force on
  `tiers_as_of`), and is null when the filing states neither; with `tiers`
  null it is null as well. `source_quote` is the sentence of the filing.
- `fees` also has `purchase_fee` (購入時手数料, `max_incl_pct`),
  `redemption_fee` (換金手数料: `is_zero`, `max_incl_pct`, `rate_pct`),
  `redemption_charge` (信託財産留保額: `pct`, with `is_maximum` and
  `current_rate` when the filing gives a maximum and a rate in force) and
  `effective_total_incl_pct` (実質的な負担: the trust fee of the fund plus
  the fees of the funds it invests in; null when the filing states none).
  Each has `source_quote`.
- `size.periods`, newest first: `net_assets` is yen at `period_end` from XBRL. `net_assets_text`,
  `units_outstanding`, `nav_per_unit` and `nav_per_n_units` come from the
  filing text and carry their own `as_of` date, which can differ from
  `period_end`. Amounts per unit are on the unit basis the filing states
  (1 unit, 10,000 units or `basis_units`); never convert them. Older periods
  come from the net assets history table (純資産の推移,
  `text_source` `net_assets_history`) and are figures after distribution as
  filed, from text; a period can carry `period_end_figures`. A fund with
  fewer period ends than `periods` says so in `notes`.
- `distributions.periods`: `distribution_per_unit` or
  `distribution_per_n_units` per period with `basis_units`. Rows without a
  period are in `distributions.period_unknown`; do not assign them to a period.
- `holdings` and `allocation` rows have `level`: `fund` for what the fund
  holds directly, `mother_fund` for the holdings of the mother fund named
  in `mother_fund_name`, where `weight_pct` is the share of that mother
  fund. Look-through weights are not computed. A holdings row keeps its
  `currency` as filed. An allocation row with `is_derivative: true` is a
  derivative position, not a securities weight. `is_sum_of_rows: true`
  marks a total computed from filed rows.
- `omitted` lists the figures a filing does not state, each with a reason.
  Give the reason; do not fill the gap.

## Limits

- Filings give period-end values only. Daily NAV (基準価額), index levels,
  index constituent weights, tracking difference, ratings, rankings, NISA
  eligibility and seller fees per broker are not in the data.
- Kabuken has no stock prices and gives no investment advice. Do not call a
  fund cheap, good or better than another fund.
- If a tool says a feature is not available for this account, tell the user
  that plainly and continue with the tools that work. Do not suggest plans,
  prices or links.
