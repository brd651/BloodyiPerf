# BloodyiPerf 0.3.0 · Loopback rerun · 24 December 2026

[Expanded stream tests](../2026-12-24-streams/REPORT.md) · [Result labels and provenance](../README.md)

**All four network workloads used less CPU and peak process RSS than the
saved iperf3 medians.** TCP throughput increased against both saved
baselines. Paced UDP held its 200 Mbit/s aggregate target. The largest change
was four-stream duplex TCP, where 0.3.0 delivered 222.34 Gbit/s across both
directions while using 11.79 logical CPUs and 3.63 MiB of sampled peak RSS.

This is an IPv4 loopback comparison on WSL2. It measures endpoint software and
the local stack. The earlier iperf3 runs used ordinary sends, while 0.3.0
automatically uses Linux `sendfile` for bulk parallel streams. The matched
ordinary-send runs below isolate that difference. The measurements do not
establish physical link capacity or total memory use including kernel buffers.

[All medians](comparison.csv) · [19 new runs](summary.csv) · [Run JSON](raw/) ·
[Ordinary-send controls](control/) · [Socket samples](socket-samples.csv) ·
[Original results](../2026-12-24/REPORT.md)

## Network medians

The columns for iperf3 3.22.2 and BloodyiPerf 0.2.0 use the measurements in the
[previous summary](../2026-12-24/summary.csv). Only BloodyiPerf ran in this rerun.
The table uses receiver payload throughput, combined
client and server CPU, and the highest sampled sum of their resident memory
in each run. Each value is a median of three runs. A logical CPU at full
utilization is one core in this table.

| Workload | Metric | Saved iperf3 | Saved BloodyiPerf 0.2.0 | BloodyiPerf 0.3.0 | Change vs iperf3 |
| --- | --- | ---: | ---: | ---: | ---: |
| TCP × 1 | Gbit/s | 30.21 | 30.82 | 37.43 | +23.9% |
| | CPU cores | 1.591 | 1.693 | 1.376 | −13.5% |
| | Peak RSS, MiB | 5.58 | 6.54 | 2.54 | −54.6% |
| TCP × 4 | Gbit/s | 86.10 | 95.20 | 138.36 | +60.7% |
| | CPU cores | 6.297 | 6.782 | 6.121 | −2.8% |
| | Peak RSS, MiB | 6.40 | 8.09 | 2.95 | −53.9% |
| TCP × 4 each way | Combined Gbit/s | 127.99 | 148.10 | 222.34 | +73.7% |
| | CPU cores | 12.424 | 13.507 | 11.788 | −5.1% |
| | Peak RSS, MiB | 7.52 | 9.81 | 3.63 | −51.8% |
| UDP × 2 each way | Combined Mbit/s | 199.992 | 199.996 | 199.999 | At target |
| | CPU cores | 0.978 | 0.617 | 0.528 | −46.0% |
| | Peak RSS, MiB | 5.50 | 6.06 | 1.95 | −64.6% |

The new duplex medians were 111.45 Gbit/s forward and 110.88 Gbit/s reverse.
Combined throughput ranged from 210.58 to 230.27 Gbit/s, compared with
122.95–129.01 Gbit/s for the saved iperf3 runs. The 0.3.0 median was
18.88 Gbit/s per logical CPU against 10.28 for iperf3. These short tests
were not concurrent with the reference. The 2.8% CPU advantage for four
forward streams is small enough to warrant caution on a shared host.

## What changed

- The [build](../../Makefile) uses Blood's size-optimized static musl target.
  The original dynamic build loaded glibc and the dynamic loader into each
  endpoint. RSS counts shared mappings in both processes. A static build
  accounts for much of the RSS reduction.
- [TCP workers](../../iperf/workers.blood) share one immutable synthetic
  payload per sender process. For parallel bulk transfers of blocks of
  at least 32 KiB, the default path sends this block from a memory-backed
  file using independent offsets. The sender releases its staging buffer.
  Normal receive copies were enabled in every reported test. Single-stream
  TCP retained ordinary sends.
- Batched receive wake-ups use `SO_RCVLOWAT` at up to four blocks, capped at
  512 KiB, with a 2 ms polling timeout. Reads keep the requested block length.
  Larger queues can add latency. A user-specified window or fair-queue rate
  leaves the low-water setting untouched.
- [Paced sends](../../iperf/transfer.blood) now use deadlines and request
  writable events only when the socket would block. Receivers and senders
  allocate buffers only for the directions they need.

### Ordinary-send comparison

The six extra runs used `--copy-tx` with otherwise identical settings. Each
endpoint reported its actual `tx_method` in JSON. The ordinary-send tests
also used less CPU and process RSS than the saved iperf3 measurements.

| Workload | BloodyiPerf 0.3.0 send path | Gbit/s | CPU cores | Peak RSS, MiB |
| --- | --- | ---: | ---: | ---: |
| TCP × 4 | Ordinary send | 97.17 | 5.86 | 3.07 |
| TCP × 4 | Shared sendfile | 138.36 | 6.12 | 2.95 |
| TCP × 4 each way | Ordinary send | 144.26 | 11.71 | 3.86 |
| TCP × 4 each way | Shared sendfile | 222.34 | 11.79 | 3.63 |

Ordinary-send duplex throughput was 2.6% below the previous BloodyiPerf median
of 148.10 Gbit/s. The new default increased it by 50.1%. The shared send path
also increased the number of TCP retransmissions reported by Linux. The three
new duplex runs recorded 38, 58 and 40 total retransmissions across both
directions, compared with 5, 1 and 2 for BloodyiPerf 0.2.0. The reported rates
count bytes at the receiver.

### Socket memory outside RSS

A separate BloodyiPerf profile used the original and optimized binaries in
three alternating pairs of three-second duplex runs. There were 32 snapshots
per run. The sampler read thread-level voluntary context switches from
`/proc` and Linux `ss -ntm` for both endpoints on the test port. These
diagnostic runs are excluded from the throughput table.

| Median of three per-run estimates | BloodyiPerf 0.2.0 | BloodyiPerf 0.3.0 |
| --- | ---: | ---: |
| Voluntary context switches/s | 80,230 | 21,843 |
| Mean receive memory, MiB | 0.34 | 3.06 |
| Peak sampled receive memory, MiB | 0.51 | 6.72 |
| Mean queued send memory, MiB | 1.34 | 1.64 |

The lower process RSS comes with **higher kernel queue memory**. The
[socket samples](socket-samples.csv) also include the socket limits, which
are ceilings. The in-memory sendfile source adds 128 KiB per sending process
for these tests. The reference lacks matching socket measurements, so the
memory comparison with iperf3 is confined to process RSS.

## NIC, disk and file test

The standard 13 runs produced 390 resource snapshots. The controls added
180. `lo` carried the traffic. Its RX counter includes both directions and
protocol overhead. `eth0` and `sdd` show guest-wide activity. No physical NIC
or drive was exercised directly.

| BloodyiPerf 0.3.0 | Guest CPU busy | lo RX, Gbit/s | eth0 RX / TX, Mbit/s | sdd read / write, MiB/s | sdd busy |
| --- | ---: | ---: | ---: | ---: | ---: |
| TCP × 1 | 5.84% | 37.493 | 0.032 / 0.021 | 0 / 0.019 | 0% |
| TCP × 4 | 25.94% | 139.381 | 0.057 / 0.036 | 0 / 0.003 | 0% |
| TCP × 4 each way | 49.98% | 222.582 | 0.034 / 0.022 | 0.002 / 0.141 | 0% |
| UDP × 2 each way | 2.09% | 0.205 | 0.038 / 0.025 | 0 / 0.092 | 0% |
| TCP to file, one run | 0.28% | 0.040 | 0.055 / 0.048 | 0.006 / 5.002 | 4.17% |

- Network-only runs recorded zero process storage reads or writes and zero
  interface drops within the sample windows. The lowest guest MemAvailable
  was 14,301 MiB. UDP reported zero missing datagrams forward and 2, 2 and
  3 reverse out of about 52,000 per run. Differing warm-up and stop times can
  influence these counts.
- The single [file test](raw/bloodyiperf-file-1.json) delivered 40.037 Mbit/s
  and recorded 4.768 MiB/s in process storage writes. Peak RSS fell from
  6.29 to 2.08 MiB. CPU rose from 0.0109 to 0.0152 cores, a difference of
  two ticks in the sampled window. There is no saved iperf3 file run.
  The temporary 30,081,024-byte sink including warm-up was removed.

## Measurement and verification

The host was the same WSL2 Linux x86-64 guest with an AMD Ryzen 9 5900X,
24 logical CPUs, cubic congestion control and 100 clock ticks/s. Blood
0.0.22 was built with Clang 21 and Ubuntu musl-dev 1.2.5-3build1. The
[resource monitor](../../bench/main.blood) sampled two separate processes every
200 ms. Each run used a one-second warm-up followed by five measured seconds.
The [summary calculation](../../bench/summary.blood) uses samples 6 through 29,
roughly 1.2–5.8 seconds after launch. Rates use actual monotonic elapsed time.

The per-run rates, CPU ticks, sample maxima and NIC and disk rates were
checked against raw data. All streams carried data. The original reference
summary and all 36 original iperf3 files were verified against checksums
taken before tuning. No iperf3 process was launched.

| Input | SHA-256 |
| --- | --- |
| Original summary before relabeling | `e53d78b77a82b68c5b84a4bd3bc74b7bb00f0bb53ea6e1b8847a84ca249dd493` |
| BloodyiPerf 0.2.0 | `2f813369eefe1f8cf8118416cafef5bb485b7b61feba3c95253628e7745d21a6` |
| BloodyiPerf 0.3.0 | `21ca22ea541b8bbbdf21cc2aa237947c11eaeb730418f1155e75f413f7023eb7` |

## Reproduce the BloodyiPerf workload mix

From the project root run `make optimized monitor`. The tested command sequence
below uses a new output directory and a new 30 MB sink file. Adjust device
names for another Linux system. Rerunning this sequence starts only BloodyiPerf
executables for the benchmarks. The file test includes the warm-up bytes.

```sh
set -eu
out=results/repeat-bloodyiperf
mkdir "$out" "$out/raw" "$out/control"
measure_bloodyiperf() {
    prefix=$1
    shift
    ./bench/monitor ./bloodyiperf "$out/$prefix" eth0 sdd -t 5 -O 1 "$@"
}
for pass in 1 2 3; do
    measure_bloodyiperf "raw/bloodyiperf-tcp1-$pass" -P 1 -l 128K
    measure_bloodyiperf "raw/bloodyiperf-tcp4-$pass" -P 4 -l 128K
    measure_bloodyiperf "raw/bloodyiperf-duplex-$pass" -P 4 -l 128K --bidir
    measure_bloodyiperf "raw/bloodyiperf-udp-$pass" -P 2 -u -b 50M -l 1200 --bidir
done
measure_bloodyiperf raw/bloodyiperf-file-1 -R -l 64K -b 40M -F "$out/sink.bin" --sync
for pass in 1 2 3; do
    measure_bloodyiperf "control/bloodyiperf-tcp4-$pass" -P 4 -l 128K --copy-tx
    measure_bloodyiperf "control/bloodyiperf-duplex-$pass" -P 4 -l 128K --bidir --copy-tx
done
cd "$out"
set --
for file in raw/*.csv control/*.csv; do set -- "$@" "${file%.csv}"; done
../../bench/monitor --summary "$(getconf CLK_TCK)" 1 "$@" >summary.csv
```

The reference inputs for [comparison.csv](comparison.csv) are
[the previous summary](../2026-12-24/summary.csv) and [this run's summary](summary.csv).
Group each by program, workload and send mode. For each run add
`received_mbps` and `reverse_received_mbps` and divide by 1,000 for
combined Gbit/s. For a reverse-only run, the first field holds the
server-to-client rate. Convert `combined_cpu_pct` to cores by dividing by
100. Take the median of each metric across repetitions, including the
per-run throughput-to-core ratio. Duplex totals are medians of sums, which
can differ from the sum of the direction medians.
