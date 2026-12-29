# Kabuken: EDINET MCP server for Japanese stocks (Claude and ChatGPT)

[![mcptry](https://mcptry.com/badge/io.github.Intellics-ai/kabuken)](https://mcptry.com/servers/io.github.Intellics-ai/kabuken)

Kabuken is an MCP server for Japanese stocks (日本株) built on EDINET, Japan's
disclosure system. It gives Claude, ChatGPT, Cursor and other MCP clients the
financial statements, segment breakdowns and major shareholders of Japanese
about 3,700 listed companies, taken from their official filings,
including the annual securities reports (有価証券報告書). Revenue by region is
available for about 1,200 listed companies, from each latest annual securities
report. Annual reports are
held from January 2024, up to 3 per company, giving up to 7 fiscal years of
summary figures and up to 4 years of full headline figures. Each figure comes with the filing it was
taken from and the period it covers, so you can check it against the original
document.

Kabuken does not provide stock prices, market data or investment advice. It
answers questions about what a company reported. Connect your client to
`https://kabuken.intellics.ai/mcp` (Streamable HTTP). An account is required:
Claude and ChatGPT connect with OAuth sign-in, and other MCP clients can use an
API key. Kabuken returns individual XBRL facts with taxonomy labels and
calculation-linkbase trees.

Kabukenは、EDINETをもとにした日本株向けのMCPサーバーです。Claude、ChatGPTなどの
MCPクライアントから、日本の上場企業が提出した有価証券報告書などの財務諸表、
セグメント情報、大株主を取得できます。各数値には出典となる提出書類と対象期間を
示します。株価、市場データ、投資助言は提供しません。接続先は
`https://kabuken.intellics.ai/mcp` です。

`get_company` に `include_sites: true` と `sites_detail: true` を指定すると、
有価証券報告書の「主要な設備の状況」に記載された設備を1行ずつ返します
（`sites_limit` と `sites_offset` でページ送り）。`is_group` が true の行は
1か所ではなく複数の拠点をまとめた行です（「他19店舗」のような店舗群、
地域単位の行、拠点数だけを示す本社の行など）。`list_documents` は、
訂正発行登録書のようなPDFのみの提出書類も一覧に含めます。これらは
`doc_xbrl_flag` が false で、財務数値は抽出されません。

EDINET MCP guide: [English](https://kabuken.intellics.ai/docs/en/edinet-mcp/) ·
[日本語](https://kabuken.intellics.ai/docs/ja/edinet-mcp/)

## What Kabuken provides

- **Source filing and period with each figure.** Each value names the
  EDINET filing it comes from and the period it covers, so you can check it
  against the original document.
- **Calculation trees.** `get_calculation_tree` returns the XBRL calculation
  linkbase of a filing as a tree, so you can see how a total breaks down into
  its components and their weights.
- **Segment breakdowns.** `get_segment_breakdown` returns business,
  geographic and consolidation-scope figures by dimension axis and member.
- **Ownership.** `get_major_shareholders` returns large-shareholding reports
  (大量保有報告書), and from the latest annual securities report the top
  shareholders (大株主の状況), the owner categories (所有者別状況) and the
  policy holdings (政策保有株式). It also returns the related companies
  named in that report: subsidiaries, affiliates, the parent company and
  main customers, and the filers that name the company in their own report.
  See [Ownership](#ownership).
- **Officers and human capital.** `get_company_financials` returns the
  officers, officer pay, AGM candidates and 人的資本 metrics of the latest
  annual securities report. See [Include values](#include-values).
- **Analysis models.** `get_company_financials` computes a DuPont 3-step
  decomposition of ROE and a Sloan-style cash-flow accrual ratio per fiscal
  year from filing figures. See [Include values](#include-values).
- **Screening.** `screen_companies` filters listed companies by 31 filed figures from their latest annual reports. See [Screening](#screening).
- **Funds.** `search_funds` finds Japanese investment funds (投資信託,
  including ETFs) by name, management company, fund code or ETF securities
  code. Figures from filings are loaded for a growing set of investment funds;
  every other fund on the EDINET fund list returns its list data only. `get_fund` returns the fees (trust fee, entry fee,
  redemption fee, amount kept on redemption), size, unit flows, holdings,
  allocation, distributions and filing list of one fund, read from its
  EDINET filings with the source filing for each figure. See
  [Funds](#funds).
- **One fact at a time.** `get_financial_facts` finds one figure in a filing
  by keyword, or step by step from the filing outline down to the fact.
- **OAuth sign-in for Claude and ChatGPT.** Claude and ChatGPT connect with
  OAuth sign-in, with no API key to copy. MCP clients without OAuth can
  connect with an API key.
- **Skill pack.** This repository is a plugin for Claude Code and a plugin
  package for ChatGPT and Codex, with skills for common tasks (company
  snapshot, peer comparison, segment breakdown, finding a fact, people and
  governance, ownership, funds).

## Install

This plugin declares a remote MCP server in `claude/.mcp.json`
(`https://kabuken.intellics.ai/mcp`, streamable HTTP). Enable the plugin,
then see [SETUP.md](./SETUP.md) or ask Claude "set up Kabuken" to
authenticate.

Claude Code without the plugin:

```
claude mcp add --transport http kabuken https://kabuken.intellics.ai/mcp
```

### ChatGPT (developer mode, beta)

1. Download the latest plugin package:
   [kabuken-plugin.zip](https://github.com/Intellics-ai/kabuken-mcp-plugin/releases/latest/download/kabuken-plugin.zip).
2. Open [chatgpt.com/plugins](https://chatgpt.com/plugins), select **+**, then
   **Create custom MCP server**.
3. Upload the ZIP.
4. Sign in with Google when ChatGPT asks you to connect Kabuken.

The same repository is also an Agent Plugins package for ChatGPT and
Codex: `plugin.json` and `mcp.json` at the root. The Claude plugin is the
`claude/` folder: `claude/.claude-plugin/plugin.json`, `claude/.mcp.json` and
`claude/skills/`. See
[Plugin package](#plugin-package).

## Update to the latest version

What changed in each release: [What's new](https://kabuken.intellics.ai/docs/en/whats-new/).

- **Tools and data, all clients.** The MCP server is hosted, so tool and
  data changes reach every client at once. No action is needed. Only the
  skills come from the plugin.
- **Claude (claude.ai, Cowork, Claude Code) from Anthropic's directory.** A
  new plugin version reaches your account when Anthropic publishes it.
  Claude Code downloads it at the next start; run `/reload-plugins` to load
  it in an open session.
- **Claude Code with a local clone (`claude --plugin-dir`).** Run `git pull`
  in the clone, then start a new session with
  `claude --plugin-dir /path/to/kabuken-mcp-plugin/claude`. The plugin folder
  is `claude/`, not the repository root. If you installed from the
  repository root before, switch to the `claude/` folder.
- **Claude Code without the plugin (`claude mcp add`).** No action is needed.
- **ChatGPT, plugin from the directory.** A new version replaces the old one
  when it is published. No action is needed.
- **ChatGPT, developer mode.** Do the steps in
  [ChatGPT (developer mode, beta)](#chatgpt-developer-mode-beta) again with
  the latest `kabuken-plugin.zip`.

## Tools

Read-only tools, grouped by purpose. None write or modify data.

**Company and industry discovery**
- `search_companies` — search Japanese listed companies by name (EN or JA, partial match)
- `get_company` — full company record by any identifier (entity code, ticker, name). With `include_sites: true`, it also returns a summary of the company's major facilities from its latest annual report: counts by country and by prefecture, with the source filing.
  Add `sites_detail: true` to also get one row per listed facility, in filing order, with the location as filed, prefecture, municipality and country. Page the rows with `sites_limit` (1-200, default 50) and `sites_offset`; `has_more` tells you when more rows follow. A row with `is_group: true` stands for several sites, not one place: for example a store group such as 「他19店舗」 (19 other stores), a row for a whole region, or a head office given with a count of branches.
- `list_industries` — TSE industry classification taxonomy

**Filings**
- `list_documents` — EDINET filing list for a company, with submission dates, period coverage, and XBRL/PDF availability. Optional `doc_type_code` (three digits) lists one filing type only: `120` annual securities report (有価証券報告書), `130` amended annual report (訂正有価証券報告書), `160` semi-annual report (半期報告書), `350` large-shareholding report (大量保有報告書). The list also includes filings that EDINET has only as PDF, such as amended shelf registrations (訂正発行登録書). These have `doc_xbrl_flag: false`, and no financial figures are taken from them
- `get_filing_text` — narrative sections of an annual securities report as filed, in Japanese, without AI processing. `sections` takes `business_description` (事業の内容), `employees` (従業員の状況), `major_shareholders` (大株主の状況), `business_risks` (事業等のリスク, default) and `md_and_a` (経営者による財政状態、経営成績及びキャッシュ・フローの状況の分析)

**Financial facts**
- `get_financial_facts` — structured XBRL facts for a single filing. Find one fact step by step: `outline: true` lists the sections, `section` with `outline: true` lists its headings (100 per page), `section` with `parent` returns the children with values (`context: "primary"` keeps only facts with no dimension member and not non-consolidated); every outline node has a `next` field with the arguments of the next call. `query` searches labels and concept names. Sections: `BalanceSheet`, `IncomeStatement`, `CashFlows`, `ChangesInEquity`, `ComprehensiveIncome`, `Notes`, `Other`, `CoverPage`, `Unclassified`; document-entity (`jpdei_cor`) facts are not returned
- `get_calculation_tree` — XBRL calculation linkbase as a tree (how totals decompose into components)
- `get_segment_breakdown` — segment/geography/consolidation-scope dimensional data, axis and member labels
- `get_company_financials` — headline figures and a fiscal-year series by default; each period carries `doc_submit_date`, the submission date of the filing named by its `doc_id`; full statements with `include: ["statements"]`; officers and human-capital metrics with `include: ["officers"]` and `["human_capital"]`; DuPont and Sloan-style accrual ratios with `include: ["indicators", "dupont", "sloan"]` (see [Include values](#include-values)); `detail: "summary"` (default) or `"full"`

**Comparison and screening**
- `compare_companies` — side-by-side financial matrix for 2-5 companies from their latest annual securities report
- `screen_companies` — filter companies by 31 filed figures: ratios, size and margins, per-share values, growth, and dividend and revenue streaks, with six presets. Banks, insurers and securities firms are left out unless `include_financials` is true. The only valuation figure is PER (as filed in the annual report), not a live price; there are no price-based screens. See [Screening](#screening)
- `get_industry_overview` — mean/median/count per ratio for an industry, plus top/bottom 3 companies

**Ownership and risk**
- `get_major_shareholders` — large-shareholding report (大量保有報告書) data: holder, percentage, shares, filing date; with `include`, also the top shareholders, owner categories and policy holdings of the latest annual securities report, its related companies (subsidiaries, affiliates, parent, main customers) and the filers that name the company (see [Ownership](#ownership))
- `get_risk_context` — BOJ policy-rate sensitivity and METI export-control classification for a company

**AI-powered analysis**
- `get_document_summary` — AI-generated summary of a filing
- `analyze_document` — free-text Q&A grounded in a specific filing

**Funds**
- `search_funds` — find Japanese investment funds (投資信託, including ETFs) by fund name, management company, fund code or ETF securities code; `all_funds: true` searches every fund on the EDINET fund list, `index_only: true` keeps index funds (figures from filings are loaded for some funds only; coverage is growing)
- `get_fund` — fees, size, flows, holdings, allocation, distributions and filings of one fund by `fund_code`, read from its EDINET filings (see [Funds](#funds))

**Data quality**
- `report_data_issue` — report a figure that looks wrong, with the filing it came from

**Account**
- `get_account_quota` — caller's current daily quota usage, limit, and reset time; does not itself consume quota

## Include values

`get_company_financials` takes `include`, a list of sections beyond the
headline figures. An explicit list replaces the default `["indicators"]`.

| Value | What it adds |
| --- | --- |
| `indicators` | The 主要な経営指標等の推移 figures per fiscal year (default) |
| `statements` | Income statement, balance sheet and cash flow per period |
| `omitted_concepts` | Statement concepts with no consolidated current-period value |
| `dupont` | DuPont 3-step decomposition of ROE per fiscal year (`net_margin`, `asset_turnover`, `equity_multiplier`, `roe`), with inputs, averaging basis, the reported ROE and `difference_vs_reported`; not applicable to banks, insurers and interim filings |
| `sloan` | Sloan-style cash-flow accrual ratio per fiscal year: (net income - operating cash flow) / average total assets, with inputs and averaging basis |
| `human_capital` | 人的資本 metrics of the latest annual report: female managers ratio; male childcare-leave ratio for all, regular and non-regular employees, by legal basis (`male_childcare_leave_ratio`, `male_childcare_and_childcare_purpose_leave_ratio`, `male_childcare_leave_ratio_womens_act`); gender wage gap. For the reporting company and each consolidated subsidiary row (up to 100 rows, with the filed company `name`) |
| `officers` | 役員 of the latest annual report: `name_ja`, `title_ja`, `role` (`director_or_auditor`, `executive_officer`, `director_and_executive_officer`), `in_officer_table`, individually disclosed pay and shares held; `total` and `paid_only_count`; AGM `candidates` (the officers expected after the AGM, as filed); pay by officer category with head counts (`unmatched_person_counts`); board gender composition |

`detail: "summary"` (default) keeps every figure and moves its source
(`doc_id`, concept, context) up to the section and block level; long lists
are tables (`columns`, `rows`). `detail: "full"` puts the source on every
figure and is several times larger. Ratios are fractions as filed (`0.04`
is 4%). A filed `0` is `0`; a blank cell is `null`.

## Ownership

`get_major_shareholders` takes `include`:

| Value | What it returns |
| --- | --- |
| `large_holdings` | Large-shareholding reports (大量保有報告書), newest first (default) |
| `top_holders` | 大株主の状況: rank, holder name and address as filed, shares held, shareholding ratio |
| `holder_categories` | 所有者別状況: shareholder count, units held and ratio for the seven EDINET owner categories, per share class |
| `policy_holdings` | 政策保有株式: 特定投資株式 and みなし保有株式 rows with issuer name, shares held and book value for the current and prior year end, holding purpose; `holder_scope` and `scope_counts` separate the company's own holdings from those of its largest holding subsidiaries |
| `subsidiaries` | 関係会社の状況: consolidated and other subsidiaries named in the latest annual securities report, with name as filed, `ownership_direction`, `ownership_pct` and `ownership_pct_indirect` in percent, `location` and `business` |
| `affiliates` | Equity-method affiliates and other affiliates of the same report; `edge_type` tells them apart |
| `parent` | The parent company named in the same report |
| `customers` | 主要な販売先: main customers with sales amount and share of sales. Table layouts only; customers named in running text are not included |
| `named_by` | The incoming direction: filers whose latest annual securities report names this company. Only names that matched exactly one company are found |

`get_major_shareholders` also takes `view` for `large_holdings`:

| Value | What it returns |
| --- | --- |
| `reports` | Every large-shareholding report row (default) |
| `latest_per_filer` | One row per filer: latest ratio, ratio on the previous report and the change in percentage points; `below_threshold` marks a filer now under 5%. Not paged |

`policy_holdings` pages at most 40 rows; send `next_cursor` back as
`cursor` for the next page. Cursor pages return only the paged lists, so read
`top_holders` and `holder_categories` from the first page. Rows with
`held_at_year_end: false` were no longer held at year end; `scope_counts`
gives `held_specified_count` and `held_deemed_count`. A year that the filer marked '＊' (below the
disclosure threshold) carries `not_disclosed_below_threshold: true` with
null figures. Names are as filed.

The relation parts (`subsidiaries`, `affiliates`, `parent`, `customers`,
`named_by`) are returned in a `relations` object. `relations_limit` sets the
rows per relation part (1-100, default 50). At most 100 rows are returned
across all requested relation parts, shared equally (four parts: 25 each; three parts: 33 each);
the `limit` of each part shows the value used. `relations_offset` skips rows
in each part. Relation parts are on the first cursor page only; page them
with `relations_limit` and `relations_offset`. Each part has `total`,
`returned`, `offset`, `limit`, `has_more` and `rows`.

- In `subsidiaries`, `affiliates`, `parent` and `customers` rows,
  `entity_code` is on a row only when `resolution` is `confirmed`, that is,
  when the name matched exactly one company. An unconfirmed name carries no
  link. `named_by` rows have no `entity_code` or `resolution`; they carry
  `filer_entity_code`.
- `subsidiaries`, `affiliates`, `parent` and `named_by` rows carry `capital`
  (資本金 or 出資金, the cell as filed) and `capital_unit` (its unit as filed,
  for example `千米ドル`). The amount is never converted. `capital_unit` is
  null when the filing states no unit or the cell has no amount.
- `other_unlisted_count` is the count that the filer gave for rows such as
  他N社. These companies are not listed as rows. Only `subsidiaries`,
  `affiliates`, `parent` and `customers` have it; `named_by` does not.
- `relations: null`, with a `notes` entry, means that no parsed annual
  securities report is stored for the company. It does not mean that the
  company has no subsidiaries, affiliates, parent or customers. A part with
  `total` 0 means that the parsed report lists none. If `named_by` was also
  requested, `relations` then carries only `named_by`, and `notes` names the
  absent parts.
- `named_by` rows are from the side of the filer: `ownership_direction`
  `held` means the filer holds this company, `held_by` means this company
  holds the filer. `named_by` does not need a parsed annual report of this
  company. An empty or short `named_by` does not prove that no other filer
  names the company.

## Funds

`search_funds` takes `query` (fund name in Japanese or English, management
company name, fund code or ETF securities code), `index_only`, `all_funds`
and `limit`. Each match has `fund_code`, `series_no`, `name_ja`,
`name_ja_as_listed`, `manager`, `benchmark_name`, `is_index` with
`index_basis`, `fund_kind`, `coverage` and, where filings of the fund are
held, `latest_period_end` and `net_assets`.

`get_fund` takes `fund_code`, `series_no`, `include`, `periods`, `limit` and
`cursor`:

| Value | What it returns |
| --- | --- |
| `fees` | Default. Trust fee (信託報酬) with `rate_incl_pct_basis`, `current_rate`, `tiers` and `tiers_basis`; purchase fee (購入時手数料); redemption fee (換金手数料); amount kept in the fund on redemption (信託財産留保額) with `is_maximum` and `current_rate`; `effective_total_incl_pct` (実質的な負担). Each carries the quoted filing sentence |
| `size` | Default. Net assets in yen at `period_end` from XBRL; `net_assets_text`, `units_outstanding`, `nav_per_unit` and `nav_per_n_units` from the filing text with their own `as_of` date; older periods from the net assets history table (純資産の推移) |
| `flows` | Units created and redeemed per period |
| `holdings` | Major holdings as filed, paged with `limit` and `cursor`; `level` is `fund` or `mother_fund` |
| `allocation` | Allocation by country, asset type or industry; `is_derivative` and `is_sum_of_rows` mark rows that are not plain weights |
| `distributions` | Distributions per unit on the unit basis the filing states; `period_unknown` holds rows without a period |
| `filings` | The fund filings held |

Rates are annual rates in percent including tax, as filed. Amounts per unit
are on the unit basis the filing states and are never converted. `is_index`
is `null` when the flag comes from the fund name alone and no filing of the
fund is loaded. `coverage` `not_loaded` means that no filing of the fund is
loaded and the reply holds the EDINET fund list data only. Daily NAV, index
levels and index constituents are not in filings and are not returned.

## Screening

`screen_companies` finds listed companies whose latest annual report matches
filters on 31 filed figures. Filters are joined with AND; each row carries
the `doc_id` and `filed_at` of its filing and a `null_reasons` entry for a
field with no value.

| Group | Fields |
|---|---|
| Ratios | `roe`, `roa`, `operating_margin`, `current_ratio`, `debt_to_equity` |
| Size and margins | `revenue`, `operating_income`, `net_income`, `total_assets`, `equity`, `current_assets`, `current_liabilities`, `total_liabilities`, `operating_cash_flow`, `net_margin`, `equity_ratio`, `asset_turnover` |
| Per share and dividends | `eps`, `dps`, `bps`, `payout_ratio`, `per_filed` |
| Growth | `revenue_growth_1y`, `revenue_cagr_3y`, `revenue_cagr_4y`, `net_income_growth_1y`, `eps_growth_1y`, `eps_cagr_4y`, `dps_growth_1y` |
| Streaks | `revenue_up_years`, `dps_not_cut_years` |

`per_filed` is PER (as filed in the annual report), the value at fiscal year
end; it is not a live price. It can be filtered but not used in `sort_by`.

Presets: `roe_10_de_1`, `opm_15_cr_2`, `rev_1t_opm_10`, `dps_not_cut_4y`,
`rev_cagr3_10` and `eq_60_ocf_pos`. A preset is joined with `filters` by AND.
`market_segment`, `industry_ids`, `sort_by`, `limit` and `cursor` narrow, sort
and page the result. Some accounts can use the five ratios only, up to two
conditions and the first 10 results of a fixed list of 99 major listed
companies; the tool says plainly when a field, preset or page is not
available for the account.

Example questions:

- Which Prime companies have ROE of 10% or more and debt to equity of 1.0x or less?
- List companies whose dividend was not cut in the last 5 fiscal years.
- Show companies with a revenue 3-year CAGR above 10% and an equity ratio above 60%.

## Account

Get an account and a `kbk_` API key (or use OAuth) at
[kabuken.intellics.ai](https://kabuken.intellics.ai). See
[SETUP.md](./SETUP.md) for the connection walkthrough.

## Slash commands

- `/kabuken:company-snapshot <company>` — revenue, income, assets, equity, and risk context for one company
- `/kabuken:peer-comparison <company, company, ...>` — side-by-side financials for 2-5 companies
- `/kabuken:segment-breakdown <company>` — business/geographic segment breakdown for a filing

The `filing-text` skill loads when you ask for the business description, employees, major shareholders, risk factors, management discussion or the original filing text; it reads them as filed with `get_filing_text`.

These skills load when the question matches (English or Japanese):

- `find-a-fact` — one line item, note figure or cover-page item of a filing, by keyword or step by step with `get_financial_facts`
- `people-and-governance` — officers, officer pay, AGM candidates, board gender mix and human-capital metrics with `get_company_financials`
- `ownership` — large-shareholding reports, top shareholders, owner categories, policy holdings and related companies (subsidiaries, affiliates, parent, main customers, and the filers that name the company) with `get_major_shareholders`
- `funds` — fees, size, flows, holdings, allocation and distributions of Japanese investment funds with `search_funds` and `get_fund`
- `analysis-models` — DuPont 3-step ROE decomposition and Sloan-style cash-flow accrual ratio per fiscal year with `get_company_financials`
- `screening` — find companies by filters on 31 filed figures and six presets with `screen_companies`

## Attribution

EDINET content (filings, facts, dimensions) is used under Japan's Public
Data License 1.0 (PDL 1.0):

> Source: EDINET (https://disclosure2.edinet-fsa.go.jp/), PDL 1.0
> (https://www.digital.go.jp/resources/open_data/public_data_license_v1.0).
> Data is processed by Kabuken, not raw unprocessed FSA data.

The EDINET Taxonomy (concept labels, calculation-linkbase relationships,
dimension axis/member labels) is excluded from PDL 1.0 and separately
licensed under the FSA EDINET Taxonomy Legal Statement
(https://www.fsa.go.jp/search/EDINET_Taxonomy_Legal_Statement.html), which
requires the notice "© Copyright 2014 Financial Services Agency, The
Japanese Government" on redistribution. Tools that surface taxonomy content
(`get_calculation_tree`, `get_segment_breakdown`) carry this notice.

Figures returned by `screen_companies`, `get_industry_overview`,
`compare_companies`, and `get_company_financials` are calculated by Kabuken
from EDINET filings, not reported directly by EDINET. Text from
`get_filing_text` is reproduced verbatim from the filing; the filing company
holds the rights to its text. Output from
`analyze_document` is AI-generated and may contain errors; it is not
investment advice.

## Data and network

The plugin runs no code on your computer. It contains skills (text
instructions) and a connection entry for one remote server. Every request goes
to the host kabuken.intellics.ai (HTTPS): the MCP endpoint
`https://kabuken.intellics.ai/mcp` and, for OAuth sign-in, its OAuth endpoints.
No other host is contacted.

What the plugin sends to that server:

- The tool arguments that your client writes from your question: company
  names or codes, filters, document IDs and, for `analyze_document`, your
  question text.
- Your bearer token in the `Authorization` header: the OAuth access token, or
  the `kbk_` API key if you connect with a key.
- For `report_data_issue`, the report text and the company code, document ID,
  concept and period that your client adds. We store the report with your
  account.

`analyze_document` builds its prompt on our server from your question and the
filing data we hold. `get_document_summary` builds its prompt from the filing
data only; the summary is cached on our side per document and language. Both
run on Cloudflare Workers AI. No other AI provider is used.

What the plugin does not send: files on your computer, and your conversation
history beyond the tool arguments of each call.

We keep funnel analytics about each request (the tool name and the company
code, not the other inputs), as the privacy policy states.

Privacy policy: https://kabuken.intellics.ai/privacy. Support:
https://kabuken.intellics.ai/support.

### データと通信（日本語。ネイティブ確認前）

このプラグインはお使いのコンピューターでコードを実行しません。通信先はホスト
kabuken.intellics.ai（HTTPS）のみで、MCPエンドポイント
`https://kabuken.intellics.ai/mcp` と、OAuthサインイン用のOAuthエンドポイントです。
他のホストには接続しません。送信するのは、質問からクライアントが作成する
ツールの引数（会社名・コード、条件、書類ID、`analyze_document` の質問文）、
認証トークン（OAuthアクセストークンまたは `kbk_` APIキー）、`report_data_issue`
の報告文と、クライアントが付ける会社コード・書類ID・概念・期間です。報告はお客様の
アカウントに紐づけて保存します。`analyze_document` は質問と当社が保持する提出書類の
データから、`get_document_summary` は提出書類のデータのみからサーバー上でプロンプトを
作成し（要約は書類・言語ごとに当社側でキャッシュ）、どちらも Cloudflare Workers AI で
処理します。他のAIプロバイダーは使いません。ローカルのファイルや、ツールの引数以外の
会話履歴は送信しません。各リクエストについて、ツール名と会社コードを含む
利用状況の分析情報を、プライバシーポリシーに記載のとおり保持します。
プライバシーポリシー: https://kabuken.intellics.ai/privacy

## Privacy policy

https://kabuken.intellics.ai/privacy

## Documentation

https://kabuken.intellics.ai/docs

## Plugin package

`scripts/build-package.sh` builds `dist/kabuken-plugin-<version>.zip` with
`plugin.json` at the ZIP root, plus `mcp.json`, `skills/` (copied from `claude/skills/`, without the
Claude Code-only `kabuken-setup` skill), `assets/` and `LICENSE`.
`README.md` is not packaged. `scripts/validate-package.sh` checks the
manifests, skills, README and SETUP.md, and `scripts/tests/run-tests.sh` tests those
checks.
The `Plugin package` workflow runs both on every pull request and push to
`main`, and attaches the ZIP to a GitHub release when a `v*` tag is pushed.
The tag must match the `version` in `plugin.json`.

## Versioning

One version number covers the Claude plugin (`claude/.claude-plugin/plugin.json`),
the ChatGPT/Codex package (`plugin.json`) and the MCP Registry entry
(`server.json`). `scripts/validate-package.sh` fails if the three differ.
To release: bump all three to the same `X.Y.Z`, merge to `main`, push tag
`vX.Y.Z`, then run the **Publish to MCP Registry** workflow manually from
that tag. The workflow refuses to publish unless tag `v<server.json version>`
is on the checked-out commit.

## Registry manifest

`server.json` describes the hosted Kabuken MCP server (`https://kabuken.intellics.ai/mcp`)
in the [official MCP registry](https://registry.modelcontextprotocol.io) format and is
published from this repo under the `io.github.intellics-ai/kabuken` namespace. The server's
own source runs in a separate, private repository; this public repo is the registry's
companion listing and the home for the plugin package documented above. Publishing runs via
`.github/workflows/publish-registry.yml` (manual `workflow_dispatch`, GitHub OIDC
authentication, no stored secrets).
