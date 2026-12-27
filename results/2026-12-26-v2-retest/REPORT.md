# BloodyiPerf 2.0.0 benchmark rerun

[All measurements](dashboard.html) · [Performance dashboard](performance.html) ·
[Ten new features](dashboard/v2/dashboard.html) · [Per-run data](trials.csv) ·
[Medians](medians.csv) · [Build hashes](build.sha256)

December 26, 2026. Only BloodyiPerf 2.0.0 ran for performance measurements.
The client and server were separate processes on IPv4 loopback for all
94 resource trials. The results describe one WSL2 network stack. They
cannot establish physical link capacity, hardware NIC utilization, or
performance through routers.

## TCP throughput and retransmissions

![TCP throughput through 16 streams](throughput.svg)

| TCP | 2.0.0 Gbit/s | 1.7.1 Gbit/s | Change | 2.0.0 retransmits | 1.7.1 retransmits | 2.0.0 cores | 2.0.0 MiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Forward 1 | 43.29 | 43.62 | -0.8% | 0 | 0 | 1.52 | 6.89 |
| Forward 4 | 157.59 | 158.72 | -0.7% | 0 | 0 | 6.11 | 7.41 |
| Forward 8 | 255.60 | 261.30 | -2.2% | 0 | 0 | 11.85 | 8.16 |
| Forward 16 | 369.67 | 374.46 | -1.3% | 0 | 0 | 20.02 | 9.59 |
| Duplex 4 | 262.96 | 266.76 | -1.4% | 0 | 0 | 11.91 | 8.18 |
| Duplex 8 | 383.58 | 392.57 | -2.3% | 1 | 1 | 20.08 | 9.57 |
| Duplex 16 | 448.47 | 475.13 | -5.6% | 27 | 6 | 23.49 | 12.46 |
| Duplex 32 | 505.63 | 508.55 | -0.6% | 32 | 29 | 23.95 | 18.23 |
| Duplex 64 | 501.27 | 509.52 | -1.6% | 325 | 299 | 23.83 | 18.38 |
| Duplex 128 | 490.71 | 504.33 | -2.7% | 914 | 676 | 23.83 | 18.61 |

The closest prior full suite is [1.7.1](../2026-12-25-grouped-tcp/REPORT.md).
Throughput was lower at every matching TCP count, with the largest
difference at 16 streams each way. The current and archived runs happened
at different times. Host activity and differences between builds can both
affect these numbers. The measurements alone cannot separate those effects.

At 16 streams each way, 2.0.0 received 451.10, 448.47 and 444.36 Gbit/s.
It counted 27, 3 and 41 retransmissions respectively. Using ordinary sends
(`--copy-tx`) gave a median 344.56 Gbit/s. Pinning the task pool to 34
threads gave 430.27 Gbit/s. The regular configuration used automatic pool
sizing and synthetic TCP sendfile.

### Comparison with archived iperf3

| TCP streams per direction | 2.0.0 Gbit/s | 1.7.1 Gbit/s | iperf3 Gbit/s | 2.0.0 cores | iperf3 cores | 2.0.0 MiB | iperf3 MiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Forward 1 | 43.29 | 43.62 | 30.21 | 1.52 | 1.59 | 6.89 | 5.58 |
| Forward 4 | 157.59 | 158.72 | 86.10 | 6.11 | 6.30 | 7.41 | 6.40 |
| Forward 8 | 255.60 | 261.30 | 117.09 | 11.85 | 12.28 | 8.16 | 7.41 |
| Forward 16 | 369.67 | 374.46 | 210.63 | 20.02 | 16.27 | 9.59 | 9.68 |
| Duplex 4 | 262.96 | 266.76 | 127.99 | 11.91 | 12.42 | 8.18 | 7.52 |
| Duplex 8 | 383.58 | 392.57 | 225.25 | 20.08 | 16.25 | 9.57 | 9.66 |
| Duplex 16 | 448.47 | 475.13 | 169.84 | 23.49 | 19.81 | 12.46 | 14.00 |

The [iperf3 trials](../2026-12-25-iperf3-comparison/trials.csv) used
3.22.2. At 16 duplex streams, the new median was 2.64 times the saved
iperf3 throughput, using 23.49 versus 19.81 CPU cores. The median of
per-trial throughput per core was 19.01 versus 8.61 Gbit/s. Peak
combined RSS was lower at 16 streams but higher at 1 and 4. There is
no archived iperf3 baseline above 16 streams.

At 8 and 16 streams, the twelve forward and duplex trials combined
recorded 104 retransmissions on 2.0.0, 19 on 1.7.1 and 1,150 on iperf3.
Traffic volumes differed. The [comparison view](dashboard/comparison.html)
shows per-trial counts alongside medians and totals. The
[32–128 stream comparison](dashboard/scaling.html) also reports
retransmissions per TiB sent, final RTT and DSACK duplicate reports.

## Beyond 128 streams

![Throughput and retransmissions through 1,024 streams each way](scaling.svg)

| Streams each way | TCP Gbit/s | TCP cores | TCP RSS MiB | TCP socket MiB | Retransmits | UDP Mbit/s | UDP cores | UDP socket MiB |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 256 | 364.92 | 22.29 | 18.55 | 121.45 | 7,867 | 200.49 | 0.19 | 4.00 |
| 512 | 342.43 | 22.35 | 19.05 | 227.77 | 18,570 | 200.43 | 0.22 | 8.00 |
| 1,024 | 329.19 | 21.31 | 20.00 | 413.78 | 34,515 | 200.39 | 0.28 | 16.00 |

Each stream carried payload in all [18 high-count trials](resources/wide/summary.csv).
At 1,024 streams each way the three TCP rates fell from 368.16 to 329.19
to 311.00 Gbit/s. Retransmissions were 26,525, 36,895 and 34,515.
The same runs recorded 24,985, 35,102 and 32,909 DSACK duplicates.
These are receiver reports of duplicate segments. The counts overlap
with retransmissions and are never subtracted. The three measurements
do not establish what caused the rate decline.

Above 128 streams BloodyiPerf requests 128 KiB socket buffers and samples
Linux `SO_MEMINFO` every 200 ms. The socket column sums the two endpoints'
sampled peaks. Those peaks can occur at different times. RSS measures
process memory separately. The buffer setting and instrumentation change
at the 128–256 boundary, so the difference includes more than stream count.

## UDP, SCTP and resource usage

The nine paced UDP runs at 256, 512 and 1,024 streams targeted 100 Mbit/s
per direction with 1,200-byte datagrams. Both receivers reported zero
missing packets in every run. At lower counts, two streams recorded 11
missing datagrams across three trials. The 8-, 16- and 128-stream runs
reported none. The [performance dashboard](performance.html) compares
2, 8 and 16 streams with the archived iperf3 measurements.

At a separate target of 1 Gbit/s each way, UDP offload reduced median
CPU use from 1.77 to 0.38 cores (78.6%). Combined rates were 1,999.78
and 1,999.90 Mbit/s. The median worst-direction loss was 0.0065% with
ordinary pacing and 0.0100% with offload. Two SCTP associations per
direction reached 4.05 Gbit/s combined using 1.34 cores and 6.41 MiB RSS.

| Workload | NIC RX Mbit/s | NIC TX Mbit/s | Disk read MiB/s | Disk write MiB/s | Disk busy |
| --- | ---: | ---: | ---: | ---: | ---: |
| TCP duplex 16 | 0.139 | 0.167 | 2.761 | 2.378 | 11.56% |
| TCP duplex 128 | 0.090 | 0.043 | 0.001 | 23.827 | 2.35% |
| TCP duplex 1,024 | 0.099 | 0.049 | 0.000 | 1.046 | 0.42% |
| UDP duplex 1,024 | 0.114 | 0.054 | 0.000 | 5.806 | 0.48% |
| Synchronized file write | 5.932 | 0.195 | 72.471 | 4.687 | 5.13% |

The NIC (`eth0`) and disk (`sdd`) columns include all guest activity.
Only loopback (`lo`) carried test traffic. No loopback or NIC drops
appeared in the sampled windows. The synchronized reverse transfer received
40.03 Mbit/s against a 40 Mbit/s target. The two processes accounted for
4.77 MiB/s of writes. Guest disk activity also included background work.

## Diagnostics

[21 existing diagnostics and performance comparisons](dashboard/dashboard.html)
· [Ten new features](dashboard/v2/dashboard.html) · [All views](dashboard.html)

- The stream optimizer picked 29 streams per direction at 487.96 Gbit/s,
  or 97.73% of its one-second sweep peak. It minimizes CPU among results
  reaching 95% of peak. That objective and trial length differ from the
  repeated throughput measurements.
- The packet-rate search confirmed 106,250 packets/s with 256-byte
  payloads and a 1% loss limit. The UDP sequence test counted no missing,
  reordered or duplicate packets after draining the receiver.
- The congestion-control comparison ran Reno and CUBIC. The host kernel
  did not list BBR, which the graph marks unavailable.
- Both IP families worked. The loopback MTU test reached its configured
  ceiling of 65,535 IP bytes in both directions. All six directed pairs
  in the local three-address mesh ran. The failover test paused its own
  receiver, missed nine probe deadlines and confirmed recovery after
  1.404 seconds. The TCP session survived.
- The external TCP check reached a local listener eight times. TCP and
  ICMP ping each got 12 replies. Both traceroutes reached hop one. Each
  MTR run completed ten rounds. All probes targeted loopback. Live
  multi-hop routing and physical interface behavior remain unverified.
- Five batches of 10,000 established TCP exchanges measured P50 between
  0.03045 and 0.03076 ms. P99.99 ranged from 0.658 to 2.862 ms. The
  separate four-worker connection test completed 59,244 opens in four
  seconds, with four still in progress at cutoff.
- The two endpoints each counted 50,000 one-byte UDP datagrams over
  five seconds. Three independent TCP and UDP sessions completed on one
  listener. The live server captured two overlapping clients, application
  rates, loopback counters and host TCP retransmissions.
- The [short stream sweep](dashboard/v2/streams.json) exercised ten
  stream counts through 1,024 per direction in a single process. Use
  the repeated two-process measurements above for comparisons.

### Latency and capacity

The [eight-stream duplex latency run](supplemental/duplex8.svg)
received all 200 measured probes. P95 rose from 0.342 ms idle to 0.372 ms
under load, a 0.029 ms increase using unrounded values. Recovery took
151.61 ms. See the [probe timeline](supplemental/latency.json).

The [paced TCP search](supplemental/tcp-capacity.html) confirmed
18.99 Gbit/s upload and 19.00 Gbit/s download at the search limit.
The sender fell short of the next higher offer. The [reverse UDP search](supplemental/udp-capacity.html)
confirmed 1.17 Gbit/s. Both used two streams, quality limits and fresh
sessions. The TCP run used two seconds of load per trial. UDP used one.
These rates measure sustainable **paced** traffic under the selected
limits. The unpaced TCP benchmark uses a different transfer path.

[Raw TCP search](supplemental/tcp-capacity.json) ·
[Raw UDP search](supplemental/udp-capacity.json)

### Original protocol

The [unpaced UDP test](supplemental/original-udp.txt) sent 50,000
1,200-byte datagrams in 0.50 seconds. The receiver counted 47,379, a
5.242% shortfall. This uses different payloads, pacing and accounting
from the timed one-byte test. The [four-stream duplex TCP run](supplemental/original-tcp.txt)
measured 10.41 and 10.33 Gbit/s in its two directions. The
[reverse block-count check](supplemental/original-reverse.txt) transferred
exactly 32 MiB (128 blocks of 64 KiB on each of four streams).

## Verification and reproduction

The packaged tester and monitor matched the executables under test.
`make check`, `BLOOD_NO_VERDICT_CACHE=1 make test`, `make test-interop`
and `make test-install` passed. The suites covered 129 tester tests, seven
monitor tests and eight live groups, including authenticated iperf3 3.22.2
in both roles. The interoperability run included forward, reverse, duplex,
byte and block counts, failed logins, daemon behavior, JSON and exit codes.
The Linux installation test verified checksums, man pages, upgrades and
uninstallation in temporary directories.

The 129 tester and seven monitor tests also passed a second time with
`BLOOD_THREADS=132` and the verdict cache disabled. The eight live groups
ran once. An automated Chromium check exercised 44 views, 438 metric
selections and 69 series filters at widths of 1,440 and 390 pixels. The
combined report has 1,289 rows. A second check matched 101 plotted
values to the independent trial calculations.

The WSL2 host lacks MPTCP. The same tester binary passed local duplex
MPTCP, a separate client and server duplex test and an ordinary TCP
session on the same listener afterward in an isolated two-vCPU QEMU
guest running Ubuntu kernel 7.0.0-14-generic. The [guest log](supplemental/mptcp-guest.txt)
includes the SHA-256 hash. The guest had no external network adapter.
These checks cover loopback negotiation and transfer. They cannot
measure multiple physical paths. Guest rates are excluded from the
WSL2 benchmarks.

The host ran Linux 6.18.58.1-microsoft-standard-WSL2 with 24 logical CPUs
on an AMD Ryzen 9 5900X, 15.6 GiB of guest RAM, a file limit of 10,240
and Blood 0.0.22. All resource trials used one excluded second and five
measured seconds. The monitor sampled about every 200 ms and excluded
warm-up and the last sample from resource deltas. Each workload ran three
times except the synchronized file write. Each column reports its own
median. Rates sum receiver measurements within a trial. One core equals
100% combined process CPU.

An independent check verified the 2,832 timestamped samples for ordering and recalculated
throughput, CPU, RSS, NIC rates, disk transfers and TCP retransmits
from the original counters. Both ends recorded payload on every data
socket, 24,403 across the 94 trials. [Standard](resources/summary.csv),
[extended](resources/extended/summary.csv) and
[high-count](resources/wide/summary.csv) CSVs retain the measured
windows. The [trial table](trials.csv) adds socket activity, delivery
and retransmission counters. Raw throughput JSON can contain local
identifiers and session cookies. The published tables omit those fields.

From the project root on the benchmark host, select a new directory and
the correct device names. The comparison step reads previous local
capture directories, which include raw files excluded from Git. Omit the
archived paths to run without those comparisons.

```sh
make build monitor
out=results/repeat-v2
mkdir "$out"
sh bench/run-streams.sh "$out/resources" eth0 sdd
sh bench/run-extended.sh "$out/resources" eth0 sdd
sh bench/run-diagnostics.sh "$out/dashboard" "$out/resources" \
  results/2026-12-25-iperf3-comparison/trials.csv \
  results/2026-12-25-iperf3-comparison \
  results/2026-12-25-performance/resources \
  results/2026-12-25-grouped-tcp/resources
```

For the additional 18 trials, a temporary launcher added only
`--max-streams 1024` to the monitor's server command and immediately
executed the packaged tester. Both processes used the same binary.
Run three passes at 256, 512 and 1,024 streams. For each count, run TCP
then UDP with a fresh one-session server on loopback. The following
example shows the client settings with the server in a separate terminal.

```sh
./bloodyiperf -s -1 -B 127.0.0.1 -i 0 --max-streams 1024

n=1024
./bloodyiperf -c 127.0.0.1 -O 1 -t 5 --bidir --max-streams 1024 -P "$n" -i 0 -l 128K -J --json-extended
# Restart the server for the UDP trial.
./bloodyiperf -c 127.0.0.1 -O 1 -t 5 --bidir --max-streams 1024 -P "$n" -i 0 -u -l 1200 -b "$((100000000/n))" -J --json-extended
```

See the [2.0 feature guide](../../V2.md) for the diagnostic commands.
The [capacity](../2026-12-24-capacity/REPORT.md#reproduction) and
[latency](../2026-12-24-latency/REPORT.md) workloads used the same
timing and offered-load settings as their archived examples.

### Rebuild the combined dashboard offline

The saved JSON reports below reproduced the 44-view HTML byte for byte.
Run these commands in Bash from the repository root with a new filename.

```bash
db=results/2026-12-26-v2-retest/dashboard
views=("$db"/{comparison,scaling,udp-comparison,wide-tcp,wide-udp,benchmarks,options,latency-load,tcp-capacity,udp-capacity}.json)
views+=("$db"/v2/{endpoint,tping,iping,ttrace,itrace,tmtr,imtr,latency,cps,pps,clients,streams,live}.json)
views+=("$db"/{streams,timeline,buffers,sequence,congestion,pps,duplex,dual-stack,deadlines,sla,mtu,soak,history,microburst,fairness,qos,profiles,one-way,connections,failover,mesh}.json)
./bloodyiperf --dashboard "$(IFS=,; echo "${views[*]}")" --graph retest.html
```
