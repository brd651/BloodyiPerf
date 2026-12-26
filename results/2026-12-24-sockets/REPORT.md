# BloodyiPerf 0.4.0 · Linux loopback · 24 December 2026

[Expanded stream tests](../2026-12-24-streams/REPORT.md) · [Result labels and provenance](../README.md)

**Duplex TCP reached 234.69 Gbit/s, up 5.6% from BloodyiPerf 0.3.0.** In separate
duplex profiles, mean kernel receive memory fell 27.4%, its sampled peak fell
55.1% and mean queued send memory fell 62.4%. Across the nine default
network TCP tests, senders reported **7 retransmissions, down from 182**.
The largest tradeoff was a rise in single-stream CPU from 1.38 to 1.52 cores.

[Resource samples and endpoint results](raw/) · [Ordinary sends](control/) ·
[All 22 runs](summary.csv) · [Build comparison](comparison.csv) ·
[Socket samples](socket-samples.csv) · [Socket comparison](socket-comparison.csv)

## Receiver throughput and retransmissions

Each cell gives **Gbit/s** followed by the **TCP retransmission count**.
Each number is the median of three five-second measurements. The duplex
test used four streams each way. Both directions were added within each run
before taking medians. A median of zero can include a run with retransmissions.

| Workload | Saved iperf3 3.22.2 | Saved BloodyiPerf 0.2.0 | Saved BloodyiPerf 0.3.0 | BloodyiPerf 0.4.0 | Rate vs 0.3.0 |
| --- | ---: | ---: | ---: | ---: | ---: |
| TCP × 1 | 30.21 / 0 | 30.82 / 1 | 37.43 / 1 | 39.67 / 0 | +6.0% |
| TCP × 4 | 86.10 / 0 | 95.20 / 2 | 138.36 / 15 | 152.91 / 1 | +10.5% |
| TCP × 4 each way | 127.99 / 1 | 148.10 / 2 | 222.34 / 40 | 234.69 / 0 | +5.6% |

| Default TCP | 0.3.0 retransmissions | 0.4.0 retransmissions | 0.4.0 Gbit/s in run order |
| --- | --- | --- | --- |
| One stream | 1, 0, 1 | 1, 0, 0 | 38.60, 40.56, 39.67 |
| Four forward | 16, 15, 13 | 1, 2, 0 | 141.77, 154.32, 152.91 |
| Four each way | 38, 58, 40 | 0, 3, 0 | 243.96, 229.99, 234.69 |

The combined decrease was 96.2% across these nine runs. These are Linux
sender counters summed from the JSON `end.sum_sent` and, when present,
`end.sum_sent_bidir_reverse`. Segment sizes changed, so the counters do
not measure retransmitted bytes or establish a packet loss rate. All
three TCP medians increased in this WSL2 guest. The test used IPv4
loopback and gives no physical NIC or WAN throughput guarantee.

## Kernel socket memory

| Duplex statistic across both endpoints | BloodyiPerf 0.2.0 | BloodyiPerf 0.3.0 | BloodyiPerf 0.4.0 |
| --- | ---: | ---: | ---: |
| Mean receive allocation, MiB | 0.34 | 3.06 | 2.22 |
| Sampled peak receive allocation, MiB | 0.51 | 6.72 | 3.02 |
| Mean send queue, MiB | 1.34 | 1.64 | 0.62 |
| Voluntary context switches/s | 80,230 | 21,843 | 31,496 |

These are medians of three **separate** three-second duplex profiles per build.
For each, 32 snapshots covered both ends of eight data connections and
one control connection. About 450 ms after launch the sampler started reading
thread switch counters in `/proc` and running
`ss -ntmH "( sport = :$port or dport = :$port )"` with 52 ms sleeps.
For each snapshot it summed `skmem` counters across the 18 sockets.
Receive allocation uses `r` and send queue memory uses `w`. The CSV includes
buffer limits `rb` and `tb` separately. Those limits are ceilings.
The [older profiles](../2026-12-24-optimized/socket-samples.csv) cover the
reported BloodyiPerf 0.2.0 and 0.3.0 builds. No corresponding iperf3 profile exists.
Receive allocation remains higher than in 0.2.0.

### How the loopback path changed

The [client](../../iperf/control.blood) requests a 2,048-byte effective MSS
for large, timed, unpaced synthetic TCP transfers to Linux loopback.
[Socket setup](../../iperf/socket.blood) accounts for the 12 bytes of
timestamp options on this host. [Workers](../../iperf/workers.blood) verify
each peer and actual MSS before applying a 384 KiB receive wake-up threshold,
a 32 KiB unsent low-water mark, and 768 KiB receive or 1 MiB send buffer
requests on their respective sockets. Linux can adjust the actual limits.
No system settings changed.

The client still requested a 128 KiB block with normal receive copies.
0.4.0 issues up to 124 KiB per `sendfile` call, or 62 full segments. A
second copy in the anonymous file preserves the repeated byte sequence when
a write spans two blocks. Each sending process now has 256 KiB of payload
in that file, shared by all its streams, outside the socket queues. 0.3.0
used 128 KiB for parallel senders and ordinary sends for one stream.
The new controls below use `--copy-tx` to disable automatic MSS selection,
queue limits and shared-file sends together. They measure the whole
difference between modes. The individual changes were not isolated in the
reported runs. Explicit socket tuning and remote traffic retain their prior
behavior.

## CPU and process memory

The entries give **combined logical CPUs / sampled peak RSS in MiB**.
RSS excludes kernel queues. The client and server can share mapped pages
that count toward both resident sets.

| Workload | Saved iperf3 | Saved BloodyiPerf 0.3.0 | BloodyiPerf 0.4.0 | 0.4.0 ordinary sends | Ordinary Gbit/s |
| --- | ---: | ---: | ---: | ---: | ---: |
| TCP × 1 | 1.591 / 5.58 | 1.376 / 2.54 | 1.520 / 2.53 | 1.354 / 2.67 | 35.87 |
| TCP × 4 | 6.297 / 6.40 | 6.121 / 2.95 | 6.313 / 3.07 | 5.694 / 3.20 | 115.31 |
| TCP × 4 each way | 12.424 / 7.52 | 11.788 / 3.63 | 11.972 / 3.77 | 12.102 / 4.04 | 153.81 |
| UDP × 2 each way | 0.978 / 5.50 | 0.528 / 1.95 | 0.502 / 2.07 | — | — |

Duplex CPU rose 1.6% and sampled RSS rose 3.8% against 0.3.0. The median
per-run duplex throughput per logical CPU increased from 18.88 to 19.64
Gbit/s. Single-stream efficiency fell from 27.20 to 26.44 Gbit/s per CPU.
Four-stream forward CPU was slightly above the saved iperf3 median.

## Network and disk counters

| BloodyiPerf 0.4.0 | Guest CPU busy | lo RX, Gbit/s | eth0 RX / TX, Mbit/s | sdd read / write, MiB/s | sdd busy |
| --- | ---: | ---: | ---: | ---: | ---: |
| TCP × 1 | 6.51% | 39.743 | 0.040 / 0.028 | 0.043 / 0.051 | 0.09% |
| TCP × 4 | 26.37% | 153.714 | 0.040 / 0.027 | 0.042 / 0.180 | 0.17% |
| TCP × 4 each way | 50.35% | 235.193 | 0.032 / 0.017 | 0.001 / 0.015 | 0% |
| UDP × 2 each way | 1.66% | 0.205 | 0.031 / 0.015 | 0 / 0.255 | 0.17% |
| TCP to file, one run | 0.29% | 0.040 | 0.058 / 0.030 | 0.087 / 4.880 | 1.48% |

Loopback carried the test traffic. The guest-wide virtual NIC and disk
counters include background activity. Network-only tests recorded zero
interface drops and zero process storage I/O during the sample windows.
Paced UDP reached 199.999 Mbit/s aggregate with 0 missing forward datagrams
and 2, 3 and 3 missing in reverse. The single reverse TCP file test
delivered 40.036 Mbit/s and recorded 4.769 MiB/s in process writes. Its
30,081,024-byte sink included warm-up traffic and was removed.

## Method and reproducibility

Only BloodyiPerf ran in the new benchmarks. The saved
[iperf3 and 0.2.0 summary](../2026-12-24/summary.csv),
[early 0.2.0 summary](../2026-12-24/initial-summary.csv) and
[0.3.0 summary](../2026-12-24-optimized/summary.csv) and their measurements are retained. Checksums verified the archived inputs, including
36 iperf3 files. All 22 new runs passed independent checks of receiver rates,
CPU ticks, RSS, network and disk rates. All streams transferred data.
The nine default TCP runs used the requested chunk size and effective MSS.

The host ran Linux 6.18.58.1 on WSL2, with a Ryzen 9 5900X, 24 logical CPUs,
CUBIC and 100 clock ticks/s. Each network mode ran three times with a
one-second warm-up followed by five measured seconds. The [resource monitor](../../bench/main.blood)
captured 660 samples at 200 ms intervals. [Resource calculations](../../bench/summary.blood)
use samples 6–29 to exclude startup and shutdown. The rates use receiver
payload bytes and actual elapsed times. The short runs were taken at
different times on a shared host. The measured BloodyiPerf binary's SHA-256 was
`8dae5ed59622a70f4385da721c4db1a3db58bee92cac2e303e91dc141e193811`.

To repeat just the BloodyiPerf suite, run `make optimized monitor` from the
project root, select suitable device names and use a fresh directory.

```sh
set -eu
out=results/repeat-bloodyiperf-sockets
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
    measure_bloodyiperf "control/bloodyiperf-tcp1-$pass" -P 1 -l 128K --copy-tx
    measure_bloodyiperf "control/bloodyiperf-tcp4-$pass" -P 4 -l 128K --copy-tx
    measure_bloodyiperf "control/bloodyiperf-duplex-$pass" -P 4 -l 128K --bidir --copy-tx
done
cd "$out"
set --
for file in raw/*.csv control/*.csv; do set -- "$@" "${file%.csv}"; done
../../bench/monitor --summary "$(getconf CLK_TCK)" 1 "$@" >summary.csv
```
