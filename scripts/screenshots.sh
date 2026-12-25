#!/usr/bin/env bash
# Captures README screenshots of the example apps on an iPhone or an Apple Watch simulator.
# Usage: scripts/screenshots.sh <iphone|watch> <Scheme> <bundle id> <scene> [<scene> ...]
# Writes docs/screenshots/<device>-<scene>.png, for example iphone-detail.png and watch-play.png.
# The app writes tmp/screenshot-ready once a scene is on screen; the script waits for that marker and
# exits with an error instead of keeping a blank, stale or home screen capture.
set -euo pipefail

# A simulator call can hang on a fresh runner. Every simctl call gets a time limit, and a boot that never finishes is
# retried once from a clean shutdown.
limit() { perl -e 'alarm shift; exec @ARGV or die "$!"' "$@"; }
xcrun() {
  if [ "${1:-}" != simctl ]; then command xcrun "$@"; return; fi
  if [ "${2:-}" != bootstatus ]; then limit 300 /usr/bin/xcrun "$@"; return; fi
  echo "$(date +%T) waiting for the simulator to boot" >&2
  limit 420 /usr/bin/xcrun "$@" && return
  echo "$(date +%T) the simulator did not boot in time, starting it again" >&2
  limit 60 /usr/bin/xcrun simctl shutdown "$3" || true
  limit 420 /usr/bin/xcrun "$@"
}

DEVICE="$1"; SCHEME="$2"; BUNDLE_ID="$3"; shift 3
if [ "$DEVICE" != iphone ] && [ "$DEVICE" != watch ]; then
  echo "The device must be iphone or watch, not $DEVICE" >&2
  exit 1
fi
if [ $# -eq 0 ]; then
  echo "No scenes given" >&2
  exit 1
fi
PROJECT="Example/HapticPlayground.xcodeproj"
OUT="docs/screenshots"
# A blank iPhone frame (app still launching) compresses to a tiny PNG.
IPHONE_MIN_BYTES=60000
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$OUT"

# Watch captures are small and mostly black, so a file size threshold cannot tell a blank frame from a real one.
# A small checker looks at the image size and colour variety instead.
if [ "$DEVICE" = watch ]; then
  xcrun swiftc -O scripts/check-screenshot.swift -o "$TMP/check-screenshot"
fi

# pick_iphone: an available iPhone on the newest iOS runtime, preferring a Pro model. Creates one when none exists.
pick_iphone() {
  local devices udid pattern type runtime
  devices=$(xcrun simctl list devices available -j | jq -c '
    [.devices | to_entries | sort_by(.key | [scan("[0-9]+")] | map(tonumber)) | reverse | .[]
     | select(.key | test("iOS")) | .value[] | select(.name | test("^iPhone"))]')
  for pattern in "^iPhone [0-9]+ Pro$" "Pro$" "^iPhone [0-9]+$"; do
    udid=$(jq -r --arg pattern "$pattern" 'map(select(.name | test($pattern))) | .[0].udid // empty' <<< "$devices")
    if [ -n "$udid" ]; then echo "$udid"; return; fi
  done
  udid=$(jq -r '.[0].udid // empty' <<< "$devices")
  if [ -z "$udid" ]; then
    runtime=$(xcrun simctl list runtimes available -j | jq -r '
      [.runtimes[] | select(.identifier | test("iOS"))]
      | sort_by(.version | split(".") | map(tonumber)) | last | .identifier // empty')
    type=$(xcrun simctl list devicetypes -j | jq -r '[.devicetypes[] | select(.name | test("^iPhone"))] | last | .identifier // empty')
    if [ -z "$type" ] || [ -z "$runtime" ]; then
      echo "No iPhone simulator, device type or iOS runtime available" >&2
      exit 1
    fi
    udid=$(xcrun simctl create "Screenshots iPhone" "$type" "$runtime")
  fi
  echo "$udid"
}

# Ranks Apple Watch names: the newest "Series", then the newest "Ultra", then any other model; bigger cases first.
RANK='
  def model: [scan("(?:Series|Ultra|SE) ([0-9]+)")] | (.[0][0] // "0") | tonumber;
  def size: [scan("([0-9]+)mm")] | (.[0][0] // "0") | tonumber;
  def family: if test("Series") then 2 elif test("Ultra") then 1 else 0 end;
  def rank: [(.name | family), (.name | model), (.name | size)];
'

# pick_watch: the best available Apple Watch on the newest watchOS runtime. Creates one when none exists.
pick_watch() {
  local udid runtime device_type
  udid=$(xcrun simctl list devices available -j | jq -r "$RANK"'
    [.devices | to_entries[] | select(.key | test("watchOS"))
      | (.key | [scan("[0-9]+")] | map(tonumber)) as $version
      | .value[] | select(.name | test("^Apple Watch"))
      | . + {order: ([$version] + rank)}]
    | sort_by(.order) | last | .udid // empty')
  if [ -n "$udid" ]; then echo "$udid"; return; fi
  runtime=$(xcrun simctl list runtimes available -j | jq -r '
    [.runtimes[] | select(.name | test("watchOS"))] | sort_by(.version | split(".") | map(tonumber)) | last | .identifier // empty')
  if [ -z "$runtime" ]; then
    echo "No watchOS simulator runtime available" >&2
    exit 1
  fi
  for device_type in $(xcrun simctl list devicetypes -j | jq -r "$RANK"'
    [.devicetypes[] | select(.name | test("^Apple Watch")) | . + {order: rank}] | sort_by(.order) | reverse | .[].identifier'); do
    if udid=$(xcrun simctl create "Screenshots Apple Watch" "$device_type" "$runtime" 2>/dev/null); then
      echo "$udid"
      return
    fi
  done
  echo "Could not create an Apple Watch simulator" >&2
  exit 1
}

if [ "$DEVICE" = watch ]; then
  # A watchOS simulator runtime is needed to build and run; download it if the runner has none.
  if ! xcrun simctl list runtimes available -j | jq -e '[.runtimes[] | select(.name | test("watchOS"))] | length > 0' > /dev/null; then
    echo "No watchOS simulator runtime installed, downloading one"
    xcodebuild -downloadPlatform watchOS
  fi
  UDID="$(pick_watch)"
else
  UDID="$(pick_iphone)"
fi
if [ -z "$UDID" ]; then
  echo "No $DEVICE simulator available" >&2
  exit 1
fi
echo "Using simulator $UDID"
xcrun simctl list devices -j | jq -r --arg udid "$UDID" '.devices[][] | select(.udid == $udid) | "Device: \(.name)"'

xcodebuild build \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -destination "id=$UDID" \
  -derivedDataPath "build/$DEVICE" \
  CODE_SIGN_IDENTITY=- CODE_SIGNING_REQUIRED=NO DEVELOPMENT_TEAM= | tail -n 5

APP="$(find "build/$DEVICE/Build/Products" -maxdepth 2 -name "$SCHEME.app" | head -n 1)"
if [ -z "$APP" ]; then
  echo "Build product $SCHEME.app not found" >&2
  exit 1
fi

# valid_capture <file> <home screen capture> <previous capture or empty>
# Rejects blank or launching frames (a minimum size on iPhone, the checker on Apple Watch), a capture identical to
# the home screen (the app never came to the front) and one identical to the previous scene (the app never switched).
valid_capture() {
  local file="$1" home="$2" previous="$3"
  [ -s "$file" ] || return 1
  if [ "$DEVICE" = iphone ]; then
    [ "$(wc -c < "$file")" -gt "$IPHONE_MIN_BYTES" ] || return 1
    sips -g pixelWidth "$file" > /dev/null 2>&1 || return 1
  else
    "$TMP/check-screenshot" "$file" || return 1
  fi
  if cmp -s "$file" "$home"; then
    return 1
  fi
  if [ -n "$previous" ] && cmp -s "$file" "$previous"; then
    return 1
  fi
  return 0
}

xcrun simctl shutdown all > /dev/null 2>&1 || true
xcrun simctl boot "$UDID" || true
xcrun simctl bootstatus "$UDID" -b
if [ "$DEVICE" = iphone ]; then
  xcrun simctl status_bar "$UDID" override --time "9:41" --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
  xcrun simctl ui "$UDID" appearance dark
fi
xcrun simctl install "$UDID" "$APP"
CONTAINER="$(xcrun simctl get_app_container "$UDID" "$BUNDLE_ID" data)"

# A first boot can still be setting up the home screen or watch face; give it time, then keep a capture of it so a
# frame where the app never came to the front is rejected.
sleep 10
HOME_CAPTURE="$TMP/home.png"
xcrun simctl io "$UDID" screenshot "$HOME_CAPTURE"

previous=""
for scene in "$@"; do
  file="$OUT/$DEVICE-$scene.png"
  capture="$TMP/$DEVICE-$scene.png"
  ok=""
  for attempt in 1 2 3; do
    xcrun simctl terminate "$UDID" "$BUNDLE_ID" 2>/dev/null || true
    sleep 1
    rm -f "$CONTAINER/tmp/screenshot-ready"
    if ! xcrun simctl launch "$UDID" "$BUNDLE_ID" -screenshot "$scene"; then
      echo "Could not launch the app for $DEVICE-$scene (attempt $attempt), retrying"
      continue
    fi
    # The app writes this marker once the scene is on screen.
    waited=0
    while [ ! -f "$CONTAINER/tmp/screenshot-ready" ] && [ "$waited" -lt 90 ]; do
      sleep 1
      waited=$((waited + 1))
    done
    if [ ! -f "$CONTAINER/tmp/screenshot-ready" ]; then
      echo "The app did not show $scene on $DEVICE (attempt $attempt), retrying"
      continue
    fi
    sleep $((3 + attempt * 2))
    rm -f "$capture"
    xcrun simctl io "$UDID" screenshot "$capture"
    if valid_capture "$capture" "$HOME_CAPTURE" "$previous"; then
      ok=1
      break
    fi
    echo "Blank, stale or home screen capture for $DEVICE-$scene (attempt $attempt), retrying"
  done
  if [ -z "$ok" ]; then
    echo "Capture for $DEVICE-$scene is still broken; refusing to commit a bad screenshot." >&2
    exit 1
  fi
  mv "$capture" "$file"
  previous="$file"
  echo "Captured $file ($(wc -c < "$file") bytes)"
done

xcrun simctl shutdown "$UDID" || true
