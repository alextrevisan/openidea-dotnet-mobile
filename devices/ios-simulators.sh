# Prints the available iOS simulators as the JSON array OpenIDEA reads:
# [{"id": "<UDID>", "name": "iPhone 17", "group": "iOS 26.5", "running": false}, ...]
if ! command -v xcrun >/dev/null 2>&1; then
  echo "xcrun not found: install Xcode" >&2
  exit 1
fi
list=$(xcrun simctl list devices available) || exit 1
# Lines look like `-- iOS 26.5 --` and `    iPhone 17 (<UDID>) (Booted)`; names may contain parentheses.
printf '%s\n' "$list" | awk '
  BEGIN { printf "["; n = 0 }
  /^-- / { group = $0; sub(/^-- /, "", group); sub(/ --$/, "", group); ios = group ~ /^iOS /; next }
  ios && match($0, /\([0-9A-Fa-f-]+\) \([^()]*\) *$/) {
    name = substr($0, 1, RSTART - 1); sub(/^ +/, "", name); sub(/ +$/, "", name)
    id = substr($0, RSTART + 1); sub(/\).*/, "", id)
    state = substr($0, RSTART); sub(/^\([^)]*\) \(/, "", state); sub(/\).*/, "", state)
    gsub(/["\\]/, "", name)
    printf "%s{\"id\":\"%s\",\"name\":\"%s\",\"group\":\"%s\",\"running\":%s}", (n++ ? "," : ""), id, name, group, (state == "Booted" ? "true" : "false")
  }
  END { print "]" }
'
