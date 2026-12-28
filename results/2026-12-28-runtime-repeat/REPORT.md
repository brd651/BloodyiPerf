# BloodyiPerf 2.2.0 on a quieter WSL2 guest

[Interactive dashboard](dashboard.html) · [Both 2.2.0 sessions](repeat.svg) · [Version comparison](comparison.svg) · [Trials](trials.csv) · [Medians](medians.csv) · [TCP data](tcp-comparison.csv)

**Throughput improved in all 13 bulk TCP workloads using the same binaries.**
Across the 39 bulk TCP trials, median CPU use outside the two endpoints
fell from an estimated 3.96 to 0.11 cores. Total sender retransmissions
fell from 54,501 to 17,639 (67.6%). Across the nine trials above 128
streams per direction, they fell from 42,044 to 8,251 (80.4%).

The repeat supports CPU contention as a major contributor to the
[first run](../2026-12-28-runtime/REPORT.md). At 128 streams each way
the median reached 440.09 Gbit/s, 0.45% below the saved 2.0.2 result.
At 256, 512 and 1,024 streams the medians were still about 8.5% lower.
The three passes varied enough that the comparison cannot establish
the cause of that remaining difference or isolate a Blood-runtime effect.

![Duplex TCP throughput and sender retransmissions in the first and repeat 2.2.0 sessions](repeat.svg)

## TCP measurements

Rates are median received Gbit/s. Duplex sums both receiver directions
within each trial. The two changes compare the repeat against the first
2.2.0 session and archived 2.0.2 respectively. The last three columns
show median retransmitted segments across senders per five-second trial.
Each metric has its own median.

| Workload | First | Repeat | vs first | 2.0.2 | vs 2.0.2 | First retransmits | Repeat retransmits | 2.0.2 retransmits |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Forward 1 | 36.05 | 38.59 | +7.1% | 41.27 | -6.5% | 3 | 11 | 0 |
| Forward 4 | 124.83 | 144.11 | +15.4% | 150.10 | -4.0% | 2 | 32 | 0 |
| Forward 8 | 217.79 | 244.49 | +12.3% | 257.14 | -4.9% | 0 | 95 | 0 |
| Forward 16 | 326.43 | 396.01 | +21.3% | 389.01 | +1.8% | 34 | 2 | 16.5 |
| Duplex 4 | 228.56 | 244.47 | +7.0% | 253.89 | -3.7% | 0 | 72 | 31 |
| Duplex 8 | 317.43 | 381.60 | +20.2% | 410.83 | -7.1% | 127 | 96 | 32 |
| Duplex 16 | 362.36 | 425.57 | +17.4% | 430.00 | -1.0% | 114 | 87 | 43 |
| Duplex 32 | 353.70 | 409.24 | +15.7% | 435.01 | -5.9% | 615 | 380 | 356.5 |
| Duplex 64 | 375.26 | 435.08 | +15.9% | 447.26 | -2.7% | 911 | 609 | 608.5 |
| Duplex 128 | 380.36 | 440.09 | +15.7% | 442.08 | -0.5% | 2,077 | 1,391 | 1,660 |
| Duplex 256 | 290.67 | 372.93 | +28.3% | 407.44 | -8.5% | 3,504 | 291 | 518.5 |
| Duplex 512 | 277.73 | 340.48 | +22.6% | 371.94 | -8.5% | 3,385 | 526 | 449.5 |
| Duplex 1,024 | 289.12 | 340.33 | +17.7% | 371.96 | -8.5% | 10,244 | 1,756 | 969 |

Retransmissions increased at 1, 4 and 8 forward streams and 4 duplex
streams. At 1,024 streams per direction the median fell by 82.9%, or
from 62,225 to 9,059 retransmissions per TiB sent after accounting for
traffic volume. The [archived 2.0.2 median](../2026-12-27-tcp-efficiency/tcp-medians.csv)
was 4,558 per TiB.

## How much did the three passes vary?

At 1,024 streams each way, median tester CPU use rose from 19.18 to 21.94
cores while the estimated median outside the tester fell from 4.51 to
0.16 cores. The final pass exceeded the saved 2.0.2 median at all three
high stream counts. These are the individual measurements for 1,024.

| Repeat pass | Received Gbit/s | Retransmissions | Endpoint cores | Other busy cores |
| --- | ---: | ---: | ---: | ---: |
| 1 | 340.33 | 1,756 | 21.94 | 0.16 |
| 2 | 319.37 | 3,580 | 21.89 | 0.14 |
| 3 | 379.82 | 689 | 21.97 | 0.12 |

The [CPU estimates](cpu-load.csv) subtract client and server CPU ticks
from busy guest ticks over the same sample window. The remainder includes
the monitor and kernel activity. Small negative values reflect accounting
and sample timing. The equivalent calculation for user and nice ticks
alone fell from 2.50 to 0.02 cores across bulk TCP trials. These counters
exclude activity on the Windows host outside WSL2.

The 39 trials recorded 15,374 DSACK duplicate segments, with no loopback
interface drops observed. [Guest TCP counters](guest-tcp.csv) show
26,478 loss probes and 27,519 retransmissions across the full session.
These counters include warm-up, connection setup and unrelated guest
traffic. They cannot assign a cause to each retransmission. All reported
sender counts retain duplicates.

## Workers, memory and archived comparisons

Bulk TCP used 128 KiB blocks and the memfd sendfile path. Worker counts
matched the first session, with up to 64 per endpoint through 128 streams
and 11 per endpoint sharing both directions above 128. The sum of sampled
socket memory peaks was 70.86, 126.16 and 255.89 MiB at 256, 512 and
1,024 streams respectively. Endpoint peaks can occur at different times.
At 1,024 the first session used 256.12 MiB of socket memory. Median peak
combined process RSS increased from 10.42 to 13.67 MiB.

Only 2.2.0 ran again. The comparison uses six saved trials per case for
2.0.2 and three for [iperf3 3.22.2](../2026-12-25-iperf3-comparison/trials.csv).
The repeat exceeded the iperf3 median in all seven common TCP workloads.
The original [Windows and interoperability checks](../2026-12-28-runtime/REPORT.md)
remain separate.

![TCP medians for the repeat and archived versions](comparison.svg)

## UDP, adapter and disk activity

| UDP duplex | Offered per direction | Received Mbit/s combined | CPU cores | Lost packets | Worst direction loss |
| --- | ---: | ---: | ---: | ---: | ---: |
| 16 streams | 100 Mbit/s | 200.07 | 0.20 | 0 | 0.000% |
| 128 streams | 100 Mbit/s | 200.02 | 0.20 | 0 | 0.000% |
| Paced, one stream | 1 Gbit/s | 1,999.77 | 1.82 | 44 | 0.008% |
| GSO + GRO, one stream | 1 Gbit/s | 1,999.86 | 0.43 | 52 | 0.010% |

All UDP cases used 1,200-byte datagrams. Both single-stream tests used
a 1 MiB window request and 250 µs pacing. The offload case recorded
medians of 48,080 GSO and 48,078 GRO batches.

The reverse synchronized file transfer at 40 Mbit/s wrote 4.77 MiB/s
through the tester. The guest disk recorded 4.87 MiB/s of writes and
1.04% busy time. Traffic stayed on IPv4 loopback. Guest eth0 and sdd
counters include all guest activity. No trial recorded a drop on eth0.
Loopback throughput does not measure physical NIC or link capacity.

## Method and reproduction

The [Linux tester and monitor hashes](build.sha256) matched the first
session before and after testing. The run took place on December 28, 2026
from 04:39:40 to 04:45:05 UTC on a WSL2 guest with 24 logical CPUs
on an AMD Ryzen 9 5900X. The [driver](../../bench/run-runtime.sh)
ran 17 workloads serially for three passes, then one file transfer.
Each trial had one second of warm-up followed by five measured seconds.
All 13,228 data sockets carried payload at both ends. Resource sampling
used 200 ms intervals, excluding warm-up and the final sample.

To repeat with the same binaries, run from the project root with an
unused output directory. Keep raw captures private because they can
contain connection identifiers.

```sh
sha256sum -c results/2026-12-28-runtime-repeat/build.sha256
sh bench/run-runtime.sh results/runtime-local eth0 sdd
```

To rebuild the saved dashboard without running any traffic, use a new
output filename.

```sh
cd results/2026-12-28-runtime-repeat
../../bloodyiperf --dashboard duplex.json,forward.json,load.json,iperf-comparison.json,workers.json,sockets.json,resources.json,udp.json --graph replay.html
```
