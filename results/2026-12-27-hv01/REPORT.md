# BloodyiPerf 2.0.2 on HV01 and WSL2

[Compare the guests](comparison.html) · [Full dashboard](dashboard.html) · [Differences by workload](comparison.csv) · [WSL2 reference](../2026-12-27-tcp-efficiency/REPORT.md)

**HV01 delivered 6.4–28.6% more duplex TCP throughput across the nine
stream counts. Both guests were close to their CPU limits at 16–128
streams.** The two processes used 23.99 of 24 vCPUs on HV01 and
23.65–23.73 logical CPUs on WSL2. Changing the environment raised the
throughput plateau. The results do not isolate WSL2 as the cause.

At 128 streams each way, HV01 reached **510.64 Gbit/s** versus
**442.08 Gbit/s** on WSL2. Retransmissions rose from 1,660 to 4,617,
or 142% more per TiB sent. At 32 and 64 streams, both throughput and
retransmissions improved. Above 128 streams, HV01 used 7.3–10.4% more
sampled socket memory.

**The run stopped at 120 of 133 trials** to limit load on the shared
host. This includes the entire 94-trial suite and two complete repeat
passes. Every bulk TCP case has five HV01 measurements and six archived
WSL2 measurements. No incomplete trial enters the comparison.

![Duplex throughput, CPU, retransmissions and kernel socket memory for both 24-CPU guests](comparison.svg)

## TCP

Rates are medians from five HV01 and six WSL2 trials with 128 KiB blocks. **Duplex**
adds both directions. **Forward** is client to server. Retries count
TCP retransmissions. The last two columns adjust for how much data was
sent. [Per-trial diagnostics](tcp-diagnostics.csv) retain the sender
counters, segment size and worker settings.

| TCP | WSL2 Gbit/s | HV01 Gbit/s | Rate change | WSL2 retries | HV01 retries | WSL2 retries/TiB | HV01 retries/TiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Duplex 4 | 253.89 | 326.38 | +28.6% | 31 | 24 | 213.0 | 130.7 |
| Duplex 8 | 410.83 | 449.99 | +9.5% | 32 | 10 | 136.5 | 38.1 |
| Duplex 16 | 430.00 | 498.74 | +16.0% | 43 | 65 | 177.1 | 234.0 |
| Duplex 32 | 435.01 | 488.65 | +12.3% | 356.5 | 39 | 1,431.8 | 139.4 |
| Duplex 64 | 447.26 | 491.86 | +10.0% | 608.5 | 355 | 2,426.3 | 1,301.7 |
| Duplex 128 | 442.08 | 510.64 | +15.5% | 1,660 | 4,617 | 6,531.9 | 15,784.7 |
| Duplex 256 | 407.44 | 451.73 | +10.9% | 518.5 | 253 | 2,248.3 | 967.0 |
| Duplex 512 | 371.94 | 395.60 | +6.4% | 449.5 | 528 | 2,114.2 | 2,371.6 |
| Duplex 1024 | 371.96 | 409.60 | +10.1% | 969 | 1,497 | 4,558.0 | 6,289.3 |
| Forward 1 | 41.27 | 58.03 | +40.6% | 0 | 2 | 0.0 | 70.1 |
| Forward 4 | 150.10 | 178.15 | +18.7% | 0 | 98 | 0.0 | 967.5 |
| Forward 8 | 257.14 | 305.41 | +18.8% | 0 | 26 | 0.0 | 149.6 |
| Forward 16 | 389.01 | 400.34 | +2.9% | 16.5 | 3 | 75.0 | 13.1 |

### CPU and memory

RSS and socket memory use MiB. A dash indicates that the test did not
sample socket memory. To see values for the main suite and repeat separately, open
**TCP repeat by guest** in the [comparison](comparison.html).

| TCP | WSL2 cores | HV01 cores | WSL2 Gbit/s/core | HV01 Gbit/s/core | WSL2 RSS | HV01 RSS | WSL2 sockets | HV01 sockets |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Duplex 4 | 11.72 | 13.79 | 21.81 | 23.96 | 8.02 | 7.98 | — | — |
| Duplex 8 | 20.08 | 21.34 | 20.40 | 21.09 | 9.42 | 9.42 | — | — |
| Duplex 16 | 23.69 | 23.99 | 18.17 | 20.78 | 12.31 | 12.30 | — | — |
| Duplex 32 | 23.73 | 23.99 | 18.47 | 20.37 | 18.07 | 18.05 | — | — |
| Duplex 64 | 23.68 | 23.99 | 18.82 | 20.52 | 18.23 | 18.20 | — | — |
| Duplex 128 | 23.65 | 23.99 | 18.79 | 21.29 | 18.48 | 18.48 | — | — |
| Duplex 256 | 21.59 | 22.01 | 18.87 | 20.52 | 10.30 | 10.28 | 70.74 | 75.93 |
| Duplex 512 | 21.85 | 22.02 | 17.11 | 17.98 | 10.55 | 10.53 | 127.15 | 140.34 |
| Duplex 1024 | 21.94 | 22.04 | 16.97 | 18.58 | 11.56 | 11.56 | 250.35 | 270.73 |
| Forward 1 | 1.55 | 1.88 | 26.64 | 30.83 | 6.72 | 6.72 | — | — |
| Forward 4 | 5.92 | 6.92 | 25.44 | 26.10 | 7.28 | 7.27 | — | — |
| Forward 8 | 11.55 | 13.42 | 21.97 | 22.86 | 8.01 | 7.98 | — | — |
| Forward 16 | 20.02 | 20.68 | 19.53 | 19.11 | 9.43 | 9.41 | — | — |

<details>
<summary>Trial ranges, retransmitted bytes and duplicate acknowledgments</summary>

| TCP | WSL2 Gbit/s range | HV01 Gbit/s range | WSL2 bytes resent | HV01 bytes resent | WSL2 DSACKs | HV01 DSACKs |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Duplex 4 | 246.9–264.2 | 322.0–346.9 | 63,488 | 24,576 | 31 | 23 |
| Duplex 8 | 330.4–424.6 | 436.7–461.5 | 65,536 | 10,240 | 31.5 | 7 |
| Duplex 16 | 381.9–461.9 | 484.6–510.5 | 88,064 | 133,120 | 43 | 65 |
| Duplex 32 | 398.9–456.8 | 475.8–519.4 | 730,112 | 79,872 | 356.5 | 39 |
| Duplex 64 | 401.7–470.2 | 468.7–501.0 | 1,246,208 | 727,040 | 608.5 | 355 |
| Duplex 128 | 379.2–463.5 | 460.3–525.1 | 3,399,680 | 9,455,616 | 1,660 | 4,612 |
| Duplex 256 | 371.4–434.9 | 433.0–476.2 | 1,061,888 | 518,144 | 518.5 | 0 |
| Duplex 512 | 341.6–399.5 | 372.0–422.4 | 920,576 | 1,081,344 | 420 | 16 |
| Duplex 1024 | 367.8–392.2 | 368.5–418.1 | 1,984,512 | 3,065,856 | 416 | 512 |
| Forward 1 | 39.4–43.2 | 50.2–60.3 | 0 | 2,048 | 0 | 2 |
| Forward 4 | 136.0–158.1 | 157.0–183.8 | 0 | 195,584 | 0 | 67 |
| Forward 8 | 243.8–265.1 | 294.1–312.5 | 0 | 30,720 | 0 | 22 |
| Forward 16 | 358.8–419.1 | 384.9–407.4 | 33,792 | 3,072 | 16.5 | 3 |

The ranges show the lowest and highest observed rate on each
guest. The other columns show medians. DSACKs are reports of duplicate
data from the receiver. A DSACK can follow an unnecessary retransmission.
The counters alone cannot identify the underlying cause.

</details>

## UDP and SCTP

The numbered UDP tests split 100 Mbit/s in each direction across all
streams. Paced and GSO + GRO tests offered 1 Gbit/s per direction.
SCTP used two associations and four streams per association. Missing
datagrams are summed across directions. For loss, the table takes the
higher direction percentage in each trial and shows the median of three.

| Test | WSL2 Mbit/s | HV01 Mbit/s | WSL2 cores | HV01 cores | WSL2 missing | HV01 missing | WSL2 loss % | HV01 loss % |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| UDP 2 | 199.99 | 199.97 | 0.55 | 0.55 | 4 | 12 | 0.008 | 0.023 |
| UDP 8 | 200.02 | 199.97 | 0.25 | 0.50 | 0 | 16 | 0.000 | 0.031 |
| UDP 16 | 200.07 | 199.97 | 0.20 | 0.43 | 0 | 21 | 0.000 | 0.040 |
| UDP 128 | 200.02 | 199.97 | 0.19 | 0.41 | 0 | 128 | 0.000 | 0.245 |
| UDP 256 | 200.49 | 200.41 | 0.19 | 0.40 | 0 | 0 | 0.000 | 0.000 |
| UDP 512 | 200.45 | 200.31 | 0.20 | 0.40 | 0 | 0 | 0.000 | 0.000 |
| UDP 1024 | 200.41 | 200.06 | 0.19 | 0.33 | 0 | 1,024 | 0.000 | 1.923 |
| Paced | 1,999.74 | 1,997.68 | 1.76 | 1.64 | 43 | 1,319 | 0.008 | 0.253 |
| GSO + GRO | 1,999.88 | 1,999.68 | 0.43 | 0.49 | 52 | 104 | 0.010 | 0.020 |
| SCTP | 2,789.04 | 3,303.63 | 0.96 | 0.60 | — | — | — | — |

In all three [1,024-stream runs](udp-timing.csv), the reverse sender
counted 52 datagrams per stream and the receiver counted 51. The
receiver recorded no gaps within its observed sequence. At 97,656 bit/s
per stream, the [pacing formula](../../iperf/performance.blood#L51)
schedules packet 52 at 5.0135 seconds. The receiver measured about
5.001 seconds and the sender measured 5.022–5.024 seconds. On WSL2 the
sender measured about 5.006 seconds.

This is consistent with a final send after the receiver stopped counting.
The [UDP summary](../../iperf/report.blood#L244) subtracts received
datagrams from sent datagrams. The observed 1.923% gap is therefore
insufficient evidence of network loss. The planned follow-up check was
cancelled when the run stopped.

The separate [UDP sequence test](dashboard/sequence.html) used 160-byte
IPv6 datagrams, a 32 KiB buffer request and 80 Mbit/s per direction.
Even after a 200 ms receive window, it counted 819 missing on upload
and 444 on download. The [WSL2 run](../2026-12-27-tcp-efficiency/dashboard/sequence.html)
counted zero. The 1,024-stream timing check does not explain this result.

## Latency, capacity and diagnostics

| Diagnostic | WSL2 | HV01 |
| --- | ---: | ---: |
| Idle RTT p95 (ms) | 0.182 | 0.279 |
| Loaded RTT p95 (ms) | 0.871 | 0.743 |
| Loaded probes returned | 200 / 200 | 200 / 200 |
| Throughput during load test (Gbit/s) | 421.67 | 428.67 |
| Confirmed TCP upload (Gbit/s) | 22.124 | 12.994 |
| Confirmed TCP download (Gbit/s) | 22.005 | 12.996 |
| Confirmed reverse UDP (Gbit/s) | 1.217 | 2.000 |
| Established TCP p50 (µs) | 78.84 | 41.78 |
| TCP connections/s | 14,398.50 | 13,043.75 |
| UDP one-byte packets received/s | 10,000.00 | 10,000.00 |
| Recommended duplex stream count | 11 | 13 |
| Confirmed 256-byte packets/s | 125,000 | 201,562 |

During [eight-stream duplex load](supplemental/duplex8.svg), each guest
returned all 200 measured probes. Established TCP p50 is the median
of five batch medians from 10,000 one-byte exchanges each. Connection
and packet rates average all one-second intervals. The automatic
stream and packet-rate recommendations each come from a single search.

The [TCP capacity search](supplemental/tcp-capacity.html) used two
paced streams and simultaneous latency probes. On HV01 the sender
fell short of the 13.5 Gbit/s target with CPU pressure flagged and zero
retransmissions on that step. It confirmed 13 Gbit/s offered each way.
The [reverse UDP search](supplemental/udp-capacity.html) confirmed
2 Gbit/s. The searches use stricter criteria than unpaced bulk transfer.

The [full dashboard](dashboard.html) opens with 13 views of the two guests and host CPU. The
remaining views use the new VM data, including the [13 version 2
checks](dashboard/v2/dashboard.html) and [network diagnostics](dashboard/dashboard.html).
The stream sweep reached 1,024 active streams each way. Both guests
tested Reno and Cubic. Neither listed BBR, so the sweep skipped it.
The original protocol runs cover [UDP](supplemental/original-udp.txt),
[duplex TCP](supplemental/original-tcp.txt) and [reverse TCP](supplemental/original-reverse.txt).

<details>
<summary>Control cases and the file write</summary>

Copy cases used ordinary sends without automatic MSS and queue tuning.
Up is forward and Both is duplex. Pool 34 used 34 fixed task slots with
16 streams per direction. File used a 40 Mbit/s reverse transfer with
synchronized writes.

| Control | WSL2 Gbit/s | HV01 Gbit/s | WSL2 cores | HV01 cores | WSL2 retries | HV01 retries |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Copy Up 1 | 33.235 | 25.711 | 1.41 | 1.58 | 0 | 0 |
| Copy Up 4 | 101.339 | 121.060 | 5.92 | 6.30 | 2 | 0 |
| Copy Up 8 | 141.501 | 231.400 | 11.74 | 12.49 | 6 | 0 |
| Copy Up 16 | 265.744 | 346.700 | 19.39 | 20.63 | 15 | 0 |
| Copy Both 4 | 147.540 | 226.367 | 11.68 | 12.52 | 2 | 0 |
| Copy Both 8 | 258.724 | 341.028 | 19.53 | 20.62 | 13 | 1 |
| Copy Both 16 | 346.144 | 413.873 | 23.26 | 23.98 | 152 | 29 |
| Pool 34 | 413.425 | 514.695 | 23.14 | 23.99 | 103 | 58 |
| File | 0.040 | 0.040 | 0.02 | 0.03 | 0 | 0 |

</details>

## Verification

The 120 completed trials produced 3,613 samples. All 32,637 data sockets
carried payload at both ends. The audit matched the workload settings
to the corresponding WSL2 records and checked throughput, CPU, memory,
retransmissions and device counters against the raw captures. Guest CPU
idle was at least 98.8% before each trial. Steal time stayed below
0.86% in each sampled trial window. The disconnected NIC recorded no
traffic and neither interface reported drops. Disk writes peaked at
5.05 MiB/s and disk busy time at 9.11% across the sampled windows.

The [Proxmox CPU history](host-cpu.csv) in the **HV01 CPU history**
view uses one-minute averages. At 05:26 UTC, the host averaged 61.87%
of 48 logical CPUs and the VM averaged 82.11% of 24 vCPUs. The host
percentage includes the guest. Shorter intervals at full guest CPU can
coexist with host headroom.

All 21 network diagnostics and 13 version 2 views completed. The final
13 TCP trials, code checks, regression suites and installation checks
did not run on the VM. The comparison uses the existing 2.0.2 binaries.

The [12 additional live checks](worker-checks.csv) used the same settings
as WSL2. All 3,854 data sockets transferred payload at both endpoints.
Automatic tests above 128 streams used 11 workers per endpoint. With
affinity limited to eight CPUs, the 129-, 256- and 257-stream cases
used three each. All explicit `-w 128K` checks used 64.

## What this comparison measures

Both endpoints ran in the **same guest** over IPv4 loopback. The comparison
uses the [saved 2.0.2 run](../2026-12-27-tcp-efficiency/REPORT.md) and a fresh
Ubuntu VM on HV01. The environments had the same [tester and monitor
hashes](build.sha256), Ubuntu 26.04.1 userspace and 24 logical CPUs.

| | WSL2 archive | HV01 VM |
| --- | --- | --- |
| Processor | AMD Ryzen 9 5900X | Intel Xeon Gold 6136 |
| Virtualization | WSL2 | Proxmox VE 9.2.21, KVM |
| Guest kernel | 6.18.58.1-microsoft-standard-WSL2 | 7.0.0-38-generic |
| Monitored NIC | `eth0`, connected | `ens18`, link down |
| Monitored disk | `sdd` | `sda` |

The HV01 VM had 24 vCPUs, 12 GiB of fixed RAM and a 16 GiB virtual disk.
The hypervisor also hosted other workloads. Processor, scheduling, kernel
and background activity changed together. This comparison cannot isolate
the effect of WSL2, predict physical link speed or attribute a change to
the application. The throughput comparison uses only BloodyiPerf 2.0.2.
Neither iperf3 nor a different BloodyiPerf version ran.

The [main suite](trials.csv) has 55 standard trials including the controls,
21 extended trials and 18 high-stream trials. The [TCP repeat](repeat/trials.csv)
adds two more trials on HV01 for each of 13 bulk TCP cases. Each trial used one
second of warm-up and five measured seconds. The [TCP table](tcp-medians.csv)
uses the median of all five HV01 observations for each metric. The WSL2
reference averages the two middle values of six, so a count can end in .5. Other cases have three
observations, except for the single synchronized file write. A blank
change in the [comparison CSV](comparison.csv) means the WSL2 value was
zero. Differences are HV01 minus WSL2.

- Streams are counted per direction. A duplex test with 1,024 streams
  opens 2,048 data sockets. Throughput adds both receiver rates.
  Retransmissions add the two sender counters. The normalized rate
  divides each trial's retransmissions by the TiB sent in that trial.
- One CPU unit means one logical CPU fully occupied across the client
  and server. RSS is the peak simultaneous resident size of the two
  processes. Socket memory adds two kernel queue peaks sampled separately
  above 128 streams. Their peak times may differ.
- The monitor sampled about every 200 ms. CPU and device deltas exclude
  the first five samples and the final sample. [Steal time](scheduler.csv)
  is the share of guest CPU ticks recorded as stolen during that window.
  Disk and NIC counters include all guest activity.
- A single capacity search or latency test has a different duration and
  workload from a five-second bulk run. These diagnostics stay separate
  from the throughput medians.

## Reproducing the workload

Use the same binaries, verify the checksums, and run the
[2.0.2 procedure](../2026-12-27-tcp-efficiency/REPORT.md#reproducing-the-measurements)
in an empty results directory. In this guest the file descriptor limit
was 65,536 and the monitor arguments were `ens18 sda` throughout.
Check for 94% guest idle before each resource trial using two readings
of `/proc/stat` 450 ms apart. Recheck at one-second intervals for up to
45 seconds. The first 94 measurements precede the network diagnostics.
Two passes of the 13 TCP cases completed after the diagnostics.

The main [standard](resources/summary.csv), [extended](resources/extended/summary.csv)
and [wide](resources/wide/summary.csv) summaries have corresponding
[standard](repeat/resources/summary.csv), [extended](repeat/resources/extended/summary.csv)
and [wide](repeat/resources/wide/summary.csv) repeat summaries.
The [first](pretrial.csv) and [second](repeat/pretrial.csv) idle logs
give UTC start times. Raw endpoint files can contain session identifiers
and are excluded from the published data.
