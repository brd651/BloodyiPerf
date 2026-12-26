# BloodyiPerf 0.6.0 · TCP retransmissions on Linux loopback

24 December 2026 · IPv4 loopback on WSL2 · 24 logical CPUs

**At eight streams each way the median retransmission count fell from
311 to 33 and throughput rose 8.3%. At sixteen each way the count fell
from 41 to 33 and throughput rose 3.0%.** The tradeoff was higher
kernel socket memory. No network card carried this traffic.

[Comparison CSV](comparison.csv) · [0.6.0 runs](runs.csv) · [Resource summary](summary.csv) ·
[Socket profiles](socket-comparison.csv) · [Matched diagnostics](diagnostics.csv) ·
[Diagnostic streams](diagnostic-streams.csv)

## Results at 8 and 16 streams

| TCP streams | 0.5.0 Gbit/s | 0.6.0 Gbit/s | Rate change | 0.5.0 retransmits | 0.6.0 retransmits | Count change |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 8 forward | 224.30 | 232.75 | +3.8% | 4 | 0 | -100.0% |
| 16 forward | 321.01 | 340.87 | +6.2% | 28 | 0 | -100.0% |
| 8 each way | 326.76 | 353.78 | +8.3% | 311 | 33 | -89.4% |
| 16 each way | 412.95 | 425.41 | +3.0% | 41 | 33 | -19.5% |

Only the current BloodyiPerf build ran. Earlier figures come from the
[saved 0.5.0 results](../2026-12-24-autoscale/REPORT.md). Both suites used
the automatic pool, a one-second warm-up, five seconds of measurements
and three repetitions. Each duplex rate sums the two receiver payload
rates before taking the median. Retransmissions sum the sender counters
from both directions. Each metric has its own median.

The largest improvement was at eight each way. Summing all three runs,
retransmissions fell from 859 to 126. At sixteen each way the total
fell from 132 to 119, with individual 0.6.0 counts ranging from 17 to 69.
That smaller difference is within the observed variation. At eight
forward the median was zero and the three runs totaled 33 retransmissions.
Three short runs on one guest cannot establish a guaranteed improvement.

## Why did retransmissions spike?

The strongest evidence points to **out-of-order arrivals and delayed
acknowledgments under load**. In the 0.5.0 captures, individual streams
often retransmitted groups of 31 segments. At a 2,048-byte effective MSS,
31 segments are 62 KiB, half of a normal 124 KiB send. In the new
[per-stream diagnostics](diagnostic-streams.csv), several streams
retransmitted exactly 63,488 bytes and reported all 31 segments as
duplicates. These were real TCP retransmissions even when the first
copy also arrived.

To isolate the receive settings, one instrumented 0.6.0 development
binary alternated two configurations. It kept the worker count, send
buffer, unsent threshold, payload, send method, MSS and normal receive
copies fixed. Each configuration ran three times per workload with
one second of warm-up and three seconds measured. The [test sequence](diagnostics.csv)
records the order. These short trials are separate from the release
benchmarks above.

| TCP streams | Wake / buffer KiB | Median Gbit/s | Retransmits | Duplicates | Out of order | Guest fast retransmits | Guest probes |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 8 forward | 384 / 768 | 210.36 | 140 | 138 | 2,957 | 141 | 2 |
| 8 forward | 768 / 1792 | 234.61 | 33 | 2 | 185 | 33 | 1 |
| 16 forward | 384 / 768 | 305.88 | 297 | 227 | 8,776 | 664 | 9 |
| 16 forward | 768 / 1792 | 328.67 | 31 | 0 | 32 | 62 | 2 |
| 8 each way | 384 / 768 | 312.54 | 1,719 | 1,134 | 11,164 | 2,067 | 19 |
| 8 each way | 768 / 1792 | 350.01 | 127 | 126 | 466 | 188 | 8 |
| 16 each way | 384 / 768 | 377.48 | 405 | 274 | 1,317 | 480 | 180 |
| 16 each way | 768 / 1792 | 391.72 | 154 | 151 | 371 | 94 | 176 |

The rate column shows medians. The counts are **sums over all three
trials**. Out-of-order segments come from the receiving sockets.
Duplicate segments come from sender DSACK counters. At eight each way,
the higher receive settings reduced out-of-order segments from 11,164 to
466. At sixteen each way they fell from 1,317 to 371. Duplicate reports
accounted for much of the retransmitted traffic in both configurations.
See the [Linux TCP receive path](https://github.com/torvalds/linux/blob/v6.18/net/ipv4/tcp_input.c#L4827)
and [duplicate reporting in TCP](https://www.rfc-editor.org/rfc/rfc2883.html).

The last two columns use guest-wide Linux counters including warm-up.
Fast retransmissions fell sharply. Tail loss probes remained common
at 16 each way. A probe can carry new data or repeat the last segment
while the sender waits for feedback, as described in
[RFC 8985](https://www.rfc-editor.org/rfc/rfc8985.html#section-7).
The guest recorded one receive-queue drop, zero backlog drops and zero
TCP retransmission timeouts across the 24 trials. Zero-window advertisements
increased at 16 each way. A closed window can temporarily slow a sender
without dropping data.

The 0.5.0 logs lacked per-socket duplicate and reordering counters.
They cannot tell us the cause of each historical event. The new tests
show sensitivity to receiver batching and available queue space. They
do not isolate CPU scheduling from the other sources of delay, or
prove that the pool change caused the earlier increase.

## What changed

For synthetic, unpaced, timed TCP on verified Linux loopback sockets
with at least eight streams **per direction**, the [workers](../../iperf/workers.blood)
now request 1,792 KiB of receive buffer per socket and wake readers at
768 KiB. The previous settings were 768 KiB and 384 KiB respectively.
This leaves more room for a burst while the reader waits for CPU time.
Writers still share one mirrored payload and use a 1 MiB send buffer
request and a 32 KiB unsent threshold. The segment size and payload
copy behavior did not change. No host settings changed.

Lower stream counts keep the existing settings. Remote sockets,
ordinary sends and explicit socket controls retain their existing paths.
The [TCP counters](../../iperf/socket.blood) come from Linux TCP_INFO
at the measurement boundaries. Warm-up is excluded. Missing or
inapplicable per-stream counters are -1. Duplicate reports are never
deducted from retransmissions.

## All TCP results

| TCP streams | 0.5.0 Gbit/s | 0.6.0 Gbit/s | CPU cores | Gbit/s per core | Peak RSS MiB | 0.5.0 retransmits | 0.6.0 retransmits |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 forward | 39.52 | 38.37 | 1.524 | 24.80 | 2.54 | 1 | 0 |
| 4 forward | 140.98 | 135.79 | 6.176 | 22.38 | 3.11 | 0 | 3 |
| 4 each way | 227.91 | 211.99 | 11.989 | 17.76 | 3.77 | 7 | 46 |
| 8 forward | 224.30 | 232.75 | 11.545 | 20.12 | 3.76 | 4 | 0 |
| 16 forward | 321.01 | 340.87 | 19.916 | 17.13 | 5.11 | 28 | 0 |
| 8 each way | 326.76 | 353.78 | 20.032 | 17.71 | 5.15 | 311 | 33 |
| 16 each way | 412.95 | 425.41 | 23.805 | 17.87 | 7.87 | 41 | 33 |

The 1- and 4-stream settings were unchanged. The new single-stream rate
was 2.9% lower and the four-stream forward rate was 3.7% lower. Four
streams each way fell 7.0% and the median retransmission count rose
from 7 to 46. The saved runs happened at a different time. These changes
show the limits of comparing measurements on a shared host.

**Per-run details for 0.6.0** are in test order. A zero median can hide a
nonzero run. The rates vary with guest scheduling and host load.

| TCP streams | Gbit/s in run order | Retransmits | Retransmitted KiB | Duplicate segments | Out of order |
| --- | ---: | ---: | ---: | ---: | ---: |
| 1 forward | 37.42, 38.37, 38.39 | 0, 1, 0 | 0, 1, 0 | 0, 1, 0 | 31, 123, 31 |
| 4 forward | 131.21, 140.49, 135.79 | 156, 3, 3 | 311, 3, 3 | 125, 3, 2 | 463, 186, 185 |
| 4 each way | 220.45, 210.69, 211.99 | 9, 143, 46 | 9, 279, 77 | 8, 90, 46 | 1139, 1265, 1609 |
| 8 forward | 232.95, 232.75, 230.77 | 0, 0, 33 | 0, 0, 64 | 0, 0, 2 | 0, 0, 307 |
| 16 forward | 347.50, 340.87, 339.86 | 0, 1, 0 | 0, 1, 0 | 0, 1, 0 | 0, 31, 0 |
| 8 each way | 360.51, 353.01, 353.78 | 0, 33, 93 | 0, 66, 186 | 0, 33, 93 | 0, 94, 488 |
| 16 each way | 425.41, 439.45, 414.63 | 33, 17, 69 | 66, 33, 137 | 33, 17, 36 | 30, 310, 62 |

[Automatic runs](raw/) · [Manual pool](manual-pool/) · [Ordinary sends](control/)

| 0.6.0 · 16 each way | Gbit/s in run order | Median Gbit/s | Retransmits in run order | CPU cores | Peak RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| Default | 425.41, 439.45, 414.63 | 425.41 | 33, 17, 69 | 23.805 | 7.87 |
| Manual pool, 34 slots | 421.24, 416.93, 411.88 | 416.93 | 25, 57, 43 | 23.643 | 7.88 |
| Ordinary sends | 375.84, 356.12, 381.40 | 375.84 | 95, 73, 96 | 23.808 | 8.12 |

The manual control sets 34 task slots on each endpoint. It uses the
same 0.6.0 receive settings. The ordinary-send control disables automatic
socket tuning and uses send instead of sendfile. It can have a different
MSS, so segment counts alone cannot compare bytes retransmitted.

## Socket memory

The larger batches reduced voluntary context switches by about 41%
at both high stream counts. Mean kernel receive memory increased by
about 4.8 MiB at eight streams each way and 8.6 MiB at sixteen. Mean queued
send memory also increased. Combined peak process RSS changed by less
than 0.01 MiB in each case. The allocation figures below come from the
separate profiles, so they cannot be assigned to a particular timed run.

| Streams each way | BloodyiPerf | Mean RX MiB | Peak RX MiB | Mean queued TX MiB | Peak queued TX MiB | Voluntary switches/s |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 4 | 0.5.0 | 2.21 | 3.20 | 0.61 | 1.05 | 30,215 |
| 4 | 0.6.0 | 2.23 | 2.96 | 0.57 | 0.93 | 30,065 |
| 8 | 0.5.0 | 5.29 | 8.32 | 1.65 | 3.45 | 58,910 |
| 8 | 0.6.0 | 10.10 | 15.52 | 2.70 | 6.26 | 35,047 |
| 16 | 0.5.0 | 11.50 | 17.15 | 4.91 | 8.66 | 96,264 |
| 16 | 0.6.0 | 20.09 | 31.91 | 7.95 | 13.76 | 56,121 |

The [samples](socket-samples.csv) cover both endpoints of the data and
control connections. Each entry is the median of three per-profile
means or maxima. RX measures allocated receive memory. TX measures
queued send memory. These values exclude the configured ceilings.
The 0.5.0 rows come from the [archived profiles](../2026-12-24-autoscale/socket-comparison.csv).
The nine new profiles ran separately from the throughput tests. Each
used 32 snapshots beginning 450 ms after launch, with 52 ms sleeps between
calls to `ss -ntmH`. The tests lasted 3 seconds at 4 and 8 streams and
6 seconds at 16. Voluntary context switches include both processes.

## UDP and file controls

| Streams each way | Mbit/s | CPU cores | Peak RSS MiB | Missing datagrams in run order |
| --- | ---: | ---: | ---: | ---: |
| 2 | 199.998 | 0.533 | 2.08 | 3, 3, 3 |
| 8 | 200.038 | 0.239 | 2.09 | 0, 0, 0 |
| 16 | 200.096 | 0.185 | 2.08 | 0, 0, 0 |

Paced UDP used 1,200-byte datagrams at 100 Mbit/s per direction split
across the streams. The reverse TCP file test reached 40.022 Mbit/s
at a 40 Mbit/s target, with 4.770 MiB/s of process writes.
It used 64 KiB blocks with a final sync.

## Network and storage counters

| Mode | Guest CPU | lo RX Gbit/s | eth0 RX / TX Mbit/s | sdd read / write MiB/s | Disk busy |
| --- | ---: | ---: | ---: | ---: | ---: |
| TCP 1 forward | 7.00% | 38.060 | 0.463 / 0.081 | 0.004 / 0.570 | 0.17% |
| TCP 4 forward | 26.01% | 136.446 | 0.457 / 0.104 | 0.003 / 0.346 | 0.26% |
| TCP 4 each way | 50.86% | 213.001 | 0.445 / 0.056 | 0.007 / 0.166 | 0.17% |
| TCP 8 forward | 49.09% | 233.002 | 0.784 / 0.095 | 0.003 / 0.284 | 0.09% |
| TCP 16 forward | 84.50% | 342.379 | 0.407 / 0.055 | 0.003 / 0.258 | 0.26% |
| TCP 8 each way | 84.51% | 353.802 | 0.816 / 0.087 | 0.008 / 0.590 | 0.17% |
| TCP 16 each way | 99.57% | 430.669 | 0.442 / 0.056 | 0.003 / 0.352 | 0.26% |
| UDP 2 each way | 2.55% | 0.205 | 0.474 / 0.083 | 0.000 / 0.180 | 0.09% |
| UDP 8 each way | 1.51% | 0.205 | 0.205 / 0.140 | 0.008 / 0.338 | 1.22% |
| UDP 16 each way | 1.06% | 0.205 | 0.106 / 0.065 | 0.000 / 0.338 | 0.09% |
| TCP to file | 0.34% | 0.040 | 0.492 / 0.106 | 0.000 / 5.223 | 1.74% |

Loopback RX includes traffic in both directions and protocol overhead.
The monitor observed no loopback or virtual NIC drops in the 55 sample
windows and no process storage reads or writes in the network-only tests.
The guest's virtual NIC and disk counters include background activity.
CPU cores and peak process RSS in the TCP and UDP tables combine both
endpoints. RSS excludes kernel socket buffers.

## Reproduce the release benchmarks

```sh
make check optimized monitor
make test
sh bench/run-streams.sh results/repeat-retransmissions eth0 sdd
```

The [suite](../../bench/run-streams.sh) checks the executable version,
clears inherited thread overrides and runs only the current release.
It creates a fresh directory and a roughly 30 MB temporary file for
the file test. The [monitor](../../bench/main.blood) records snapshots
every 200 ms. The resource summary discards warm-up samples and the
last sample. All 1,650 snapshots from the 55 runs were checked
against the summaries, including timing, CPU ticks, RSS, NIC and disk
deltas. The earlier 772 result files matched their original checksums.

The system used Linux 6.18.58.1 on WSL2, Ryzen 9 5900X, CUBIC and
100 clock ticks per second. Network TCP tests used 128 KiB blocks.
The Blood 0.0.22 static musl build of BloodyiPerf 0.6.0 had SHA-256
`d23fa571901d2a95d0f1d325947d17802b9ede1d06cb0a524d02045e4cdc488c`.
