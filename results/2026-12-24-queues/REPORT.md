# BloodyiPerf 0.7.0 · TCP throughput and kernel socket memory

24 December 2026 · WSL2 · IPv4 loopback · 24 logical CPUs

**Four-stream throughput recovered.** Median forward throughput rose
6.2% to 144.19 Gbit/s and duplex throughput
rose 8.4% to 229.80 Gbit/s compared with
0.6.0. Both cleared the earlier 0.5.0 medians. At eight and sixteen
streams, both modes gained another 4.0–4.3% over 0.6.0.
Mean combined receive and queued send memory fell 15.9%, 22.6% and
6.6% at four, eight and sixteen streams each way, respectively.

[All versions](comparison.csv) · [0.7.0 runs](runs.csv) · [Resource summary](summary.csv) · [Socket profiles](socket-comparison.csv) · [Socket samples](socket-samples.csv)

## Throughput and retransmissions

| TCP streams | 0.5.0 Gbit/s | 0.6.0 Gbit/s | 0.7.0 Gbit/s | vs 0.6.0 | 0.6.0 retransmits | 0.7.0 retransmits |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 4 forward | 140.98 | 135.79 | 144.19 | +6.2% | 3 | 0 |
| 8 forward | 224.30 | 232.75 | 242.12 | +4.0% | 0 | 0 |
| 16 forward | 321.01 | 340.87 | 354.64 | +4.0% | 0 | 0 |
| 4 each way | 227.91 | 211.99 | 229.80 | +8.4% | 46 | 2 |
| 8 each way | 326.76 | 353.78 | 369.05 | +4.3% | 33 | 2 |
| 16 each way | 412.95 | 425.41 | 442.99 | +4.1% | 33 | 16 |

The new tests ran **only BloodyiPerf 0.7.0**. The comparison uses
[saved 0.6.0](../2026-12-24-retransmissions/REPORT.md) for the most recent
results and [saved 0.5.0](../2026-12-24-autoscale/REPORT.md) for the
earlier four-stream rate. All three suites used automatic task pool sizing,
one second of warm-up, five seconds measured and three repetitions.
Duplex counts are per direction. Each run sums both receiver payload rates
and both sender retransmission counts before computing the medians.
Three runs at different times on one guest give a limited picture of
variability. Loopback measurements cannot predict physical NIC throughput.

## Kernel queue memory

| Streams each way | 0.6 mean MiB | 0.7 mean MiB | Change | 0.6 peak MiB | 0.7 peak MiB | Change |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 4 | 2.80 | 2.35 | -15.9% | 3.71 | 3.08 | -16.9% |
| 8 | 12.82 | 9.92 | -22.6% | 23.08 | 15.91 | -31.1% |
| 16 | 27.78 | 25.95 | -6.6% | 42.16 | 39.83 | -5.5% |

For each snapshot, the queue figure adds allocated receive memory
(`ss` field `r`) and queued send memory (`w`) across both endpoints,
including the control connection. Each column shows the median of three
profile means or three profile maxima. A peak uses simultaneous samples.
The median combined queue can differ from the sum of the separate
RX and TX medians because each metric is ranked independently.
This measures two kernel socket counters. It excludes other kernel
overheads, configured buffer limits and process RSS.

| Streams each way | BloodyiPerf | Mean RX MiB | Peak RX MiB | Mean queued TX MiB | Peak queued TX MiB | Voluntary switches/s |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 4 | 0.6.0 | 2.23 | 2.96 | 0.57 | 0.93 | 30,065 |
| 4 | 0.7.0 | 1.69 | 2.28 | 0.65 | 0.99 | 38,068 |
| 8 | 0.6.0 | 10.10 | 15.52 | 2.70 | 6.26 | 35,047 |
| 8 | 0.7.0 | 7.51 | 10.30 | 2.34 | 5.52 | 48,506 |
| 16 | 0.6.0 | 20.09 | 31.91 | 7.95 | 13.76 | 56,121 |
| 16 | 0.7.0 | 17.84 | 26.28 | 8.12 | 14.80 | 80,478 |

The largest savings came at eight streams each way, where both queues
shrank. Mean queued TX rose by 0.08 MiB at four and 0.17 MiB at sixteen,
but the reduction in RX allocation more than offset it. Earlier wake-ups
also came with more voluntary context switches. At sixteen streams the
three mean queue measurements were 23.99, 25.95 and 27.75 MiB. The
decrease there is small relative to the spread. Queue use at eight
and sixteen is still above the 0.5.0 means of 6.93 and 16.41 MiB.

The nine new profiles ran separately from throughput measurements so the
sampler would not compete with the timed runs. Each used 32 snapshots
starting 450 ms after launch, sleeping 52 ms between calls to
`ss -ntmH` filtered by test port. For 4, 8 and 16 streams each way
there were 18, 34 and 66 connected sockets respectively. Tests lasted
3 seconds at 4 and 8 and 6 seconds at 16. Voluntary context switches
include both processes. [Raw 0.6.0 samples](../2026-12-24-retransmissions/socket-samples.csv)
use the same method.

## What changed

The [TCP workers](../../iperf/workers.blood) wake readers earlier so
less data has to accumulate before a waiting reader runs. At 4–7 streams
the receive threshold falls from 384 to 256 KiB and the receive buffer
request from 768 to 704 KiB. The send buffer request falls from 1,024 to
768 KiB and the unsent threshold from 32 to 16 KiB. At 8–32 streams the
receive threshold falls from 768 to 512 KiB and the buffer request from
1,792 to 1,536 KiB. That leaves space for additional bursts while
readers wait to run. These are requests per socket, in each direction.

For native loopback bulk sends the Blood implementation now uses a scoped
SIGPIPE guard for the worker group. This avoids changing the signal mask
around each `sendfile` call. Each writer still advances its own offset by
the actual bytes sent from a shared mirrored payload. The guard restores
the process signal disposition when the last group exits. A disconnect
test interrupted a reverse transfer and verified that the server could
accept another client.

The release keeps 2,048-byte negotiated segments, 124 KiB send requests,
128 KiB application blocks and normal receive copies. The new settings
require verified Linux loopback sockets. Remote tests, explicit socket
overrides, paced traffic and ordinary sends retain their existing paths.
No guest kernel settings changed. The release comparison combines the
two code changes and does not isolate their individual effects.

## Retransmission variability

| TCP streams | 0.6.0 count | 0.7.0 count | 0.6.0 KiB | 0.7.0 KiB |
| --- | ---: | ---: | ---: | ---: |
| 4 forward | 162 | 1 | 317 | 1 |
| 8 forward | 33 | 0 | 64 | 0 |
| 16 forward | 1 | 2 | 1 | 3 |
| 4 each way | 198 | 36 | 365 | 69 |
| 8 each way | 126 | 131 | 252 | 258 |
| 16 each way | 119 | 54 | 236 | 104 |

These are totals over three runs per version, including all TCP
retransmissions reported by the senders after warm-up. The rates and
counts below follow test order. Duplicate reports come from sender
DSACK counters. Out-of-order counts come from receivers. Duplicate
reports can arrive later and are never deducted.

| TCP streams | Gbit/s in run order | Retransmits | Retransmitted KiB | Duplicate segments | Out of order |
| --- | ---: | ---: | ---: | ---: | ---: |
| 1 forward | 41.31, 39.49, 40.06 | 0, 0, 0 | 0, 0, 0 | 0, 0, 0 | 30, 0, 0 |
| 4 forward | 143.68, 145.55, 144.19 | 0, 0, 1 | 0, 0, 1 | 0, 0, 1 | 31, 0, 30 |
| 4 each way | 229.80, 229.95, 227.07 | 2, 34, 0 | 2, 67, 0 | 2, 34, 0 | 278, 224, 185 |
| 8 forward | 246.69, 240.47, 242.12 | 0, 0, 0 | 0, 0, 0 | 0, 0, 0 | 0, 0, 0 |
| 16 forward | 356.03, 351.10, 354.64 | 0, 2, 0 | 0, 3, 0 | 0, 2, 0 | 61, 61, 0 |
| 8 each way | 369.52, 362.25, 369.05 | 129, 2, 0 | 256, 2, 0 | 4, 1, 0 | 774, 91, 0 |
| 16 each way | 464.19, 442.99, 442.99 | 12, 26, 16 | 24, 51, 29 | 11, 26, 16 | 0, 0, 61 |

At eight streams each way the median retransmission count fell from 33 to 2, but a single
run accounted for 129 of the 131 retransmissions. The total increased
by five segments and six KiB over 0.6.0. At sixteen forward there
were two retransmissions across the three tests, up from one. The
sixteen-stream duplex total fell from 119 to 54. The results support
the throughput gain more consistently than a reduction in retransmissions.

## Process resource use

CPU and peak combined RSS are for 0.7.0. Each column uses the median
of the corresponding per-run metric.

| TCP streams | 0.6.0 Gbit/s | 0.7.0 Gbit/s | CPU cores | Gbit/s per core | Peak RSS MiB | 0.6.0 retransmits | 0.7.0 retransmits |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 forward | 38.37 | 40.06 | 1.532 | 26.55 | 2.55 | 0 | 0 |
| 4 forward | 135.79 | 144.19 | 6.416 | 22.55 | 3.09 | 3 | 0 |
| 4 each way | 211.99 | 229.80 | 12.309 | 18.56 | 3.77 | 46 | 2 |
| 8 forward | 232.75 | 242.12 | 11.905 | 20.34 | 3.79 | 0 | 0 |
| 16 forward | 340.87 | 354.64 | 20.161 | 17.52 | 5.12 | 0 | 0 |
| 8 each way | 353.78 | 369.05 | 20.240 | 18.16 | 5.14 | 33 | 2 |
| 16 each way | 425.41 | 442.99 | 23.856 | 18.62 | 7.86 | 33 | 16 |

| 0.7.0 · 16 each way | Gbit/s in run order | Median Gbit/s | Retransmits in run order | CPU cores | Peak RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| Default | 464.19, 442.99, 442.99 | 442.99 | 12, 26, 16 | 23.856 | 7.86 |
| Manual pool, 34 slots | 465.28, 469.91, 471.26 | 469.91 | 7, 9, 5 | 23.926 | 7.85 |
| Ordinary sends | 463.34, 464.18, 465.51 | 464.18 | 19, 10, 25 | 23.926 | 8.13 |

At sixteen each way, the manual control reached 469.91 Gbit/s. Both
controls were faster than the default in this batch. The manual setting
provides 34 task slots on each endpoint. Automatic sizing allowed 34
on the client and 66 on the server, with 32 actual stream workers on
each in both cases. The ordinary send control uses `--copy-tx`, which
disables automatic loopback settings and can change the negotiated MSS.
All controls used the same executable and ran after the default tests.
This run order leaves host load as a potential explanation for differences.

[Automatic runs](raw/) · [Manual pool](manual-pool/) · [Ordinary sends](control/)

## UDP and file controls

| Streams each way | Mbit/s | CPU cores | Peak RSS MiB | Missing datagrams in run order |
| --- | ---: | ---: | ---: | ---: |
| 2 | 200.001 | 0.472 | 2.08 | 2, 1, 2 |
| 8 | 200.036 | 0.228 | 2.08 | 0, 0, 0 |
| 16 | 200.095 | 0.172 | 2.09 | 0, 0, 0 |

Paced UDP used 1,200-byte datagrams at 100 Mbit/s per direction split
across the streams. The reverse TCP file test reached 40.020 Mbit/s
at a 40 Mbit/s target, with 4.769 MiB/s of process writes.
It used 64 KiB blocks with a final sync.

## Network and storage counters

| Mode | Guest CPU | lo RX Gbit/s | eth0 RX / TX Mbit/s | sdd read / write MiB/s | Disk busy |
| --- | ---: | ---: | ---: | ---: | ---: |
| TCP 1 forward | 6.65% | 40.191 | 0.070 / 0.045 | 0.078 / 0.235 | 0.09% |
| TCP 4 forward | 26.75% | 144.197 | 0.081 / 0.036 | 0.008 / 0.149 | 0.00% |
| TCP 4 each way | 52.43% | 230.656 | 0.096 / 0.051 | 0.022 / 0.411 | 1.13% |
| TCP 8 forward | 50.10% | 243.267 | 0.050 / 0.020 | 0.003 / 0.036 | 0.61% |
| TCP 16 forward | 85.16% | 355.490 | 0.127 / 0.031 | 0.001 / 0.183 | 0.09% |
| TCP 8 each way | 85.48% | 369.947 | 0.117 / 0.090 | 0.079 / 0.019 | 0.35% |
| TCP 16 each way | 99.67% | 443.823 | 0.064 / 0.030 | 0.004 / 0.157 | 0.09% |
| UDP 2 each way | 1.83% | 0.205 | 0.047 / 0.033 | 0.007 / 0.006 | 0.09% |
| UDP 8 each way | 1.20% | 0.205 | 0.048 / 0.025 | 0.004 / 0.418 | 0.17% |
| UDP 16 each way | 0.86% | 0.205 | 0.060 / 0.028 | 0.018 / 0.129 | 0.00% |
| TCP to file | 0.08% | 0.040 | 0.018 / 0.006 | 0.000 / 4.668 | 2.78% |

Loopback RX includes traffic in both directions and protocol overhead.
The guest's virtual NIC and disk counters include background activity.
CPU cores and peak process RSS in the TCP and UDP tables combine both
endpoints. RSS excludes kernel socket buffers.

## Reproduce the release benchmarks

```sh
make check optimized monitor
make test
sh bench/run-streams.sh results/repeat-queues eth0 sdd
```

The [suite](../../bench/run-streams.sh) checks the executable version,
clears inherited thread overrides and runs only the current release.
It creates a fresh directory and a roughly 30 MB temporary file for
the file test. The [monitor](../../bench/main.blood) records snapshots
every 200 ms. The resource summary discards warm-up samples and the
last sample. All 1,650 snapshots from the 55 runs were checked
against the summaries, including timing, CPU ticks, RSS, NIC and disk
deltas. The earlier 945 result files matched their original checksums.

For the separate socket profiles, unset `BLOOD_THREADS` on both endpoints.
Start a fresh server per test. For example, these are the server, client
and snapshot commands for four streams each way, in separate terminals.

```sh
./bloodyiperf -s -1 -B 127.0.0.1 -p 42450 -i 0
./bloodyiperf -c 127.0.0.1 -p 42450 -i 0 -P 4 --bidir -t 3 -J
ss -ntmH '( sport = :42450 or dport = :42450 )'
```

Automate the snapshot timing described above, retaining the `skmem`
fields in bytes until the per-snapshot totals are divided by 1,048,576.
Repeat in the order 4, 8, 16 three times, incrementing the port after
each profile and using `-t 6` at 16. The standard timing suite runs
independently of this profiling step.

The system used Linux 6.18.58.1 on WSL2, Ryzen 9 5900X, CUBIC and
100 clock ticks per second. Network TCP tests used 128 KiB blocks.
The Blood 0.0.22 static musl build of BloodyiPerf 0.7.0 had SHA-256
`8671cd13738faa28e6add9c661587aff939d6a78929af804e5c0240142cd0992`.
