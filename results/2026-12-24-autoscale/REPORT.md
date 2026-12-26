# BloodyiPerf 0.5.0 · Automatic task pool sizing · 24 December 2026

**At 16 TCP streams in each direction, automatic sizing delivered
412.95 Gbit/s combined, 10.4 times the previous default.** This compares
with 409.75 Gbit/s for a manual 34-slot pool on the same build
(+0.8% for automatic sizing). All 32 data sockets on each endpoint
had an active worker. These results apply to IPv4 loopback on a 24-logical-CPU
WSL2 guest. They do not establish physical network throughput.

[Version comparison](comparison.csv) · [New runs and worker counts](runs.csv) ·
[Resource summary](summary.csv) · [Automatic](raw/) · [Ordinary sends](control/) ·
[Manual pool](manual-pool/) · [Socket profiles](socket-comparison.csv)

## Sixteen streams in each direction

| BloodyiPerf configuration | Gbit/s in run order | Median Gbit/s | CPU cores | Peak RSS, MiB | Retransmits in run order |
| --- | ---: | ---: | ---: | ---: | ---: |
| 0.4.0 · original default | 39.82, 41.44, 38.79 | 39.82 | 1.639 | 2.71 | 0, 0, 0 |
| 0.4.0 · 34 slots | 422.32, 419.39, 419.01 | 419.39 | 23.916 | 7.84 | 40, 14, 8 |
| 0.5.0 · automatic | 389.33, 412.95, 416.12 | 412.95 | 23.864 | 7.86 | 86, 41, 5 |
| 0.5.0 · 34 slots | 413.61, 409.75, 390.78 | 409.75 | 23.887 | 7.84 | 5, 42, 17 |
| 0.5.0 · automatic, ordinary send | 432.12, 431.72, 415.63 | 431.72 | 23.916 | 8.09 | 23, 26, 46 |

Only BloodyiPerf 0.5.0 ran in this suite. The two 0.4.0 rows use
[saved measurements](../2026-12-24-streams/runs.csv). The original default
had 24 slots on each endpoint and used the single event loop. The earlier
scaling suite set 34 slots on both processes. The automatic client now
uses 34 slots for this workload. The standalone server allows 66 slots
so it can also accept 32 streams each way. It starts one stream worker
per negotiated data socket, 32 in this test.

The manual 0.5.0 control uses the same payload and socket settings as
the automatic test. The extra ordinary-send runs use `--copy-tx`, which
also disables loopback MSS and queue tuning. Three sequential repetitions
can vary with scheduling and host activity. A small difference between
medians does not establish a throughput guarantee.

## TCP scaling

Throughput is receiver payload in Gbit/s. Each duplex observation sums
both directions within one run. CPU and peak resident memory cover both
endpoints. Retransmissions sum measured TCP sender counters after warm-up.

| Streams | Saved 0.4.0, 34 slots | 0.5.0 automatic | Change | CPU cores | Peak RSS, MiB | Retransmits in run order |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 forward | 40.04 | 39.52 | -1.3% | 1.535 | 2.54 | 0, 1, 1 |
| 4 forward | 143.95 | 140.98 | -2.1% | 6.175 | 3.07 | 0, 96, 0 |
| 8 forward | 227.02 | 224.30 | -1.2% | 11.882 | 3.79 | 2, 4, 35 |
| 16 forward | 327.41 | 321.01 | -2.0% | 19.996 | 5.09 | 233, 25, 28 |
| 4 each way | 236.09 | 227.91 | -3.5% | 11.967 | 3.77 | 2, 10, 7 |
| 8 each way | 341.55 | 326.76 | -4.3% | 19.861 | 5.14 | 522, 311, 26 |
| 16 each way | 419.39 | 412.95 | -1.5% | 23.864 | 7.86 | 86, 41, 5 |

Doubling the streams from 8 to 16 raised combined throughput by
26.4% with automatic sizing. At 16 streams each way, both
processes together used 23.86 of the guest's 24 logical CPUs.
The median was 1.5% below the older manually sized result. The large
improvement over the previous default comes from avoiding the event loop
for this workload. The result also includes the tuned socket and send path
that BloodyiPerf uses with parallel workers.

Retransmissions varied most at eight streams each way. The median rose
from 57 on 0.4.0 to 311 here. At 16 streams each way it rose from
14 to 41. Both 0.4.0 baselines used 34 slots. On 0.5.0 the manual
34-slot control recorded a median of 17 retransmissions at 16 streams
each way. Three runs are too few to isolate the effect of pool width.

## How automatic sizing works

[Startup](../../iperf/pool.blood) checks the runtime width before creating
any sockets. Timed synthetic TCP without a bitrate limit needs one slot per
data socket plus two per endpoint. The client keeps a sufficient default.
For `--local` both endpoints share the process, so the requirement doubles.
The 16-stream duplex case requires 68 slots locally. The standalone
listener allows the protocol maximum because it learns the negotiated
count after accepting a connection. File receivers and servers that require
a bitrate limit stay on the event loop.

Blood 0.0.22 reads its limit before main. A process needing more slots
reloads its own Linux image once with a process-local `BLOOD_THREADS`
value. The PID is unchanged. No shell, persistent environment change or
extra benchmark process is involved. An explicit valid override takes
precedence. A restricted runtime may still force an event loop. Check
`local.stream_workers`, `peer.stream_workers` and `task_pool_width`
in JSON, or use `-V` for the local counts.

## Duplex socket memory

The following values are MiB across both endpoints. The 0.4.0 rows come
from the [previous profiles](../2026-12-24-streams/socket-comparison.csv).
Each 0.5.0 row summarizes three [new profiles](socket-samples.csv) with
automatic sizing. Each profile used 32 snapshots starting 450 ms after
launch with a 52 ms delay between samples. Profile duration was three
seconds at 4 and 8 streams, six at 16. These diagnostics ran separately
from the throughput tests.

| Streams each way | BloodyiPerf | Mean receive | Peak receive | Mean queued send | Peak queued send |
| --- | ---: | ---: | ---: | ---: | ---: |
| 4 | 0.4.0 | 2.14 | 2.84 | 0.61 | 1.30 |
| 4 | 0.5.0 | 2.21 | 3.20 | 0.61 | 1.05 |
| 8 | 0.4.0 | 5.49 | 8.41 | 1.76 | 4.34 |
| 8 | 0.5.0 | 5.29 | 8.32 | 1.65 | 3.45 |
| 16 | 0.4.0 | 11.84 | 17.35 | 5.40 | 9.59 |
| 16 | 0.5.0 | 11.50 | 17.15 | 4.91 | 8.66 |

Each snapshot sums the kernel receive allocation and queued send memory
reported by `ss -ntmH` for both ends of all data and control connections.
Limits and process RSS are separate statistics. The table uses medians
of per-profile means and maxima.

## UDP and file controls

Paced UDP used a fixed 100 Mbit/s target per direction, divided equally
among the streams. The payload was 1,200 bytes per datagram. Small changes
in timing around the measurement boundaries can affect the counts.

| Streams each way | Combined Mbit/s | CPU cores | Peak RSS, MiB | Missing datagrams in run order |
| --- | ---: | ---: | ---: | ---: |
| 2 | 200.000 | 0.517 | 2.07 | 2, 4, 1 |
| 8 | 200.033 | 0.246 | 2.09 | 0, 0, 0 |
| 16 | 200.076 | 0.178 | 2.07 | 0, 0, 0 |

The single reverse TCP file test reached 40.022 Mbit/s and
4.770 MiB/s in process writes at a 40 Mbit/s target.
Its temporary receiver file included the warm-up data.

## Network and disk sampling

Loopback carried the benchmark. The virtual NIC and disk include
unrelated guest activity. The loopback RX counter includes both directions
and protocol overhead.

| Mode | Guest CPU | lo RX, Gbit/s | eth0 RX / TX, Mbit/s | sdd read / write, MiB/s | sdd busy |
| --- | ---: | ---: | ---: | ---: | ---: |
| TCP 1 forward | 7.10% | 39.508 | 0.066 / 0.047 | 0.000 / 0.487 | 0.00% |
| TCP 4 forward | 25.93% | 141.075 | 0.181 / 0.063 | 0.000 / 0.489 | 0.17% |
| TCP 8 forward | 50.00% | 224.820 | 0.082 / 0.037 | 0.001 / 0.000 | 0.09% |
| TCP 16 forward | 84.24% | 321.376 | 0.041 / 0.037 | 0.001 / 0.023 | 0.09% |
| TCP 4 each way | 50.68% | 228.530 | 0.086 / 0.047 | 0.000 / 0.231 | 0.09% |
| TCP 8 each way | 84.73% | 327.307 | 0.403 / 0.064 | 0.000 / 0.166 | 0.00% |
| TCP 16 each way | 99.76% | 414.969 | 0.066 / 0.036 | 0.002 / 0.182 | 0.09% |
| UDP 2 each way | 1.90% | 0.205 | 0.054 / 0.036 | 0.000 / 0.246 | 0.00% |
| UDP 8 each way | 1.48% | 0.205 | 0.059 / 0.035 | 0.000 / 0.022 | 0.00% |
| UDP 16 each way | 1.00% | 0.205 | 0.054 / 0.034 | 0.000 / 0.132 | 0.09% |
| TCP to file | 0.09% | 0.040 | 0.012 / 0.013 | 0.000 / 4.700 | 1.74% |

## Reproduce the latest build

```sh
make optimized monitor
sh bench/run-streams.sh results/repeat-autoscale eth0 sdd
```

The [suite](../../bench/run-streams.sh) checks the package version, clears
inherited thread overrides and runs only the current executable. It uses
a new output directory and leaves a roughly 30 MB file after the file test.
Only the three manual controls explicitly set `BLOOD_THREADS=34`.

The host ran Linux 6.18.58.1 on WSL2, Ryzen 9 5900X, CUBIC and 100 clock
ticks per second. Each measured run used separate processes, one second
of warm-up and five seconds of measurements with three repetitions for
network cases. Unpaced TCP used a 128 KiB payload and normal receive
copies. The file test used 64 KiB blocks.
The monitor sampled every 200 ms and used samples 6 through 29. Independent
checks covered 1,650 snapshots in 55 runs, all streams and both directions,
receiver rates, CPU ticks, peak RSS, network and disk deltas. All 601 files
in the earlier results directories matched the pre-run checksums.

The measured BloodyiPerf 0.5.0 binary had SHA-256
`4910c9092a9339b1e466774a0a884fed7602f3263065e79c5acec778a3a55304`.
