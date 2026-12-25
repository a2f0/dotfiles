#!/bin/sh

set -eu

detect_playbook() {
  os_name="$(/usr/bin/uname -s)"

  case "$os_name" in
    Darwin)
      echo "ansible/playbook-macos.yaml"
      return 0
      ;;
    Linux)
      if [ -r /etc/os-release ]; then
        # shellcheck disable=SC1091
        . /etc/os-release

        case "${ID:-}" in
          ubuntu)
            echo "ansible/playbook-ubuntu-linux.yaml"
            return 0
            ;;
          arch)
            echo "ansible/playbook-arch-linux.yaml"
            return 0
            ;;
        esac

        case "${ID_LIKE:-}" in
          *ubuntu*|*debian*)
            echo "ansible/playbook-ubuntu-linux.yaml"
            return 0
            ;;
          *arch*)
            echo "ansible/playbook-arch-linux.yaml"
            return 0
            ;;
        esac
      fi
      ;;
  esac

  echo "Unsupported environment: unable to map host to a known playbook." >&2
  echo "Detected platform: uname=$os_name ID=${ID:-unknown} ID_LIKE=${ID_LIKE:-unknown}" >&2
  exit 1
}

playbook="$(detect_playbook)"

script_dir="$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)"
cd "$script_dir"

check_python_version() {
  py_bin="$1"
  py_source="$2"
  py_hint="$3"
  if ! "$py_bin" -I -c 'import sys; raise SystemExit(0 if sys.version_info >= (3, 13) else 1)' >/dev/null 2>&1; then
    py_ver="$("$py_bin" -I -c 'import sys; print(".".join(str(part) for part in sys.version_info[:3]))' 2>/dev/null || echo unknown)"
    echo "Python 3.13 or newer is required ($py_source is $py_ver); $py_hint" >&2
    exit 1
  fi
}

if [ ! -e .venv ] && [ ! -L .venv ]; then
  check_python_version python3 "python3" \
    "rerun the same command under 'mise exec --' (after 'mise install')."
  echo "Creating Python environment in $script_dir/.venv" >&2
  python3 -I -m venv .venv
elif [ ! -x .venv/bin/python3 ]; then
  echo "The existing .venv has no usable Python; follow docs/dependency-upgrades.md to replace it." >&2
  exit 1
fi

check_python_version "$script_dir/.venv/bin/python3" "$script_dir/.venv/bin/python3" \
  "follow docs/dependency-upgrades.md to replace .venv with Python 3.13 or newer."

if ! "$script_dir/.venv/bin/python3" -I -m pip --version >/dev/null 2>&1; then
  echo "Bootstrapping pip in $script_dir/.venv" >&2
  "$script_dir/.venv/bin/python3" -I -m ensurepip --upgrade >&2
fi

echo "Ensuring Python dependencies in $script_dir/.venv" >&2
"$script_dir/.venv/bin/python3" -I -m pip --require-virtualenv install \
  --disable-pip-version-check --quiet -r requirements.txt

exec "$script_dir/.venv/bin/python3" -I scripts/deploy/ansible_safe_run.py "$playbook" "$@"
