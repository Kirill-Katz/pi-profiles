# Sourced by both Pi entry points. Read the saved selection on each launch,
# but leave explicit environment overrides alone. Pi handles --agent-dir.
if [ -z "${PI_CODING_AGENT_DIR:-}" ] && [ -r "$HOME/.pi/profiles/.active" ]; then
  pi_profile_name=$(LC_ALL=C sed -n '1 { s/^[[:space:]]*//; s/[[:space:]]*$//; p; q; }' "$HOME/.pi/profiles/.active")
  case "$pi_profile_name" in
    ""|coding-base|default|[!A-Za-z0-9]*|*[!A-Za-z0-9._-]*) ;;
    *)
      if [ -d "$HOME/.pi/profiles/$pi_profile_name" ]; then
        PI_CODING_AGENT_DIR="$HOME/.pi/profiles/$pi_profile_name"
        export PI_CODING_AGENT_DIR
      fi
      ;;
  esac
  unset pi_profile_name
fi
