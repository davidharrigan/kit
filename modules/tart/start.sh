# Starts one Tart VM in the foreground, for launchd or by hand: creates it
# from its image when missing, applies the settings kit declares, then
# replaces itself with `tart run`. darwin.nix sets these variables above this
# text: vm, image, cpu, memory, disk_size, mac, network and extra_run_flags.

tart=/opt/homebrew/bin/tart

state() {
  "$tart" list --format json | jq -r --arg name "$vm" '.[] | select(.Name == $name) | .State'
}

case "$(state)" in
  "")
    "$tart" clone "$image" "$vm"
    ;;
  running)
    echo "$vm is already running" >&2
    exit 1
    ;;
esac

set_args=(--cpu "$cpu" --memory "$memory")
if [ -n "$mac" ]; then
  set_args+=(--mac "$mac")
fi
"$tart" set "$vm" "${set_args[@]}"

# Tart only grows disks; asking for a smaller one fails, which would make
# launchd restart this script forever.
if [ -n "$disk_size" ]; then
  current=$("$tart" get "$vm" --format json | jq -r '.Disk')
  if [ "$disk_size" -gt "$current" ]; then
    "$tart" set "$vm" --disk-size "$disk_size"
  elif [ "$disk_size" -lt "$current" ]; then
    echo "$vm: diskSize $disk_size GB is below the current $current GB; keeping $current GB" >&2
  fi
fi

run_args=(--no-graphics)
if [ "$network" != nat ]; then
  run_args+=("--net-bridged=$network")
fi
exec "$tart" run "${run_args[@]}" "${extra_run_flags[@]}" "$vm"
