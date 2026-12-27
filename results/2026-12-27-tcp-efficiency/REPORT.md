# BloodyiPerf 2.0.2 TCP efficiency

[Interactive dashboard](dashboard.html) · [TCP repeat](dashboard/tcp-repeat.html) · [Performance views](performance.html) · [Build hashes](build.sha256)

**Above 128 streams, CPU and memory fell while throughput rose.**
At 256, 512 and 1,024 streams each way, the six-trial median rates
grew by 9.7%, 2.0% and 2.0% over 2.0.1. The two processes used
8.2–9.6% fewer CPU cores. Retransmissions fell 92.1–95.4% and
sampled socket memory fell 2.2–37.3%.

**The 16–128 stream targets were only partly met.** Throughput fell
9.4–15.5% across that range. The repeat alone had fewer retries at all
four counts, but across all six runs the reduction held only at 128
streams. At 16, 32 and 64 the medians increased 30.3%, 20.8% and 10.0%.

At four streams, duplex rose just 0.5% to 253.89 Gbit/s, within the
observed variation. Forward throughput fell 2.9%. At eight streams,
duplex rose 12.6% to 410.83 Gbit/s and forward rose 6.5%. Retries
also rose at both duplex counts, from 3 to 31 and from 1 to 32.

Only the current BloodyiPerf tester and monitor ran. Comparisons use
[archived 2.0.1 results](../2026-12-26-tcp-tuning/REPORT.md),
[2.0.0 measurements](../2026-12-26-v2-retest/REPORT.md) and
[saved iperf3 3.22.2 data](../2026-12-25-iperf3-comparison/trials.csv).
The host was an AMD Ryzen 9 5900X with 24 logical CPUs in WSL2.
These measurements exercise IPv4 loopback in a single guest. They
cannot predict throughput or packet loss across two physical machines.

## TCP across six runs

![Duplex rates, CPU, retransmissions and kernel socket memory](tuning.svg)

Each point uses three trials from the [94-run suite](trials.csv) and
three from the [39-run TCP repeat](repeat/trials.csv). Both sets used
the same build. The [combined medians](tcp-medians.csv) use all six
values per metric, including slower trials. For an even number of values
the median averages the two middle values, so a retransmission median
can end in .5. The archived reference has three trials per case.

`-P` counts streams per direction. Each test used a one-second warm-up
and five measured seconds. Duplex adds the two receiver rates and
counts retransmissions on both senders. Retries per TiB divide
retransmissions by actual transmitted bytes scaled to TiB within each
trial. A dash in a change column means the baseline was zero.

| TCP | 2.0.1 Gbit/s | 2.0.2 Gbit/s | Change | 2.0.1 retries | 2.0.2 retries | Change | 2.0.2 retries/TiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Forward 1 | 42.37 | 41.27 | -2.6% | 0 | 0 | — | 0.00 |
| Forward 4 | 154.60 | 150.10 | -2.9% | 0 | 0 | — | 0.00 |
| Forward 8 | 241.38 | 257.14 | +6.5% | 0 | 0 | — | 0.00 |
| Forward 16 | 415.73 | 389.01 | -6.4% | 0 | 16.5 | — | 75.03 |
| Duplex 4 | 252.73 | 253.89 | +0.5% | 3 | 31 | +933.3% | 213.02 |
| Duplex 8 | 364.95 | 410.83 | +12.6% | 1 | 32 | +3100.0% | 136.47 |
| Duplex 16 | 508.66 | 430.00 | -15.5% | 33 | 43 | +30.3% | 177.13 |
| Duplex 32 | 494.26 | 435.01 | -12.0% | 295 | 356.5 | +20.8% | 1,431.82 |
| Duplex 64 | 498.60 | 447.26 | -10.3% | 553 | 608.5 | +10.0% | 2,426.29 |
| Duplex 128 | 488.06 | 442.08 | -9.4% | 2,521 | 1,660 | -34.2% | 6,531.90 |
| Duplex 256 | 371.47 | 407.44 | +9.7% | 6,547 | 518.5 | -92.1% | 2,248.31 |
| Duplex 512 | 364.82 | 371.94 | +2.0% | 9,686 | 449.5 | -95.4% | 2,114.20 |
| Duplex 1,024 | 364.72 | 371.96 | +2.0% | 14,997 | 969 | -93.5% | 4,557.99 |

### CPU and memory

CPU is combined client and server user plus system time divided by
elapsed time. One fully occupied logical CPU counts as one core.
Gbit/s per core uses the throughput and CPU of the same trial.
Memory columns use MiB. Peak RSS is the largest simultaneous sum of
resident memory samples from both processes. The kernel socket figure
adds the two endpoint peaks, which can occur at different times.
Socket sampling ran only above 128 streams. A dash indicates missing
measurements. The anonymous payload file is separate from these queues.

| TCP | 2.0.1 cores | 2.0.2 cores | Change | 2.0.2 Gbit/s per core | 2.0.1 RSS | 2.0.2 RSS | 2.0.1 sockets | 2.0.2 sockets |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Forward 1 | 1.53 | 1.55 | +0.7% | 26.64 | 6.89 | 6.72 | — | — |
| Forward 4 | 6.17 | 5.92 | -4.0% | 25.44 | 7.45 | 7.28 | — | — |
| Forward 8 | 11.77 | 11.55 | -1.8% | 21.97 | 8.20 | 8.01 | — | — |
| Forward 16 | 20.23 | 20.02 | -1.0% | 19.53 | 9.60 | 9.43 | — | — |
| Duplex 4 | 11.92 | 11.72 | -1.7% | 21.81 | 8.17 | 8.02 | — | — |
| Duplex 8 | 20.24 | 20.08 | -0.8% | 20.40 | 9.60 | 9.42 | — | — |
| Duplex 16 | 23.92 | 23.69 | -1.0% | 18.17 | 12.49 | 12.31 | — | — |
| Duplex 32 | 23.95 | 23.73 | -0.9% | 18.47 | 18.23 | 18.07 | — | — |
| Duplex 64 | 23.91 | 23.68 | -0.9% | 18.82 | 18.41 | 18.23 | — | — |
| Duplex 128 | 23.92 | 23.65 | -1.1% | 18.79 | 18.67 | 18.48 | — | — |
| Duplex 256 | 23.87 | 21.59 | -9.6% | 18.87 | 18.63 | 10.30 | 112.84 | 70.74 |
| Duplex 512 | 23.80 | 21.85 | -8.2% | 17.11 | 19.18 | 10.55 | 131.51 | 127.15 |
| Duplex 1,024 | 23.88 | 21.94 | -8.2% | 16.97 | 20.27 | 11.56 | 256.00 | 250.35 |

### Variation between sets

The [first set](medians.csv) includes controls and additional protocols.
The [repeat](repeat/medians.csv) cycles through the 13 TCP cases three
times. The range columns include every trial from both sets.

| TCP | Suite Gbit/s | Repeat Gbit/s | All six Gbit/s range | Suite retries | Repeat retries | All six retry range |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Forward 1 | 39.77 | 43.02 | 39.38–43.19 | 0 | 0 | 0–2 |
| Forward 4 | 148.81 | 153.18 | 135.96–158.07 | 31 | 0 | 0–31 |
| Forward 8 | 252.26 | 264.43 | 243.80–265.09 | 31 | 0 | 0–31 |
| Forward 16 | 383.17 | 417.99 | 358.79–419.06 | 32 | 0 | 0–155 |
| Duplex 4 | 253.16 | 258.93 | 246.88–264.21 | 62 | 0 | 0–93 |
| Duplex 8 | 390.67 | 417.20 | 330.38–424.63 | 63 | 31 | 4–446 |
| Duplex 16 | 415.53 | 448.03 | 381.87–461.93 | 69 | 30 | 14–137 |
| Duplex 32 | 419.68 | 444.33 | 398.90–456.76 | 408 | 237 | 217–474 |
| Duplex 64 | 414.26 | 465.73 | 401.69–470.18 | 1,057 | 351 | 326–1,141 |
| Duplex 128 | 420.98 | 460.01 | 379.17–463.46 | 2,593 | 1,291 | 1,001–2,764 |
| Duplex 256 | 404.35 | 422.12 | 371.40–434.88 | 838 | 77 | 50–942 |
| Duplex 512 | 372.74 | 371.13 | 341.57–399.53 | 412 | 487 | 204–1,073 |
| Duplex 1,024 | 372.58 | 371.34 | 367.79–392.23 | 936 | 1,240 | 348–1,612 |

### What the retransmissions show

Across the 24 duplex runs at 16–128 streams the senders recorded
17,446 retransmissions and 17,416 DSACK duplicates. The receiver
out-of-order counters were zero across these runs. Duplicate reports
are consistent with delayed acknowledgments or delayed processing, but
the counters cannot establish the cause or identify which retransmission
was unnecessary. No duplicate reports were subtracted from retransmissions.

The two sets varied markedly despite identical binaries and settings.
For example, at 64 streams, retries fell from 1,057 in the main suite
to 351 in the repeat. A comparison against a saved build cannot separate
host conditions from the impact of the code changes. The six-run result
at 64 streams was worse on both retransmission count and retries per TiB.

| TCP | 2.0.1 retries/TiB | 2.0.2 retries/TiB | 2.0.1 bytes resent | 2.0.2 bytes resent | 2.0.2 DSACKs | 2.0.2 out of order |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Duplex 4 | 20.87 | 213.02 | 3,072 | 63,488 | 31 | 31.5 |
| Duplex 8 | 4.82 | 136.47 | 2,048 | 65,536 | 31.5 | 93 |
| Duplex 16 | 114.27 | 177.13 | 67,584 | 88,064 | 43 | 0 |
| Duplex 32 | 1,042.30 | 1,431.82 | 604,160 | 730,112 | 356.5 | 0 |
| Duplex 64 | 1,954.05 | 2,426.29 | 1,132,544 | 1,246,208 | 608.5 | 0 |
| Duplex 128 | 9,297.10 | 6,531.90 | 5,163,008 | 3,399,680 | 1,660 | 0 |
| Duplex 256 | 30,987.88 | 2,248.31 | 13,377,944 | 1,061,888 | 518.5 | 0 |
| Duplex 512 | 45,556.21 | 2,114.20 | 19,836,928 | 920,576 | 420 | 0 |
| Duplex 1,024 | 72,219.76 | 4,557.99 | 30,713,856 | 1,984,512 | 416 | 0 |

[Per-trial TCP diagnostics](tcp-diagnostics.csv) include sender MSS,
workers, queue requests, sockets with retries, maximum retries on a
socket, duplicate selective acknowledgments (DSACKs), retransmitted
bytes and out-of-order counters. The loopback interface counts
kernel packets after segmentation or aggregation, including other
traffic. These counts differ from physical Ethernet frame counts.

## Main suite and iperf3

![Forward and duplex TCP compared with the previous release and iperf3](throughput.svg)

This comparison keeps three trials per case for each version.
The MiB columns show peak combined RSS. Host load differed between
sessions, especially during the 8- and 16-stream iperf3 runs.

| TCP streams per direction | 2.0.2 Gbit/s | 2.0.1 Gbit/s | iperf3 Gbit/s | 2.0.2 cores | iperf3 cores | 2.0.2 MiB | iperf3 MiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Forward 1 | 39.77 | 42.37 | 30.21 | 1.55 | 1.59 | 6.73 | 5.58 |
| Forward 4 | 148.81 | 154.60 | 86.10 | 5.93 | 6.30 | 7.29 | 6.40 |
| Forward 8 | 252.26 | 241.38 | 117.09 | 11.72 | 12.28 | 8.03 | 7.41 |
| Forward 16 | 383.17 | 415.73 | 210.63 | 20.07 | 16.27 | 9.43 | 9.68 |
| Duplex 4 | 253.16 | 252.73 | 127.99 | 11.75 | 12.42 | 8.02 | 7.52 |
| Duplex 8 | 390.67 | 364.95 | 225.25 | 20.04 | 16.25 | 9.41 | 9.66 |
| Duplex 16 | 415.53 | 508.66 | 169.84 | 23.65 | 19.81 | 12.31 | 14.00 |

The [scaling chart](scaling.svg) shows just the first set at 4–1,024
streams. In that set, the fixed 34-slot control reached 413.43 Gbit/s
at 16 streams each way, close to automatic sizing at 415.53 Gbit/s.
The ordinary-send control reached 346.14 Gbit/s. It also disables
automatic MSS and queue tuning, so it cannot isolate the cost of any
single change.

## What changed in the tester

- From four streams, senders spread their starting offsets across
  regions of the shared payload file. With default 128 KiB blocks the
  file takes 640 KiB at four streams and 1,152 KiB at eight. The maximum
  remains 2 MiB plus one block. Larger receive batches at 4–8 streams
  can also increase queue memory and latency.
- At 9–64 duplex streams the receive wake threshold is 1 MiB, the
  receive buffer request is 4 MiB and the send buffer request is
  192 KiB. Above 64 through 128, the receive and send requests fall
  to 3 MiB and 128 KiB. Linux may adjust these values.
- Above 128 automatic streams each endpoint used 11 data workers here,
  down from 64. Workers visit their own sockets in turn. Each tries a
  send and a receive per duplex pair. A complete pass without progress
  triggers a 20 µs sleep. Each worker owns its receive buffer and updates
  only its own counters.
- The large tests request 40 KiB for sends, 112 KiB for receives at
  129–256 streams and 96 KiB above 256. Reads and sends are capped at
  124 KiB through 256 streams and 112 KiB above 256. The payload remains
  cyclic across short writes.

The [queue policy](../../README.md#bulk-tcp-and-pacing) applies to eligible
unpaced synthetic TCP only. Both endpoints check loopback and the
negotiated 2 KiB MSS on every data socket. Explicit socket settings
including `-w 128K` retain their meaning. No host network setting changed.
The [pool table](../../README.md#scaling-up-to-1024-streams) shows the
capacity reserved before negotiation. `stream_workers` reports how many
data workers actually ran.

Short development trials explored different worker counts, grouping,
batch sizes and packet sizes. Larger segments sometimes reduced the
segment count while increasing bytes retransmitted. They were rejected.
A ten-worker candidate saved more CPU but lost throughput at 512 and
1,024 streams in its combined tests. Only the final build contributes new data to the comparisons.

## Verification and resources

Checks and lint passed for both Blood packages. All 135 tester and 7
monitor tests passed with the default pool and with 132 task slots.
Install and uninstall checks passed. The versioned tester and monitor
binaries matched the measured executables byte for byte. The tests
excluded the upstream interoperability suite. During development, a
paced capacity test once missed its confirmation and passed on rerun
without changes to the assertions.

Live checks at 129 streams covered forward, reverse, duplex and an
explicit window. With the process restricted to eight CPUs, the
automatic path used three workers per endpoint at 129, 256 and 257.
At 128 it used 64. With `-w 128K`, all four counts used the general
64-worker path. Every checked stream carried data.

The 94 main runs and 39 repeats produced 4,002 timestamped samples.
All 36,754 data sockets had nonzero bytes at both ends. The 78 bulk TCP
measurements used the expected worker count and negotiated 2 KiB MSS.

The monitor sampled separate client and server processes about every
200 ms. It excluded the first five samples and the last sample
from CPU and device deltas. The independent audit checked timestamps,
per-socket byte totals, retransmissions, packet loss and monitor results
against the original captures. The [suite pretrial log](pretrial.csv)
and [repeat log](repeat/pretrial.csv) record the idle CPU reading before
each run. The runner checked for 94% idle, with a bounded wait of about
45 seconds. A quiet start does not isolate the guest for the duration
of the trial.

All 133 trials started with at least 94.04% guest CPU idle. Loopback
and `eth0` recorded no interface drops. Guest-wide `eth0` traffic
peaked at trial averages of 2.08 Mbit/s received and 9.95 Mbit/s sent.
The highest trial averages on `sdd` were 21.79 MiB/s read, 76.51 MiB/s
written and 88.08% busy. These counters include unrelated activity.
The synchronized reverse file test wrote 4.77 MiB/s in the benchmark
processes.

The 256–1,024-stream UDP medians were about 200 Mbit/s combined with
zero median missing packets. Paced UDP and UDP offload each received
about 2 Gbit/s on 1.76 and 0.43 cores respectively. The largest
single-direction UDP loss was 0.889% in the paced test. Duplex SCTP
with two associations reached 2.79 Gbit/s.

## Dashboard coverage

The [combined dashboard](dashboard.html) opens on **TCP repeat**.
Use **Series** to isolate the main suite, the repeat, their combined
median or the archive. **TCP tuning** compares the three-trial suite
with the previous two releases and lets you select individual trial
metrics. The [performance dashboard](performance.html) contains only the
12 benchmark views. The complete dashboard adds [13 version 2 views](dashboard/v2/dashboard.html)
and 21 other diagnostics.

The one-second stream sweep found 1,024 active streams in each
direction and 11 client workers at the highest count. The separate
[eight-stream duplex latency run](supplemental/duplex8.svg) received
all 200 measured load probes. P95 round-trip time went from 0.182 ms
at idle to 0.871 ms at 421.67 Gbit/s combined. This test includes
latency probes and a ten-second load interval, so it stays separate
from the two sets of throughput measurements.

[Duplex TCP discovery](supplemental/tcp-capacity.html) confirmed
22.12 Gbit/s upload and 22.00 Gbit/s download.
[Reverse UDP discovery](supplemental/udp-capacity.html) confirmed
1.217 Gbit/s. These paced, two-stream searches require repeated passes
under the [capacity criteria](../../README.md#capacity-discovery).

Headless Chromium checks at widths of 1,440 and 390 pixels exercised
all 46 views, 484 metric selections and 77 series filters per layout.
A separate audit checked 753 chart readings against the recorded data.

## Reproducing the measurements

Run the standard and extended suites in a fresh directory. The example
uses the interface and disk names from this guest. Replace those names
on another machine.

```sh
make build monitor
out=results/repeat-2.0.2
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

### Repeat the TCP checks

Run the same tester and monitor again from the repository root. Use
the `peer` wrapper from the previous step in the same shell. This
repeat visits all 13 TCP cases per pass, excluding the control modes.

```sh
root="$out/repeat/resources"
mkdir -p "$root/raw" "$root/extended" "$root/wide"
for pass in 1 2 3; do
    for spec in tcp1 tcp4 duplex4 tcp8 duplex8 tcp16 duplex16 duplex32 duplex64 duplex128 duplex256 duplex512 duplex1024; do
        sub=raw
        program=./bloodyiperf
        label=$spec
        case "$spec" in
            tcp*) n=${spec#tcp}; set -- ;;
            duplex*) n=${spec#duplex}; set -- --bidir ;;
        esac
        if [ "$n" -gt 128 ]; then
            sub=wide
            label=tcp$n
            program=$peer
            set -- "$@" --max-streams 1024 -i 0
        elif [ "$n" -gt 16 ]; then
            sub=extended
        fi
        ./bench/monitor "$program" "$root/$sub/bloodyiperf-$label-$pass" eth0 sdd -O 1 -t 5 -P "$n" -l 128K "$@"
    done
done
for sub in raw extended wide; do
    (
        cd "$root"
        if [ "$sub" = raw ]; then set -- raw/*.csv; else cd "$sub"; set -- *.csv; fi
        for f in "$@"; do shift; set -- "$@" "${f%.csv}"; done
        "$monitor" --summary "$(getconf CLK_TCK)" 1 "$@" > summary.csv
    )
done
```

The repeat summaries cover [ordinary TCP](repeat/resources/summary.csv),
[32–128 streams](repeat/resources/extended/summary.csv) and
[256–1,024 streams](repeat/resources/wide/summary.csv). Group the two
trial tables by suite and workload and take each metric’s median across
the six matching measurements. Control runs stay in their own suites.

### Rebuild the dashboard offline

Run in Bash from the repository root with an unused output filename.

```bash
db=results/2026-12-27-tcp-efficiency/dashboard
views=("$db"/{tcp-repeat,tcp-tuning,comparison,scaling,udp-comparison,wide-tcp,wide-udp,benchmarks,options,latency-load,tcp-capacity,udp-capacity}.json)
views+=("$db"/v2/{endpoint,tping,iping,ttrace,itrace,tmtr,imtr,latency,cps,pps,clients,streams,live}.json)
views+=("$db"/{streams,timeline,buffers,sequence,congestion,pps,duplex,dual-stack,deadlines,sla,mtu,soak,history,microburst,fairness,qos,profiles,one-way,connections,failover,mesh}.json)
./bloodyiperf --dashboard "$(IFS=,; echo "${views[*]}")" --graph retest.html
```
