---
name: screening
description: "Find Japanese listed companies that match filters on filed financial figures (ROE, margins, equity ratio, growth, dividends, PER as filed) with screen_companies, from their latest annual reports. Use for \"screen\", \"find companies with\", \"stocks with ROE above 10%\", \"high equity ratio\", \"dividend not cut\", \"revenue growth\"; also for 「スクリーニング」「条件に合う会社」「ROEが10%以上」「自己資本比率」「連続増配」「減配なし」「増収」."
---

# Screening with screen_companies

Input: filter conditions in the user's words, for example "ROE 10% or more
and operating margin 15% or more", or the name of a preset.

## Tool call

Call `screen_companies` once with these arguments:

- `filters`: a list of `{metric, operator, value}`. `operator` is `gt`, `lt`,
  `gte`, `lte` or `between` (with `min` and `max`, both inclusive). May be
  empty when a `preset`, `market_segment` or `industry_id` is given.
- `preset`: a ready set of conditions, joined with `filters` by AND.
- `market_segment`: `Prime`, `Standard` or `Growth`, or a list of them.
- `industry_id` or `industry_ids`: use `list_industries` to find the id.
- `sort_by` and `sort_direction` (`asc` or `desc`), `limit`, `fields` (extra
  output columns, at most 12) and `cursor` (the `next_cursor` of the
  previous page, sent with the same filters, sort and limit).
- `include_financials: true` adds banks, insurers and securities firms;
  `include_delisted: true` adds companies no longer on the JPX list.

Only the latest reported period of each company is read. Filters are joined
with AND. Companies with negative equity are left out by default.

## The 31 fields

Say a ratio as a percent to the user, but send it as a fraction
(`0.15` is 15%).

- Ratios: `roe`, `roa`, `operating_margin` (fractions); `current_ratio`,
  `debt_to_equity` (plain ratios, `1.5` is 1.5x). ROE and ROA divide net
  income by the average of the opening and closing balance; `roe_basis` and
  `roa_basis` say `average` or `year_end`.
- Size and margins: `revenue`, `operating_income`, `net_income`,
  `total_assets`, `equity`, `current_assets`, `current_liabilities`,
  `total_liabilities`, `operating_cash_flow` (JPY as filed); `net_margin`,
  `equity_ratio` (fractions); `asset_turnover` (times).
- Per share and dividends: `eps`, `dps`, `bps` (JPY per share as filed);
  `payout_ratio` (fraction); `per_filed`.
- Growth: `revenue_growth_1y`, `revenue_cagr_3y`, `revenue_cagr_4y`,
  `net_income_growth_1y`, `eps_growth_1y`, `eps_cagr_4y`,
  `dps_growth_1y` (fractions).
- Streaks over the 5-year table: `revenue_up_years` and `dps_not_cut_years`
  (consecutive years, 0 to 4). A dividend cut to zero counts as a cut.

`per_filed` is the only valuation figure. Call it "PER (as filed in the
annual report)" in English and 「株価収益率（PER、有価証券報告書の記載値）」
in Japanese, and say it is "not a live price" (「最新株価ではありません」).
It is the value at fiscal year end, shown with its `period_end` and
`filed_at`, and empty for a loss year. It can be used in `filters` but not
in `sort_by`. Do not compute or quote any other PER, price, market cap or
dividend yield.

## Presets

Pass the id as `preset`:

- `roe_10_de_1`: ROE 10% or more, total liabilities to equity 1.0x or less
- `opm_15_cr_2`: operating margin 15% or more, current ratio 2.0x or more
- `rev_1t_opm_10`: revenue 1 trillion yen or more, operating margin 10% or more
- `dps_not_cut_4y`: no dividend cut across the last 5 fiscal years
- `rev_cagr3_10`: revenue 3-year CAGR 10% or more
- `eq_60_ocf_pos`: equity ratio 60% or more, operating cash flow above zero

## Present the result

1. Show the companies in a table with the filtered fields, `period_end`,
   `filed_at` and `doc_id`. Name the filing each row comes from.
2. State the universe from `universe_note`, the filters from
   `applied_filters` and the count of rows returned. `total` is on the
   first page only. If `next_cursor` is not null, offer the next page.
3. If a value is null, show its reason from `null_reasons` and do not fill
   it in. Banks, insurers and securities firms have no revenue, net margin,
   asset turnover or revenue growth (`financial_format`).
4. Show `ratio_flags` next to a row that has them: the ratio is correct
   but not comparable with other companies. Do not change or hide a value.
5. Read `field_notes` for the fields used, for example: growth includes
   acquisitions and currency translation; a split or share consolidation in
   the window gives no value; a growth value from a negative base is empty.
6. Present the list as filed figures that match the conditions. Do not call
   a company cheap, a bargain or a good buy. Do not give investment advice.

## Limits and errors

1. Some accounts can use only `roe`, `roa`, `operating_margin`,
   `current_ratio` and `debt_to_equity`, up to 2 conditions in one screen
   (a market filter and an industry filter each count as one), no `preset`,
   and the first 10 results of a fixed list of 99 major listed companies
   with no `cursor`.
2. If the tool says a field, preset, number of conditions or paging is not
   available for this account, tell the user that plainly. Offer a screen
   that uses the allowed fields. Do not suggest plans, prices or links. Do
   not approximate the screen from other tools.
3. If the tool returns a `validation_error`, fix the argument it names and
   call once more.

## Example questions

- Which Prime companies have ROE of 10% or more and debt to equity of 1.0x
  or less? (preset `roe_10_de_1`)
- List companies whose dividend was not cut in the last 5 years, sorted by
  `dps_growth_1y`.
- Show companies with revenue 3-year CAGR above 10% and equity ratio above
  60% in the electric appliances industry.
- PERが15倍以下で自己資本比率が50%以上の会社を教えてください。
- ROEが10%以上で負債資本倍率が1.0倍以下の会社を、プリセットで一覧にしてください。
- 直近5期で減配がない会社を、1株当たり配当の伸びが大きい順に並べてください。
