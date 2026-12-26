# BloodyiPerf stream scaling on WSL2 · 24 December 2026

**BloodyiPerf 0.4.0 reached 327.41 Gbit/s forward and 419.39 Gbit/s combined
at 16 streams per direction.** Going from 8 to 16 streams increased forward
throughput by 44.2% and duplex throughput by 22.8%. At 16 each way the
guest was 99.84% busy. These are IPv4 loopback measurements on one Ryzen 9
5900X guest with 24 logical CPUs. No physical link or storage device was
benchmarked directly.

[All medians](comparison.csv) · [New runs](runs.csv) · [Socket comparison](socket-comparison.csv) ·
[Raw captures](raw/) · [Ordinary sends](control/) · [Default pool](default-pool/) ·
[Benchmark index and provenance](../README.md)

## TCP throughput

Gbit/s of payload received. Duplex entries sum both directions **within
each run** before taking the median. Each row gives the number of streams
per direction. Missing iperf3 measurements are marked with a dash.

| Streams per direction | iperf3 3.22.2 | BloodyiPerf 0.2.0 | BloodyiPerf 0.3.0 | BloodyiPerf 0.4.0 |
| --- | ---: | ---: | ---: | ---: |
| TCP × 1 forward | 30.21 | 30.82 | 37.43 | 40.04 |
| TCP × 4 forward | 86.10 | 95.20 | 138.36 | 143.95 |
| TCP × 8 forward | — | 141.77 | 220.93 | 227.02 |
| TCP × 16 forward | — | 255.69 | 333.64 | 327.41 |
| TCP × 4 each way | 127.99 | 148.10 | 222.34 | 236.09 |
| TCP × 8 each way | — | 254.34 | 353.54 | 341.55 |
| TCP × 16 each way | — | 273.52 | 427.22 | 419.39 |

Compared with 0.3.0, 0.4.0 was 2.8% faster for eight forward streams,
1.9% slower for sixteen forward, 3.4% slower for eight each way and
1.8% slower for sixteen each way. At sixteen each way, the median
retransmission count fell from 37 to 14. Three runs per workload give
limited evidence for small differences on this shared guest.

Only BloodyiPerf ran for this report. The [iperf3 reference](../2026-12-24/summary.csv)
was reused unchanged. The 1- and 4-stream numbers for BloodyiPerf 0.2.0
and 0.3.0 come from the earlier reports. The new 8- and 16-stream results
use the same verified binaries. All 0.4.0 network workloads in these
tables were rerun under the new name. The [prior 0.4.0 run](../2026-12-24-sockets/REPORT.md)
is preserved separately.

### Why the task pool matters

Each process needs 34 task slots at 16 streams in each direction. There
are 32 data sockets and two coordination slots. We set `BLOOD_THREADS=34`
on both endpoints throughout the main suite, including for the smaller
counts. This changes the concurrency limit in the Blood runtime. It does
not increase the number of available CPUs. We also tested 16 streams
with the variable unset in a separate control.

| 16 each way | Combined Gbit/s | CPU cores | Peak RSS, MiB | Retransmissions |
| --- | ---: | ---: | ---: | ---: |
| Automatic pool · event loop | 39.82 | 1.639 | 2.71 | 0 |
| 34 slots · automatic tuning | 419.39 | 23.916 | 7.84 | 14 |
| 34 slots · ordinary sends | 446.95 | 23.793 | 8.12 | 33 |

The highest 0.4.0 median at 16 each way came from ordinary sends, 6.6% above the
automatically tuned path. Its three rates were 416.35, 448.43 and 446.95 Gbit/s,
compared with 422.32, 419.39 and 419.01 Gbit/s for automatic tuning. The
ordinary-send median also had 33 retransmissions versus 14. At 8 each way,
automatic tuning was faster at 341.55 versus 277.25 Gbit/s.

On this machine the automatic 24-slot pool selects the event loop for
32 data sockets. That path uses ordinary sends and the default MSS.
The threaded path uses one worker per socket, `sendfile`, 2 KiB effective
MSS and up to 124 KiB per send for a cyclic 128 KiB block. The ordinary-send
control keeps the 34 slots and disables automatic socket tuning and
`sendfile` together. All receivers copied the payload normally.
See [how to reproduce the worker settings](../../README.md#running-8-and-16-streams)
for two-process and single-process examples.

## BloodyiPerf 0.4.0 resource use

CPU is the sum of client and server CPU in logical cores. Peak RSS is the
largest sampled sum of their resident sets within a run. TCP retransmissions
are the Linux sender totals after warm-up across all streams, shown in run
order. Efficiency is the median of the three per-run throughput-to-CPU ratios.

| Mode | Gbit/s | CPU cores | Peak RSS, MiB | Gbit/s per core | Retransmissions |
| --- | ---: | ---: | ---: | ---: | ---: |
| TCP × 1 forward | 40.04 | 1.517 | 2.54 | 26.35 | 0, 0, 0 |
| TCP × 4 forward | 143.95 | 6.203 | 3.05 | 23.21 | 1, 0, 0 |
| TCP × 8 forward | 227.02 | 11.900 | 3.79 | 19.08 | 0, 0, 0 |
| TCP × 16 forward | 327.41 | 20.024 | 5.14 | 16.34 | 23, 23, 31 |
| TCP × 4 each way | 236.09 | 11.991 | 3.76 | 19.71 | 0, 0, 0 |
| TCP × 8 each way | 341.55 | 20.174 | 5.14 | 16.95 | 120, 57, 48 |
| TCP × 16 each way | 419.39 | 23.916 | 7.84 | 17.53 | 40, 14, 8 |

The four-stream duplex tests reported zero retransmissions. Retransmissions
increased with more streams, especially at 8 each way. The three repeats
show variability, so the lower median count at 16 each way does not establish
that additional streams reliably reduce retransmissions.

## Duplex socket memory

Each entry is a median over three separate profiles, in MiB
across both endpoints. Each snapshot includes both ends of every TCP data
connection and the control connection. At 4, 8 and 16 streams per direction
the sample covers 18, 34 and 66 sockets respectively.

| Streams each way | BloodyiPerf | Mean receive | Peak receive | Mean send queue | Peak send queue |
| --- | ---: | ---: | ---: | ---: | ---: |
| 4 | 0.2.0 | 0.34 | 0.51 | 1.34 | 1.91 |
| 4 | 0.3.0 | 3.06 | 6.72 | 1.64 | 7.87 |
| 4 | 0.4.0 | 2.14 | 2.84 | 0.61 | 1.30 |
| 8 | 0.2.0 | 13.43 | 26.62 | 11.46 | 19.58 |
| 8 | 0.3.0 | 12.15 | 22.33 | 9.85 | 18.42 |
| 8 | 0.4.0 | 5.49 | 8.41 | 1.76 | 4.34 |
| 16 | 0.2.0 | 38.72 | 64.43 | 28.30 | 51.34 |
| 16 | 0.3.0 | 24.85 | 38.68 | 14.31 | 30.57 |
| 16 | 0.4.0 | 11.84 | 17.35 | 5.40 | 9.59 |

We summed Linux `ss -ntmH` receive allocation (`r`) and queued send memory
(`w`) on the test port. For each profile we sampled 32 times starting
about 450 ms after launch with 52 ms sleeps between snapshots. At 16
streams per direction we allowed six seconds for the profile. The first
three-second attempt ended before all snapshots could be collected at
full CPU load and was excluded. The 4- and 8-stream profiles ran for
three seconds. The timed throughput tests stayed at five measured seconds.
These [diagnostic samples](socket-samples.csv) are separate from the timed tests.
The 4-stream profiles for 0.2.0 and 0.3.0 come from the [previous profile](../2026-12-24-optimized/socket-samples.csv).
Kernel queue memory, buffer limits and process RSS are distinct measures.
No comparable socket data exists for iperf3.

## Paced UDP

The 200 Mbit/s combined target stays constant across counts. The rate per
stream is 100 Mbit/s divided by the stream count, with 1,200-byte payloads.
The table shows BloodyiPerf 0.4.0. Both directions are included.

| Streams each way | Mbit/s per stream | Combined Mbit/s | CPU cores | Peak RSS, MiB | Missing datagrams per run |
| --- | ---: | ---: | ---: | ---: | ---: |
| 2 | 50 | 199.998 | 0.517 | 2.07 | 3, 3, 3 |
| 8 | 12.5 | 200.036 | 0.222 | 2.08 | 0, 0, 0 |
| 16 | 6.25 | 200.096 | 0.167 | 2.07 | 0, 0, 0 |

The short tests have minor timing differences at the warm-up and
measurement boundaries. Reported missing datagrams use the difference
between sent and received counts over those intervals.

## Guest network and disk activity

The following medians are for the main BloodyiPerf 0.4.0 tests. The
loopback RX counter includes both directions and protocol overhead.
`eth0` and `sdd` counters include unrelated guest activity.

| Mode | Guest busy | lo RX, Gbit/s | eth0 RX / TX, Mbit/s | sdd read / write, MiB/s | sdd busy |
| --- | ---: | ---: | ---: | ---: | ---: |
| TCP × 1 forward | 6.43% | 39.892 | 2.038 / 0.099 | 0.000 / 0.008 | 0.00% |
| TCP × 4 forward | 26.31% | 144.617 | 2.699 / 0.130 | 0.003 / 0.034 | 0.09% |
| TCP × 8 forward | 50.14% | 227.940 | 1.845 / 0.246 | 0.001 / 0.264 | 0.00% |
| TCP × 16 forward | 84.64% | 328.230 | 1.674 / 0.099 | 0.003 / 0.321 | 0.09% |
| TCP × 4 each way | 50.82% | 236.226 | 2.314 / 0.111 | 0.000 / 0.031 | 0.00% |
| TCP × 8 each way | 84.95% | 342.289 | 1.571 / 0.092 | 0.003 / 0.054 | 0.09% |
| TCP × 16 each way | 99.84% | 420.435 | 1.200 / 0.097 | 0.000 / 0.139 | 0.00% |
| UDP × 2 each way | 2.34% | 0.205 | 1.637 / 0.083 | 0.003 / 0.020 | 0.00% |
| UDP × 8 each way | 1.17% | 0.205 | 1.516 / 0.088 | 0.000 / 0.023 | 0.09% |
| UDP × 16 each way | 0.82% | 0.205 | 2.126 / 0.174 | 0.000 / 0.387 | 0.09% |
| TCP to file | 0.46% | 0.040 | 0.937 / 0.171 | 0.001 / 4.810 | 2.87% |

The single reverse TCP file run delivered 40.022 Mbit/s and used a
30,081,024-byte sink including warm-up. We removed the sink after capture.
All network-only runs recorded zero interface drops and zero process
storage I/O in the sample windows.

## Method and reproduction

The benchmark machine ran Linux 6.18.58.1 on WSL2 with CUBIC, a 65,536-byte
loopback MTU and 100 clock ticks per second. The tester and resource
monitor are written in Blood 0.0.22. CLI version 0.4.0 retains the socket
behavior from the prior release. Every measured run used separate local
server and client processes with a one-second warm-up and five measured
seconds. Network workloads ran three times, sequentially. The monitor
sampled at 200 ms intervals and omitted startup and the final sample in
[its calculations](../../bench/summary.blood). The releases were measured
at different times on a shared host.

Run the [main suite](../../bench/run-streams.sh) from the repository root
using an unused output directory. Replace the interface and disk names
as needed. The script leaves the temporary file in the output directory.

```sh
make optimized monitor
sh bench/run-streams.sh results/repeat-streams eth0 sdd
```

- [Current build](summary.csv) covers 55 runs including the file test and
  the ordinary-send and default-pool controls.
- [Earlier builds](history-summary.csv) covers 48 new runs. With the same
  monitor and worker setting, [0.2.0](v2/) and [0.3.0](v3/) ran the same
  8- and 16-stream TCP forward, TCP duplex and UDP duplex cases. The
  [0.3.0 controls](v3-copy/) also ran each new TCP case with `--copy-tx`.
- The [combined comparison](comparison.csv) includes earlier results
  labeled by source directory. The [per-run export](runs.csv) includes
  each new capture prefix and its metrics. Run numbers indicate repeat
  order within each build and workload.
- Independent checks covered 3,090 resource snapshots, both endpoints of
  each stream, receiver rates, retransmissions, CPU ticks, peak RSS and
  device counters. All 72 archived iperf3 capture files matched their
  original checksums.

| Measured binary | SHA-256 |
| --- | --- |
| BloodyiPerf 0.2.0 | `2f813369eefe1f8cf8118416cafef5bb485b7b61feba3c95253628e7745d21a6` |
| BloodyiPerf 0.3.0 | `21ca22ea541b8bbbdf21cc2aa237947c11eaeb730418f1155e75f413f7023eb7` |
| BloodyiPerf 0.4.0 | `a515dc11213cd3c0fad83b9ccf1c19f6b45e14db3d5d7b68830830c4ae534877` |
