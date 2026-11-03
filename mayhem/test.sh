#!/usr/bin/env bash
# mayhem/test.sh — RUNS the upstream jpg_test suite (built by mayhem/build.sh): it decodes reference
# JPEGs and compares the pixels to libjpeg-turbo reference PPM/PGM output, plus dimension/error checks.
set -uo pipefail
[ -n "${SOURCE_DATE_EPOCH:-}" ] || unset SOURCE_DATE_EPOCH
: "${SRC:=/mayhem}"
cd "$SRC"

emit_ctrf() {
  local tool="$1" passed="$2" failed="$3" skipped="${4:-0}" pending="${5:-0}" other="${6:-0}"
  local tests=$(( passed + failed + skipped + pending + other ))
  cat > "${CTRF_REPORT:-$SRC/ctrf-report.json}" <<JSON
{
  "results": {
    "tool": { "name": "$tool" },
    "summary": {
      "tests": $tests,
      "passed": $passed,
      "failed": $failed,
      "pending": $pending,
      "skipped": $skipped,
      "other": $other
    }
  }
}
JSON
  printf 'CTRF {"results":{"tool":{"name":"%s"},"summary":{"tests":%d,"passed":%d,"failed":%d,"pending":%d,"skipped":%d,"other":%d}}}\n' \
    "$tool" "$tests" "$passed" "$failed" "$pending" "$skipped" "$other"
  [ "$failed" -eq 0 ]
}

if [ ! -x jpg_test/test_jpeg ]; then
  echo "jpg_test/test_jpeg missing — mayhem/build.sh should have built it" >&2
  emit_ctrf "iris-jpg_test" 0 1 0
  exit $?
fi

out=$(cd jpg_test && ./test_jpeg 2>&1); rc=$?
printf '%s\n' "$out"
line=$(printf '%s\n' "$out" | sed 's/\x1b\[[0-9;]*m//g' | grep -E 'Results: [0-9]+ tests' | tail -1)
tests=$(printf '%s' "$line" | sed -nE 's/.*Results: ([0-9]+) tests.*/\1/p')
passed=$(printf '%s' "$line" | sed -nE 's/.*, ([0-9]+) passed.*/\1/p')
failed=$(printf '%s' "$line" | sed -nE 's/.*, ([0-9]+) failed.*/\1/p')
if [ -z "$tests" ] || [ -z "$passed" ] || [ -z "$failed" ] || [ "$tests" -lt 10 ]; then
  echo "could not parse test summary (or too few tests ran)" >&2
  emit_ctrf "iris-jpg_test" 0 1 0
  exit $?
fi
[ "$rc" -eq 0 ] || failed=$(( failed > 0 ? failed : 1 ))
emit_ctrf "iris-jpg_test" "$passed" "$failed" 0
