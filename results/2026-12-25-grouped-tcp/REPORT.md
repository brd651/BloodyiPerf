# BloodyiPerf 1.7.1 TCP scaling

[Open the dashboard](dashboard/dashboard.html) · [Compare 32–128 streams](dashboard/scaling.html) · [Explore the worker study](dashboard/study.html) · [Extended trials](resources/extended/summary.csv)

At **64 and 128 TCP streams per direction**, median retransmissions
fell **94.4% and 95.2%**. Median combined throughput increased **3.2%
and 4.5%**. Each of the six new trials exceeded the corresponding
1.7.0 **median**. Only 1.7.1 ran. All 1.7.0 values come from
[the saved trials](../2026-12-25-performance/REPORT.md).

The largest change came from giving separate groups of workers to
sending and receiving. At 128 streams each way, reducing the send
buffer and waking readers earlier cut retransmissions further. The
[controlled experiment](#isolating-the-worker-and-queue-changes) explains
why the smaller buffers apply only above 64 streams each way.

![Median duplex TCP receiver rates and sender retransmissions](scaling.svg)

## Packaged build results

These are medians of three five-second IPv4 loopback trials after a
one-second warm-up. Both receiver rates and sender retransmissions
are summed across the two directions within each trial.

| Duplex streams each way | 1.7.0 Gbit/s | 1.7.1 Gbit/s | Rate change | 1.7.0 retransmits | 1.7.1 retransmits | Count change |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 32 | 498.82 | 508.55 | +2.0% | 155 | 29 | -81.3% |
| 64 | 493.66 | 509.52 | +3.2% | 5,297 | 299 | -94.4% |
| 128 | 482.51 | 504.33 | +4.5% | 14,016 | 676 | -95.2% |

### Resource cost and transferred data

| Streams each way | 1.7.0 cores | 1.7.1 cores | 1.7.0 RSS MiB | 1.7.1 RSS MiB | 1.7.0 retransmits/TiB | 1.7.1 retransmits/TiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 32 | 23.25 | 23.88 | 15.63 | 15.66 | 544.7 | 100.3 |
| 64 | 23.51 | 23.94 | 23.94 | 15.66 | 18,883.8 | 1,031.8 |
| 128 | 23.45 | 23.93 | 24.00 | 15.74 | 50,909.5 | 2,359.3 |

Peak combined resident memory fell about 34% at both high counts.
Each sending worker now avoids allocating the receive buffer it needed
in the mixed schedule. The guest was close to CPU saturation. Combined
process CPU increased by 0.43 cores at 64 and 0.48 cores at 128. Memory
figures exclude kernel socket buffers. Retransmissions per TiB use the
actual bytes sent during the same measured interval.

### Individual trials

| Streams each way | Received Gbit/s in order | Retransmits in order | Total retransmits | Total DSACK | Total out of order |
| --- | ---: | ---: | ---: | ---: | ---: |
| 32 | 508.53 / 512.41 / 508.55 | 29 / 28 / 91 | 148 | 147 | 0 |
| 64 | 509.52 / 499.53 / 511.52 | 299 / 489 / 298 | 1,086 | 1,084 | 0 |
| 128 | 503.77 / 504.33 / 506.24 | 676 / 858 / 590 | 2,124 | 2,124 | 0 |

At 128 streams each way all 256 data sockets carried payload in all
three trials. The six 64- and 128-stream runs recorded 3,210 TCP
retransmissions, down from 58,525 across the archived runs. The receivers
reported zero out-of-order segments in the new trials. Some duplicated
traffic remains, especially at 128. The unchanged 32-stream policy
also measured fewer retransmissions, so changes in host load matter.

## What caused the increase

In 1.7.0, a duplex test with 32 streams each way used 64 sockets on
each endpoint and each worker had its own socket. At 64 streams each
way the worker loop crossed that boundary.
It assigned sockets 0 and 64 to the same worker, 1 and 65 to another,
and so on. Each worker then serviced a send socket and a receive socket.
At 128 streams each worker serviced two of each.

A worker waits for readiness only when none of its sockets makes progress.
With mixed directions, a ready writer could keep a reader active even when
the queued data was below its wake threshold. A delay in scheduling that
worker also stalled its reads and its writes together. Both sides used
almost all 24 logical CPUs. This made the timing of receive processing
and acknowledgments sensitive to scheduling.

The archived 1.7.0 trials at 64 streams recorded 15,640 retransmissions
and 14,888 duplicate segments reported by the receivers (DSACK).
At 128 the counts were 42,885 and 40,682. All six resource traces
recorded zero loopback interface drops. These counters suggested that
some retransmissions duplicated data already delivered. They cannot
identify the fate of every segment.

### Isolating the worker and queue changes

[Interactive worker study](dashboard/study.html) · [All 32 control trials](study.csv) · [Temporary instrumentation](study.patch)

We varied four settings in a single instrumented **1.7.1** build. Each
combination ran four times at each stream count, with three measured
seconds after one warm-up second. The settings rotated so each appeared
once in each position. All runs kept 64 workers per endpoint, a 128 KiB
payload block, a 2 KiB sender MSS, 124 KiB send requests, a 3 MiB receive
buffer request and a 32 KiB limit on unsent data. All data sockets
carried payload at both ends.

| Setting | Worker assignment | Send buffer request | Receive wake threshold |
| --- | --- | ---: | ---: |
| Mixed | Both directions per worker | 1,024 KiB | 512 KiB |
| Split | One direction per worker | 1,024 KiB | 512 KiB |
| Send | One direction per worker | 512 KiB | 512 KiB |
| Both | One direction per worker | 512 KiB | 256 KiB |

The table shows medians. The two middle observations are averaged,
so a median count can be fractional. RTT is the per-run mean of final
sender smoothed RTT samples. The last two columns are changes in Linux
guest counters over the entire run, including warm-up and setup.

| Streams each way | Setting | Gbit/s | Retransmits | RTT µs | Peak RSS MiB | Loss probes | Zero-window announcements |
| ---: | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 64 | Mixed | 507.32 | 3,075 | 404 | 23.94 | 5,777 | 931.5 |
| 64 | **Split** | **514.27** | **222.5** | 152 | 15.68 | 297.5 | 3 |
| 64 | Send | 497.36 | 80 | 150 | 15.68 | 166.5 | 0 |
| 64 | Both | 502.62 | 68 | 141 | 15.70 | 144 | 0 |
| 128 | Mixed | 498.91 | 10,172 | 592 | 24.01 | 19,596.5 | 4,119.5 |
| 128 | Split | 512.35 | 1,985.5 | 195 | 15.76 | 2,675 | 0 |
| 128 | Send | 502.19 | 717 | 126 | 15.76 | 1,258 | 0 |
| 128 | **Both** | **504.28** | **393** | 213 | 15.74 | 774 | 0 |

Separating the directions removed nearly all of the closed-window
announcements. With more consistent reads, the receiver could advertise
space for new data. Loss probes, duplicate reports and final RTT also fell.
Linux can send a [tail loss probe](https://www.rfc-editor.org/rfc/rfc8985.html#section-9.4)
when acknowledgment feedback is late. A probe can send
[new data or a retransmission](https://github.com/torvalds/linux/blob/v6.18/net/ipv4/tcp_output.c#L2903-L2946).
Linux also considers the [receive wake threshold](https://github.com/torvalds/linux/blob/v6.18/net/ipv4/tcp_input.c#L5520-L5548)
in its acknowledgment decisions.

These observations support delayed feedback and receive-window pressure
as major contributors. The guest counters include other connections,
and the socket counters exclude warm-up. A probe and a retransmission
can refer to the same event. Across the 32 trials the guest recorded
four receive queue drops and one timeout, all in mixed trials. No
duplicates or probes were subtracted from the retransmission counts.

At **64**, splitting alone delivered the best median throughput.
The two smaller-buffer settings reduced retransmissions further but
fell below the mixed throughput median. At **128**, the smaller send
buffer and earlier reader wake-up kept the median above the mixed
control while cutting retransmissions by 96.1%. Splitting alone ran
faster at 128 but had about five times as many retransmissions.

### Changes in the packaged build

The [worker assignment](../../iperf/pool.blood) divides the duplex pool
evenly between directions. Each socket belongs to exactly one worker.
The [worker loop](../../iperf/workers.blood) visits sockets in round-robin order and allocates
a receive buffer only if it receives. The unchanged 64-worker limit keeps
the task pool bounded through 256 data sockets per endpoint.

Only eligible synthetic, unpaced Linux loopback duplex tests above **64
streams each way** use the smaller send buffer and earlier wake-up.
Every peer address and negotiated MSS must pass the existing checks.
The receive buffer request is unchanged. One-way sessions, custom socket
settings, controlled buffer tests and external network paths keep their
previous queue settings. No machine-wide TCP configuration changed.

## Standard TCP results

[Interactive TCP comparison](dashboard/comparison.html) · [Resource usage](dashboard/benchmarks.html) · [55 trials](resources/summary.csv)

The retransmission columns below give **totals across three trials** to
show occasional spikes. The other columns give medians. CPU and peak RSS
include both endpoint processes. RSS excludes kernel socket queues.

| TCP streams per direction | 1.7.0 Gbit/s | 1.7.1 Gbit/s | Change | 1.7.0 retransmits | 1.7.1 retransmits | 1.7.1 CPU cores | 1.7.1 RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Forward 1 | 44.38 | 43.62 | -1.7% | 0 | 0 | 1.49 | 4.37 |
| Forward 4 | 154.08 | 158.72 | +3.0% | 7 | 0 | 6.14 | 4.93 |
| Forward 8 | 244.04 | 261.30 | +7.1% | 8 | 0 | 11.82 | 5.66 |
| Forward 16 | 357.79 | 374.46 | +4.7% | 0 | 0 | 20.11 | 7.08 |
| Duplex 4 | 250.17 | 266.76 | +6.6% | 42 | 0 | 11.95 | 5.66 |
| Duplex 8 | 368.64 | 392.57 | +6.5% | 5 | 2 | 20.14 | 7.06 |
| Duplex 16 | 457.62 | 475.13 | +3.8% | 37 | 17 | 23.89 | 9.92 |

The new worker mapping and queue thresholds leave these smaller tests
on the same scheduling and buffer policies. Their rates also changed,
which shows the variation between sessions. The one-stream median fell
1.7%. Duplex medians at 4, 8 and 16 streams rose 6.6%, 6.5% and 3.8%.

![Standard TCP throughput compared with saved results](throughput.svg)

The [iperf3 reference](../2026-12-25-iperf3-comparison/REPORT.md) used
ordinary sends. The default BloodyiPerf path uses a shared memory file.
The standard suite also includes `--copy-tx` comparisons and three
16-stream duplex runs with an explicit 34-slot task pool. All these
controls used the same 1.7.1 binary as the default trials.

### Other controls and host usage

[Performance options](dashboard/options.html) · [21 extended trials](resources/extended/summary.csv)

At 16 streams each way, ordinary sends delivered 456.07 Gbit/s.
The manual 34-slot task pool delivered 471.69 Gbit/s. The synchronized
file test received 40.04 Mbit/s and the endpoint processes wrote
4.77 MiB/s. The table gives median guest-wide `eth0` and `sdd` counters
for the high stream workloads.

| Streams each way | Active sockets | NIC RX Mbit/s | NIC TX Mbit/s | Disk read MiB/s | Disk write MiB/s | Busy % |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 32 | 64 | 0.114 | 0.149 | 0.000 | 0.328 | 0.087 |
| 64 | 128 | 0.076 | 0.053 | 0.000 | 0.020 | 0.000 |
| 128 | 256 | 0.051 | 0.067 | 0.000 | 0.000 | 0.000 |

The 128-stream UDP trial medians were 200.03 Mbit/s combined and
0% estimated loss in the worse direction. At 1 Gbit/s each way with
1,200-byte payloads, `--gsro` reduced combined CPU by 78.1% while the
received rate went from 1,999.76 to 1,999.90 Mbit/s. The median of
the worse direction's estimated loss went from 0.0077% to 0.0100%.
Two SCTP associations per direction delivered 3.61 Gbit/s combined.

## Diagnostics and checks

[All dashboard reports](dashboard/dashboard.html) · [Combined JSON](dashboard/dashboard.json)

The [stream optimizer](dashboard/streams.html) selected `-P 27`.
It measured 503.47 Gbit/s, 98.83% of its sweep peak, with the lowest
combined CPU among settings reaching at least 95% of that peak. This
sweep used one second per setting from 1 to 32 streams each way. The
release trials above used repeated five-second tests and two processes.
The recommendation is specific to the sweep and host.

The [packet-rate search](dashboard/pps.html) confirmed 103,125 packets/s
for a 256-byte payload on one stream with a 1% loss ceiling. Both IP
families passed the [dual-stack check](dashboard/dual-stack.html).
The congestion control sweep exercised Reno and CUBIC. The host kernel
did not list BBR.

All 76 packaged trials recorded payload on every data socket. All 2,280
samples had increasing timestamps within their trials. No loopback
interface drops were recorded. An independent check reproduced the
receiver rates and retransmission totals from the measurement JSON.
The 93 tester and seven monitor regression tests passed twice, with
default pool sizing and with a 132-slot pool. Type checking, linting,
installation, upgrade, removal and checksum checks also passed.

All 21 diagnostics completed successfully, including the controlled
receiver pause and recovery. The dashboard has 26 tabs and 809 rows.
Chromium checks at 1440 and 390 pixels wide exercised every tab,
metric selection, series filtering and sample navigation. The chart
values for throughput, retransmissions, retransmissions per TiB, DSACK
and final RTT matched the saved scaling report. Each of the four
benchmark reports regenerated byte for byte from the recorded inputs.

## Test conditions and reproduction

The captures began on December 25, 2026 in Chicago and the diagnostics
finished on December 26 (December 26 UTC). The host was a WSL2 guest
with 24 logical CPUs on an AMD Ryzen 9 5900X, running Linux
6.18.58.1-microsoft-standard-WSL2. The [binary hashes](build.sha256)
identify the packaged tester and monitor used for all 76 resource trials.

Only BloodyiPerf 1.7.1 ran. The [1.7.0 measurements](../2026-12-25-performance/REPORT.md)
and all other versions came from disk. Every standard and extended trial
used separate client and server processes on IPv4 loopback, five measured
seconds and one excluded warm-up second. The monitor sampled every
200 ms and dropped the warm-up and final sample from resource deltas.
Each workload ran three times except the synchronized file write.
Transfer rates use the receiver's bytes and elapsed time for each
direction. Each comparison sums both directions within a trial before
taking the median. The CPU column uses 100% per logical CPU.

Host CPU, virtual NIC and block device counters include unrelated activity.
Test packets stayed on loopback. These results describe this host. Physical
link capacity requires a separate test. Three runs at different times cannot
isolate the code change from background load. The separate controls
above help distinguish the mechanisms.

### Repeat the package benchmarks

Use new output directories and substitute the benchmark host's interface
and disk. The extended suite requires SCTP and UDP offload support.

```sh
make build monitor
sh bench/run-streams.sh results/repeat-streams eth0 sdd
sh bench/run-extended.sh results/repeat-streams eth0 sdd
sh bench/run-diagnostics.sh results/repeat-dashboard results/repeat-streams \
  results/2026-12-25-iperf3-comparison/trials.csv \
  results/2026-12-24-tcp-recovery/resources \
  results/2026-12-25-iperf3-comparison \
  results/2026-12-25-performance/resources
```

For the high stream comparison alone, read the saved trials offline.

```sh
./bench/monitor --compare-streams results/2026-12-25-performance/resources \
  results/2026-12-25-grouped-tcp/resources > scaling.json
./bloodyiperf --dashboard scaling.json --graph scaling.html
```

The dashboard shipped with this report also includes the instrumented
experiment as a separate tab. The [study input](study.json) holds
medians computed from [study.csv](study.csv). Rebuild its interactive
view or add the study to an existing set of reports without rerunning
any traffic.

```sh
root=results/2026-12-25-grouped-tcp
./bloodyiperf --dashboard "$root/study.json" --graph worker-study.html
d="$root/dashboard"
files="$d/scaling.json,$root/study.json"
for tab in comparison benchmarks performance streams timeline buffers \
           sequence congestion pps duplex dual-stack deadlines sla mtu \
           soak history microburst fairness qos profiles one-way connections \
           failover mesh; do
  files="$files,$d/$tab.json"
done
./bloodyiperf --dashboard "$files" --graph combined.html
```

### Repeat the scheduling study

Use an isolated copy of the 1.7.1 source tree. Apply
[study.patch](study.patch) in that copy with `git apply`, then run
`make build monitor`. The instrumentation uses `--extra-data` to
select one of the four settings on both ends. The packaged executable
treats that field as metadata only. The study binary had SHA-256
`a9f9c0de78adb445942d190ee341f05cdea10939284788f53404ffb6ee2423f0`.

The order and counters are in [study.csv](study.csv). Take the
`TcpExt` counters from `/proc/net/netstat` immediately before and after
each monitor invocation. Subtract the starting values by counter name.
Use unique output prefixes for every invocation.

```sh
unset BLOOD_THREADS
mkdir results/repeat-study
./bench/monitor ./bloodyiperf results/repeat-study/1-64-mixed eth0 sdd \
  -t 3 -O 1 --bidir -P 64 -l 128K --extra-data mixed
```

A local connection was refused before any measurements in round three.
That setting ran again with a fresh port. The release monitor chooses
its listening port below the host's default ephemeral range. The study
was exploratory and shared the host with other activity, including a
compiler check during the first round. The 76 packaged benchmarks ran
separately.
