#!/bin/bash
# Runs integration_test/app_test.dart on a booted iOS simulator.
# The test app runs by itself and writes a report file, because `flutter test`
# can hang while attaching to the app on CI.
# Usage: tool/ios_simulator_test.sh <simulator-udid>
set -euo pipefail
udid=$1
app_id=me.richman.audiobookLibrary
expected=$(grep -c '^  check(' integration_test/app_test.dart)

flutter build ios --simulator --debug -t integration_test/app_test.dart
xcrun simctl install "$udid" build/ios/iphonesimulator/Runner.app
report="$(xcrun simctl get_app_container "$udid" "$app_id" data)/tmp/integration_report.txt"
rm -f "$report"
xcrun simctl launch "$udid" "$app_id"

for _ in $(seq 150); do # up to 12.5 minutes
  if grep -qx DONE "$report" 2>/dev/null; then break; fi
  sleep 5
done

result=$(cat "$report" 2>/dev/null || echo 'No report: the test app never started its tests')
echo "$result"
passed=$(grep -c '^PASS ' <<<"$result" || true)
if grep -qx DONE <<<"$result" && ! grep -q '^FAIL ' <<<"$result" && [ "$passed" = "$expected" ]; then
  echo "All $expected integration tests passed"
  exit 0
fi

annotate() { # show multi-line text on the public GitHub run page
  python3 -c 'import sys
t = sys.stdin.read()[:3500].replace("%", "%25").replace("\r", "").replace("\n", "%0A")
print("::error title=" + sys.argv[1] + "::" + t)' "$1"
}
annotate "Integration report ($passed/$expected passed)" <<<"$result"
xcrun simctl spawn "$udid" log show --last 15m --style compact \
  --predicate 'process == "Runner" AND (messageType >= 16 OR eventMessage CONTAINS "flutter")' 2>&1 |
  tail -30 | cut -c1-250 | annotate "App log" || true
exit 1
