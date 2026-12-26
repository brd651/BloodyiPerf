# BloodyiPerf 1.6.0 vs iperf3 3.22.2

[All 63 trials](trials.csv) · [BloodyiPerf resource measurements](summary.csv) ·
[Archived iperf3 measurements](../2026-12-24/summary.csv) · [Release binaries](https://github.com/brd651/BloodyiPerf/releases/tag/v1.6.0)

At 16 TCP streams BloodyiPerf received **344.40 Gbit/s** one way.
With 16 simultaneous streams in each direction, it received **403.06 Gbit/s**
combined across 32 data connections. The 8- and 16-stream measurements
extend the BloodyiPerf scaling results. The iperf3 archive ends at four
TCP streams per direction and two UDP streams per direction.

With four TCP streams in each direction, BloodyiPerf received **256.76 Gbit/s**
in total. The archived iperf3 median was **127.99 Gbit/s**. BloodyiPerf used
7.2% less combined process CPU and 25.9% less sampled peak resident memory
at that stream count. The tests ran on IPv4 loopback inside one WSL2 guest.
The rates measure local payload delivery and do not predict physical NIC speeds.

![Default TCP throughput for 1 to 16 streams per direction. The values are also in the table below.](throughput.svg)

## TCP results

For each workload we ran BloodyiPerf with its default send path and with
`--copy-tx`. The latter uses ordinary sends like the archived iperf3 runs.
It also disables [automatic loopback tuning](../../README.md#bulk-tcp-and-pacing),
including the 2 KiB MSS request. The difference between the two BloodyiPerf
rows therefore includes more than the cost of copying data. A dash in the
comparison column indicates a reference row or an unavailable baseline.

| Streams | Program | Gbit/s | vs iperf3 | Range, Gbit/s | CPU cores | Peak RSS, MiB | Gbit/s per core | Retransmits by run |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 one way | iperf3 | 30.21 | — | 30.14–30.83 | 1.59 | 5.58 | 18.99 | 1, 0, 0 |
| 1 one way | BloodyiPerf | 42.50 | +40.7% | 42.22–43.84 | 1.51 | 4.36 | 28.88 | 32, 0, 0 |
| 1 one way | BloodyiPerf `--copy-tx` | 36.02 | +19.2% | 35.69–36.40 | 1.37 | 4.50 | 26.23 | 0, 0, 0 |
| 4 one way | iperf3 | 86.10 | — | 82.40–88.87 | 6.30 | 6.40 | 13.67 | 0, 0, 0 |
| 4 one way | BloodyiPerf | 150.19 | +74.4% | 143.31–150.50 | 6.01 | 4.90 | 25.04 | 31, 0, 0 |
| 4 one way | BloodyiPerf `--copy-tx` | 117.47 | +36.4% | 103.95–118.61 | 5.81 | 5.01 | 20.27 | 0, 0, 0 |
| 8 one way | BloodyiPerf | 227.40 | — | 195.43–254.39 | 11.63 | 5.59 | 19.55 | 3, 65, 0 |
| 8 one way | BloodyiPerf `--copy-tx` | 149.68 | — | 148.51–154.23 | 11.79 | 5.70 | 12.60 | 10, 1, 3 |
| 16 one way | BloodyiPerf | 344.40 | — | 342.08–362.14 | 19.65 | 6.94 | 17.76 | 31, 0, 0 |
| 16 one way | BloodyiPerf `--copy-tx` | 270.00 | — | 266.72–276.44 | 19.65 | 7.08 | 13.72 | 4, 5, 9 |
| 4 each way | iperf3 | 127.99 | — | 122.95–129.01 | 12.42 | 7.52 | 10.28 | 1, 1, 0 |
| 4 each way | BloodyiPerf | 256.76 | +100.6% | 254.76–269.28 | 11.53 | 5.58 | 22.31 | 31, 0, 0 |
| 4 each way | BloodyiPerf `--copy-tx` | 145.63 | +13.8% | 144.83–148.85 | 11.54 | 5.82 | 12.83 | 0, 2, 0 |
| 8 each way | BloodyiPerf | 362.82 | — | 356.35–366.52 | 19.00 | 6.94 | 18.88 | 0, 0, 34 |
| 8 each way | BloodyiPerf `--copy-tx` | 269.46 | — | 255.78–282.13 | 19.66 | 7.21 | 13.70 | 7, 1, 3 |
| 16 each way | BloodyiPerf | 403.06 | — | 395.11–445.46 | 23.21 | 9.70 | 17.78 | 75, 19, 59 |
| 16 each way | BloodyiPerf `--copy-tx` | 394.90 | — | 353.09–399.12 | 23.53 | 9.93 | 16.72 | 112, 62, 85 |

Moving from 8 to 16 streams increased median one-way throughput by
**51.5%** and combined bidirectional throughput by **11.1%**.
At 16 streams each way, each endpoint used 32 data workers. Together the
two processes used a median of 23.21 of the guest's 24 logical CPUs.

For the three workloads with matching iperf3 runs, the nine default
BloodyiPerf trials reported 94 retransmissions, all in the first pass.
The nine ordinary-send trials reported two and the nine archived iperf3
trials reported three. The additional 8- and 16-stream trials reported
286 retransmissions with default sends and 302 with ordinary sends
across 12 runs per mode. These are sender counts. Different transfer
volumes and segment sizes make these totals unsuitable as packet loss rates.

## Paced UDP results

Each workload targeted 100 Mbit/s per direction with 1,200-byte datagrams.
Per-stream rates were 50, 12.5 and 6.25 Mbit/s at 2, 8 and 16 streams
respectively. This tests resource use and delivery at a fixed offered load.

| Streams each way | Program | Combined Mbit/s | CPU cores | Peak RSS, MiB | Missing datagrams by run |
| ---: | --- | ---: | ---: | ---: | ---: |
| 2 | iperf3 | 199.992 | 0.98 | 5.50 | 0, 0, 0 |
| 2 | BloodyiPerf | 199.987 | 0.52 | 3.89 | 2, 5, 3 |
| 8 | BloodyiPerf | 200.034 | 0.20 | 3.90 | 0, 0, 0 |
| 16 | BloodyiPerf | 200.087 | 0.17 | 3.90 | 0, 0, 0 |

With two streams each way, all 10 missing datagrams reported by BloodyiPerf
were in the reverse direction. The receiver counted roughly 156,000 datagrams in that direction
across the three runs. Session boundaries and datagrams still in flight
can affect these counts.

## How we measured

- **Host.** AMD Ryzen 9 5900X, 24 logical CPUs, Linux 6.18.58.1 on WSL2,
  CUBIC and a loopback MTU of 65,536 bytes. Each program used its own
  client and server in separate processes on 127.0.0.1.
- **Versions.** The December 25, 2026 trials used the Linux x86-64 tester
  and monitor from [v1.6.0](https://github.com/brd651/BloodyiPerf/tree/v1.6.0),
  verified with the [release checksums](https://github.com/brd651/BloodyiPerf/releases/download/v1.6.0/bloodyiperf-1.6.0-linux-x86_64.sha256).
  We reused the [December 24 iperf3 runs](../2026-12-24/REPORT.md#method)
  without rerunning iperf3. There are no archived iperf3 results at 8 or
  16 streams. Host load can vary between sessions. Three short runs per
  case give limited evidence about performance on other hosts.
- **Rates.** Each trial used one warm-up second and five measured seconds.
  TCP used 128 KiB blocks without a rate limit. We added both receiver rates
  within each duplex trial, then took the median of three trials. Ratios and
  percentage changes use unrounded medians. The 8- and 16-stream trials
  ran in a later session on the same guest with the same release binaries.
- **Resources.** The [sampler](../../bench/summary.blood) recorded 30 samples
  at 200 ms intervals. Samples 6 through 29 exclude warm-up and shutdown.
  One CPU core equals 100% combined client and server utilization. Peak RSS
  is the largest simultaneous sum of their resident memory samples. It
  excludes kernel socket memory and can count shared pages twice.
  We computed Gbit/s per core per trial, then took its median. Each column
  shows its own median except for the ranges and individual counts.
- **Records.** [Default JSON](raw/) and [ordinary-send JSON](control/)
  contain the new endpoint results. The [trial CSV](trials.csv) links each
  record to a source summary by file and run name. Retransmissions and
  missing datagrams come from the corresponding client JSON. The archived
  [iperf3 medians](../2026-12-24-queues/comparison.csv) also include those
  counters. The original iperf3 JSON contains host identifiers and stays local.

## Repeat the BloodyiPerf measurements

Place both verified standalone binaries in `dist/` with execute permission.
Run from the project root with a fresh output directory. Adjust `eth0` and
`sdd` for the local guest. These devices record background activity while
the test traffic flows over loopback.

```sh
set -eu
unset BLOOD_THREADS
tester=$PWD/dist/bloodyiperf-1.6.0-linux-x86_64
monitor=$PWD/dist/bloodyiperf-monitor-1.6.0-linux-x86_64
mkdir results/repeat-1.6.0
cd results/repeat-1.6.0
mkdir raw control
measure() {
    prefix=$1
    shift
    "$monitor" "$tester" "$prefix" eth0 sdd -t 5 -O 1 "$@"
}
for pass in 1 2 3; do
    measure "raw/bloodyiperf-tcp1-$pass" -P 1 -l 128K
    measure "raw/bloodyiperf-tcp4-$pass" -P 4 -l 128K
    measure "raw/bloodyiperf-duplex4-$pass" -P 4 -l 128K --bidir
    measure "raw/bloodyiperf-udp2-$pass" -P 2 -u -b 50M -l 1200 --bidir
    measure "control/bloodyiperf-tcp4-$pass" -P 4 -l 128K --copy-tx
    measure "control/bloodyiperf-duplex4-$pass" -P 4 -l 128K --bidir --copy-tx
done
for pass in 1 2 3; do
    measure "control/bloodyiperf-tcp1-$pass" -P 1 -l 128K --copy-tx
done
for pass in 1 2 3; do
    for n in 8 16; do
        measure "raw/bloodyiperf-tcp$n-$pass" -P "$n" -l 128K
        measure "raw/bloodyiperf-duplex$n-$pass" -P "$n" -l 128K --bidir
        measure "raw/bloodyiperf-udp$n-$pass" -P "$n" -u -b "$((100000000 / n))" -l 1200 --bidir
    done
    for n in 8 16; do
        measure "control/bloodyiperf-tcp$n-$pass" -P "$n" -l 128K --copy-tx
        measure "control/bloodyiperf-duplex$n-$pass" -P "$n" -l 128K --bidir --copy-tx
    done
done
set --
for f in raw/*.csv control/*.csv; do set -- "$@" "${f%.csv}"; done
"$monitor" --summary "$(getconf CLK_TCK)" 1 "$@" > summary.csv
```
