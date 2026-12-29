# Development and repository layout

Read [normal setup and usage](../README.md) before working on the configuration.
The [provisioning guide](provisioning.md) owns preview limits and operational
procedures; [AGENTS.md](../AGENTS.md) owns branch, review, and shipping policy.

## Setup and installation

Install the pinned tools and Python dependencies, then enable the hooks.
The linters also need `shellcheck` and `luacheck`. The OfflineIMAP
Gmail tunnel and its loopback tests use OpenSSL 3 or newer. On macOS,
install Homebrew's `openssl@3` for launchers with a minimal `PATH`.

```bash
# Install the pinned tools, Python dependencies, and pre-commit hooks
mise install
mise exec -- ./runAnsible.sh --help  # bootstrap .venv without provisioning
source .venv/bin/activate
pre-commit install

# Install agent tooling and the local markdownlint hook (requires Bun)
bun install

# Install system dependencies for linting
brew install shellcheck luacheck openssl@3 offlineimap  # macOS
# Linux: install via luarocks since luacheck isn't in apt repositories
sudo apt-get install shellcheck lua5.3 lua5.3-dev luarocks offlineimap3 openssl
sudo luarocks install luacheck
```

## Validation

```bash
# Run the full local check
bun run check

# Run all pre-commit hooks on all files
bun run agent:run --label pre-commit -- pre-commit run --all-files

# Run specific pre-commit hook
pre-commit run shellcheck
pre-commit run luacheck
pre-commit run check-yaml

# Check that the shared agent skills and harness permission rules are current
bun run agents:check

# Verify the Ansible preview safety gate
bun run agent:run --label preview-tests -- python3 -m unittest discover -s tests
bun run agent:run --label markdownlint-tests -- bun run test:markdownlint
bun run agent:run --label omp-hostname-tests -- bun run test:omp
```

The OMP config regression runs the pinned pre-commit EOF hook in a temporary
repository. `bun run check` warms that hook's cache in its first step. Before
running Python tests standalone offline, run the full check once with network
access; direct runs reuse the normal pre-commit cache (`PRE_COMMIT_HOME` if set).

Use `bun run agent:run --label <name> -- <command> [args...]` for noisy finite
commands. It preserves the command's exit status and full private logs while
returning a compact receipt and a bounded failure excerpt. Inspect required
warnings, timings, and artifacts before accepting a check; use
`bun run agent:logs <log-path>` or a targeted search for more evidence.
Keep review verdicts and structured decision output visible. Do not wrap
interactive tools or persistent servers. Existing hooks and CI checks still run
normally.

## Architecture

### Core Structure

- **`ansible/`** - Contains all Ansible playbooks, inventory, and tasks
  - **`playbook-*.yaml`** - Main Ansible playbooks for different operating systems
  - **`inventory.yaml`** - Ansible inventory configuration for localhost
  - **`tasks/`** - Ansible task files organized by operating system and functionality
- **`files/`** - Contains all dotfiles and configuration files that get symlinked to home directory
- **`Vagrantfile`** - Legacy Arch VM setup; provisioning remains blocked. Use the
  [QEMU test VM guide](arch-vm.md) for guarded Arch dotfiles testing.
- **`terraform/`** - Manages this repository's `SLACK_WEBHOOK_URL` Actions
  secret. State is in the Cloudflare R2 bucket `dotfiles-terraform-state`;
  `run.sh` reads its key and `main.tfvars` from the gitignored `.secrets` link
  to matrix-secrets, so no AWS credentials or encrypted files are needed. See
  [Terraform](provisioning.md#terraform).

### Configuration Management

The system uses Ansible to create symbolic links from `files/` directory to appropriate locations in the user's home directory. Each playbook imports relevant tasks based on the target operating system.

### Key Task Categories

- **ansible/tasks/files.yaml** - Core dotfile symlinking (shell configs, git, vim, etc.)
- **ansible/tasks/macos/files.yaml** - macOS-specific configurations
- **ansible/tasks/arch-linux/** - Arch file links plus legacy package and system
  tasks; only the files-only default playbook is supported.

### Shell Scripts and Functions

- **`files/shellcheck/`** - Contains shell scripts that are linted via pre-commit hooks
- **`files/functions`** and **`files/functions-zsh`** - Shell utility functions
- Configuration files for various tools: vim, tmux, git, zsh, bash, cursor, etc.

## Pre-commit Configuration

The repository uses pre-commit hooks for quality assurance:

- YAML validation
- Trailing whitespace removal
- End-of-file fixing
- Merge conflict detection
- Shellcheck linting for shell scripts in `files/shellcheck/`
- Ansible-lint for Ansible playbooks and tasks in `ansible/`
- Luacheck for Lua files
- Markdownlint for Markdown files

The markdownlint hook uses the Bun-locked local `markdownlint-cli2` with the
`.markdownlint.yaml` rules. Install Bun dependencies before running hooks, and
use the Node version pinned in `.nvmrc` / `.mise.toml`. CI installs Bun and Node
from `.mise.toml` and `mise.lock` before running the hook.

## Maintenance scripts

The public `runAnsible.sh` command stays at the repository root. Its internal
preview and apply guard lives in `scripts/deploy/ansible_safe_run.py`, with
regression tests in `tests/`. Keep the guard's audit and state checks intact when
changing paths or callers. Terraform's cohesive native scripts stay in
`terraform/`; deployable shell configuration stays under `files/`.

Future maintenance helpers use purpose-based `scripts/` directories. Keep normal
command entrypoints stable and update tests, CI, documentation, and imports with
any move. Shared branch, review, PR, and managed-skill mechanics come from the exact
agent-tool pin; provisioning algorithms and validation remain repository-owned.

## Mail filter review

When reviewing or adding rules in `files/imapfilter.config.lua` against mail
synced by OfflineIMAP to `~/Mail/gmail/INBOX`, inspect the mailbox read-only
and modify only `files/imapfilter.config.lua` — never modify anything in `~/Mail/`.

## Shared validation

The TypeScript code under `files/`, `scripts/`, and `tests/` must be free of
import cycles, including type-only cycles. Only tests may import from `tests/`.
Run `bun run agent-tool graph check`
to check these rules on their own or `bun run check` to run them with CI's other checks.

After dependency setup, `bun run check` records the local pre-commit, Python,
Markdown, OMP hostname extension, managed-skill, and harness permission checks.
The hostname tests run with Bun, matching OMP's extension runtime.
CI also exercises the documented platform playbooks.
`bun run lint:branch-name <name>` checks an explicit branch;
feature branches use `<type>/<topic>`, with no length cap. Keep provisioning
behind the repository's audited preview and apply entrypoint.
CI uses the same validation plan and additionally owns platform setup and audited
preview/apply checks. Repository guidance requires feature branches for changes;
the validation plan itself also runs on main in CI.
