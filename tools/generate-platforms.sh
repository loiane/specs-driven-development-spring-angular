#!/usr/bin/env bash
# generate-platforms.sh
# Generates the GitHub Copilot (.github/) and Windsurf (.windsurf/) copies of the
# toolkit from the canonical Claude Code sources in .claude/, plus the Devin rules.
#
#   .claude/{skills,templates,checklists,maven,frontend}/** -> .github/<same>/**, .windsurf/<same>/**
#   .claude/agents/X.md                             -> .github/agents/X.agent.md, .windsurf/workflows/X.md
#   .claude/commands/X.md                           -> .github/prompts/X.prompt.md, .windsurf/workflows/X.md
#   .windsurf/rules/X.md (except always-on.md)      -> .devin/rules/X.md (paths rewritten to .claude/)
#
# Path references are rewritten to the target platform. Frontmatter is translated
# to each platform's format. Guardrails (.github/instructions, .windsurf/rules) are
# platform-specific on purpose and are NOT generated. Devin reads the same rule
# frontmatter as Windsurf and loads .claude/ skills, commands and agents, so its glob
# rules are copied from .windsurf/rules; AGENTS.md replaces always-on.md for Devin.
#
# Usage: tools/generate-platforms.sh           # regenerate in place
#        tools/generate-platforms.sh --check   # exit 1 if generated files are stale
# Toolkit-maintenance script: not needed in consumer projects.

set -euo pipefail

cd "$(dirname "$0")/.."

SRC=.claude
SHARED_DIRS=(skills templates checklists maven frontend)
GITHUB_MANAGED=(skills templates checklists maven frontend agents prompts)
WINDSURF_MANAGED=(skills templates checklists maven frontend workflows)
DEVIN_MANAGED=(rules)
NAME_RE='[A-Za-z0-9<>_-]+'

mode="write"
case "${1:-}" in
  "") ;;
  --check) mode=check ;;
  *) echo "usage: $0 [--check]" >&2; exit 2 ;;
esac

# rewrite <platform> — rewrites .claude/ paths on stdin for the target platform.
rewrite() {
  case "$1" in
    github)
      sed -E \
        -e "s#\.claude/commands/(${NAME_RE})\.md#.github/prompts/\1.prompt.md#g" \
        -e "s#\.claude/agents/(${NAME_RE})\.md#.github/agents/\1.agent.md#g" \
        -e 's#\.claude/commands/#.github/prompts/#g' \
        -e 's#\.claude/#.github/#g'
      ;;
    windsurf)
      sed -E \
        -e "s#\.claude/(commands|agents)/(${NAME_RE})\.md#.windsurf/workflows/\2.md#g" \
        -e 's#\.claude/(commands|agents)/#.windsurf/workflows/#g' \
        -e 's#\.claude/#.windsurf/#g'
      ;;
    devin)
      sed -E -e 's#\.windsurf/#.claude/#g'
      ;;
  esac
}

# frontmatter_field <file> <key> — value of a top-level frontmatter key, unquoted.
frontmatter_field() {
  awk -v key="$2" '
    NR == 1 && /^---[[:space:]]*$/ { inside = 1; next }
    inside && /^---[[:space:]]*$/ { exit }
    inside && index($0, key ":") == 1 {
      value = substr($0, length(key) + 2)
      sub(/^[[:space:]]+/, "", value)
      sub(/[[:space:]]+$/, "", value)
      if (value ~ /^".*"$/) value = substr(value, 2, length(value) - 2)
      print value
      exit
    }
  ' "$1"
}

# body <file> — everything after the closing frontmatter fence.
body() {
  awk 'fences >= 2 { print; next } /^---[[:space:]]*$/ { fences++ }' "$1"
}

yaml_quote() {
  local s="${1//\\/\\\\}"
  printf '"%s"' "${s//\"/\\\"}"
}

# copilot_tools <claude-tools> — maps Claude tool names to Copilot tool aliases.
copilot_tools() {
  local claude=",${1// /},"
  local aliases=("'read'")
  case "$claude" in *,Edit,*|*,Write,*|*,MultiEdit,*) aliases+=("'edit'") ;; esac
  case "$claude" in *,Glob,*|*,Grep,*) aliases+=("'search'") ;; esac
  case "$claude" in *,Bash,*) aliases+=("'execute'") ;; esac
  aliases+=("'web'" "'todo'")
  local IFS=,
  local joined="${aliases[*]}"
  printf '[%s]' "${joined//,/, }"
}

generated_note() {
  printf '<!-- GENERATED from %s by tools/generate-platforms.sh. Do not edit; edit the source and regenerate. -->\n' "$1"
}

generate() {
  local out="$1" dir platform root f rel src name desc

  for platform in github windsurf; do
    root="$out/.$platform"
    for dir in "${SHARED_DIRS[@]}"; do
      while IFS= read -r -d '' f; do
        rel="${f#"$SRC/$dir/"}"
        mkdir -p "$(dirname "$root/$dir/$rel")"
        rewrite "$platform" < "$f" > "$root/$dir/$rel"
      done < <(find "$SRC/$dir" -type f ! -name '.DS_Store' -print0)
    done
  done

  mkdir -p "$out/.github/agents" "$out/.github/prompts" "$out/.windsurf/workflows"

  for src in "$SRC"/agents/*.md; do
    name="$(basename "$src" .md)"
    desc="$(frontmatter_field "$src" description)"
    {
      echo "---"
      echo "name: $name"
      echo "description: $(yaml_quote "$(rewrite github <<< "$desc")")"
      echo "tools: $(copilot_tools "$(frontmatter_field "$src" tools)")"
      echo "---"
      generated_note "$src"
      body "$src" | rewrite github
    } > "$out/.github/agents/$name.agent.md"
    {
      echo "---"
      echo "description: $(yaml_quote "$(rewrite windsurf <<< "$desc")")"
      echo "---"
      generated_note "$src"
      body "$src" | rewrite windsurf
    } > "$out/.windsurf/workflows/$name.md"
  done

  for src in "$SRC"/commands/*.md; do
    name="$(basename "$src" .md)"
    desc="$(frontmatter_field "$src" description)"
    {
      echo "---"
      echo "agent: agent"
      echo "description: $(rewrite github <<< "$desc")"
      if [ -n "$(frontmatter_field "$src" agent)" ]; then
        echo "tools: ['read', 'edit', 'search', 'execute', 'todo']"
      fi
      echo "---"
      generated_note "$src"
      body "$src" | rewrite github
    } > "$out/.github/prompts/$name.prompt.md"
    {
      echo "---"
      echo "description: $(rewrite windsurf <<< "$desc")"
      echo "---"
      generated_note "$src"
      body "$src" | rewrite windsurf
    } > "$out/.windsurf/workflows/$name.md"
  done

  mkdir -p "$out/.devin/rules"
  for src in .windsurf/rules/*.md; do
    name="$(basename "$src")"
    [ "$name" = always-on.md ] && continue
    {
      awk 'fences < 2 { print } /^---[[:space:]]*$/ { fences++ }' "$src" | rewrite devin
      generated_note "$src"
      body "$src" | rewrite devin
    } > "$out/.devin/rules/$name"
  done
}

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
generate "$tmp"

stale=0
for pair in "github:${GITHUB_MANAGED[*]}" "windsurf:${WINDSURF_MANAGED[*]}" "devin:${DEVIN_MANAGED[*]}"; do
  platform="${pair%%:*}"
  for dir in ${pair#*:}; do
    target=".$platform/$dir"
    if [ "$mode" = check ]; then
      if ! diff -r -x .DS_Store "$tmp/$target" "$target" > "$tmp/diff.txt" 2>&1; then
        echo "STALE: $target"
        sed 's/^/    /' "$tmp/diff.txt" | head -40
        stale=1
      fi
    else
      rm -rf "$target"
      mkdir -p "$(dirname "$target")"
      cp -R "$tmp/$target" "$target"
    fi
  done
done

if [ "$mode" = check ]; then
  if [ "$stale" -ne 0 ]; then
    echo
    echo "Generated platform files are stale. Edit .claude/ and run tools/generate-platforms.sh."
    exit 1
  fi
  echo "Generated files up to date (.github/, .windsurf/ and .devin/rules match their sources)."
else
  echo "Regenerated .github/{${GITHUB_MANAGED[*]}} and .windsurf/{${WINDSURF_MANAGED[*]}} from $SRC/, and .devin/rules from .windsurf/rules."
fi
