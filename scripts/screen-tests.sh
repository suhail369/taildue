#!/bin/zsh
# Taps through the app on three phones in the simulator at the same time, and says what does not work.
# Without names it runs every test. With names only those: ./scripts/screen-tests.sh DueTests PetTests/testDeletingSaysWhatGoesAndAsksFirst
# The phones are made once and used only for this. The app on them has an ID of its own, so your own pets are never touched.
cd "$(dirname "$0")/.."
work="${TMPDIR:-/tmp}/taildue-screen-tests" count=3
mkdir -p "$work" && rm -rf "$work"/*.log(N) "$work"/*.xcresult(N)

tests=($(awk '/class [A-Za-z]+: ScreenTest/ { split($0, a, /class |:/); group = a[2] } /func test/ { split($0, b, /func |\(/); print group "/" b[2] }' ScreenTests/*.swift))
if (( $# )); then
  chosen=()
  for test in $tests; do for name in "$@"; do [[ $test == $name || $test == $name/* ]] && chosen+=($test); done; done
  tests=($chosen)
fi
(( $#tests )) || { echo "There is no such test."; exit 1; }

phones=()
for number in {1..$count}; do
  name="TailDue screen tests $number"
  id=$(xcrun simctl list devices available | sed -n "s/^ *$name (\([-0-9A-F]*\)) .*/\1/p" | head -1)
  # A small phone, because there text is cut off first.
  phones+=(${id:-$(xcrun simctl create "$name" "iPhone 17e" 2>/dev/null)})
done
trap 'for phone in $phones; do xcrun simctl shutdown $phone 2>/dev/null; done' EXIT

run() { xcodebuild "$1" -project TailDue.xcodeproj -scheme TailDueScreens -destination "platform=iOS Simulator,id=$2" -derivedDataPath "$work/build" CODE_SIGNING_ALLOWED=NO "${@:3}"; }

for phone in $phones; do xcrun simctl boot $phone 2>/dev/null & done
if ! run build-for-testing $phones[1] > "$work/build.log" 2>&1; then
  grep "error:" "$work/build.log" | sort -u
  exit 1
fi

for number in {1..$count}; do (
  phone=$phones[$number] mine=()
  for (( i = number; i <= $#tests; i += count )); do mine+=(-only-testing:ScreenTests/$tests[$i]); done
  (( $#mine )) || exit
  xcrun simctl bootstatus $phone > /dev/null
  xcrun simctl ui $phone appearance light
  xcrun simctl ui $phone content_size large
  # Without the app, the phone also forgets whether it may send reminders.
  xcrun simctl uninstall $phone app.taildue.TailDue.screens 2>/dev/null
  run test-without-building $phone -parallel-testing-enabled NO -resultBundlePath "$work/phone $number.xcresult" $mine > "$work/phone $number.log" 2>&1
) & done
wait ${${(v)jobstates##*:*:}%=*} 2>/dev/null; wait

cat "$work"/phone*.log | grep -hE "error: -\[" | sed -E 's/^.*ScreenTests\/([A-Za-z]+\.swift:[0-9]+): error: -\[ScreenTests\.([^]]+)\] : (XCT[A-Za-z]+ failed - |failed - )?/\2 (\1): /' | sort -u
passed=$(cat "$work"/phone*.log | grep -cE "^Test Case .* passed")
echo "$passed of $#tests passed."
(( passed == $#tests )) || { echo "Pictures and films of what failed are in $work"; exit 1; }
