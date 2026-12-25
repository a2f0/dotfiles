# dotfiles

Shell, Git, editor, terminal, tmux, mail, and chat configuration, installed with
Ansible. The configuration lives in [files/](files/); playbooks in
[ansible/](ansible/) link it into your home directory on macOS, Ubuntu 24.04,
Linux Mint 22, and Arch Linux. On macOS and Linux Mint, the playbooks also set
desktop preferences.

## Quick start

Install [mise](https://mise.jdx.dev/), then run this from your checkout to install
the pinned tools:

```sh
mise install
```

## Provisioning

Preview the changes before applying them (prefix with `mise exec --` on a first
run if `mise` is not activated on `PATH` yet and system `python3` is older than
3.13):

```sh
./runAnsible.sh --check          # preview only
./runAnsible.sh                  # preview, then apply
./runAnsible.sh --tags 'files'   # configuration files and directories only
```

The launcher selects the host's playbook and installs its Python dependencies in
`.venv`; you do not need to activate it. Every apply includes a dry-run that
rejects destructive or unsupported changes. Existing configuration files are
preserved, so resolve any reported conflicts before trying again.

[Arch Linux setup](docs/provisioning.md#arch-linux-and-vagrant) is files-only.
Legacy package installation, system upgrades, and Vagrant provisioning remain
blocked; do not run those playbooks directly.

## Documentation

- [Provisioning](docs/provisioning.md): setup details, Git and SSH configuration,
  preview limits, and Terraform.
- [Development](docs/development.md): contributor setup, checks, and repository layout.
- [Dependency upgrades](docs/dependency-upgrades.md): upgrade procedures and
  compatibility constraints.
