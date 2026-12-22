# AGENTS.md

This file provides guidance to AI coding agents when working with code in this repository.

Claude Code loads it directly when the repository has no `CLAUDE.md`; its
`instructionFiles` setting defaults to `claude-md-or-agents-md`. Do not add a
`CLAUDE.md`.

## Repository Overview

This repository installs shell, Git, editor, terminal, mail, and chat
configuration with Ansible. The guarded launcher supports macOS, Ubuntu 24.04,
Linux Mint 22, and files-only Arch Linux. Legacy Arch system and VM setup remains
unsupported.

## Setup and validation

See [development](docs/development.md) for Python dependencies, hook installation,
and repository layout. For agent shells, use the already installed pinned tools
from `~/.local/share/mise/installs` and the configured `.venv/bin` first on PATH.
Do not run the guide's interactive `mise install` step or `mise trust` in this
checkout; install a missing tool by explicit version outside it.

Run `bun run check` for pre-commit, Python tests, Markdown tests, managed
skills, and harness permission rules. CI additionally validates branch names
and platform playbooks. Install dependencies and pre-commit hooks before
committing.

Provision only through `runAnsible.sh` and the [provisioning guide](docs/provisioning.md).
Arch's default playbook is files-only. Its legacy system and Vagrant workflows
remain blocked; do not bypass the guard with direct playbook or Vagrant commands.
Use the [Arch VM guide](docs/arch-vm.md) for a disposable QEMU guest, with no shared
host directories or personal SSH keys. Run its provisioning through the launcher
inside the guest. Track QEMU with `agent-tool proc start` and stop it before
finishing; remove disposable disks and keys after preserving test evidence.
Preserve host state and never provision a real system merely to validate
maintenance changes.

## Output capture

Run finite, noisy commands, such as installs, builds, tests, linters, package
scripts, and Git commands that run hooks, through
`bun run agent:run --label <name> -- <command> [args...]`. It keeps complete
output in a private log, preserves the exit status, and prints a compact
receipt, with a bounded excerpt of the log on failure. Read more with
`bun run agent:logs <log-path>`, raising `--tail-lines` or `--max-bytes` as
needed, or with a targeted search of the log. A zero exit does not rule out
warnings: inspect required warnings, timings, and artifacts before accepting a
check. Run reviews, version preparation, audits, infrastructure previews, and
run-group checks directly so their results stay visible, and run interactive
tools and servers directly too. Never narrow a suite or silence warnings to
reduce output.

For example, capture the hooks with
`bun run agent:run --label pre-commit -- pre-commit run --all-files`. `bun run check`
is a run group, so run it directly. Lint chosen Markdown files with the locked
linter through
`bun run agent-tool bun x markdownlint-cli2 --log -- <file>...`, which the
generated harness rules allow without a prompt. The
[development guide](docs/development.md#validation) has more invocation examples.

## Disk space

Never stop, wait, or ask because the disk is low or full. Before each heavy
build or test suite, and whenever a command fails with `No space left on
device`, run `bun run agent-tool space --ensure 20 --apply` and continue. It
removes only regenerable caches and build output, so it needs no approval,
whatever a saved memory about deleting says; give subagents the same rule. When
it is not enough, follow the `space-cleanup` skill.

## Conventions

- Work on a feature branch named `<type>/<topic>`. Commits and PR titles use
  Conventional Commits with an imperative subject of at most 50 characters.
  Wrap commit bodies at 72 characters.
- Commits are signed; never skip signing with `--no-gpg-sign`. Do not add
  `Co-authored-by` trailers or attribution footers, and do not force-push.

## State machines

Make implicit state machines explicit when you write or change code: one closed
state type (a discriminated union, enum, or sealed type) carrying each state's
data, typed events, and one pure transition function, with effects run on
entering a state and async work tagged so only the current request can finish.
Follow the `explicit-state-machines` skill for what to convert, what to leave
alone, and how to prove behavior did not change; `agent-tool state-machines`
lists leads. Reviews flag new implicit machines.

Here, stateful code is rare: Ansible tasks are declarative, and the guard in
`scripts/deploy/ansible_safe_run.py` is a linear audit, preview, verify, and
apply pipeline whose before/after file checks are validation, not progress
state. A new resumable or retrying script would use a Python `enum` with one
transition function beside it.

## Shipping

Use the `ship-pr` skill with `agent-tool` (`bun run agent-tool ...`). Review
with an agent other than the one that wrote the change. Title and required
check policy is in `agent-tool.json`; packages are not versioned.

The `Github Actions` workflow runs on every push. Its `code-quality` job checks
the agent skills and permission rules, runs pre-commit and guard regressions,
and applies the macOS playbook; its `ansible-ubuntu` job applies the Ubuntu
playbook. Both first audit the tasks and require a complete safe
`--check --diff` preview against the same runner, inventory, variables,
interpreter, and selected tasks. CI isolates file
destinations with `dotfiles_home` under `RUNNER_TEMP`; macOS preferences and
restart handlers retain their functional validation. Never replace these applies
with check-only tests. Both must pass. Branch
protection on `main` also requires resolved review conversations. If a run is
cancelled, rerun it with `gh run rerun <run-id>` rather than pushing an empty
commit. Merging deploys nothing; run `./runAnsible.sh` on a machine to apply
changes.

When handling review feedback, reply in its original review thread, not the
PR conversation, with
`agent-tool pr threads reply <comment-id> --body-file <reply-file>`,
name the commit that addresses it, and resolve only fully addressed findings.

After upgrading `@a2f0/agent-tool` or changing `permissions.executables` in
`agent-tool.json`, run `bun run agents:sync` and commit the skills with
`.agent-tool-skills.json` and the generated `.claude/settings.json`,
`.codex/rules/agent-tool.rules`, and `.agent-tool-permissions.json`. Do not
edit the managed skills in `.agents/skills` or `.claude/skills`, or the
generated permission files. Classify an installed CLI in
`permissions.executables` only when this guidance tells agents to run it
through `bun x`.

Use the managed `update-dependencies` skill for dependency upgrades. Keep all
runtime pins synchronized and check controller and target Python against the
Ansible support matrix. Always dry-run before infrastructure mutation, including
CI triggered by a push, and skip compatibility groups with destructive,
unsupported, or incomplete previews. Do not change Terraform state or run Arch
cleanup/reboots to validate an upgrade. Read
[dependency upgrades](docs/dependency-upgrades.md) for procedures and active
constraints, and [provisioning](docs/provisioning.md) for preview limits.

Keep the root README focused on purpose, setup, and essential safe usage for
people; instructions for coding agents belong in this file. Keep contributor
setup and check commands in `docs/development.md`, and Git/SSH setup and
provisioning internals in `docs/provisioning.md`; link to them from the README
rather than duplicating their instructions. Put
reusable upgrade procedures and active constraints, override rationale, and removal
conditions in `docs/dependency-upgrades.md`, linking to focused operational docs
where needed. Record each upgrade's version inventory, audit/test/preview results,
and skipped groups in its PR, not README or an accumulating documentation journal.
Keep historical findings attributed to their PR; recheck them before claiming
current status. Update or remove maintenance guidance as constraints change.
