#!/usr/bin/env bash
# Validate the plugin manifests and skills. Needs bash and jq.
set -euo pipefail

cd "$(dirname "$0")/.."
fail=0
err() { echo "ERROR: $*" >&2; fail=1; }

for f in plugin.json mcp.json claude/.mcp.json claude/.claude-plugin/plugin.json server.json; do
  if jq empty "$f" 2>/dev/null; then
    echo "ok   JSON $f"
  else
    err "invalid JSON: $f"
  fi
done
[ "$fail" -eq 0 ] || exit 1

# Every ./path referenced anywhere in plugin.json must exist.
while IFS= read -r p; do
  src=$p
  case "$p" in
    ./skills/*) src="claude/${p#./}" ;;
  esac
  if [ -e "$src" ]; then
    echo "ok   path $p"
  else
    err "plugin.json references missing path: $p"
  fi
done < <(jq -r '.. | strings | select(startswith("./"))' plugin.json)

display=$(jq -r '.extensions["com.openai"].interface.displayName // empty' plugin.json)
[ -n "$display" ] || err "displayName is missing"
if printf '%s' "$display" | grep -qiE 'mcp|plugin'; then
  err "displayName must not contain MCP or Plugin: $display"
fi

# Review cases: OpenAI requires exactly 5 positive and 3 negative cases.
oai='.extensions["com.openai"]'
n_pos=$(jq "$oai.review.test_cases.positive | length" plugin.json)
n_neg=$(jq "$oai.review.test_cases.negative | length" plugin.json)
[ "$n_pos" -eq 5 ] || err "review needs exactly 5 positive test cases, found $n_pos"
[ "$n_neg" -eq 3 ] || err "review needs exactly 3 negative test cases, found $n_neg"
[ "$fail" -ne 0 ] || echo "ok   review cases: $n_pos positive, $n_neg negative"

missing=$(jq -r "$oai.review.test_cases.positive[] | select((.description // \"\") == \"\" or (.prompt // \"\") == \"\" or (.tools_triggered // \"\") == \"\" or (.expected_behavior // \"\") == \"\") | .prompt" plugin.json)
[ -z "$missing" ] || err "positive case missing description, prompt, tools_triggered or expected_behavior: $missing"

# OpenAI portal rule "Add no more than three prompts" (Intellics-ai/kabuken-cloudflare#1981):
# at most 3 defaultPrompt entries and at most 3 example questions (・ lines
# after 質問の例) in the ja-JP description.
n_prompts=$(jq "$oai.interface.defaultPrompt // [] | length" plugin.json)
[ "$n_prompts" -le 3 ] || err "defaultPrompt has $n_prompts prompts; OpenAI allows at most 3"
if ! jq -r "$oai.publication.translations[\"ja-JP\"].description // \"\"" plugin.json | grep -qxF '質問の例:'; then
  err 'ja-JP description has no line "質問の例:" (half-width colon); the example-question checks find their lines by it (field extensions["com.openai"].publication.translations["ja-JP"].description)'
fi
n_ja_prompts=$(jq -r "$oai.publication.translations[\"ja-JP\"].description // \"\"" plugin.json \
  | awk '/^質問の例/ {on=1; next} on && /^・/ {n++} on && !/^・/ {on=0} END {print n+0}')
[ "$n_ja_prompts" -le 3 ] || err "ja-JP description lists $n_ja_prompts example questions; OpenAI allows at most 3"
[ "$fail" -ne 0 ] || echo "ok   example prompts: $n_prompts defaultPrompt, $n_ja_prompts ja-JP (at most 3 each)"

# OpenAI field length limits (developers.openai.com/plugins/deploy/submission,
# read 2026-11-17). The portal rejected 2.2.1 with "Conversation starter 1:
# Prompt must be 128 characters or fewer" (kabuken-cloudflare#1117). jq length
# counts Unicode characters, not bytes, so Japanese text is counted correctly.
# Each limit row: label, jq filter that yields strings, maximum characters.
len_fail=0
check_len() {
  local label=$1 filter=$2 max=$3 n
  while IFS=$'\t' read -r n text; do
    [ -n "$n" ] || continue
    if [ "$n" -gt "$max" ]; then
      err "$label is $n characters; OpenAI allows at most $max: $text"
      len_fail=1
    fi
  done < <(jq -r "$filter | select(type == \"string\") | \"\\(length)\\t\\(gsub(\"\\n\"; \" \")[0:120])\"" plugin.json)
}
check_len "name" '.name' 64
check_len "displayName" "$oai.interface.displayName" 30
check_len "shortDescription" "$oai.interface.shortDescription" 30
check_len "longDescription" "$oai.interface.longDescription" 4000
check_len "defaultPrompt entry" "$oai.interface.defaultPrompt // [] | .[]" 128
check_len "capability label" "$oai.interface.capabilities // [] | .[]" 120
check_len "ja-JP subtitle" "$oai.publication.translations[\"ja-JP\"].subtitle" 30
check_len "ja-JP description" "$oai.publication.translations[\"ja-JP\"].description" 4000
check_len "ja-JP example question" "$oai.publication.translations[\"ja-JP\"].description // \"\" | split(\"\\n\") | (index(\"質問の例:\") // -1) as \$i | if \$i < 0 then empty else .[\$i+1:] | (first(to_entries[] | select(.value | startswith(\"・\") | not) | .key) // length) as \$e | .[:\$e][] | ltrimstr(\"・\") end" 128
check_len "positive review case description" "$oai.review.test_cases.positive // [] | .[].description" 4000
n_caps=$(jq "$oai.interface.capabilities // [] | length" plugin.json)
[ "$n_caps" -le 20 ] || { err "capabilities has $n_caps labels; OpenAI allows at most 20"; len_fail=1; }
if jq -e "$oai.publication.translations[\"ja-JP\"].subtitle // \"\" | contains(\"\\n\")" plugin.json >/dev/null; then
  err "ja-JP subtitle must be a single line"; len_fail=1
fi
[ "$len_fail" -ne 0 ] || echo "ok   OpenAI field lengths (prompts <= 128, subtitles <= 30, descriptions <= 4000, capabilities <= 20 x 120)"

# Every tools_triggered name must be a real server tool (scripts/tool-names.txt).
[ -s scripts/tool-names.txt ] || err "scripts/tool-names.txt is missing or empty"
while IFS= read -r t; do
  [ -n "$t" ] || continue
  if grep -qxF "$t" scripts/tool-names.txt; then
    echo "ok   tool $t"
  else
    err "tools_triggered names an unknown tool: $t"
  fi
done < <(jq -r "$oai.review.test_cases | (.positive + .negative)[] | .tools_triggered // empty" plugin.json | tr ',' '\n' | sed 's/^[[:space:]]*//; s/[[:space:]]*$//' | sort -u)

# Every tool a skill names in backticks must be a real server tool.
# A backticked name counts as a tool only in tool position: after call, use,
# run or tool (`call \`x\``), before with, returns, takes or tool
# (`\`x\` with`), or at the start of a list item (`- \`x\``). A field name
# that only shares a tool prefix (`report_date`, `list_...`) is not a tool
# reference. Each tool reference must match tool-names.txt exactly.
tool_name_re="($(cut -d_ -f1 scripts/tool-names.txt | sort -u | paste -sd'|' -))_[a-z_]+"
skill_tool_refs() {
  grep -oHE "(([Cc]alls?|[Uu]s(e|es|ing)|[Rr]un|[Tt]ool) \`${tool_name_re}\`|\`${tool_name_re}\` (with|returns|takes|tool)|^[[:space:]]*([-*]|[0-9]+\.)[[:space:]]+\`${tool_name_re}\`)" "$@" \
    | sed -E 's/^([^:]*):.*`([a-z_]+)`.*$/\1:\2/' | sort -u
}
while IFS=: read -r f t; do
  grep -qxF "$t" scripts/tool-names.txt || err "$f names an unknown tool: $t"
done < <(find claude/skills -name SKILL.md | sort | while IFS= read -r s; do skill_tool_refs "$s"; done)

# Claude directory rules for the claude/ subfolder (the folder the Anthropic
# directory validates as Intellics-ai/kabuken-mcp-plugin@<branch>:claude).
allowed_ext_re='\.(md|txt|json|ya?ml|png|jpe?g|gif|webp|svg)$|/LICENSE$'
while IFS= read -r f; do
  if ! printf '%s\n' "$f" | grep -qE "$allowed_ext_re"; then
    err "$f is not an allowed file type in claude/ (Markdown, text, JSON, YAML and images only)"
  fi
  if [ -x "$f" ]; then
    err "$f is executable; claude/ must hold no executable files"
  fi
  case "$f" in
    *.md|*.txt|*.json|*.yml|*.yaml)
      if [ "$(head -c 2 "$f")" = "#!" ]; then err "$f starts with a shebang"; fi
      if grep -nHE 'pk_[A-Za-z0-9]{8,}|sk_[A-Za-z0-9]{8,}|kbk_[A-Za-z0-9]{8,}|"public_key"|Bearer [A-Za-z0-9._-]{16,}' "$f"; then
        err "$f contains a secret or key"
      fi
      ;;
  esac
done < <(find claude -type f ! -name .DS_Store | sort)

cl=claude/.claude-plugin/plugin.json
extra=$(jq -r 'keys[]' "$cl" | grep -vxE 'name|displayName|description|version|author|homepage|repository|license|keywords|icon|supportUrl|privacyPolicyUrl|termsOfServiceUrl' || true)
[ -z "$extra" ] || err "$cl has unrecognized fields: $(printf '%s' "$extra" | tr '\n' ' ')"
[ "$(jq -r '.icon // empty' "$cl")" = "./.claude-plugin/icon.png" ] || err "$cl icon must be ./.claude-plugin/icon.png"
[ -f claude/.claude-plugin/icon.png ] || err "claude/.claude-plugin/icon.png is missing"
cmp -s assets/icon.png claude/.claude-plugin/icon.png || err "claude/.claude-plugin/icon.png differs from assets/icon.png"
cmp -s LICENSE claude/LICENSE || err "claude/LICENSE differs from LICENSE"
if jq -e '([.. | objects | has("env")] | any) or ([.. | strings | select(test("\\$\\{(?!user_config\\.)"))] | length > 0)' claude/.mcp.json >/dev/null; then
  err "claude/.mcp.json must not read credentials or variables from the user's environment"
fi
while IFS= read -r f; do
  if grep -q 'Bearer' "$f"; then
    grep -nE 'Bearer' "$f" | grep -vqE 'Bearer YOUR_API_KEY' && err "$f shows a bearer header with a value other than YOUR_API_KEY"
    grep -qF 'Load the real key from an environment variable. Never write it out or ask for it in chat.' "$f" || err "$f shows a bearer header without the line: Load the real key from an environment variable. Never write it out or ask for it in chat."
  fi
done < <(find claude -type f \( -name '*.md' -o -name '*.txt' \) | sort)
while IFS= read -r s; do
  if ! awk 'NR==1 {next} /^---$/ {exit} /^description: / {ok = ($0 ~ /^description: ".*"$/)} END {exit !ok}' "$s"; then
    err "$s: description must be one double-quoted YAML string"
  fi
done < <(find claude/skills -name SKILL.md | sort)
[ "$fail" -ne 0 ] || echo "ok   claude/ follows the Claude directory rules (file types, no secrets, icon, fields, quotes)"

# Never put credentials or reviewer instructions in the package.
for k in test_credentials reviewer_instructions; do
  if jq -e --arg k "$k" '[.. | objects | has($k)] | any' plugin.json >/dev/null; then
    err "plugin.json must not contain $k"
  fi
done

# Listing text must not contain prices or plan names.
# Review cases are reviewer-only and may quote filed yen amounts, so the price
# check covers the listing (description, interface, publication) only. The
# plan-name check also covers the review cases.
listing=$(jq -r '.description, (.extensions["com.openai"] | .interface, .publication | .. | strings)' plugin.json)
all_text=$(jq -r '.description, (.extensions["com.openai"] | .interface, .review, .publication | .. | strings)' plugin.json)
if printf '%s\n' "$listing" | grep -nE '\$[0-9]|[0-9]+(\.[0-9]+)? ?(USD|JPY)|¥|￥|円'; then
  err "plugin.json listing text contains a price"
fi
if printf '%s\n' "$all_text" | grep -nwE 'BASIC|INVESTOR|DEVELOPER'; then
  err "plugin.json listing text contains a plan name (BASIC/INVESTOR/DEVELOPER)"
fi
[ "$fail" -ne 0 ] || echo "ok   listing text has no prices or plan names"

# The Claude listing, every skill (packaged or not), README.md and SETUP.md must not contain prices
# or plan names either.
price_re='\$[0-9]|[0-9]+(\.[0-9]+)? ?(USD|JPY)|¥|￥|円'
plan_re='BASIC|INVESTOR|DEVELOPER'
claude_desc=$(jq -r '.description // empty' claude/.claude-plugin/plugin.json)
if printf '%s\n' "$claude_desc" | grep -nE "$price_re"; then
  err "claude/.claude-plugin/plugin.json description contains a price"
fi
if printf '%s\n' "$claude_desc" | grep -nwE "$plan_re"; then
  err "claude/.claude-plugin/plugin.json description contains a plan name (BASIC/INVESTOR/DEVELOPER)"
fi
while IFS= read -r s; do
  if grep -nHE "$price_re" "$s"; then
    err "$s contains a price"
  fi
  if grep -nHwE "$plan_re" "$s"; then
    err "$s contains a plan name (BASIC/INVESTOR/DEVELOPER)"
  fi
done < <(find claude/skills -name SKILL.md | sort; echo README.md; echo claude/README.md; echo SETUP.md)
[ "$fail" -ne 0 ] || echo "ok   Claude description, skills, README and SETUP have no prices or plan names"

# Packaged files, every skill (packaged or not), README.md and SETUP.md must not promote
# paid plans (OpenAI commerce rule; neutral text for all clients): no pricing
# links, upgrades, subscriptions, checkout or purchases, and no text that tells
# the model to name a plan. A plugin may only say that a feature is not
# available for this account. The patterns name commerce contexts only, so
# filing terms such as "medium-term plan", "transfer pricing", "purchase of
# treasury stock", "subscription rights", 電気料金, 課金収入 or 有料老人ホーム
# pass. scripts/tests/run-tests.sh checks both sides.
# This is a best-effort net for plugin, skill and README text, not a full
# commerce classifier; scripts/tests/fixtures lists the sentences it covers.
commerce_re='/pricing([^-a-z]|$)|pricing (page|plans?|details|tiers?)|upgrade (your|now|for (higher|more)|to (a )?(paid|pro)( plan| tier)?([^a-z]|$))|upgrade (plan|tier|account)|unlock|buy credits?|free trial|pay per (request|call|use|query)|billing|subscribe (now|(to|for) (a |the |this )?(plan|kabuken|tier|service))|subscription (plans?|tiers?)|premium (subscription|members?(hip)?|accounts?|features?|tiers?|plans?)|(paid|premium|pro|higher|enterprise) tiers?|tier required|(paid|premium|pro|enterprise) plans?|plan: *(pro|free|basic|premium|paid|enterprise)|(switch|change) plans|(switch|change|upgrade) your plan|paid (users|accounts|members|customers|subscribers)|contact (our )?sales|go pro([^a-z]|$)|(go to|proceed to|complete) (the )?checkout|checkout (page|link|session)|purchase (a |an |the |this |your )?(plan|subscription|licen[cs]e|upgrade|tier|credits?)|which plan (you|they|the user|is|are)|plan details:|(see|view|compare) (other |our )?plans|^#+ *(plans|pricing|plans (and|&) pricing) *$|(有料|料金|上位|有償|課金|プレミアム)プラン|プラン(の詳細|一覧|変更|を変更)|有料(版|会員|機能)|プレミアム会員|アップグレード(してください|が必要|すると|して利用)|月額|無料トライアル|ご購入|購入はこちら|お支払い|ティア'
checked=(plugin.json mcp.json LICENSE claude/.claude-plugin/plugin.json claude/.mcp.json claude/README.md README.md SETUP.md)
while IFS= read -r f; do checked+=("$f"); done < <(find claude/skills -type f | sort)
for f in "${checked[@]}"; do
  if grep -nHiE "$commerce_re" "$f"; then
    err "$f contains plan, pricing or upgrade wording"
  fi
done
[ "$fail" -ne 0 ] || echo "ok   packaged files, all skills, README and SETUP have no plan, pricing or upgrade wording"

# Public listing text must not state coverage counts or data status (owner rule
# 2026-10-13). server.json is imported by the MCP Registry and directories.
status_re='[0-9][0-9,]* of [0-9][0-9,]*|in progress|partial(ly)? (outside|coverage|data|set)|missing facts|remediation|recovery'
for f in server.json README.md; do
  if grep -niE "$status_re" "$f"; then
    err "$f contains a coverage count or data-status claim"
  fi
done
[ "$fail" -ne 0 ] || echo "ok   server.json and README have no coverage counts or status claims"

# Owner rule: no bilingual-label claims in public copy.
label_re='bilingual|English and Japanese|英語と日本語|EN/JA|バイリンガル|日英|英日|二言語|二か国語|JA/EN|EN\+JA|JA\+EN|dual-language'
claim_files=(plugin.json claude/.claude-plugin/plugin.json server.json glama.json README.md SETUP.md)
while IFS= read -r f; do claim_files+=("$f"); done < <(find claude/skills -type f | sort)
for f in "${claim_files[@]}"; do
  if grep -nHiE "$label_re" "$f"; then
    err "$f contains a bilingual-label claim"
  fi
done
[ "$fail" -ne 0 ] || echo "ok   no bilingual-label claims"


# One version everywhere: Claude plugin, ChatGPT/Codex package, MCP Registry entry.
v_root=$(jq -r '.version // empty' plugin.json)
v_claude=$(jq -r '.version // empty' claude/.claude-plugin/plugin.json)
v_server=$(jq -r '.version // empty' server.json)
if [ -z "$v_root" ] || [ -z "$v_claude" ] || [ -z "$v_server" ]; then
  err "version missing: plugin.json '$v_root', claude/.claude-plugin/plugin.json '$v_claude', server.json '$v_server'"
elif [ "$v_root" = "$v_claude" ] && [ "$v_root" = "$v_server" ]; then
  echo "ok   version $v_root (plugin.json = claude/.claude-plugin/plugin.json = server.json)"
else
  err "version mismatch: plugin.json $v_root, claude/.claude-plugin/plugin.json $v_claude, server.json $v_server (all three must be identical)"
fi

# Release notes must describe this version.
release_notes=$(jq -r "$oai.publication.release_notes // empty" plugin.json)
case "$release_notes" in
  "Kabuken $v_root: "*) echo "ok   release_notes start with \"Kabuken $v_root:\"" ;;
  *) err "release_notes must start with \"Kabuken $v_root:\", found: ${release_notes:0:40}" ;;
esac

for s in claude/skills/*/SKILL.md; do
  dir=$(basename "$(dirname "$s")")
  if [ "$(head -n 1 "$s")" != "---" ]; then
    err "$s: no YAML header"
    continue
  fi
  header=$(awk 'NR==1 {next} /^---$/ {exit} {print}' "$s")
  name=$(printf '%s\n' "$header" | sed -n 's/^name:[[:space:]]*//p')
  desc=$(printf '%s\n' "$header" | sed -n 's/^description:[[:space:]]*//p')
  [ -n "$name" ] || err "$s: missing name"
  [ -n "$desc" ] || err "$s: missing description"
  [ -z "$name" ] || [ "$name" = "$dir" ] || err "$s: name '$name' does not match directory '$dir'"
  [ "$fail" -ne 0 ] || echo "ok   skill $dir"
done

if [ "$fail" -ne 0 ]; then
  echo "Validation failed." >&2
  exit 1
fi
echo "Validation passed."
