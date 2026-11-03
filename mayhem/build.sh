#!/usr/bin/env bash
# mayhem/build.sh — builds the libFuzzer harnesses (+ standalone reproducers) for the single-header
# image decoders jpeg.h and png.h, and the jpg_test functional suite with normal flags.
set -euo pipefail

[ -n "${SOURCE_DATE_EPOCH:-}" ] || unset SOURCE_DATE_EPOCH

: "${SANITIZER_FLAGS=-fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer}"
: "${DEBUG_FLAGS:=-g -gdwarf-3}"
: "${CC:=clang}" ; : "${CXX:=clang++}" ; : "${LIB_FUZZING_ENGINE:=-fsanitize=fuzzer}"
: "${MAYHEM_JOBS:=$(nproc)}"
: "${COVERAGE_FLAGS=}"
: "${SRC:=/mayhem}"
export SANITIZER_FLAGS DEBUG_FLAGS CC CXX LIB_FUZZING_ENGINE MAYHEM_JOBS COVERAGE_FLAGS

cd "$SRC"

# 1) LSan off (leaks are not the class this fleet fuzzes); ASan/UBSan stay active.
# shellcheck disable=SC2086
$CXX $SANITIZER_FLAGS $DEBUG_FLAGS -c mayhem/lsan_off.cc -o /tmp/lsan_off.o
# shellcheck disable=SC2086
$CC $SANITIZER_FLAGS $DEBUG_FLAGS -c "$STANDALONE_FUZZ_MAIN" -o /tmp/standalone_main.o

# 2) Fuzz harnesses (project code is header-only, so it is compiled sanitized inside each harness).
# jpeg.h's sign-extend idiom `-1 << bits` (jpeg_extend) is formally UB, fires on every real JPEG and would
# halt the target on its first seed, so shift-base is relaxed for the jpeg harness only (ASan and every
# other UBSan check stay halting).
for h in fuzz_jpeg fuzz_png; do
  EXTRA=""; [ "$h" = fuzz_jpeg ] && EXTRA="-fno-sanitize=shift-base"
  # shellcheck disable=SC2086
  $CC $SANITIZER_FLAGS $EXTRA $DEBUG_FLAGS -O1 $LIB_FUZZING_ENGINE "mayhem/$h.c" /tmp/lsan_off.o -lm -o "/mayhem/$h"
  # shellcheck disable=SC2086
  $CC $SANITIZER_FLAGS $EXTRA $DEBUG_FLAGS -O1 "mayhem/$h.c" /tmp/standalone_main.o /tmp/lsan_off.o -lm -o "/mayhem/$h-standalone"
done

# 3) Functional test suite with the project's normal flags.
# shellcheck disable=SC2086
$CC -Wall -Wextra -O2 $COVERAGE_FLAGS -I"$SRC" -o "$SRC/jpg_test/test_jpeg" "$SRC/jpg_test/test.c" -lm
