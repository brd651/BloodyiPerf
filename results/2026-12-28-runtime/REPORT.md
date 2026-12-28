# BloodyiPerf 2.2.0 with Blood-runtime 1.6.0

[Interactive dashboard](dashboard.html) · [Comparison chart](comparison.svg) · [Trials](trials.csv) · [Medians](medians.csv) · [TCP comparison](tcp-comparison.csv) · [Binary hashes](build.sha256)

**All 13,228 data sockets carried payload at both ends across 52 Linux trials.**
The highest median duplex rate was 380.36 Gbit/s at 128 streams each
way. BloodyiPerf 2.2.0 exceeded the saved iperf3 median in all seven
common TCP workloads. Its TCP medians were 10.0–28.7% below the saved
2.0.2 rates. At 1,024 streams each way, retransmissions rose more than
tenfold. The worker policies are intact, but these runs did not reproduce
2.0.2 performance.

**This guest was shared.** Other Blood and Clang builds used CPU during
the run. At 16 streams each way, median guest CPU was 99.82% while the
tester processes used 21.10 of 24 logical CPUs. Background work also
appears in disk and adapter counters. These measurements cannot separate
the runtime change from other changes since 2.0.2 or the shared load.

![Median TCP throughput at 1 to 1,024 streams](comparison.svg)

## TCP results

Rates sum both receiver directions for duplex. Retransmissions count both
senders. Each column uses its own median. The relative change compares
2.2.0 against [2.0.2](../2026-12-27-tcp-efficiency/tcp-medians.csv).
A dash marks missing [iperf3 data](../2026-12-25-iperf3-comparison/trials.csv).

| Workload | 2.2.0 Gbit/s | 2.0.2 Gbit/s | Change | iperf3 Gbit/s | 2.2.0 cores | RSS MiB | 2.2.0 retransmits | 2.0.2 retransmits |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Forward 1 | 36.05 | 41.27 | -12.7% | 30.21 | 1.54 | 5.59 | 3 | 0 |
| Forward 4 | 124.83 | 150.10 | -16.8% | 86.10 | 5.88 | 6.14 | 2 | 0 |
| Forward 8 | 217.79 | 257.14 | -15.3% | 117.09 | 11.49 | 6.87 | 0 | 0 |
| Forward 16 | 326.43 | 389.01 | -16.1% | 210.63 | 16.92 | 8.28 | 34 | 16.5 |
| Duplex 4 | 228.56 | 253.89 | -10.0% | 127.99 | 11.64 | 6.88 | 0 | 31 |
| Duplex 8 | 317.43 | 410.83 | -22.7% | 225.25 | 16.46 | 8.29 | 127 | 32 |
| Duplex 16 | 362.36 | 430.00 | -15.7% | 169.84 | 21.10 | 11.18 | 114 | 43 |
| Duplex 32 | 353.70 | 435.01 | -18.7% | — | 21.57 | 16.91 | 615 | 356.5 |
| Duplex 64 | 375.26 | 447.26 | -16.1% | — | 21.18 | 17.09 | 911 | 608.5 |
| Duplex 128 | 380.36 | 442.08 | -14.0% | — | 21.58 | 17.35 | 2,077 | 1,660 |
| Duplex 256 | 290.67 | 407.44 | -28.7% | — | 18.26 | 9.13 | 3,504 | 518.5 |
| Duplex 512 | 277.73 | 371.94 | -25.3% | — | 19.19 | 9.38 | 3,385 | 449.5 |
| Duplex 1,024 | 289.12 | 371.96 | -22.3% | — | 19.18 | 10.42 | 10,244 | 969 |

The Linux tester used the shared memfd sendfile path for every bulk TCP
sender. It assigned up to 64 workers per endpoint through 128 streams
per direction. At 256, 512 and 1,024 it shared 11 workers across the two
directions per endpoint. Median sums of the two endpoints' sampled socket
memory peaks were 72.71, 126.50 and 256.12 MiB, respectively. The saved
2.0.2 values were 70.74, 127.15 and 250.35 MiB. The two peaks can occur
at different times. Counts up to 128 use the standard profile without
socket allocation sampling.

## UDP and disk

| UDP duplex | Offered per direction | Total received Mbit/s | CPU cores | Lost packets | Worst direction loss |
| --- | ---: | ---: | ---: | ---: | ---: |
| 16 streams | 100 Mbit/s | 200.07 | 0.22 | 0 | 0.000% |
| 128 streams | 100 Mbit/s | 200.00 | 0.23 | 128 | 0.245% |
| Paced, one stream | 1 Gbit/s | 1,957.77 | 1.90 | 20,590 | 2.239% |
| GSO + GRO, one stream | 1 Gbit/s | 1,999.82 | 0.47 | 52 | 0.010% |

The one-stream pair used 1,200-byte datagrams, a 1 MiB window request
and 250 µs pacing. The offload run recorded medians of 48,080 GSO and
48,078 GRO batches. At the same offered load, combined CPU fell from
1.90 to 0.47 cores with offload. These are comparisons within 2.2.0.

One synchronized reverse file transfer at 40 Mbit/s wrote 4.77 MiB/s
through the tester processes. The guest disk recorded 24.38 MiB/s of
writes and 19.74% busy time. The monitor samples every 200 ms, excludes
the warm-up and final sample, and calculates rates from elapsed
nanoseconds. CPU cores equal the sum of client and server percentages
divided by 100. RSS is the largest simultaneous process sum in the
sample window. The test link was loopback. Activity on eth0 and sdd
includes unrelated work.

## Integration and regression checks

The [dependency manifest](../../vendor/README.md) pins the 1.6.0 source
archive. All 33 files across seven packages and the version file matched
the release byte for byte. The applications use Blood 0.0.25 with the
standard linker. OpenSSL 3 still provides RSA authentication.
The [adapter](../../iperf/runtime.blood) uses the runtime reactor for
plain TCP endpoint checks on Linux x86-64. Parallel transfers keep the
existing socket ownership, per-stream counters, worker sizing, queue
limits and sendfile path.

- Compiler checks and lint passed for both applications. The uncached native
  suite passed 174 of 175 tests. MPTCP skipped because this WSL2 kernel
  returned an unsupported-protocol error. SCTP passed.
- [Regression tests](../../iperf/runtime_tests.blood) cover carrier and
  runnable limits, maximum duplex ownership, duplicate or malformed GRO
  data, specialized probe routing and IPv4/IPv6 recovery after refused
  connections and expired deadlines. The monitor checks small deltas near
  the maximum counter value, zero elapsed time, missing fields and resets.
- All nine live test groups passed in the final run. The authentication-enabled
  Linux iperf3 3.22.2 peer ran in both roles. Coverage includes forward,
  reverse and duplex TCP and UDP, RSA login, rejected credentials, IPv6,
  counts, JSON errors, exit status, and daemon and concurrent server checks.
  The high-stream BloodyiPerf loopback integration test also covered TCP
  and UDP through 1,024 streams per direction.
- The Linux installation, version switching and removal tests passed in
  temporary prefixes. The package and executable checksums passed on both
  targets.

### Very short duplex count tests

In the first interoperability run, the iperf3 client received 12,288
of 20,480 reverse bytes in a five-block, four-stream unpaced test with
intervals disabled. A separate 24-case repeat observed one short reverse
count of 16,384 bytes. Both peers reported all 20,480 bytes sent by
BloodyiPerf on every repeat. The upstream client checks for completion
when either direction meets the limit. It can finish before every receive
thread counts the data. This timing issue remains possible.

All 24 repeats with 8 Mbit/s pacing per stream delivered the exact
count in each direction. The [live suite](../../iperf/live_tests.blood)
retains the original unpaced receiver assertions and adds the paced case
in both roles and at both reporting intervals. All 28 count cases passed
on the final run. The harness now logs reverse sent and received bytes.

### Native Windows checks

The x64 tester and monitor ran in a temporary directory on the Windows test VM.
Their hashes matched the local builds. Two short monitor runs with two
streams each way produced 23.47 Gbit/s combined TCP and 19.85 Mbit/s
combined paced UDP. See the [Windows summaries](windows.csv).
These are single two-second smoke tests. A zero CPU reading can reflect
Windows accounting resolution. A separate local count test delivered
20,480 bytes in each direction. With `BLOOD_THREADS=12`, both endpoints
activated four workers and every socket carried data. The VM's default
pool used the event loop. The temporary VM files were removed. Live
iperf3 interoperability in this report was checked on Linux.

## Reproduction

The WSL2 host used an AMD Ryzen 9 5900X with 24 logical CPUs, Linux
6.18.58.1 and a 10,240 descriptor limit. Linux binaries were static
musl builds. The benchmark collected data on December 28, 2026 UTC.
Each workload ran serially three times with five measured seconds
after one warm-up second, except for the single file test. Earlier
BloodyiPerf and iperf3 results were read from the saved CSVs. The
2.0.2 TCP baseline combines six runs per case. iperf3 has three.
No 2.1.0 Linux throughput suite was recorded.

Run these commands from the project root with a new output directory.
Adjust the guest interface and disk names for the machine.

```sh
make verify-runtime check build monitor
taskset -c 0-3 make test
taskset -c 0-3 make test-interop IPERF3=/path/to/iperf3
sh bench/run-runtime.sh results/runtime-local eth0 sdd
```

The [driver](../../bench/run-runtime.sh) creates raw captures, a resource
summary and a comparison with archived iperf3 data. Keep raw JSON and
logs private because they can include connection identifiers. The
[trials](trials.csv) and [medians](medians.csv) here contain aggregate
measurements. To regenerate the seven-view dashboard from the saved,
sanitized reports, use a new graph filename.

```sh
cd results/2026-12-28-runtime
../../bloodyiperf --dashboard duplex.json,iperf-comparison.json,workers.json,sockets.json,resources.json,udp.json,windows.json --graph replay.html
```
