# BloodyiPerf 0.2.0 on WSL2 · 24 December 2026

[Expanded stream tests](../2026-12-24-streams/REPORT.md) · [Result labels and provenance](../README.md)

**Four parallel TCP streams carried 95.2 Gbit/s one way. Four per direction
carried 148.1 Gbit/s combined.** In the latter workload, iperf3 carried
128.0 Gbit/s combined. BloodyiPerf used 13.51 logical CPUs and 9.81 MiB of
sampled peak resident memory across both endpoints, compared with 12.42 CPUs
and 7.52 MiB for iperf3.

These are short IPv4 loopback runs on a single guest. They measure the
two programs and local TCP/IP stack. No external peer was specified. Physical
NIC throughput, link saturation and underlying HDD or SSD performance remain
unmeasured.

[Per-run CSV](summary.csv) · [BloodyiPerf client JSON and sample trace](raw/) ·
[Usage and remaining gaps](../../README.md#compatibility-and-remaining-gaps)

## Results

Each row uses the median of three runs, except the single file test. The
combined rate is the median of each run's sum. Medians of the directions
can come from different runs. Throughput is decimal application payload
received at the destination.

| Workload | Program | Client → server, Gbit/s | Server → client, Gbit/s | Combined, Gbit/s | CPU cores | Peak RSS, MiB | Guest busy |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| TCP × 1 | BloodyiPerf | 30.82 | — | 30.82 | 1.69 | 6.54 | 7.2% |
| | iperf3 | 30.21 | — | 30.21 | 1.59 | 5.58 | 6.7% |
| TCP × 4 | BloodyiPerf | 95.20 | — | 95.20 | 6.78 | 8.09 | 28.6% |
| | iperf3 | 86.10 | — | 86.10 | 6.30 | 6.40 | 26.4% |
| TCP × 4 each way | BloodyiPerf | 74.54 | 73.28 | 148.10 | 13.51 | 9.81 | 56.9% |
| | iperf3 | 63.47 | 64.52 | 127.99 | 12.42 | 7.52 | 52.4% |
| UDP × 2 each way | BloodyiPerf | 0.100 | 0.100 | 0.200 | 0.62 | 6.06 | 2.0% |
| | iperf3 | 0.100 | 0.100 | 0.200 | 0.98 | 5.50 | 3.7% |
| TCP to file | BloodyiPerf | — | 0.040 | 0.040 | 0.011 | 6.29 | 0.19% |

- **Variation.** Duplex TCP ranged from 134.30 to 148.56 Gbit/s for BloodyiPerf
  and 122.95 to 129.01 Gbit/s for iperf3. The three runs are too few to draw
  general performance conclusions. No CPU pinning or host isolation was used.
- **Scaling.** The [first suite](initial-summary.csv) used one event loop per
  endpoint and reached 30.58 Gbit/s with four forward TCP streams and
  42.67 Gbit/s with four each way. The final suite used one worker per
  data socket for these two workloads. Median duplex throughput per logical
  CPU was 10.99 Gbit/s for BloodyiPerf and 10.28 Gbit/s for iperf3.
  [Initial traces](initial/) are retained separately.
- **UDP.** Both programs sustained the configured 100 Mbit/s each way.
  BloodyiPerf reported zero forward losses and 3, 2 and 2 reverse datagrams
  missing out of roughly 52,000 per run. iperf3 reported zero losses.
  Start and stop timing, in-flight datagrams and independent warm-up cutoffs
  can affect this difference. Neither interface reported drops in the sampled
  windows. BloodyiPerf receiver jitter ranged from 0.0049 to 0.0121 ms.
- **Memory.** The minimum observed guest MemAvailable during the network
  workloads was 13,956 MiB. The endpoint RSS values omit kernel socket buffers
  and can count shared pages twice.

## Network and disk activity

These medians come from the [resource counters](summary.csv). Traffic between the
programs traversed `lo`. RX and TX each count both directions on loopback, so
only RX is shown. It includes protocol overhead and activity from other
loopback users. `eth0` is the guest's virtual NIC and `sdd` is its virtual
ext4 root disk. Both include unrelated activity.

| BloodyiPerf workload | lo RX, Gbit/s | eth0 RX / TX, Mbit/s | sdd read / write, MiB/s | sdd busy | Test process writes, MiB/s |
| --- | ---: | ---: | ---: | ---: | ---: |
| TCP × 1 | 30.68 | 0.044 / 0.033 | 0.006 / 0.023 | 0.17% | 0 |
| TCP × 4 | 95.06 | 0.058 / 0.048 | 0.006 / 0.263 | 0.35% | 0 |
| TCP × 4 each way | 150.21 | 0.040 / 0.025 | 0.000 / 0.224 | 0.09% | 0 |
| UDP × 2 each way | 0.205 | 0.035 / 0.021 | 0.000 / 0.016 | 0.00% | 0 |
| TCP to file | 0.040 | 0.040 / 0.038 | 0.003 / 5.335 | 3.39% | 4.769 |

The network-only runs recorded zero process storage reads and writes.
The guest disk reached 8.87% busy during [TCP × 4, repeat 3](raw/bloodyiperf-tcp4-3.csv),
when guest CPU was also elevated. This observation is included in the results.
The [separate file run](raw/bloodyiperf-file-1.json) wrote 30,081,024 bytes
including warm-up to a new file, flushing each MiB and on close. The 40 Mbit/s
rate cap limits this workload. Both temporary sink files were removed after
verification.

## Method

- Linux 6.18.58.1-microsoft-standard-WSL2 x86-64, AMD Ryzen 9 5900X,
  24 logical CPUs, 16,327,648 KiB guest RAM, Linux cubic, loopback MTU 65,536.
- Blood 0.0.22, Clang 21. The tester links to libc. The reference executable
  was built separately from [ESnet's distribution](https://downloads.es.net/pub/iperf/)
  of [iperf3 3.22.2](https://github.com/esnet/iperf/releases/tag/3.22.2) with
  `--disable-shared --without-openssl --without-sctp`.
- Each application served its own client. A separate [resource sampler](../../bench/main.blood)
  ran a one-off server and client on 127.0.0.1. The four workload pairs ran
  sequentially for three passes. BloodyiPerf ran first on passes 1 and 3,
  iperf3 first on pass 2. The file test ran once at the end.
- Each run used one second of warm-up plus five measured seconds.
  Rates come from client JSON `end.sum_received` and, for duplex,
  `end.sum_received_bidir_reverse`. The file run has one primary rate in
  the reverse direction. The [summary](summary.csv) uses Mbit/s.
- All 25 final runs yielded 30 samples at 200 ms intervals. Resource
  calculations use samples 6 through 29 inclusive, approximately 1.2–5.8 s
  after client launch, with the actual monotonic elapsed time. This avoids
  the warm-up and shutdown boundaries. Long-lived counters are differenced.
  The sampler writes output after collecting samples.
- Combined CPU sums user and system tick deltas for the two endpoints at
  100 ticks/s. One fully used logical CPU is 100%. Guest busy uses
  `/proc/stat` excluding idle and I/O wait. Peak RSS is the maximum sampled
  sum of the two VmRSS values. Network rates use `/proc/net/dev`.
  Disk rates use 512 bytes per sector from `/sys/class/block/sdd/stat` and
  busy time in milliseconds. Storage charged to the processes comes from
  `/proc/PID/io`. See [summary calculations](../../bench/summary.blood).

## Interoperability

Both server/client pairings completed the following tests with upstream
iperf3. Successful exit of both processes checks session negotiation,
transfer and result exchange. The output formats differ.

| Workload | Client flags |
| --- | --- |
| TCP duplex | `-t 1 -P 4 --bidir` |
| UDP duplex | `-u -l 1200 -b 5M -t 1 -P 2 --bidir --udp-counters-64bit` |
| Reverse UDP | `-u -t 1 -R` |
| Paced reverse TCP | `-t 1 -R -b 100M` |
| TCP options | `-t 1 -P 2 -N -C reno --skip-rx-copy --dscp ef -w 256K -M 1440` |
| Byte target | `-n 16M -Z -i 0.1` |
| Reverse block target | `-k 200 -P 2 -l 16K -R -i 0.1` |

The first five tests used `-i 0`. With that interval the last two exceeded a
six-second timeout when iperf3 was the client. A positive interval completed
both, with reverse overshoot. See the [gap list](../../README.md#compatibility-and-remaining-gaps).

## Reproduce the original workload mix

Run from the project root with a fresh output directory. Supply the actual
guest interface, disk and path to the reference binary for your host.

```sh
set -eu
make build monitor
ref=/path/to/iperf3
out=results/repeat
mkdir "$out"
for pass in 1 2 3; do
    order='bloodyiperf iperf3'
    if test "$pass" = 2; then order='iperf3 bloodyiperf'; fi
    for workload in tcp1 tcp4 duplex udp; do
        case "$workload" in
            tcp1) set -- -P 1 -l 128K ;;
            tcp4) set -- -P 4 -l 128K ;;
            duplex) set -- -P 4 -l 128K --bidir ;;
            udp) set -- -P 2 -u -b 50M -l 1200 --bidir ;;
        esac
        for app in $order; do
            if test "$app" = bloodyiperf; then binary=./bloodyiperf; else binary="$ref"; fi
            ./bench/monitor "$binary" "$out/$app-$workload-$pass" eth0 sdd -t 5 -O 1 "$@"
        done
    done
done
./bench/monitor ./bloodyiperf "$out/bloodyiperf-file-1" eth0 sdd \
    -t 5 -O 1 -R -l 64K -b 40M -F "$out/sink.bin" --sync
set --
for file in "$out"/*.csv; do set -- "$@" "${file%.csv}"; done
./bench/monitor --summary "$(getconf CLK_TCK)" 1 "$@" > "$out/summary.csv"
```
