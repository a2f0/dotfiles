# AGENTS.md

Do not add `CLAUDE.md` or `.claude/commands/`.

## Setup and validation

Put `.venv/bin` and pinned `~/.local/share/mise/installs` tools first on
`PATH`. Never run `mise install` or `mise trust` here; install missing tools by
explicit version outside this checkout. See [development](docs/development.md)
for dependencies and layout.

Run `bun run check` directly for pre-commit, graph, Python, Markdown, OMP,
skill, and permission checks. After updating `@a2f0/agent-tool` or
`agent-tool.json`, run `bun run agents:sync`; never edit managed skills or
generated permission files.

## Provisioning safety

Provision only via `./runAnsible.sh` ([provisioning](docs/provisioning.md)).
Arch Linux is files-only; legacy Arch system and Vagrant workflows remain
blocked — never bypass the guard with direct playbook or Vagrant commands.

For disposable Arch VM tests ([Arch VM](docs/arch-vm.md)), use an isolated QEMU
guest with no shared host dirs or personal SSH keys, run `./runAnsible.sh`
inside it, track QEMU via `agent-tool proc start` and stop it before finishing,
and remove disposable disks/keys after saving evidence.

Never provision a real host, run Arch cleanup/reboots, or mutate Terraform
state to validate maintenance or [upgrades](docs/dependency-upgrades.md).

## Output capture

Wrap noisy finite commands with `bun run agent:run --label <name> -- <cmd>` and
inspect `bun run agent:logs <log>`. Run `bun run check` and reviews directly;
lint Markdown via `bun run agent-tool bun x markdownlint-cli2 --log -- <file>...`.

## Disk space

Never stop or ask on low disk or `ENOSPC`: run
`bun run agent-tool space --ensure 20 --apply` before heavy suites or on
`ENOSPC`; use `space-cleanup` if still short.

## Conventions and CI

- Branches: `<type>/<topic>`. Commits/PR titles: Conventional Commits,
  imperative subject <= 50 chars, body wrapped at 72 chars.
- Sign commits (never `--no-gpg-sign`); no attribution footers or force-pushes.
- CI `code-quality` (macOS) and `ansible-ubuntu` (Ubuntu) audit, preview, and
  apply playbooks with `dotfiles_home` under `RUNNER_TEMP`; never weaken to
  check-only. Rerun cancelled runs via `gh run rerun <run-id>`, not empty commits.
- Merging deploys nothing; apply on a machine with `./runAnsible.sh`.
