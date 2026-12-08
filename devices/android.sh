# Android emulators (AVDs) and connected phones, in the JSON format OpenIDEA reads.
#   android.sh list           the AVDs (avd:<name>, running or not) and the connected phones (serial)
#   android.sh prepare <id>   boots the AVD if needed, waits for it and prints its adb serial
# The SDK Android Studio installs: ~/Library/Android/sdk on macOS, ~/Android/Sdk on Linux.
default_sdk=$HOME/Library/Android/sdk
[ -d "$default_sdk" ] || default_sdk=$HOME/Android/Sdk
sdk=${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$default_sdk}}
adb=$sdk/platform-tools/adb
emulator=$sdk/emulator/emulator
boot_timeout=240
tab=$(printf '\t')

if [ ! -x "$adb" ]; then
  echo "adb not found in $sdk/platform-tools: install the Android SDK platform tools or set ANDROID_HOME" >&2
  exit 1
fi

# One line per ready device: serial, model and AVD name (empty for a phone), tab-separated.
online() {
  "$adb" devices -l | awk 'NR > 1 && $2 == "device" {
    model = $1
    for (i = 3; i <= NF; i++) if ($i ~ /^model:/) { model = substr($i, 7); gsub("_", " ", model) }
    print $1 "\t" model
  }' | while IFS=$tab read -r serial model; do
    avd=
    case $serial in
      emulator-*) avd=$("$adb" -s "$serial" emu avd name 2>/dev/null | head -n 1 | tr -d '\r') ;;
    esac
    printf '%s\t%s\t%s\n' "$serial" "$model" "$avd"
  done
}

avds() {
  [ -x "$emulator" ] && "$emulator" -list-avds 2>/dev/null | grep -v -e '^INFO' -e '^$'
}

list() {
  { online | sed "s/^/R$tab/"; avds | sed "s/^/A$tab/"; } | awk -F '\t' '
    function clean(s) { gsub(/["\\]/, "", s); return s }
    function item(id, name, detail, group, running) {
      printf "%s{\"id\":\"%s\",\"name\":\"%s\",", (n++ ? "," : ""), clean(id), clean(name)
      if (detail != "") printf "\"detail\":\"%s\",", clean(detail)
      printf "\"group\":\"%s\",\"running\":%s}", group, running
    }
    BEGIN { printf "["; n = 0 }
    # An AVD keeps the same id running or not; `prepare` turns it into the serial.
    $1 == "R" && $4 != "" { up[$4] = 1; name = $4; gsub("_", " ", name); item("avd:" $4, name, $2, "Emulators", "true") }
    $1 == "R" && $4 == "" { item($2, $3, "", "Connected devices", "true") }
    $1 == "A" && !($2 in up) { name = $2; gsub("_", " ", name); item("avd:" $2, name, "", "Emulators", "false") }
    END { print "]" }
  '
}

serial_of() {
  online | awk -F '\t' -v avd="$1" '$3 == avd { print $1; exit }'
}

prepare() {
  case $1 in
    avd:*) avd=${1#avd:} ;;
    *) printf '%s\n' "$1"; return ;;
  esac
  serial=$(serial_of "$avd")
  waited=0
  if [ -z "$serial" ]; then
    if [ ! -x "$emulator" ]; then
      echo "emulator not found in $sdk/emulator: install the Android SDK emulator" >&2
      exit 1
    fi
    # Detached from the pipes: the emulator keeps running after this script exits.
    nohup "$emulator" -avd "$avd" </dev/null >/dev/null 2>&1 &
    while [ -z "$serial" ]; do
      if [ "$waited" -ge "$boot_timeout" ]; then
        echo "Emulator $avd did not appear in adb within $boot_timeout s" >&2
        exit 1
      fi
      sleep 2
      waited=$((waited + 2))
      serial=$(serial_of "$avd")
    done
  fi
  while [ "$("$adb" -s "$serial" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" != 1 ]; do
    if [ "$waited" -ge "$boot_timeout" ]; then
      echo "Emulator $avd did not finish booting within $boot_timeout s" >&2
      exit 1
    fi
    sleep 2
    waited=$((waited + 2))
  done
  printf '%s\n' "$serial"
}

case $1 in
  list) list ;;
  prepare) [ -n "$2" ] || { echo "usage: android.sh prepare <device id>" >&2; exit 2; }; prepare "$2" ;;
  *) echo "usage: android.sh list | prepare <device id>" >&2; exit 2 ;;
esac
