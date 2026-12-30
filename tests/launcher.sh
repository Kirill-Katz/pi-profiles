#!/bin/sh
set -eu

repo=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
HOME=$(mktemp -d)
export HOME
unset PI_CODING_AGENT_DIR
trap 'rm -rf "$HOME"' EXIT
trap 'exit 1' HUP INT TERM

mkdir -p "$HOME/.pi/bin" "$HOME/.pi/agent/bin" "$HOME/.local/bin"
mkdir -p "$HOME/.pi/profiles/first" "$HOME/.pi/profiles/second"
cp "$repo/bin/pi" "$repo/bin/pi-active-profile.sh" "$HOME/.pi/bin/"
launcher="$HOME/.pi/agent/bin/pi"
shim="$HOME/.pi/bin/pi"
state="$HOME/.pi/profiles/.active"
installer="$repo/bin/install-managed-hook"
cat > "$launcher" <<'SH'
#!/bin/sh
pi_release_bin="$HOME/.pi/test-release"
PI_MANAGED_INSTALL_ROOT="$HOME/.pi/agent/install"
export PI_MANAGED_INSTALL_ROOT
exec "$pi_release_bin" "$@"
SH
cat > "$HOME/.pi/test-release" <<'SH'
#!/bin/sh
if [ "${1:-}" = --agent-dir ]; then
  printf '%s' "$2"
else
  printf '%s' "${PI_CODING_AGENT_DIR:-base}"
fi
SH
chmod +x "$launcher" "$HOME/.pi/test-release"
ln -s "$launcher" "$HOME/.local/bin/pi"
cp "$launcher" "$HOME/stock"

expect() {
  expected=$1; shift
  actual=$("$@")
  if [ "$actual" != "$expected" ]; then
    printf 'Expected %s, got %s (%s)\n' "$expected" "$actual" "$*" >&2
    exit 1
  fi
}

printf 'first\n' > "$state"
expect "$HOME/.pi/profiles/first" "$shim"
expect base "$launcher"  # Reproduce the old pane bypass before installing the hook.
sh "$installer"
cp "$launcher" "$HOME/patched"
sh "$installer"
cmp "$launcher" "$HOME/patched"
expect "$HOME/.pi/profiles/first" "$launcher"
expect "$HOME/.pi/profiles/first" "$HOME/.local/bin/pi"
printf ' second \nfirst\n' > "$state"
expect "$HOME/.pi/profiles/second" "$launcher"
expect "$HOME/.pi/profiles/second" "$shim"
expect /override env PI_CODING_AGENT_DIR=/override "$launcher"
expect /flag env PI_CODING_AGENT_DIR=/override "$shim" --agent-dir /flag
for ignored in coding-base default missing '../profiles/first' 'fi rst' ''; do
  printf '%s\n' "$ignored" > "$state"
  expect base "$launcher"
done
rm "$state"
expect base "$launcher"

# If Pi changes its launcher, refuse to edit it. The shim still routes.
printf '#!/bin/sh\nprintf unsupported\n' > "$launcher"
cp "$launcher" "$HOME/unsupported"
if sh "$installer"; then
  printf 'Installer unexpectedly accepted an unknown launcher format.\n' >&2
  exit 1
fi
cmp "$launcher" "$HOME/unsupported"
cp "$HOME/stock" "$launcher"
printf 'first\n' > "$state"
expect "$HOME/.pi/profiles/first" "$shim"
printf 'Launcher regression tests passed.\n'
