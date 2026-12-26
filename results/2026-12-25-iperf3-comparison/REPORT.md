# BloodyiPerf 1.6.0 vs iperf3 3.22.2

[All 81 trials](trials.csv) · [BloodyiPerf resources](summary.csv) ·
[iperf3 at 8 and 16 streams](iperf3.csv) · [Earlier iperf3 results](../2026-12-24/summary.csv) ·
[Release binaries](https://github.com/brd651/BloodyiPerf/releases/tag/v1.6.0)

At **16 TCP streams each way** (32 data connections), median combined
throughput reached **403.06 Gbit/s** for BloodyiPerf and **169.84 Gbit/s** for iperf3.
With 16 one-way streams, the two tools delivered **344.40** and
**210.63 Gbit/s**, respectively.

Each bar shows the median of three five-second trials on IPv4 loopback in
one Linux WSL2 guest. These rates measure the programs and local network
stack. Physical link speeds can differ.

**The guest had more background activity during the new iperf3 runs.**
For example, at 16 TCP streams each way, median guest CPU utilization was
99.2% for iperf3 and 99.6% for BloodyiPerf. The two test processes accounted
for 19.81 and 23.21 of 24 logical CPUs, respectively. This leaves a larger
share of guest activity outside the iperf3 processes. The measurements
cannot isolate the effect of that activity on the throughput gap.

![Default TCP throughput for 1 to 16 streams per direction. The values are also in the table below.](throughput.svg)

## TCP results

For each workload we ran BloodyiPerf with its default send path and with
`--copy-tx`. The latter uses ordinary sends like the iperf3 runs.
It also disables [automatic loopback tuning](../../README.md#bulk-tcp-and-pacing),
including the 2 KiB MSS request. The difference between the two BloodyiPerf
rows therefore includes more than the cost of copying data. A dash in the
comparison column indicates the iperf3 reference row.

| Streams | Program | Gbit/s | vs iperf3 | Range, Gbit/s | CPU cores | Peak RSS, MiB | Gbit/s per core | Retransmits by run |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 one way | iperf3 | 30.21 | — | 30.14–30.83 | 1.59 | 5.58 | 18.99 | 1, 0, 0 |
| 1 one way | BloodyiPerf | 42.50 | +40.7% | 42.22–43.84 | 1.51 | 4.36 | 28.88 | 32, 0, 0 |
| 1 one way | BloodyiPerf `--copy-tx` | 36.02 | +19.2% | 35.69–36.40 | 1.37 | 4.50 | 26.23 | 0, 0, 0 |
| 4 one way | iperf3 | 86.10 | — | 82.40–88.87 | 6.30 | 6.40 | 13.67 | 0, 0, 0 |
| 4 one way | BloodyiPerf | 150.19 | +74.4% | 143.31–150.50 | 6.01 | 4.90 | 25.04 | 31, 0, 0 |
| 4 one way | BloodyiPerf `--copy-tx` | 117.47 | +36.4% | 103.95–118.61 | 5.81 | 5.01 | 20.27 | 0, 0, 0 |
| 8 one way | iperf3 | 117.09 | — | 106.83–119.11 | 12.28 | 7.41 | 9.65 | 3, 15, 16 |
| 8 one way | BloodyiPerf | 227.40 | +94.2% | 195.43–254.39 | 11.63 | 5.59 | 19.55 | 3, 65, 0 |
| 8 one way | BloodyiPerf `--copy-tx` | 149.68 | +27.8% | 148.51–154.23 | 11.79 | 5.70 | 12.60 | 10, 1, 3 |
| 16 one way | iperf3 | 210.63 | — | 195.99–233.75 | 16.27 | 9.68 | 12.95 | 27, 28, 67 |
| 16 one way | BloodyiPerf | 344.40 | +63.5% | 342.08–362.14 | 19.65 | 6.94 | 17.76 | 31, 0, 0 |
| 16 one way | BloodyiPerf `--copy-tx` | 270.00 | +28.2% | 266.72–276.44 | 19.65 | 7.08 | 13.72 | 4, 5, 9 |
| 4 each way | iperf3 | 127.99 | — | 122.95–129.01 | 12.42 | 7.52 | 10.28 | 1, 1, 0 |
| 4 each way | BloodyiPerf | 256.76 | +100.6% | 254.76–269.28 | 11.53 | 5.58 | 22.31 | 31, 0, 0 |
| 4 each way | BloodyiPerf `--copy-tx` | 145.63 | +13.8% | 144.83–148.85 | 11.54 | 5.82 | 12.83 | 0, 2, 0 |
| 8 each way | iperf3 | 225.25 | — | 219.07–228.29 | 16.25 | 9.66 | 13.48 | 33, 15, 20 |
| 8 each way | BloodyiPerf | 362.82 | +61.1% | 356.35–366.52 | 19.00 | 6.94 | 18.88 | 0, 0, 34 |
| 8 each way | BloodyiPerf `--copy-tx` | 269.46 | +19.6% | 255.78–282.13 | 19.66 | 7.21 | 13.70 | 7, 1, 3 |
| 16 each way | iperf3 | 169.84 | — | 156.45–193.06 | 19.81 | 14.00 | 8.61 | 234, 350, 342 |
| 16 each way | BloodyiPerf | 403.06 | +137.3% | 395.11–445.46 | 23.21 | 9.70 | 17.78 | 75, 19, 59 |
| 16 each way | BloodyiPerf `--copy-tx` | 394.90 | +132.5% | 353.09–399.12 | 23.53 | 9.93 | 16.72 | 112, 62, 85 |

From 8 to 16 streams, median one-way throughput rose for both programs.
Combined bidirectional throughput rose **11.1%** for BloodyiPerf and fell
**24.6%** for iperf3. In the three iperf3 trials at 16 streams each way,
throughput ranged from **156.45 to 193.06 Gbit/s**. All three were below
the 8-stream range of **219.07 to 228.29 Gbit/s**.

Across the 12 trials at 8 and 16 streams per send method, BloodyiPerf
reported 286 retransmissions with its default send path and 302 with ordinary
sends. iperf3 reported 1,150. Across all 21 TCP runs per method, the totals were
380, 304 and 1,153, respectively. These are sender counts. The programs
transferred different amounts of data with different segment sizes, so the
counts alone do not establish a packet loss rate.

## Paced UDP results

Each workload targeted 100 Mbit/s per direction with 1,200-byte datagrams.
Per-stream rates were 50, 12.5 and 6.25 Mbit/s at 2, 8 and 16 streams
respectively. This tests resource use and delivery at a fixed offered load.

| Streams each way | Program | Combined Mbit/s | CPU cores | Peak RSS, MiB | Missing datagrams by run |
| ---: | --- | ---: | ---: | ---: | ---: |
| 2 | iperf3 | 199.992 | 0.98 | 5.50 | 0, 0, 0 |
| 2 | BloodyiPerf | 199.987 | 0.52 | 3.89 | 2, 5, 3 |
| 8 | iperf3 | 199.984 | 1.13 | 5.77 | 0, 0, 0 |
| 8 | BloodyiPerf | 200.034 | 0.20 | 3.90 | 0, 0, 0 |
| 16 | iperf3 | 199.972 | 1.12 | 6.33 | 0, 0, 0 |
| 16 | BloodyiPerf | 200.087 | 0.17 | 3.90 | 0, 0, 0 |

At 8 and 16 streams, neither tool reported missing datagrams. With two
streams each way, all 10 missing datagrams reported by BloodyiPerf were in
the reverse direction, out of roughly 156,000 datagrams across the three
runs. Session boundaries and datagrams still in flight can affect these counts.

## How we measured

- **Host.** AMD Ryzen 9 5900X, 24 logical CPUs, Linux 6.18.58.1 on WSL2,
  CUBIC and a loopback MTU of 65,536 bytes. Each program used its own
  client and server in separate processes on 127.0.0.1.
- **BloodyiPerf.** We kept all 51 December 25, 2026 measurements of the Linux
  x86-64 [1.6.0 release](https://github.com/brd651/BloodyiPerf/tree/v1.6.0),
  including the ordinary-send controls. The new measurements used only
  the release's resource monitor to launch and sample two iperf3 processes.
- **iperf3.** We kept the 12 [December 24 measurements](../2026-12-24/REPORT.md#method)
  at one and four TCP streams and two UDP streams per direction. We added
  18 runs on December 25 at 8 and 16 streams per direction. We rebuilt
  [iperf3 3.22.2](https://github.com/esnet/iperf/releases/tag/3.22.2)
  from the verified ESnet archive with the original configuration flags.
  The programs ran in separate sessions on the same guest. Background
  load may have changed between sessions.
- **Rates.** Each trial used one warm-up second and five measured seconds.
  TCP used 128 KiB blocks without a rate limit. We added both receiver rates
  within each duplex trial, then took the median of three trials. Ratios and
  percentage changes use unrounded medians.
- **Resources.** The [sampler](../../bench/summary.blood) recorded 30 samples
  at 200 ms intervals. Samples 6 through 29 exclude warm-up and shutdown.
  One CPU core equals 100% combined client and server utilization. Peak RSS
  is the largest simultaneous sum of their resident memory samples. It
  excludes kernel socket memory and can count shared pages twice.
  We computed Gbit/s per core per trial, then took its median. Each column
  shows its own median except for the ranges and individual counts.
- **Records.** [Default JSON](raw/) and [ordinary-send JSON](control/)
  contain the saved BloodyiPerf results. The [trial CSV](trials.csv) links
  each run to its resource summary by file and run name. TCP retransmissions
  and UDP missing datagrams come from client JSON, summed across directions
  within each trial. Raw iperf3 JSON contains host identifiers and stays local.

## Repeat the 8- and 16-stream iperf3 measurements

Use the [ESnet source archive](https://downloads.es.net/pub/iperf/iperf-3.22.2.tar.gz)
and verify its SHA-256 against the release. Build with
`./configure --disable-shared --without-openssl --without-sctp` and `make`.
Run the following from the project root with the release monitor in `dist/`.
Replace the example path and the interface and disk names for your guest.

```sh
set -eu
unset BLOOD_THREADS
ref=/absolute/path/to/iperf-3.22.2/src/iperf3
monitor=$PWD/dist/bloodyiperf-monitor-1.6.0-linux-x86_64
test "$("$ref" --version | head -n1 | cut -d' ' -f2)" = '3.22.2'
test "$("$monitor" --version)" = 'BloodyiPerf Monitor 1.6.0'
mkdir results/repeat-iperf3
cd results/repeat-iperf3
mkdir raw
measure() {
    prefix=$1
    shift
    "$monitor" "$ref" "$prefix" eth0 sdd -t 5 -O 1 "$@"
}
for pass in 1 2 3; do
    for n in 8 16; do
        measure "raw/iperf3-tcp$n-$pass" -P "$n" -l 128K
        measure "raw/iperf3-duplex$n-$pass" -P "$n" -l 128K --bidir
        measure "raw/iperf3-udp$n-$pass" -P "$n" -u -b "$((100000000 / n))" -l 1200 --bidir
    done
done
set --
for f in raw/*.csv; do set -- "$@" "${f%.csv}"; done
"$monitor" --summary "$(getconf CLK_TCK)" 1 "$@" > summary.csv
```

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
