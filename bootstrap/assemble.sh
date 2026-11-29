#!/usr/bin/env bash
# Source-only assembly driver. Writes ELF to stdout; discard it on failure.
# The optional file supplies source macro overrides (e.g. a small GC heap).
#
# This is orchestration, not a call to a system assembler. qfitzah reads, in
# order, its assembler rules, shared/runtime macros, optional overrides, and
# finally the program requesting assembly. The same seed emits the ELF bytes.
# Rule order matters: overrides follow the defaults they replace. Generated
# Scheme assembly refers to RuntimeCode/RuntimeData; this source selection
# supplies their definitions without linking a prebuilt runtime object.
set -euo pipefail
if [[ $# -lt 3 || $# -gt 4 ]]; then
  echo "usage: $0 SEED {scheme0|sc1|rsc} SOURCE [OVERRIDES]" >&2
  exit 2
fi
seed=$1
stage=$2
input=$3
b=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
sources=("$b/qfasm.qf1" "$b/runtime-support.qf1")
runtime=
case $stage in
  scheme0) ;;
  sc1) runtime=$b/sc1-runtime.qf1 ;;
  rsc)
    sources+=("$b/gc.qf1" "$b/io.qf1" "$b/control.qf1")
    runtime=$b/rsc-runtime.qf1
    ;;
  *) echo "unsupported assembly stage: $stage" >&2; exit 2 ;;
esac
if [[ $# == 4 ]]; then sources+=("$4"); fi
if [[ -n "$runtime" ]]; then sources+=("$b/compiled-primitives.qf1" "$runtime"); fi
# Large flat programs also consume the rewrite engine's recursive traversal
# stack, which can exceed Linux's usual 8 MiB soft limit.
# Change only this assembly process; generated programs retain their own limits.
ulimit -s "${QFITZAH_ASSEMBLY_STACK_KIB:-65536}"
cat "${sources[@]}" "$input" | "$seed"
