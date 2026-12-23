# One Tart VM's command, tart-<vm>. darwin.nix sets these variables above this
# text: vm, image, cpu, memory, disk_size, mac, network and extra_run_flags.
#
#   tart-<vm> start   start it in the background, through its launchd agent
#   tart-<vm> stop    shut the guest down cleanly, and keep the VM stopped
#   tart-<vm> run     run it in the foreground; the launchd agent runs this

tart=/opt/homebrew/bin/tart
label="org.nixos.tart-$vm"
plist="$HOME/Library/LaunchAgents/$label.plist"

usage() {
  echo "usage: tart-$vm start|stop|run" >&2
  exit 2
}

state() {
  "$tart" list --format json | jq -r --arg name "$vm" '.[] | select(.Name == $name) | .State'
}

# The launchd domains the agent is loaded in, one per line. A GUI login loads it
# in gui/<uid>; an SSH session without one bootstraps it in user/<uid>. A GUI
# login after that leaves it in both.
loaded_domains() {
  local domain
  for domain in "gui/$UID" "user/$UID"; do
    if launchctl print "$domain/$label" >/dev/null 2>&1; then
      echo "$domain"
    fi
  done
}

# Creates the VM from its image when missing, applies the settings kit
# declares, then runs it until it stops.
run() {
  case "$(state)" in
    "")
      "$tart" clone "$image" "$vm"
      ;;
    running)
      # Started elsewhere: the agent in another session, or by hand. Wait for
      # it to stop, then exit so launchd starts it again here.
      echo "$vm is already running; waiting for it to stop" >&2
      while [ "$(state)" = running ]; do sleep 30; done
      exit 0
      ;;
  esac

  local set_args=(--cpu "$cpu" --memory "$memory")
  if [ -n "$mac" ]; then
    set_args+=(--mac "$mac")
  fi
  "$tart" set "$vm" "${set_args[@]}"

  # Tart only grows disks; asking for a smaller one fails, which would make
  # launchd restart this script forever.
  if [ -n "$disk_size" ]; then
    local current
    current=$("$tart" get "$vm" --format json | jq -r '.Disk')
    if [ "$disk_size" -gt "$current" ]; then
      "$tart" set "$vm" --disk-size "$disk_size"
    elif [ "$disk_size" -lt "$current" ]; then
      echo "$vm: diskSize $disk_size GB is below the current $current GB; keeping $current GB" >&2
    fi
  fi

  local run_args=(--no-graphics)
  if [ "$network" != nat ]; then
    run_args+=("--net-bridged=$network")
  fi

  # launchd stops the agent with SIGTERM, which would end tart at once. Ask the
  # guest to shut down instead (SIGUSR2), and wait for it.
  "$tart" run "${run_args[@]}" "${extra_run_flags[@]}" "$vm" &
  local pid=$! status=0
  trap 'kill -USR2 "$pid" 2>/dev/null' TERM
  while kill -0 "$pid" 2>/dev/null; do
    wait "$pid" && status=0 || status=$?
  done
  exit "$status"
}

start() {
  if [ "$(state)" = running ]; then
    echo "$vm is running"
    return
  fi
  if [ ! -f "$plist" ]; then
    echo "$vm has no launchd agent; run \`just apply\`" >&2
    exit 1
  fi
  # Tart starts VMs only while the login keychain is unlocked.
  if ! security show-keychain-info login.keychain >/dev/null 2>&1; then
    echo "Unlock the login keychain to start $vm."
    security unlock-keychain login.keychain
  fi
  local domain
  domain=$(loaded_domains | head -n 1)
  if [ -z "$domain" ]; then
    domain="gui/$UID"
    launchctl print "$domain" >/dev/null 2>&1 || domain="user/$UID"
    launchctl bootstrap "$domain" "$plist"
  fi
  launchctl kickstart "$domain/$label"
  echo "$vm is starting; its log is ~/Library/Logs/tart-$vm.log"
}

stop() {
  local domain domains
  domains=$(loaded_domains)
  if [ -n "$domains" ]; then
    # Unloading stops the agent, which shuts the guest down, and keeps launchd
    # from starting it again until `start` or the next login.
    # launchctl returns before the guest is down, so wait for it, as long as
    # launchd does (ExitTimeOut in darwin.nix).
    for domain in $domains; do
      launchctl bootout "$domain/$label"
    done
    local waited=0
    while [ "$(state)" = running ] && [ "$waited" -lt 60 ]; do
      sleep 1
      waited=$((waited + 1))
    done
  elif [ "$(state)" = running ]; then
    "$tart" stop "$vm"
  fi
  echo "$vm is $(state)"
}

case "${1:-}" in
  start) start ;;
  stop) stop ;;
  run) run ;;
  *) usage ;;
esac
