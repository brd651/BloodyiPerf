# BloodyiPerf 1.5.1 · TCP throughput and retransmissions

24 December 2026 · 24 logical CPUs · WSL2 · Linux 6.18.58.1 · Blood 0.0.22

[Open the dashboard](dashboard.html) · [Compare TCP versions](comparison.html) ·
[Resource graphs](benchmarks.html) · [Raw summary](resources/summary.csv) ·
[Dashboard JSON](dashboard.json) · [Build checksum](build.sha256)

**At 16 streams each way, median TCP throughput rose from 409.88 to
462.94 Gbit/s, and median retransmissions fell from 51 to 15.** All
seven default TCP workload medians exceeded the archived 1.5.0 and
0.7.0 rates. The nine duplex runs had 43 retransmits, down 92% from
538 in 1.5.0. Retransmitted data fell from 1,034 to 86 KiB.

The experiment found two effects. Waiting for larger batches cut
context switches at four and eight streams per direction. At sixteen,
more receive space reduced the number of times TCP advertised a closed
receive window. The same-build trials also show that much of the
historical throughput difference at sixteen was already present with
the prior queue settings. The [1.5.0 protections](../../HARDENING.md) stayed active throughout.

This was a local Linux loopback test. No older executable or iperf3 ran.
A physical interface and a second host can give very different results.

## Release measurements

| TCP streams | 0.7.0 Gbit/s | 1.5.0 Gbit/s | 1.5.1 Gbit/s | vs 1.5.0 | 1.5.0 retransmits | 1.5.1 retransmits |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Up 1 | 40.06 | 41.79 | 42.28 | +1.2% | 4 | 0 |
| Up 4 | 144.19 | 139.80 | 159.25 | +13.9% | 31 | 0 |
| Up 8 | 242.12 | 234.60 | 257.71 | +9.9% | 31 | 0 |
| Up 16 | 354.64 | 334.26 | 369.53 | +10.6% | 128 | 0 |
| Both 4 | 229.80 | 223.24 | 260.19 | +16.6% | 69 | 0 |
| Both 8 | 369.05 | 352.16 | 383.86 | +9.0% | 32 | 0 |
| Both 16 | 442.99 | 409.88 | 462.94 | +12.9% | 51 | 15 |

Up gives the number of forward streams. Both gives the number of streams
**in each direction**. These columns are medians of three runs. Each run
sums receiver rates and sender retransmissions across active directions
before taking the median. Only the 1.5.1 column uses new runs.

| TCP streams | 1.5.1 Gbit/s in run order | Retransmits in run order | Retransmitted KiB | DSACK duplicates | Out of order |
| --- | --- | --- | ---: | ---: | ---: |
| Up 1 | 43.07, 42.28, 41.64 | 0, 0, 0 | 0 | 0 | 0 |
| Up 4 | 166.30, 159.25, 153.99 | 0, 0, 0 | 0 | 0 | 0 |
| Up 8 | 270.21, 252.13, 257.71 | 0, 0, 0 | 0 | 0 | 0 |
| Up 16 | 371.87, 357.75, 369.53 | 0, 0, 0 | 0 | 0 | 0 |
| Both 4 | 260.47, 256.14, 260.19 | 0, 0, 0 | 0 | 0 | 0 |
| Both 8 | 383.86, 384.25, 382.97 | 0, 0, 0 | 0 | 0 | 31 |
| Both 16 | 463.45, 462.94, 459.96 | 10, 18, 15 | 86 | 43 | 0 |

The last three columns are totals over all three trials. Across all **21**
default TCP sessions, retransmissions fell from 1,129 to 43, retransmitted
data fell from 2,191 to 86 KiB and out-of-order segments fell from 9,894
to 31. Counts exclude the one-second warm-up. All remaining retransmits
were at 16 streams each way. At that load the guest was close to full CPU
utilization. These figures exclude the explicit send and task-pool controls.

## Why the numbers changed

### What the archives establish

The [0.7.0](../2026-12-24-queues/REPORT.md) and
[1.5.0](../2026-12-24-hardening/REPORT.md) raw files record the same
2,048-byte sender MSS, 124 KiB send requests, worker counts and socket
settings in the default parallel TCP tests. Both used the shared
in-memory payload and normal receive copies. In the nine duplex sessions
the number of out-of-order segments rose from 1,613 to 6,031.
1.5.0 sent 538 retransmissions and the senders saw 463 duplicate segment
reports (DSACK). At four streams each way alone, the receivers counted
4,543 out-of-order segments. A common retransmission was 31 segments,
or 62 KiB at this MSS.

These observations point to sensitivity to reordering and delays in
receiver progress. Duplicate reports are consistent with some retransmits
arriving after the original data. They cannot identify every cause, and
they are never subtracted from TCP retransmits. At eight streams each way,
the median count got worse between the archives even though the total
fell from 131 to 100. One earlier run had 129 retransmits.

The 1.5.0 protections do not add a rate or file budget operation to each
unpaced in-memory worker send. [File and rate checks](../../iperf/budget.blood)
run on the event loop for the modes that need them. The worker group
still joins before the coordinator takes the final byte snapshot.
The measured stop time is captured before the join. The archived data
cannot tell us which host conditions changed or attribute the slowdown to
a particular release.

### Changing only the receiving policy

[Paired measurements](paired.csv) · [Paired captures](paired.jsonl) ·
[Exploratory settings](exploration.csv)

Using a single instrumented 1.5.1 build, we alternated the old and new
receive settings for each stream count. Both endpoints used the same
build throughout. There were three trials per setting, one warm-up
second and three measured seconds. The run order reversed between pairs.
The test kept the MSS, send method, sender limits, payload, CPU pool and
all 1.5.0 protections fixed. Only the wake threshold and receive buffer
request varied. Temporary instrumentation let the harness select the
settings. The release binary has no such override.

| Streams each way | Wake / receive KiB | Gbit/s | Process CPU in cores | Voluntary switches/s | Retransmits | Out of order | Guest zero-window announcements |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 4 reference | 256 / 704 | 235.29 | 12.43 | 37,275 | 95 | 568 | 1 |
| 4 tuned | 768 / 2,048 | 265.31 | 11.80 | 19,796 | 0 | 0 | 0 |
| 8 reference | 512 / 1,536 | 373.48 | 20.24 | 48,394 | 0 | 29 | 7 |
| 8 tuned | 768 / 2,048 | 383.59 | 20.14 | 36,885 | 0 | 0 | 2 |
| 16 reference | 512 / 1,536 | 459.17 | 23.85 | 79,829 | 19 | 0 | 1,693 |
| 16 tuned | 512 / 3,072 | 460.31 | 23.76 | 79,220 | 16 | 0 | 934 |

Rates, CPU and switches are medians. The last three columns are totals.
The client and server thread switch counts and guest TCP counters cover
about 2.55 seconds inside each measured interval. The guest counters
include other connections. No TCP receive-queue drops, backlog drops or
timeouts were recorded during these samples. The 87 shorter exploratory
trials are separate. Their guest counters include startup and warm-up.

- **Four streams** had the clearest improvement. Fewer wake-ups coincided
  with 47% fewer voluntary context switches and 12.8% more throughput.
  All 95 reference retransmits occurred in one trial. That trial also had
  95 DSACK duplicates and the guest recorded 95 fast retransmits.
- **Eight streams** used 24% fewer voluntary switches and gained 2.7%
  throughput. The paired tests had no retransmits in either configuration.
- **Sixteen streams** used nearly all 24 logical CPUs. A larger receive
  buffer left room while readers waited to run. Guest zero-window
  announcements fell 45%. The paired rate changed by only 0.25%.
  Most of the improvement over the saved 1.5.0 rate was already present
  with the reference settings. Scheduling and other differences between
  sessions remain plausible contributors. The small retransmit difference
  in these pairs is inconclusive.

The [new code](../../iperf/workers.blood) counts the actual number of
data sockets on an endpoint. Up to 16 sockets it requests a 768 KiB
wake threshold and 2 MiB receive buffer. Above 16, it keeps the 512 KiB
threshold and requests 3 MiB. These apply only to eligible unpaced bulk
tests on verified Linux loopback sockets. The [socket checks](../../iperf/socket.blood),
sender limits, external network paths, explicit overrides and [controlled
buffer tests](buffers.html) are unchanged. No system TCP settings changed.

## Kernel socket memory

[New socket samples](socket-samples.csv) · [Earlier socket samples](../2026-12-24-queues/socket-samples.csv)

| Streams each way | 0.7.0 mean MiB | 1.5.1 mean MiB | 0.7.0 peak MiB | 1.5.1 peak MiB | 1.5.1 mean RX MiB | 1.5.1 mean queued TX MiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 4 | 2.35 | 4.37 | 3.08 | 5.87 | 3.80 | 0.56 |
| 8 | 9.92 | 12.00 | 15.91 | 19.75 | 9.67 | 2.33 |
| 16 | 25.95 | 24.58 | 39.83 | 41.75 | 16.78 | 7.80 |

At four and eight streams each way, the typical queue footprint was
about 2 MiB higher than the archived 0.7.0 profiles. At sixteen, that
figure fell from 25.95 to 24.58 MiB, while the median peak rose from
39.83 to 41.75 MiB. Higher receive limits can consume more kernel memory.
The 1.5.1 peak combined **process** RSS medians at 4, 8 and 16 streams
were 5.31, 6.68 and 9.43 MiB, close to the 1.5.0 figures of 5.36, 6.70
and 9.45 MiB.

These nine extra 1.5.1 profiles ran separately from the release benchmarks
to avoid sampler contention. They follow the 0.7.0 procedure. For each
count, three duplex runs used 32 snapshots of `ss -ntmH` filtered by the
test port. Each started sampling after 450 ms and slept 52 ms between
samples. The tests used three seconds for four and eight streams and six
seconds for sixteen. Each snapshot sums receive allocation (`r`) and
queued send memory (`w`) across the two endpoints, including the control
connection. Means and simultaneous peaks are medians across runs. This
measures part of kernel socket memory separately from process RSS. The
1.5.0 archive has no matching `ss` profiles. Its stream optimizer used a
different sampling method.

## Process resources and controls

| Streams | Median Gbit/s | Range Gbit/s | CPU | Peak RSS MiB | Retransmits | Copy TX Gbit/s |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Up 1 | 42.28 | 41.64–43.07 | 146.1% | 4.11 | 0 | 36.25 |
| Up 4 | 159.25 | 153.99–166.30 | 614.3% | 4.65 | 0 | 110.87 |
| Up 8 | 257.71 | 252.13–270.21 | 1178.7% | 5.36 | 0 | 148.93 |
| Up 16 | 369.53 | 357.75–371.87 | 2017.2% | 6.69 | 0 | 273.78 |
| Both 4 | 260.19 | 256.14–260.47 | 1179.1% | 5.31 | 0 | 145.98 |
| Both 8 | 383.86 | 382.97–384.25 | 2020.0% | 6.68 | 0 | 269.78 |
| Both 16 | 462.94 | 459.96–463.45 | 2378.2% | 9.43 | 15 | 443.69 |

Up counts forward streams. Both counts streams **per direction**. Each
column reports its own median across three sessions. The range covers all
three default rates. Copy TX repeats each workload on the same executable
with ordinary sends. With 16 streams each way the fixed 34-thread pool
reached 462.15 Gbit/s compared with 462.94 Gbit/s for automatic sizing.
Copy TX reached 443.69 Gbit/s versus the saved 327.94 Gbit/s in 1.5.0.
That control bypasses the new queue policy. Its large change is another
reason to avoid crediting the full cross-version difference to this fix.

## Paced transfers

| Workload | Received Mbit/s | CPU | Peak RSS MiB | Higher directional loss |
| --- | ---: | ---: | ---: | ---: |
| UDP 2 | 199.996 | 46.09% | 3.64 | 0.0038% |
| UDP 8 | 200.033 | 19.13% | 3.65 | 0.0000% |
| UDP 16 | 200.079 | 16.09% | 3.66 | 0.0000% |
| File | 40.037 | 1.30% | 3.77 | — |

UDP used 1,200-byte payloads with a total target of 100 Mbit/s each way.
The table gives the median of the higher loss estimate in each run. This
ordinary throughput mode estimates loss from byte counts. The separate SLA
and packet-rate tests use the new sequence tracker.

The single reverse TCP transfer targeted 40 Mbit/s with 64 KiB blocks
and synchronized writes. The process counters showed **4.769 MiB/s** of writes.
The file transfer recorded two TCP retransmissions.

## Guest resources

| Workload | Guest CPU | Loopback RX Gbit/s | eth0 RX / TX Mbit/s | sdd read / write MiB/s | Disk busy |
| --- | ---: | ---: | ---: | ---: | ---: |
| Up 1 | 6.84% | 41.842 | 0.156 / 0.113 | 0.000 / 0.178 | 0.09% |
| Up 4 | 26.22% | 160.366 | 0.160 / 0.063 | 0.000 / 0.150 | 0.17% |
| Up 8 | 50.58% | 257.812 | 0.187 / 0.124 | 0.003 / 0.531 | 0.09% |
| Up 16 | 84.91% | 370.371 | 0.086 / 0.041 | 0.000 / 0.099 | 0.09% |
| Both 4 | 50.05% | 260.173 | 0.124 / 0.071 | 0.000 / 0.207 | 0.09% |
| Both 8 | 85.36% | 384.415 | 0.493 / 0.103 | 0.000 / 0.228 | 0.09% |
| Both 16 | 99.76% | 464.416 | 0.197 / 0.105 | 0.000 / 0.017 | 0.00% |
| UDP 2 | 2.08% | 0.205 | 0.113 / 0.062 | 0.000 / 0.621 | 0.17% |
| UDP 8 | 0.98% | 0.205 | 0.129 / 0.069 | 0.000 / 0.384 | 0.00% |
| UDP 16 | 0.90% | 0.205 | 0.111 / 0.100 | 0.000 / 0.247 | 0.17% |
| File | 0.82% | 0.040 | 0.185 / 0.091 | 0.000 / 5.114 | 4.17% |

## Diagnostic reports

The [dashboard](dashboard.html) combines these 21 diagnostics with
[the release benchmarks](benchmarks.html) and the [historical comparison](comparison.html).
Use the metric selector to view retransmitted KiB, out-of-order segments
or DSACK duplicates. Select a total or a specific run to see variation
that a median can hide. The [tuning](../../TUNING.md) and [diagnostic](../../DIAGNOSTICS.md)
guides explain how to interpret individual tests. The short optimizer sweep
runs in one process, so its recommendations can differ from the five-second
two-process benchmarks.

| Interactive report | Data | Observation |
| --- | --- | --- |
| [Stream optimizer](streams.html) | [JSON](streams.json) | The one-second sweep peaked at 496.21 Gbit/s with 32 streams each way. The optimizer selected 22 streams at 471.59 Gbit/s, or 95.04% of peak, for the lowest qualifying CPU use. |
| [TCP timeline](timeline.html) | [JSON](timeline.json) | Four streams each way reported no retransmissions in 40 intervals per direction. Peak mean smoothed RTT was 0.036 ms up and 0.124 ms down. |
| [Buffer optimizer](buffers.html) | [JSON](buffers.json) | IPv6 auto delivered 31.66 Gbit/s. All eight trials used the same send method with no automatic receive threshold or chunk override. |
| [UDP sequence](sequence.html) | [JSON](sequence.json) | All 125,000 upload and 125,036 download packets arrived. No duplicates or reordering were observed. |
| [Congestion control](congestion.html) | [JSON](congestion.json) | Reno reached 34.90 Gbit/s and CUBIC reached 34.96 Gbit/s. The kernel did not offer BBR. |
| [Packet rate](pps.html) | [JSON](pps.json) | Confirmed 100,000 packets/s at 256 payload bytes with a 1% loss threshold. |
| [Duplex penalty](duplex.html) | [JSON](duplex.json) | Under simultaneous load the upload retained 83.92% and the download retained 81.39% of the isolated rates. |
| [Dual stack](dual-stack.html) | [JSON](dual-stack.json) | IPv4 and IPv6 both completed the UDP duplex test. |
| [RTT deadlines](deadlines.html) | [JSON](deadlines.json) | 30 of 80 loaded probes met the 0.1 ms deadline. All replies arrived. |
| [SLA](sla.html) | [JSON](sla.json) | All nine checks passed. IPv6 duplex UDP had zero measured loss. Loaded probe p95 was 0.149 ms. |
| [MTU](mtu.html) | [JSON](mtu.json) | Both directions reached the IPv4 loopback test ceiling of 65,535 IP bytes. |
| [Soak](soak.html) | [JSON](soak.json) | All three two-second windows completed with zero missing loaded probes. |
| [History](history.html) | [JSON](history.json) | The second and third eight-stream TCP rates were 6.69% and 4.63% below the first, inside the 10% threshold. |
| [Microburst](microburst.html) | [JSON](microburst.json) | No loss was measured for seven burst sizes between 1 and 256 writes at a target of 50 Mbit/s. |
| [Fairness](fairness.html) | [JSON](fairness.json) | Jain’s fairness index reached 0.999 on upload and 0.996 on download across four streams each way. |
| [QoS](qos.html) | [JSON](qos.json) | Both directions preserved DSCP 0, 34 and 46 on the first packet of each class. |
| [Profiles](profiles.html) | [JSON](profiles.json) | All five synthetic profiles completed, covering voice, video, gaming, streaming and file traffic. |
| [One-way delay](one-way.html) | [JSON](one-way.json) | The 120 directional samples used a shared host clock. All echoes arrived. |
| [Failover](failover.html) | [JSON](failover.json) | During a 1.45 s receiver pause, nine probes missed the one-second deadline. The session survived and three replies confirmed recovery. |
| [Connections](connections.html) | [JSON](connections.json) | All 50 connections succeeded. Median TCP connection time was 0.059 ms and p95 was 0.077 ms. |
| [Mesh](mesh.html) | [JSON](mesh.json) | Three local agents tested all six directed UDP paths individually at a 12 Mbit/s target. |

## Verification and reproduction

All 80 native tester tests and four monitor tests passed. The
[hardening tests](../../iperf/hardening_tests.blood) cover all nine fixes.
Separate-process checks exercised IPv4 and IPv6, live TCP reports, receiver
file budgets and a deliberately failed UDP SLA. The latter returned code 1
and saved the graph and JSON. None of these controls enters the TCP totals. The diagnostic harness was
interrupted during traffic profiles. We kept its 16 completed diagnostic
reports and resumed the five remaining cases on the same release binary.

All 55 resource summaries were checked independently against the raw
samples. The TCP comparison was checked against all 63 current and archived
session files, including 378 values and the new per-socket queue requests.
The reader rejected partial socket lists, missing duplicate counters,
inconsistent retransmit totals, mismatched window settings and mixed
versions within a run directory. All 23 tabs and their standalone charts
were checked offline in Chromium at widths from 320 to 1,280 pixels.

[Release binary checksum](build.sha256) · [Raw default runs](resources/raw/) ·
[Copy TX runs](resources/control/) · [Manual pool runs](resources/manual-pool/)

The resource suite ran 55 sessions with separate client and server
processes on IPv4 loopback using the [scaling script](../../bench/run-streams.sh).
Each measured five seconds after one warm-up second. Default TCP used
128 KiB application blocks and automatic pool sizing. Copy TX used
`--copy-tx`, which also disables automatic loopback tuning. The manual
pool comparison sets `BLOOD_THREADS=34` on both endpoints of the same build.
The [sampler](../../bench/main.blood) collected readings every 200 ms.
Resource deltas omit warm-up and the last sample, leaving about 4.6 seconds.
CPU use sums both processes, with 100% per logical CPU. Peak RSS is the
largest simultaneous sum. Guest CPU covers all CPUs. The NIC and disk
readings include unrelated guest activity. The synchronized file payload
was written to ext4 on the monitored device and excluded from this archive.

Use fresh directories on the disk under test and change the guest
interface and disk names as needed. The optional final directories tell
the [dashboard script](../../bench/run-diagnostics.sh) to compare saved
results. The [comparison reader](../../bench/compare.blood) reads files
without launching any historical build.

```sh
make check
BLOOD_NO_VERDICT_CACHE=1 make test
make build monitor
sh bench/run-streams.sh results/repeat-streams eth0 sdd
sh bench/run-diagnostics.sh results/repeat-dashboard results/repeat-streams \
  results/2026-12-24-queues results/2026-12-24-hardening/resources
```

The [benchmark index](../README.md) includes all previous reports.
