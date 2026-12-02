# Platform Mapping

How the same workflow is wired into Claude Code, GitHub Copilot, and Windsurf.

## One copy per platform, kept in lockstep

Each platform directory (`.claude/`, `.github/`, `.windsurf/`) carries its own copy of the skills, templates, checklists, and Maven fragments, so consumers can delete the directories for agents they don't use. The scripts in `.github/scripts/` are the one exception: all three platforms call them.

`.claude/` is the **canonical source**. `tools/generate-platforms.sh` writes the Copilot (`.github/`) and Windsurf (`.windsurf/`) copies of skills, templates, checklists, Maven fragments, agents, and slash commands, rewriting paths and translating frontmatter. Guardrails (`.github/instructions/`, `.windsurf/rules/`) are hand-maintained per platform because they compensate for each platform's enforcement model. The CI workflow `.github/workflows/toolkit-ci.yml` runs `tools/check-parity.sh`, which fails if any generated file is stale or a guardrail is missing on one platform.

## `AGENTS.md` — the cross-tool baseline

The root `AGENTS.md` is a short, tool-neutral copy of the always-on rules. Claude Code, Copilot, Windsurf, Devin, Codex, and Cursor all read it, so the core guardrails apply even in tools this toolkit has no dedicated directory for. Claude Code stops reading `AGENTS.md` once a project has its own `CLAUDE.md`, so `.claude/CLAUDE.md` imports it with `@../AGENTS.md`. The richer per-platform guardrails (`.github/instructions/`, `.windsurf/rules/`) and the Claude hooks still apply on top.

## Mapping table

| Concept | Claude Code | GitHub Copilot | Windsurf |
| --- | --- | --- | --- |
| Skill | `.claude/skills/<name>/SKILL.md` | `.github/skills/<name>/SKILL.md` (referenced from instructions, prompts, and agents) | `.windsurf/skills/<name>/SKILL.md` (referenced from rules and workflows) |
| Agent | `.claude/agents/<name>.md` (subagent) | `.github/agents/<name>.agent.md` (custom agent) | `.windsurf/workflows/<name>.md` |
| Slash command | `.claude/commands/<name>.md` | `.github/prompts/<name>.prompt.md` | `.windsurf/workflows/<name>.md` |
| Hook / guardrail | `.claude/hooks/<name>.sh` + `.claude/settings.json` (enforced) | `.github/instructions/<scope>.instructions.md` (`applyTo:` globs; model-enforced) | `.windsurf/rules/<scope>.md` (`trigger:` always-on or glob; model-enforced) |
| Template | `.claude/templates/` | `.github/templates/` | `.windsurf/templates/` |
| Checklist | `.claude/checklists/` | `.github/checklists/` | `.windsurf/checklists/` |
| Maven fragment | `.claude/maven/` | `.github/maven/` | `.windsurf/maven/` |
| Harness scripts | `.github/scripts/` | `.github/scripts/` | `.github/scripts/` |

The guardrail files by scope:

| Scope | Copilot | Windsurf |
| --- | --- | --- |
| Always on | `always-on.instructions.md` | `always-on.md` |
| `**/src/main/**/*.java` | `production-code.instructions.md` | `production-code.md` |
| `**/src/test/**/*.java` | `test-code.instructions.md` | `test-code.md` |
| `.specs/**/*.md` | `specs-artifacts.instructions.md` | `specs-artifacts.md` |
| `**/src/**/*.{ts,html,scss,css}` (Angular) | `frontend-code.instructions.md` | `frontend-code.md` |

The `**/` prefix makes the guardrails apply in multi-module repos and when the Angular app lives in a subdirectory such as `frontend/`.

## Model tiering

Agents are assigned a model by the kind of reasoning their role needs:

| Tier | Claude Code `model:` | Agents | Why |
| --- | --- | --- | --- |
| Deep reasoning | `opus` | `spec-author`, `spring-architect`, `angular-architect`, `spring-code-reviewer`, `angular-code-reviewer` | Ambiguity detection, design trade-offs, and review judgment; errors here propagate to every later phase. |
| Implementation | `sonnet` | `spring-implementer`, `angular-implementer`, `spring-onboarding` | Long tool loops with tight feedback from tests and hooks. |
| Report parsing | `haiku` | `spring-validator`, `angular-validator` | Runs the harness and parses XML/JSON reports into a fixed template; the verdict rules are deterministic. |

- **Claude Code:** set in each `.claude/agents/<name>.md` frontmatter. Override per project by editing the alias (`opus`, `sonnet`, `haiku`, or `inherit` to use the session model).
- **Copilot:** custom agents accept a `model:` field, but it takes concrete model names that vary by plan and editor, so the generator does not emit it. Pick the model in the chat model picker, or add `model:` to a generated `.github/agents/*.agent.md` in your own project.
- **Windsurf:** workflows run on the model selected in Cascade.

## Tool/permission model

Each agent has a strict permission boundary. The mechanism differs per platform:

| Boundary | Claude Code | Copilot | Windsurf |
| --- | --- | --- | --- |
| Allowed file globs | `allowed-tools` + hook diff-check | `tools` frontmatter + path-scoped instructions | rule frontmatter `globs:` + workflow scope |
| Forbidden actions | PreToolUse hook | instruction file + `tools` allowlist | always-on rule + workflow validation step |
| Required artifact present | PreToolUse hook | instruction (model-enforced) + workflow check | rule check at workflow entry |
| Output-only file | hook on `Write` tool | instruction + agent `tools` allowlist | rule + workflow output validation |

Where Windsurf has no native pre-tool hook, the equivalent guarantee is encoded as:

1. an **always-on rule** that the model is instructed to obey, and
2. a **workflow validation step** that re-runs the harness and fails if the rule was violated, surfacing the violation for the user.

## Example: the `block-impl-without-failing-test` invariant

- **Claude Code:** `.claude/hooks/block-impl-without-failing-test.sh` is a PreToolUse hook on `Edit`/`Write` that reads `.specs/<feature-id>/.tdd-state.json`; refuses the call if no failing test was recorded for the active task. It covers Java under `src/main/**` and Angular production files (`*.ts`, `*.html`, `*.scss`, `*.css` under `src/`, except `*.spec.ts`); `enforce-files-in-scope.sh` covers `src/test/**` and `*.spec.ts`.
- **Copilot:** `.github/instructions/production-code.instructions.md` and `frontend-code.instructions.md` tells the model to check `.tdd-state.json` before editing. Copilot has no pre-tool hook, so this is model-enforced; the `/build` prompt orchestrates phases sequentially and `/validate` catches violations afterwards.
- **Windsurf:** `.windsurf/rules/production-code.md` and `frontend-code.md` (`trigger: glob`) carry the same check, and the `/build` workflow records and verifies `.tdd-state.json` between steps.

## Slash command equivalence

| Workflow | Claude Code | Copilot | Windsurf |
| --- | --- | --- | --- |
| `/spec` | `.claude/commands/spec.md` | `.github/prompts/spec.prompt.md` | `.windsurf/workflows/spec.md` |
| `/spec-review` | … `spec-review.md` | … `spec-review.prompt.md` | … `spec-review.md` |
| `/epic-plan` | … `epic-plan.md` | … `epic-plan.prompt.md` | … `epic-plan.md` |
| `/plan` | … `plan.md` | … `plan.prompt.md` | … `plan.md` |
| `/build <task-id>` | … `build.md` | … `build.prompt.md` | … `build.md` |
| `/code-simplify` (alias: "simplify the code") | … `code-simplify.md` | … `code-simplify.prompt.md` | … `code-simplify.md` |
| `/test` | … `test.md` | … `test.prompt.md` | … `test.md` |
| `/validate` | … `validate.md` | … `validate.prompt.md` | … `validate.md` |
| `/review` | … `review.md` | … `review.prompt.md` | … `review.md` |
| `/ship` | … `ship.md` | … `ship.prompt.md` | … `ship.md` |
| `/onboard` | … `onboard.md` | … `onboard.prompt.md` | … `onboard.md` |
| `/wire-harness` | … `wire-harness.md` | … `wire-harness.prompt.md` | … `wire-harness.md` |
| `/status` | … `status.md` | … `status.prompt.md` | … `status.md` |
| `/help` | … `help.md` | … `help.prompt.md` | … `help.md` |

> **Note:** `git commit` is run by the human, not the agent. There is no
> `/commit` slash command. Likewise the brownfield baseline is captured by
> `/onboard` (which calls `./.github/scripts/harness.sh --baseline`); there
> is no separate `/baseline` command.

## MCP servers

Issue-tracker integration uses MCP. The core `issue-tracker-ingestion` skill is platform-neutral; each platform wires in MCP servers per its convention:

- **Claude Code:** `.mcp.json` at the workspace root or `~/.claude/mcp.json` (user scope).
- **Copilot:** `.vscode/mcp.json` in the workspace or VS Code user settings.
- **Windsurf:** `~/.codeium/windsurf/mcp_config.json`.

At the start of `/spec`, the agent asks which tracker the work comes from and uses whichever matching MCP tools it has been given (see the `issue-tracker-ingestion` skill). If none is configured, it asks the user to paste the ticket.

## Drift control

Edit only `.claude/` (plus guardrails, which live in `.github/instructions/` and `.windsurf/rules/`), then run `tools/generate-platforms.sh`. Generated agent and command files carry a `<!-- GENERATED ... -->` marker. CI (`.github/workflows/toolkit-ci.yml`) runs `tools/check-parity.sh` (which calls `tools/generate-platforms.sh --check`) and fails on any divergence; run it locally before pushing.
