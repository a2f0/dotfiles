# Dependency upgrades

Use the managed `update-dependencies` skill and the repository's
[development and shipping guidance](../AGENTS.md). This document holds reusable
procedures and active constraints. Put each upgrade's version inventory, migration
results, test/audit/preview evidence, and skipped groups in its PR. Update these
instructions when a constraint changes or is removed; do not append run journals.

## Scope and compatibility

Inventory manifests, locks, all mise tools, Python controller/target support,
Ansible collections, action refs, Terraform, OS packages, and bootstrap scripts.
Read pins from [`.mise.toml`](../.mise.toml), [`.python-version`](../.python-version),
[`.nvmrc`](../.nvmrc), [`requirements.txt`](../requirements.txt), and the owning
manifests and locks. Keep duplicated runtime pins synchronized. Check the
controller and target Python versions against the selected Ansible release's
support matrix and read its upstream porting guide before changing the group.

[`mise.lock`](../mise.lock) and the PyPI dependency graphs under
[`.mise/locks`](../.mise/locks) are committed. When `.mise.toml` changes,
regenerate them with `mise lock` while uv 0.12.10 or later is on PATH, and
confirm that `mise install --locked` succeeds. CI's mise action installs with
`--locked`, so its `version` must read the lockfile's `lockfile_version`
(format 4 needs mise 2026.11.1 or later); bump that pin before the lock's format.

Keep Python on 3.14 while `ansible-lint` and `ansible-compat` declare support
only through Python 3.14. Ansible 15 uses `ansible-core~=2.22.1`, whose
[support matrix](https://docs.ansible.com/projects/ansible-core/devel/reference_appendices/release_and_maintenance.html#ansible-core-support-matrix)
supports controller Python 3.13–3.15 and target Python 3.9–3.15, and bundles
`community.general` 14. Revisit Python 3.15 once `ansible-lint` and
`ansible-compat` declare 3.15 support and the full validation and guarded
previews pass on it. Do not independently install a newer `ansible-core` or
`community.general` major over the bundled Ansible community package: move
those majors together with a compatible Ansible community release, read its
porting guide, and repeat the complete guarded previews and controller/target
checks below. There are no separately installed roles.

Verify the executable's `python3 --version`, not only `.venv/pyvenv.cfg`, after
changing Python. An in-place `venv --upgrade` can retain an old launcher. If
that happens, preserve the old environment outside the checkout, create a fresh
`.venv` with the exact selected interpreter, reinstall requirements and hooks,
and verify both controller and target interpreters before previewing.

## Python tooling security floors

[`requirements-constraints.txt`](../requirements-constraints.txt) sets security
floors for filelock, virtualenv, and wcmatch without adding them as top-level
tools. The existing ansible-lint and pre-commit ranges allow these versions,
but an existing virtual environment otherwise satisfies those ranges with
vulnerable releases. The constraints are consumed by the `.venv` requirements
install in development and both CI jobs, not by mise's separate pipx
environments. Activate `.venv` or put `.venv/bin` first on PATH when running
validation; do not treat a mise pipx shim as evidence that these security
floors were applied.

- filelock's [security advisories](https://github.com/tox-dev/filelock/security/advisories)
  cover local lock-file races (floor `>=4.3.0`).
- virtualenv's [security advisories](https://github.com/pypa/virtualenv/security/advisories)
  cover generated activation scripts and environment creation (floor `>=21.15.2`).
- wcmatch's [GHSA-5fhc-4v76-7q52](https://github.com/advisories/GHSA-5fhc-4v76-7q52)
  covers polynomial-time ReDoS when matching paths against patterns with multiple
  `**` (`GLOBSTAR`) segments (fixed in `13.0.0`; floor `>=13.0.0`).

Set `PRE_COMMIT_HOME` to a new private directory owned by the current user when
validating a virtualenv upgrade; recreate affected generated environments rather
than assuming a package upgrade rewrites them. Revisit the floors when the
owning tools require fixed versions themselves. Verify removal with a fresh
resolved Python advisory audit, `pip check`, pre-commit, and the full
validation group.

## Infrastructure boundaries

Skip infrastructure groups without a complete real-environment preview.
Missing Terraform credentials or variables and unavailable Arch hosts are
validation limits, not evidence of a safe upgrade. Do not change Terraform state
or run Arch cleanup/reboots to validate an upgrade. The
[provisioning guide](provisioning.md) describes the Ansible guard, CI applies,
supported Arch files-only setup, blocked legacy system/Vagrant effects, and the
Terraform state backend. The [Arch VM guide](arch-vm.md) covers isolated guest
testing; booting that guest does not authorize legacy upgrades or cleanup.

## Terraform

Inspect initialization and planning effects before execution. With `.secrets`
linked and the GitHub token set as described in
[provisioning](provisioning.md#terraform), initialize from the `terraform`
directory with `./init.sh` against the real R2 backend. Hold the group if
initialization needs a backend or state migration.

Create and inspect a saved plan from that same directory. `run.sh` supplies the
state credentials to each Terraform command and `.secrets/prod/main.tfvars` to
`plan` and `apply`:

    ./run.sh plan -input=false -out=upgrade.tfplan
    ./run.sh show -json upgrade.tfplan > upgrade.tfplan.json
    bun run --cwd .. agent-tool dependencies check-terraform-plan terraform/upgrade.tfplan.json

Inspect resource identities, drift, warnings, and effects outside resource actions
as well as the helper's result. Do not apply a plan with deletions or replacements,
or one whose safety cannot be established. Before an authorized apply, verify
that the validated configuration, toolchain, environment, and state still match
that preview, then consume the saved plan with `./run.sh apply upgrade.tfplan`;
Terraform refuses it if `main.tfvars` no longer matches the plan. Do not use
`apply.sh` during dependency upgrades because it generates a fresh, uninspected
plan. Saved binary and JSON plans are ignored by Git because they can contain
secrets; keep them private and delete them after use.

## Unresolved advisory constraints

KaTeX 0.16.47 remains affected by
[GHSA-238p-pmpm-9mq7](https://github.com/advisories/GHSA-238p-pmpm-9mq7): an
existing prototype pollution can bypass trust restrictions. The fix starts at
0.18.2, outside micromark-extension-math's `^0.16.0` range. Preserve that range
rather than force a cross-minor parser/rendering replacement. Repository-controlled
Markdown is the input. Remove this constraint when a supported owner upgrade or
backport resolves the finding, with math integration tests and a fresh audit.
