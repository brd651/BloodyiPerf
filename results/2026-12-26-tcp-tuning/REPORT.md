# BloodyiPerf 2.0.1 TCP tuning

[Open the combined dashboard](dashboard.html) · [Performance](performance.html) ·
[Individual trials](trials.csv) · [Medians](medians.csv) · [Build hashes](build.sha256)

At **16 TCP streams per direction**, combined receiver throughput
reached **508.66 Gbit/s**, up 13.4% from [2.0.0](../2026-12-26-v2-retest/REPORT.md)
and 7.1% above [1.7.1](../2026-12-25-grouped-tcp/REPORT.md).
Forward-only throughput rose 12.5%, from 369.67 to 415.73 Gbit/s.
Duplex retransmissions at 16 increased from 27 to 33.

At **256, 512 and 1,024 streams per direction**, throughput increased
at every measured count while both retransmissions and sampled kernel
socket memory fell. The tradeoff was higher CPU consumption and slightly
higher process RSS. These are medians from **IPv4 loopback** in one
WSL2 guest. Earlier releases and iperf3 appear only as stored measurements
from different times. No physical link carried the benchmark traffic.

![Comparison of receiver rate, retransmissions and socket memory](tuning.svg)

## Paired results

Each column is the median of three runs with a one-second warm-up and
five measured seconds. Counts sum both senders. Rates sum both receivers.
The socket measurement is the sum of the two endpoints’ sampled peaks.
Those peaks can occur at different times. Only trials above 128 streams
collected this counter. A dash means no reading was collected.

| Streams each way | 2.0.0 Gbit/s | 2.0.1 Gbit/s | Change | 2.0.0 retransmits | 2.0.1 retransmits | Change | 2.0.0 socket MiB | 2.0.1 socket MiB | Change |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 4 | 262.96 | 252.73 | -3.9% | 0 | 3 | — | — | — | — |
| 8 | 383.58 | 364.95 | -4.9% | 1 | 1 | +0.0% | — | — | — |
| 16 | 448.47 | 508.66 | +13.4% | 27 | 33 | +22.2% | — | — | — |
| 32 | 505.63 | 494.26 | -2.2% | 32 | 295 | +821.9% | — | — | — |
| 64 | 501.27 | 498.60 | -0.5% | 325 | 553 | +70.2% | — | — | — |
| 128 | 490.71 | 488.06 | -0.5% | 914 | 2,521 | +175.8% | — | — | — |
| 256 | 364.92 | 371.47 | +1.8% | 7,867 | 6,547 | -16.8% | 121.45 | 112.84 | -7.1% |
| 512 | 342.43 | 364.82 | +6.5% | 18,570 | 9,686 | -47.8% | 227.77 | 131.51 | -42.3% |
| 1,024 | 329.19 | 364.72 | +10.8% | 34,515 | 14,997 | -56.5% | 413.78 | 256.00 | -38.1% |

At 4, 8, 32, 64 and 128 streams, median duplex throughput fell by
0.5–4.9%. At 32, 64 and 128 streams retransmissions rose. In a second
three-run check, using the old single shared block for these counts
gave lower median rates (459, 458 and 457 Gbit/s) and retransmission
counts of 183, 719 and 2,252. That adjustment did not consistently
recover the earlier results. The cause of these differences remains unresolved.

### CPU and memory costs

| Streams each way | 2.0.0 retransmits/TiB | 2.0.1 retransmits/TiB | 2.0.0 cores | 2.0.1 cores | 2.0.0 RSS MiB | 2.0.1 RSS MiB | Retransmitted bytes change |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 16 | 105.27 | 114.27 | 23.49 | 23.92 | 12.46 | 12.49 | +22.2% |
| 256 | 37,904.42 | 30,987.88 | 22.29 | 23.87 | 18.55 | 18.63 | -96.8% |
| 512 | 95,572.89 | 45,556.21 | 22.35 | 23.80 | 19.05 | 19.18 | -97.8% |
| 1,024 | 193,507.59 | 72,219.76 | 21.31 | 23.88 | 20.00 | 20.27 | -98.0% |

Above 128 streams, CPU rose by 6.5–12.1%. At 256 streams, throughput rose
less than CPU use. At 512, throughput per core was nearly flat. At 1,024,
it fell slightly. The 2 KiB MSS changes the number of segments per byte.
Retransmitted bytes fell by more than 96% across the high counts.
Process RSS excludes the payload file and kernel socket queues.

### Individual 2.0.1 runs

| Streams each way | Received Gbit/s | Retransmits | Socket MiB |
| ---: | --- | --- | --- |
| 16 | 511.41 / 507.87 / 508.66 | 34 / 33 / 31 | — / — / — |
| 256 | 371.47 / 384.73 / 343.88 | 6,547 / 6,281 / 11,048 | 104.16 / 112.84 / 118.72 |
| 512 | 358.61 / 364.82 / 373.48 | 11,414 / 9,325 / 9,686 | 128.85 / 131.51 / 135.56 |
| 1,024 | 357.84 / 364.72 / 375.50 | 19,293 / 14,997 / 14,224 | 279.49 / 256.00 / 255.99 |

The 256-stream gain was the smallest. Its third run was slower and had
more retransmissions than the saved 2.0.0 median. Differences this small
can change with scheduling and competing load. These three trials establish
the observed median, with no guarantee for an individual run.

## Comparison through 16 streams

![Forward and duplex TCP throughput](throughput.svg)

| TCP streams per direction | 2.0.1 Gbit/s | 2.0.0 Gbit/s | iperf3 Gbit/s | 2.0.1 cores | iperf3 cores | 2.0.1 MiB | iperf3 MiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Forward 1 | 42.37 | 43.29 | 30.21 | 1.53 | 1.59 | 6.89 | 5.58 |
| Forward 4 | 154.60 | 157.59 | 86.10 | 6.17 | 6.30 | 7.45 | 6.40 |
| Forward 8 | 241.38 | 255.60 | 117.09 | 11.77 | 12.28 | 8.20 | 7.41 |
| Forward 16 | 415.73 | 369.67 | 210.63 | 20.23 | 16.27 | 9.60 | 9.68 |
| Duplex 4 | 252.73 | 262.96 | 127.99 | 11.92 | 12.42 | 8.17 | 7.52 |
| Duplex 8 | 364.95 | 383.58 | 225.25 | 20.24 | 16.25 | 9.60 | 9.66 |
| Duplex 16 | 508.66 | 448.47 | 169.84 | 23.92 | 19.81 | 12.49 | 14.00 |

The [iperf3 3.22.2 measurements](../2026-12-25-iperf3-comparison/trials.csv)
are archived. No iperf3 trials were run for this update. There is no
matching iperf3 baseline above 16 streams.

## Resource and regression checks

The final tester and monitor passed native checks, lint, 133 tester tests,
seven monitor tests and the installation suite. Eight additional live
duplex checks verified the queue settings on both endpoints with
automatic buffers and with `-w 128K` at 128, 129, 256 and 257 streams.
Every stream transferred data. A rebuild matched the measured binary
byte for byte. No upstream interoperability suite was run for this
performance-only rerun.

The [94 trial records](trials.csv) cover 55 standard, 21 extended and
18 high-count tests. An independent check recalculated resource deltas
and delivery totals from 2,829 timestamped samples and the endpoint
reports. All 24,403 data sockets recorded payload on both ends.
The 16-stream fixed 34-slot control reached 512.24 Gbit/s duplex.
The ordinary-send control reached 351.12 Gbit/s. Both used the same
binary as the automatic run.

- The 256–1,024-stream UDP runs received approximately 200 Mbit/s
  combined with no reported missing packets. The 1 Gbit/s per direction
  paced run had a worst single-trial direction loss of 0.354%.
- UDP offload and the non-offloaded paced test each received about
  2 Gbit/s combined. Median CPU was 0.39 and 1.64 cores respectively.
  Two-association duplex SCTP received 3.56 Gbit/s.
- Loopback and `eth0` recorded no interface drops. Other guest activity
  contributed to the `eth0` and `sdd` measurements. The peak observed
  trial averages were 0.62 Mbit/s RX, 6.31 Mbit/s TX, 1.15 MiB/s
  disk reads, 15.78 MiB/s writes and 1.68% disk busy time.
  The synchronized reverse file trial wrote 4.77 MiB/s in the benchmark
  processes.

## Dashboard coverage

The [combined dashboard](dashboard.html) opens on **TCP tuning**. Its
metric menu covers throughput, retransmissions, socket memory, CPU,
RSS and retransmitted bytes. Both the [performance dashboard](performance.html)
and [standalone comparison](dashboard/tcp-tuning.html) work offline.

The 45 views include 11 performance reports, [13 v2 views](dashboard/v2/dashboard.html)
and 21 other diagnostics. The independent one-second stream sweep found
all 1,024 streams active in both directions. The main comparison uses
the three longer trials. The [latency test](supplemental/duplex8.svg)
received all 300 probes. Its 95th-percentile RTT rose from 0.188 ms at
idle to 0.720 ms during an eight-stream duplex load.

[Duplex TCP discovery](supplemental/tcp-capacity.html) confirmed
18.15 Gbit/s upload and 18.22 Gbit/s download.
[Reverse UDP discovery](supplemental/udp-capacity.html) confirmed
1.084 Gbit/s. These two-stream searches use pacing and acceptance
criteria. See [capacity discovery](../../README.md#capacity-discovery)
for how they assess a sustainable rate.

Browser checks on 1,440 and 390 pixel layouts exercised 455 metric
selections and 72 group filters across the 45 views. A separate audit
verified 197 chart readings against the recorded results.

## How the TCP changes work

In 2.0.0, TCP tests above 128 streams set a 128 KiB window as a
safety default. The loopback eligibility check treated it like an explicit
`-w`. The saved high-count runs used an effective MSS around 65 KiB and
missed both the aligned send path and the bound on unsent data. Many
retransmitted segments also had corresponding duplicate selective
acknowledgments (DSACKs). Those counts suggest redundant retransmissions on loopback.
They do not establish a physical packet loss rate.

BloodyiPerf 2.0.1 marks the automatic window during negotiation.
Both endpoints check the actual loopback addresses and effective 2 KiB
MSS before applying the [queue settings](../../README.md#bulk-tcp-and-pacing).
At 129–256 streams, readers have room for a second large send and wake
at 48 KiB. At 257–1,024 they wake at 32 KiB and use a smaller receive
buffer. Both groups request a 4 KiB unsent threshold. The default
128-stream admission limit and the requirement for both peers to opt
in remain in place. Explicit `-w` still wins, including `-w 128K`.
UDP and non-loopback TCP keep their existing buffer policy for standalone runs. A mixed TCP
sweep applies each trial’s standalone policy.

At 9–16 streams, readers can batch up to the 2 MiB wake threshold.
Each read still respects `-l` and a waiting worker retries after 2 ms.
The larger batch may increase latency and queued memory. A single
immutable file now supplies different starting regions for concurrent
senders. At the default block size that file grows from 0.25 MiB to
2.125 MiB per sending endpoint at 16 and 256 streams, and to 1.125 MiB
at 512 and 1,024. The file uses kernel-backed memory outside socket
queues. Worker counters are spaced eight 64-bit cells apart. The worker
limit stays at 64 per endpoint. Normal receive copies remain enabled.

The first candidate with a 48 KiB send request and 112 KiB receive request
at all high counts reached just 334.32 Gbit/s at 256 streams. That prompted
the separate 129–256 policy and payload work. The charts exclude tuning
trials and use one [final build](build.sha256). The tests measure the
combined effect of the changes. The results do not isolate the cause of
the earlier 16-stream drop.

## Reproducing the measurements

The monitor ran separate client and server processes on IPv4 loopback
in the same WSL2 guest with an AMD Ryzen 9 5900X and 24 logical CPUs.
Each rate uses received bytes in both directions divided by their
respective durations. Each trial counts both senders’ retransmissions.
The per-TiB figure divides the sum by actual transmitted TiB.
CPU is the sum of both processes’ user and system time divided by
elapsed time. One core is 100%. The sampler excluded the first five
samples and the final sample from CPU and device deltas. [Guest idle CPU](pretrial.csv) was at least 95% immediately before
92 of the 94 trials, with a minimum of 93.15% across the full set.
Other host and guest work could still run during measurement.

Run the standard and extended suites in a fresh directory. The example
uses the interface and disk names from this guest. Replace those names
on another machine.

```sh
make build monitor
out=results/repeat-2.0.1
mkdir "$out"
sh bench/run-streams.sh "$out/resources" eth0 sdd
sh bench/run-extended.sh "$out/resources" eth0 sdd
```

For high counts the monitor needs a one-shot server that explicitly
allows 1,024 streams. Check descriptor limits first. Use the following
from the repository root after the build above.

```sh
set -eu
unset BLOOD_THREADS
wide="$out/resources/wide"
mkdir "$wide"
peer=$(mktemp)
trap 'unlink "$peer"' EXIT
cat > "$peer" <<'SH'
#!/bin/sh
set -eu
if [ "$1" = -s ]; then set -- "$@" --max-streams 1024; fi
exec ./bloodyiperf "$@"
SH
chmod 700 "$peer"
for pass in 1 2 3; do
    for n in 256 512 1024; do
        set -- -O 1 -t 5 --bidir --max-streams 1024 -P "$n" -i 0
        ./bench/monitor "$peer" "$wide/bloodyiperf-tcp$n-$pass" eth0 sdd "$@" -l 128K
        ./bench/monitor "$peer" "$wide/bloodyiperf-udp$n-$pass" eth0 sdd "$@" -u -l 1200 -b "$((100000000/n))"
    done
done
monitor="$PWD/bench/monitor"
(
    cd "$wide"
    set --
    for f in *.csv; do set -- "$@" "${f%.csv}"; done
    "$monitor" --summary "$(getconf CLK_TCK)" 1 "$@" > summary.csv
)
```

The [standard](resources/summary.csv), [extended](resources/extended/summary.csv)
and [high-count](resources/wide/summary.csv) summaries preserve the
measurement windows. The [per-trial CSV](trials.csv) includes the
TCP counters. Raw throughput captures stay local because they can
contain peer identifiers and session cookies.

### Rebuild the dashboard offline

Run in Bash from the repository root with an unused output filename.

```bash
db=results/2026-12-26-tcp-tuning/dashboard
views=("$db"/{tcp-tuning,comparison,scaling,udp-comparison,wide-tcp,wide-udp,benchmarks,options,latency-load,tcp-capacity,udp-capacity}.json)
views+=("$db"/v2/{endpoint,tping,iping,ttrace,itrace,tmtr,imtr,latency,cps,pps,clients,streams,live}.json)
views+=("$db"/{streams,timeline,buffers,sequence,congestion,pps,duplex,dual-stack,deadlines,sla,mtu,soak,history,microburst,fairness,qos,profiles,one-way,connections,failover,mesh}.json)
./bloodyiperf --dashboard "$(IFS=,; echo "${views[*]}")" --graph retest.html
```
