---
name: segment-breakdown
description: "Show the business-segment or geographic breakdown from a Japanese listed company's EDINET filing using Kabuken tools."
disable-model-invocation: true
---

# Segment breakdown

Input: a company name, ticker, or EDINET entity code, optionally followed
by a fiscal period, given by the user (in Claude Code, the command
argument).

1. Resolve the company to an EDINET entity code (for example `E02144`):
   `search_companies` with `query` for a name, or `get_company` with `id`
   and `id_type: "ticker"` for a ticker. If a name is ambiguous, ask the
   user to pick one.
2. Call `list_documents` with `entity_code` to list the filings. Pass
   `doc_type_code: "120"` to list annual securities reports only. The
   filings are in `documents`; if `truncated` is true, call again with a
   higher `limit` (up to 100). If the user named a period, pick the
   matching filing. Otherwise use the most recent annual securities
   report (有価証券報告書). Note its `doc_id`.
3. Call `get_segment_breakdown` with that `doc_id` (optional `fact_name`
   to filter to one axis, optional `limit`, default 100). If a tool
   says a feature is not available for this account, tell the user that
   plainly and continue with the tools that work. Do not suggest plans,
   prices or links.
4. Present the breakdown grouped by axis (business segment, geographic
   segment, or consolidation scope), with member labels and the
   reported figures. State the source filing and period for every number.
   Regional revenue is loaded for about 1,200 listed companies, from each
   latest annual securities report. If the geographic table is empty, read
   the notice the tool returns and say which case applies:
   - "This filing has no regional revenue table." The filing has none.
   - "This filing has a regional table, but it did not pass our consistency
     check, so it is not shown." Say the table exists but is not shown.
   - "Regional data has not been processed for this filing yet." Say the
     data is not ready; do not say the filing has none.
   Segment labels come from the EDINET Taxonomy, which has its own
   copyright notice; keep the notice the tool returns.
