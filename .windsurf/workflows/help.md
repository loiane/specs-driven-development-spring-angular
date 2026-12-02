---
description: Run /help — see .windsurf/workflows/help.md for the authoritative spec.
---
<!-- GENERATED from .claude/commands/help.md by tools/generate-platforms.sh. Do not edit; edit the source and regenerate. -->
# /help

**Phase:** meta — read-only
**Owning agent:** none

## Purpose

Print the command catalog and the recommended phase order. Optionally explain a single command in depth.

## Inputs

- Optional `<command-name>` (without the leading slash).

## Reads

- `.windsurf/workflows/`
- `.windsurf/workflows/<command-name>.md` if a name was supplied.

## Writes

Nothing.

## Process

- No argument → print the table from `.windsurf/workflows/` and the natural-language alias list.
- With argument → print the contents of the matching shared command file (Purpose, Inputs, Reads, Writes, Process, Refuse if, Done when).

## Refuse if

Never.

## Done when

Help text is rendered.
