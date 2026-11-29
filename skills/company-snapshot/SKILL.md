---
name: company-snapshot
description: Build a financial snapshot of one Japanese listed company from its EDINET filings using Kabuken tools.
disable-model-invocation: true
---

# Company snapshot

Input: one company name, ticker, or EDINET entity code, given by the user
(in Claude Code, the command argument).

1. Resolve the company to an EDINET entity code (for example `E02144`):
   - name: call `search_companies` with `query`; matches are in
     `companies`. If several companies match, ask the user to pick one before continuing;
   - ticker: call `get_company` with `id` and `id_type: "ticker"`;
   - entity code: call `get_company` with `id` (`id_type` defaults to
     `entity_code`).
   Before calling a data tool for a company, check
   `available_on_this_account` in the `search_companies` result; if it
   is false, choose another company, or read the refusal's `message`,
   which may list available companies in the same industry.
2. Call `get_company_financials` with `entity_code` (optional
   `period_type`: `ANNUAL` default, `INTERIM` or `ALL`; optional `periods`,
   default 3). Each period has `doc_submit_date`, the submission date of
   the filing named by `doc_id`; state it with the source filing. If a
   tool says a feature is not available for this account, tell the user
   that plainly and continue with the tools that work. Do not suggest
   plans, prices or links. Do not guess figures.
3. Call `get_risk_context` with `entity_code` for BOJ rate-sensitivity and
   METI export-control notes.
4. Present a short snapshot: company name, industry, and for the
   latest period revenue, operating income, net income, total assets and
   equity, plus any risk-context notes. State the period and source filing
   for every figure.
5. If the user asks where the company has facilities, call `get_company`
   with `id` and `include_sites: true`. It returns counts of major
   facilities by country and by prefecture from the latest annual report,
   with the source filing. The counts are rows of the facilities tables,
   not size or value. If the user asks for the facilities themselves, also
   pass `sites_detail: true`. Each row is one facility row of the filing,
   with the location as filed. Page with `sites_limit` (default 50, up to
   200) and `sites_offset` while `has_more` is true. A row with
   `is_group: true` stands for several sites (for example 「他19店舗」, a
   whole region, or a head office with a count of branches). Do not count
   it as one place.
6. If the user asks about risks, outlook or the business, follow the
   `filing-text` skill (`get_filing_text`) and quote the filed text.
7. If the user asks about officers, officer pay or human-capital metrics,
   follow the `people-and-governance` skill. If the user asks who owns the
   company, follow the `ownership` skill.
8. Do not add a stock price, market cap or P/E. Kabuken has no price data.
