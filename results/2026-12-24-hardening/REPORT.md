# BloodyiPerf 1.5.0 · review fixes and benchmark results

24 December 2026 · WSL2 · Linux 6.18.58.1 · 24 logical CPUs · Blood 0.0.22

[Interactive dashboard](dashboard.html) · [All charts as JSON](dashboard.json) ·
[Resource CSV](resources/summary.csv) · [Executable checksum](build.sha256) ·
[All nine fixes](../../HARDENING.md)

**Duplex TCP reached a median 409.88 Gbit/s at 16 streams each way.**
Median combined process CPU use was equivalent to 23.65 logical CPUs.
Guest CPU reached 99.17% and median peak combined RSS was
9.45 MiB. The test ran over loopback. These rates describe this guest's
local networking and CPU capacity.

At 4, 8 and 16 streams per direction, the duplex medians were 2.9%, 4.6%
and 7.5% lower than the [saved 0.7.0 scaling results](../2026-12-24-queues/REPORT.md).
Median retransmit counts rose from 2, 2 and 16 to 69, 32 and 51 respectively.
The earlier release is the last archived run of this scaling suite.
Three trials taken at different times cannot isolate the cause of these
changes. All new measurements used the same 1.5.0 executable. Earlier
versions and iperf3 were left untouched.

## TCP throughput and process resources

| Streams | Median Gbit/s | Range Gbit/s | CPU | Peak RSS MiB | Retransmits | Copy TX Gbit/s |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Up 1 | 41.79 | 41.00–42.47 | 157.6% | 4.12 | 4 | 34.31 |
| Up 4 | 139.80 | 134.10–142.65 | 637.2% | 4.64 | 31 | 106.50 |
| Up 8 | 234.60 | 233.37–237.40 | 1188.8% | 5.33 | 31 | 152.99 |
| Up 16 | 334.26 | 318.36–345.31 | 2000.9% | 6.71 | 128 | 251.61 |
| Both 4 | 223.24 | 215.96–226.56 | 1238.9% | 5.36 | 69 | 149.34 |
| Both 8 | 352.16 | 350.31–361.09 | 2017.7% | 6.70 | 32 | 255.43 |
| Both 16 | 409.88 | 392.44–433.62 | 2364.8% | 9.45 | 51 | 327.94 |

Up counts forward streams. Both counts streams **per direction**. Each
column reports its own median across three sessions. The range covers all
three default rates. Copy TX repeats each workload on the same executable
with ordinary sends. With 16 streams each way the fixed 34-thread pool
reached 406.37 Gbit/s compared with 409.88 Gbit/s for automatic sizing.

## Paced transfers

| Workload | Received Mbit/s | CPU | Peak RSS MiB | Higher directional loss |
| --- | ---: | ---: | ---: | ---: |
| UDP 2 | 199.994 | 49.56% | 3.64 | 0.0038% |
| UDP 8 | 200.034 | 21.30% | 3.64 | 0.0000% |
| UDP 16 | 200.083 | 16.96% | 3.65 | 0.0000% |
| File | 40.022 | 1.52% | 3.77 | — |

UDP used 1,200-byte payloads with a total target of 100 Mbit/s each way.
The table gives the median of the higher loss estimate in each run. This
ordinary throughput mode estimates loss from byte counts. The separate SLA
and packet-rate tests use the new sequence tracker.

The single reverse TCP transfer targeted 40 Mbit/s with 64 KiB blocks
and synchronized writes. The process counters showed **4.769 MiB/s** of writes.
An initial file capture used a memory-backed temporary directory. It was
excluded and repeated on the monitored ext4 volume. The 55 published runs
include the disk-backed case once.

## Guest resources

| Workload | Guest CPU | Loopback RX Gbit/s | eth0 RX / TX Mbit/s | sdd read / write MiB/s | Disk busy |
| --- | ---: | ---: | ---: | ---: | ---: |
| Up 1 | 6.66% | 41.557 | 0.462 / 0.042 | 0.000 / 0.159 | 0.09% |
| Up 4 | 26.75% | 140.056 | 0.391 / 0.036 | 0.010 / 0.150 | 0.17% |
| Up 8 | 50.38% | 236.189 | 0.501 / 0.095 | 0.003 / 0.148 | 0.26% |
| Up 16 | 84.27% | 335.232 | 0.469 / 0.081 | 0.003 / 0.129 | 0.09% |
| Both 4 | 52.67% | 224.393 | 0.044 / 0.038 | 0.022 / 1.867 | 0.61% |
| Both 8 | 85.31% | 352.850 | 0.433 / 0.052 | 0.011 / 0.302 | 0.26% |
| Both 16 | 99.17% | 410.693 | 0.459 / 0.085 | 0.278 / 0.672 | 0.70% |
| UDP 2 | 3.79% | 0.205 | 2.530 / 0.316 | 0.104 / 2.358 | 0.17% |
| UDP 8 | 1.12% | 0.205 | 0.466 / 0.090 | 1.218 / 0.200 | 0.87% |
| UDP 16 | 1.21% | 0.205 | 0.538 / 0.096 | 0.091 / 0.324 | 0.26% |
| File | 0.64% | 0.040 | 0.272 / 1.473 | 0.000 / 6.120 | 2.00% |

Only loopback carried the workload. The virtual NIC and block device
counters include unrelated activity across the guest. RSS adds the client
and server readings at each sample before finding the peak. The
[stream](streams.html) and [buffer](buffers.html) charts show separate
kernel socket memory estimates. Their endpoint maxima can occur at
different times.

## Interactive reports

The dashboard opens on the resource measurements. Use the metric selector
to compare CPU, peak RSS, retransmissions, interface counters or disk activity.
The other tabs cover [tuning](../../TUNING.md) and [network diagnostics](../../DIAGNOSTICS.md).
The stream sweep uses one short trial per setting in a single process,
so use the repeated two-process measurements above for scaling comparisons.

| Chart | Data | Observation |
| --- | --- | --- |
| [Benchmarks](benchmarks.html) | [JSON](benchmarks.json) | 19 workloads. Automatic sizing reached 409.88 Gbit/s with 16 streams each way. |
| [Stream optimizer](streams.html) | [JSON](streams.json) | 31 streams each way reached 471.77 Gbit/s in the one-second sweep of 1–32 streams. |
| [TCP timeline](timeline.html) | [JSON](timeline.json) | Four streams each way. The 40 intervals recorded 35 upload and 36 download retransmits. |
| [Buffer optimizer](buffers.html) | [JSON](buffers.json) | IPv6 auto reached 31.40 Gbit/s. All eight cases used ordinary sends, with no custom wake threshold or chunk override. The observed sender MSS ranged from 60,928 to 65,464 bytes. |
| [UDP sequence](sequence.html) | [JSON](sequence.json) | After the drain, 46 of 125,000 upload packets and 20 of 125,063 download packets were missing. No duplicates or reordering were observed. |
| [Congestion control](congestion.html) | [JSON](congestion.json) | Reno reached 23.48 Gbit/s and CUBIC reached 21.69 Gbit/s. The kernel did not offer BBR. |
| [Packet rate](pps.html) | [JSON](pps.json) | Confirmed 86,718 packets/s at 256 payload bytes with a 1% loss limit. |
| [Duplex penalty](duplex.html) | [JSON](duplex.json) | Concurrent upload retained 87.26% and download 85.83% of their isolated rates. |
| [Dual stack](dual-stack.html) | [JSON](dual-stack.json) | Both IPv4 and IPv6 completed the duplex UDP test. |
| [RTT deadlines](deadlines.html) | [JSON](deadlines.json) | 11 of 80 loaded probes met the 0.1 ms deadline. All 80 replies arrived. |
| [SLA](sla.html) | [JSON](sla.json) | All nine checks passed. IPv6 UDP had zero measured data loss in both directions and a loaded probe p95 of 0.123 ms. |
| [MTU](mtu.html) | [JSON](mtu.json) | Both directions reached the 65,535-byte IPv4 test ceiling on loopback. |
| [Soak](soak.html) | [JSON](soak.json) | All three two-second windows completed with no missed loaded probes. |
| [History](history.html) | [JSON](history.json) | Compared the three forward TCP runs at eight streams. The second and third rates were 1.72% and 0.53% above the first. |
| [Microburst](microburst.html) | [JSON](microburst.json) | No loss was measured over seven burst sizes from 1 to 256 writes at a 50 Mbit/s target. |
| [Fairness](fairness.html) | [JSON](fairness.json) | The four-stream Jain indices were 0.999 on upload and 0.998 on download. |
| [QoS](qos.html) | [JSON](qos.json) | The first packet of each class retained DSCP 0, 34 or 46 in both directions. |
| [Profiles](profiles.html) | [JSON](profiles.json) | Five synthetic workloads covered voice, video, gaming, streaming and file transfer. |
| [One-way delay](one-way.html) | [JSON](one-way.json) | 120 directional samples used the same host clock. All echoes arrived. |
| [Failover](failover.html) | [JSON](failover.json) | The receiver paused for 1.45 s. Nine probes missed their deadline. Three replies confirmed recovery and the session survived. |
| [Connections](connections.html) | [JSON](connections.json) | All 50 TCP connections succeeded. Median connect time was 0.063 ms and p95 was 0.096 ms. |
| [Mesh](mesh.html) | [JSON](mesh.json) | Three loopback agents measured all six directed UDP paths separately with a 12 Mbit/s target. |

In the stream sweep, 21 streams also qualified at 95.19% of peak.
That trial used 98,140 KiB of sampled socket memory compared with
145,296 KiB at 31 streams. The optimizer chose 31 because it had the
lower CPU reading, 2,372.5% versus 2,379.1%. The difference is small
for a one-second sample. Repeat the sweep on the intended path before
choosing a stream count.

## Verification

All 80 tester tests and three monitor tests passed with the native engine.
The [regression suite](../../iperf/hardening_tests.blood) covers the nine
review findings. A separate server transfer stopped at its 8,192-byte
file budget. A deliberately missed 100 Mbit/s SLA returned exit code 1
and saved both JSON and HTML. These negative checks are outside the
published benchmark runs.

The 55 resource summaries matched an independent calculation from
the raw samples. The dashboard medians matched the run data, including
the sums of both TCP directions. All 22 reports were checked in Chromium
at widths from 320 to 1,280 pixels, individually and inside the dashboard.

## Reproduce

From the project root, use fresh directories on the disk you want to measure.
Replace `eth0` and `sdd` with the appropriate guest devices. The [scaling
script](../../bench/run-streams.sh) writes a roughly 30 MB file. The
[diagnostic script](../../bench/run-diagnostics.sh) pauses its own receiver
during the failover test and starts three loopback agents for mesh testing.

```sh
make check
BLOOD_NO_VERDICT_CACHE=1 make test
make build monitor
sh bench/run-streams.sh results/repeat-streams eth0 sdd
sh bench/run-diagnostics.sh results/repeat-dashboard results/repeat-streams
```

The [monitor](../../bench/main.blood) samples every 200 ms. Each run
has one warm-up second and five measured seconds. The resource summary
drops the warm-up and the last sample to avoid shutdown, leaving about
4.6 seconds between the first and last retained samples. Process CPU
counts 100% per logical CPU. Guest CPU uses 100% for the entire guest.
TCP uses 128 KiB payloads in the scaling suite. Rates add simultaneous
receiver directions within each session. Retransmits add the sender
counts. The [report generator](../../bench/report.blood) then computes
each metric's median.

Each CSV row identifies a sample file, client JSON and server log in the
[default](resources/raw/), [copy](resources/control/) or [fixed pool](resources/manual-pool/)
directory. The published measurements omit the file payload. The
[benchmark index](../README.md) lists earlier runs.
