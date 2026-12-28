---
name: ownership
description: "Show who owns a Japanese listed company and which shares it holds itself, with get_major_shareholders: large-shareholding reports, the top shareholders, shareholder categories, cross-shareholdings (policy holdings) and the related companies of the annual report (subsidiaries, affiliates, parent, main customers, and the filers that name the company). Use for \"major shareholders\", \"largest holders\", \"foreign ownership\", \"cross-shareholdings\", \"subsidiaries\", \"affiliates\", \"parent company\", \"main customers\"; also for 「大株主」「大量保有報告書」「所有者別状況」「外国人持株比率」「政策保有株式」「持ち合い株」「特定投資株式」「みなし保有株式」「関係会社」「子会社」「連結子会社」「関連会社」「持分法適用会社」「親会社」「主要な販売先」."
---

# Ownership

Input: one company name, ticker or EDINET entity code, and the question.

Example questions:

- "Who are the major shareholders of Nintendo?" /
  「任天堂の大株主を教えてください。」
- "Which companies are Toyota's listed subsidiaries and affiliates?" /
  「トヨタ自動車の上場している子会社と関連会社はどこですか。」
- "Which filers name Toyota as a main customer?" /
  「トヨタ自動車を主要な販売先として記載している会社はどこですか。」

## Tool calls in order

1. Resolve the company to an entity code with `search_companies` (`query`)
   or `get_company` (`id`, `id_type: "ticker"`). If several companies match,
   ask the user to pick one.
2. Call `get_major_shareholders` with `entity_code` and `include` set to the
   parts that answer the question:
   - `large_holdings` (the default): large-shareholding reports
     (大量保有報告書), newest first;
   - `top_holders`: the 大株主の状況 table of the latest annual report;
   - `holder_categories`: the 所有者別状況 table (owner categories);
   - `policy_holdings`: the 政策保有株式 tables (shares the company holds in
     other companies);
   - `subsidiaries`, `affiliates`, `parent`, `customers`: the related
     companies named in the latest annual report (関係会社の状況 and
     主要な販売先);
   - `named_by`: the filers whose latest annual report names this company.
   For "who owns it", use `["top_holders", "large_holdings"]`. For
   cross-shareholdings, use `["policy_holdings"]`. For group structure, use
   `["subsidiaries", "affiliates", "parent"]`. For "which filers name this
   company as a subsidiary or affiliate", use `["named_by"]`. For "which
   filers name this company as a main customer", use `["named_by"]`, then
   keep the rows whose `edge_type` is `major_customer`. Say that the list
   may be incomplete.
   For `large_holdings`, `view` selects the shape. `view: "reports"` (the
   default) lists every report row. `view: "latest_per_filer"` returns one row
   per filer under `large_holdings.holders`: the latest ratio, the ratio on
   that filer's previous report and `change_pt`, the change in percentage
   points. `below_threshold` marks a filer now under 5%. This view is not paged.
3. Leave `detail` at `summary` (the default). Use `detail: "full"` only when
   the user needs `doc_id` and `period_end` on every row.
4. If `next_cursor` is set and the user wants more rows, call again with
   `cursor` set to `next_cursor` and the same `entity_code`, `include`,
   `limit` and `detail`. Cursor pages return only the paged lists; read
   `top_holders` and `holder_categories` from the first page.
5. Relation parts do not use `cursor`. `relations_limit` sets the rows per
   relation part (1-100, default 50). At most 100 rows are returned across
   all requested relation parts, shared equally; the `limit` of each part
   shows the value used. If `has_more` is true and the user wants more rows,
   call again with `relations_offset`. Request fewer relation parts to get
   more rows per part.

## Reading the parts

- `large_holdings`: `filer_name` (the holder), `ownership_pct` (percent),
  `shares_held` and `report_date`. Identical reports are merged into one row; `doc_ids` lists
  every source filing. An empty list means no such reports are on EDINET for
  this company.
- `top_holders`: rank, `holder_name` and `holder_address` as filed,
  `shares_held`, `shareholding_ratio` as a fraction (`0.1384` is 13.84%), and
  the total row.
- `holder_categories`: shareholder count, units held and ratio for the seven
  EDINET owner categories, per share class, with totals and
  `shares_less_than_one_unit`. A blank cell is `null`; a filed 0 is 0.
- `policy_holdings`: rows with `holding_type` `specified` (特定投資株式) or
  `deemed` (みなし保有株式), `issuer_name` as filed, `shares_held` and
  `book_value` for the `current` and `prior` year end, `holding_purpose`, and
  `issuer_holds_reporting_company_shares` (the filing's own answer).
  - `holder_scope` is `REPORTER` for the company's own holdings, and
    `LARGEST_HOLDING_COMPANY` or `SECOND_LARGEST_HOLDING_COMPANY` for the
    holdings of those subsidiaries. Do not add these to the company's own
    holdings. `scope_counts` gives `specified_count` and `deemed_count` per
    scope; the top-level counts are the totals.
  - Rows with `held_at_year_end: false` were no longer held at year end.
    Count held positions with `held_specified_count` and
    `held_deemed_count` in `scope_counts`. A row marked '＊' (below the
    disclosure threshold) still counts as held.
  - The part carries `returned`, `total` and `truncated`. A page holds at
    most 40 rows, even with a higher `limit`.
  - A figure filed in another context (for example the filing date) is in
    `other_context_facts`, not in `current` or `prior`.
- Relation parts are in `relations`, with `source` (`doc_id` and
  `period_end` of the annual report) and one entry per requested part. Each
  part has `total`, `returned`, `offset`, `limit`, `has_more` and `rows`.
  - `subsidiaries`, `affiliates` and `parent` rows: `name` as filed,
    `edge_type`, `resolution`, `ownership_direction` (`held`: the company
    holds the other company; `held_by`: the other company holds the
    company), `ownership_pct` and `ownership_pct_indirect` in percent,
    `location`, `capital`, `capital_unit`, `business` and `section`. In
    `affiliates`, `edge_type` is `equity_method_affiliate` or
    `other_affiliate`. `capital` (資本金 or 出資金) is the cell as filed and
    `capital_unit` is its unit as filed (for example a unit in millions of yen, or `千米ドル`).
    Never convert the amount: give `capital` together with `capital_unit`.
    `capital_unit` is null when the filing states no unit or the cell has no
    amount.
  - `customers` rows: `sales_amount_raw`, `sales_amount_jpy`,
    `sales_share_pct`, `fiscal_period` and `is_current_period`.
  - In `subsidiaries`, `affiliates`, `parent` and `customers` rows,
    `entity_code` is on a row only when `resolution` is `confirmed` (the
    name matched exactly one company). `named_by` rows have no
    `entity_code` or `resolution`; they carry `filer_entity_code`. To answer "listed subsidiaries",
    use the rows that have `entity_code`. A row without `entity_code`
    carries no link; do not say that the company is unlisted.
  - `other_unlisted_count` is the count that the filer gave for rows such
    as 他N社. These companies are not in `rows`. Give this count with the
    list. Only `subsidiaries`, `affiliates`, `parent` and `customers` have
    it; `named_by` does not.
  - `named_by` rows: `filer_entity_code`, `filer_name_ja`, `filer_name_en`,
    the `doc_id` and `period_end` of the filing of the filer, `name` as the
    filer wrote it, `edge_type` and the ownership or customer fields. All
    are from the side of the filer: `ownership_direction` `held` means the
    filer holds this company, `held_by` means this company holds the filer.
    For "who names this company as a main customer", keep the rows whose
    `edge_type` is `major_customer`.
- `units` names the unit of each figure. `book_value` carries its currency.
- `source_filing` names the annual report. `amended_by` names an amendment
  (訂正) only when it changed a returned part.

## Limits

- A year whose figures the filer replaced by '＊' (below the disclosure
  threshold) has `not_disclosed_below_threshold: true` and `null` figures.
  Say "below the disclosure threshold", not zero or missing.
- Names are as filed, line breaks included. The EDINET codes of holders
  (`top_holders`, `large_holdings`) and issuers (`policy_holdings`) are not
  resolved; do not match such a name to a company without checking it with
  `search_companies`. This limit applies to holders and issuers only. A
  relation row has `entity_code` when its `resolution` is `confirmed`.
- `relations: null` with a `notes` entry means that no parsed annual report
  is stored for the company. Say that the related-company data is not
  available. Do not say that the company has no subsidiaries, affiliates,
  parent or customers. A part with `total` 0 means that the parsed report
  lists none. If `named_by` was also requested, `relations` then carries
  only `named_by`; read `notes` for the parts that are absent.
- `customers` come from table layouts only. Customers that the report names
  only in running text are not included.
- `named_by` finds only names that matched exactly one company. An empty or
  short `named_by` is not proof that no other filer names the company. Say
  so when you give the list.
- Large-shareholding reports and the annual-report tables have different
  dates. Give the date of each figure.
- If the company has no annual report, the annual-report parts are `null`
  with a note. Say so.
- If a tool says a feature is not available for this account, tell the user
  that plainly and continue with the tools that work. Do not suggest plans,
  prices or links.
- Kabuken has no stock prices or market values and gives no investment
  advice. Do not value a holding at market price.
