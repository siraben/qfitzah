# Blynn/TinyCC bootstrap acceptance

The full bootstrap passed on `compute` on 2026-11-29 at qfitzah revision
`62a052b`. It took **14m 59.20s wall time** (899.18s by the recipe's
`/proc/uptime` clock), below the 30-minute limit. The host had eight AMD
EPYC-Milan vCPUs under KVM. Build output and temporary files were on ext4
(`/dev/sda1`), not a RAM disk. Git objects were preloaded; no generated
compiler or runtime output was reused.

| Phase | Seconds |
|---|---:|
| Verify pinned sources | 0.21 |
| Build Scheme, hex0 and stage0/M2 tools | 41.81 |
| Build and test both `singularity` compiler lineages | 10.90 |
| Build the root Blynn compiler | 309.81 |
| Build current Blynn and HCC | 426.89 |
| Build and test TinyCC and its runtime | 108.98 |

All nine recipe phases passed. The post-build audit verified the compiler and
runtime rebuilds byte for byte. The `execve`/`execveat` trace showed no host
compiler, assembler, linker or additional executable seed. The final compiler,
six runtime files and installed headers matched a separate fresh build using
the same source pins.

Final compiler: static amd64 TinyCC 0.9.28rc, SHA-256
`1b366814dd1836a5c811258d08caf1a4efb9967449dcde78e60357ceffb24248`.
This result covers the tested static amd64 toolchain, not full ISO/POSIX libc
conformance. See [build instructions and limitations](README.md) and the
[dependency audit](DEPENDENCIES.md).

## Reproduce the measurement

Start with the seed pinned in `seed.sha256`. Fetch sources before timing; the
build clears inherited environment variables, including SSH agent settings.

```sh
bash bootstrap/blynn/fetch.sh /tmp/blynn-sources
workspace=$(mktemp -d "$HOME/qfitzah-build.XXXXXX")
findmnt -T "$workspace" # Check that this is disk-backed storage.
strace --seccomp-bpf -f -s 4096 -e trace=execve,execveat -o "$workspace/build.execve" \
  bash bootstrap/build-blynn.sh result/bin/qfitzah /tmp/blynn-sources "$workspace/build"
python3 bootstrap/blynn/audit-build.py "$workspace/build" "$workspace/build.execve" \
  /path/to/independent/build/tcc/final
```

Tracing is optional for timing but required by the audit. The comparison
prefix must come from a separate build with the same pins. The recipe writes
`build/timing.json` and `build/phases.tsv`; the measured run and audit are in
`compute:~/qfitzah-rebench.NC1EeY`.
