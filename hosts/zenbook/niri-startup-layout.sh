# Open the login layout for the niri session (spawned from home/niri/config.kdl):
#   work      Brave work profile + a terminal on devvm (`just vm-ssh dev`)
#   personal  Brave personal profile
#
# Windows are placed by launching an app and then moving whatever windows of
# that app appear because of it. A niri window-rule cannot do this: both Brave
# profiles live in one process and report the same app-id.
#
# `niri` and `flatpak` come from the session PATH on purpose: they must be the
# running compositor's own CLI and the system Flatpak installation.

repo=/home/shared/projects/nixos-config

# Brave profile folder names under
# ~/.var/app/com.brave.Browser/config/BraveSoftware/Brave-Browser/
# (see "Profile Path" in brave://version), paired with the workspace names
# declared in config.kdl.
BRAVE_PROFILES=(
  "Profile 3:work"
  "Profile 2:personal"
)

# zmx session on devvm to attach to, and the workspace its terminal opens on.
DEVVM_SESSION=dev
DEVVM_WORKSPACE=work

# Print the ids of open windows whose app-id matches the regex $1.
window_ids() {
  niri msg --json windows |
    jq -r --arg re "$1" '.[] | select((.app_id // "") | test($re; "i")) | .id' | sort
}

# Print the ids of windows matching $1 that are not in the list $2.
new_window_ids() {
  comm -13 <(printf '%s\n' "$2") <(window_ids "$1")
}

# Wait for new windows matching $1 (relative to the id list $3) and move them
# to workspace $2 as full-width columns, leaving the focus where it is.
place_new_windows() {
  local pattern=$1 workspace=$2 before=$3 new="" id

  # Up to 30s for the first window, then a moment for any further ones
  # (e.g. Brave restoring several windows of the same profile).
  for _ in $(seq 60); do
    sleep 0.5
    new=$(new_window_ids "$pattern" "$before")
    [ -n "$new" ] && break
  done
  if [ -z "$new" ]; then
    echo "niri-startup-layout: no '$pattern' window appeared for $workspace" >&2
    return 0
  fi
  sleep 2
  new=$(new_window_ids "$pattern" "$before")

  for id in $new; do
    niri msg action move-window-to-workspace --window-id "$id" --focus false "$workspace"
    # Full-width column, like Mod+F. Set as a width rather than toggled, so
    # it comes out the same whatever width the window opened at.
    niri msg action set-window-width --id "$id" "100%"
  done
}

open_brave_profile() {
  local profile=$1 workspace=$2 before

  before=$(window_ids brave)
  flatpak run com.brave.Browser --profile-directory="$profile" >/dev/null 2>&1 &
  place_new_windows brave "$workspace" "$before"
}

# True once devvm's sshd answers on the forwarded port. QEMU accepts the TCP
# connection before the guest is up, so wait for the SSH banner itself.
devvm_ready() {
  # shellcheck disable=SC2016 # the inner bash expands $banner, not this shell
  timeout 3 bash -c '
    exec 3<>/dev/tcp/127.0.0.1/2222 || exit 1
    read -r -t 2 banner <&3 || exit 1
    [[ $banner == SSH-* ]]
  ' 2>/dev/null
}

open_devvm_terminal() {
  local before ready=""

  # The VM is started at boot (devvm user unit) but may still be coming up.
  for _ in $(seq 60); do
    if devvm_ready; then
      ready=1
      break
    fi
    sleep 2
  done
  if [ -z "$ready" ]; then
    notify-send --app-name=devvm "devvm is not reachable" \
      "No terminal opened. Check it with: just vm-status"
    return 0
  fi

  before=$(window_ids ghostty)
  ghostty -e just --justfile "$repo/justfile" vm-ssh "$DEVVM_SESSION" >/dev/null 2>&1 &
  place_new_windows ghostty "$DEVVM_WORKSPACE" "$before"
}

# The terminal waits for the VM in the background so Brave is not held up.
open_devvm_terminal &
terminal_job=$!

for entry in "${BRAVE_PROFILES[@]}"; do
  open_brave_profile "${entry%%:*}" "${entry#*:}"
done

# Wait for the terminal placement only: a bare `wait` would also wait for the
# Brave process started above, which runs for the whole session.
wait "$terminal_job"
niri msg action focus-workspace "${BRAVE_PROFILES[0]#*:}"
