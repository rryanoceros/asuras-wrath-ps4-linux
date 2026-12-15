#!/bin/bash
# ax.sh - Asura's Wrath on PS4 Linux: one-change-per-run helper (runs ON THE PS4)
# usage: ./ax.sh info | cvars | run NAME [game flags...] | stop NAME | down
# optional: ENVV="RADV_DEBUG=nodcc" or LOGLEVEL=debug in front of ./ax.sh run NAME ...  (v2)
GAME=/root/asura_game
RUNS=/root/runs
export DISPLAY=:0

x_up() {
  mount -o remount,size=6G /dev/shm
  if glxinfo -B >/dev/null 2>&1; then echo "X already running"; return 0; fi
  [ -f /root/xsession.sh ] || printf '#!/bin/sh\nexec sleep infinity\n' > /root/xsession.sh
  chmod +x /root/xsession.sh
  nohup xinit /root/xsession.sh -- :0 vt7 -ac > /root/xinit.log 2>&1 &
  for i in 1 2 3 4 5 6 7 8 9 10 11 12; do
    sleep 1
    glxinfo -B >/dev/null 2>&1 && { echo "X is up"; return 0; }
  done
  echo "X did not start; see /root/xinit.log"
  return 1
}

show_info() {
  echo "== kernel/mesa"; uname -r
  vulkaninfo --summary 2>&1 | grep -E "deviceName|driverInfo|apiVersion"
  echo "== interlock (needed for fsi; expect NOTHING on GFX7)"
  vulkaninfo 2>/dev/null | grep -iE "fragment_shader_interlock|fragmentShader(Sample|Pixel|ShadingRate)Interlock" | sort -u
  echo "== sparse / robustness"
  vulkaninfo 2>/dev/null | grep -iE "sparseBinding|sparseResidencyBuffer|robustBufferAccess|shaderStorageImageWriteWithoutFormat" | sort -u
}

show_cvars() {
  x_up || return 1
  cd "$GAME" || return 1
  LD_LIBRARY_PATH="$GAME" ./asura_wrath_recomp --help 2>&1 | grep cvar | grep -iE "vulkan|render_target|async|present|resolution|window|readback|dynamic|interlock" | sed 's/.*\[cvar\] //'
}

run_game() {
  name="$1"; shift
  [ -n "$name" ] || { echo "need a run name, e.g. ./ax.sh run base --render_target_path_vulkan=fbo"; return 1; }
  x_up || return 1
  d="$RUNS/$name"; mkdir -p "$d"
  { date; echo "flags: $*"; echo "env: ${ENVV:-none}"; uname -r; } > "$d/info.txt"
  dmesg | wc -l > "$d/dmesg_start"
  cd "$GAME" || return 1
  nohup env LD_LIBRARY_PATH="$GAME" ${ENVV:-} ./asura_wrath_recomp --vulkan_device=0 --log_level="${LOGLEVEL:-info}" --log_file="$d/game.log" --log_max_file_size_mb=50 "$@" > "$d/stdout.log" 2>&1 &
  echo $! > "$d/pid"
  echo "started run $name (pid $(cat "$d/pid")); logs in $d"
}

stop_run() {
  name="$1"; d="$RUNS/$name"
  [ -d "$d" ] || { echo "no such run: $name"; return 1; }
  start=$(cat "$d/dmesg_start" 2>/dev/null || echo 0)
  dmesg | tail -n +$((start + 1)) > "$d/dmesg.txt"
  grep -iE "amdgpu" "$d/dmesg.txt" | grep -iE "fault|timeout|ring|vm|page" > "$d/gpu_faults.txt"
  ps -o pid,pcpu,etime,cmd -C asura_wrath_recomp > "$d/ps.txt" 2>&1
  pkill -f asura_wrath_recomp; sleep 2
  echo "== run $name: GPU fault lines: $(wc -l < "$d/gpu_faults.txt")"
  grep -aiE "\[error\]|\[critical\]|FATAL|VK_ERROR|device lost" "$d/game.log" | tail -15 | cut -c1-200
  echo "saved: $d (info.txt game.log stdout.log dmesg.txt gpu_faults.txt ps.txt)"
}

down() {
  pkill -f asura_wrath_recomp; sleep 2
  pkill -x xinit; pkill -x Xorg; sleep 2
  sync; sync
  echo "powering off; wait about 40 seconds and never hold the power button"
  poweroff
}

case "$1" in
  info) show_info ;;
  cvars) show_cvars ;;
  run) shift; run_game "$@" ;;
  stop) stop_run "$2" ;;
  down) down ;;
  *) echo "usage: $0 info | cvars | run NAME [game flags...] | stop NAME | down"; exit 1 ;;
esac
