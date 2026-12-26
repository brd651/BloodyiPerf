# BloodyiPerf 1.8.0 JSON compatibility

[Interactive dashboard](dashboard.html) · [Resource summary](summary.csv) · [TCP JSON](raw/bloodyiperf-duplex8-1.json) · [UDP JSON](raw/bloodyiperf-udp8-1.json)

Use the four tabs to switch between BloodyiPerf and iperf3, then select
a metric or a direction. For TCP, compare sent and received rates or
inspect retransmissions. For UDP, select loss, jitter or packets per second.

## What ran

Only BloodyiPerf 1.8.0 ran for this example. Both endpoints used separate
processes on IPv4 loopback in one Linux WSL2 guest. Each test used eight
streams per direction simultaneously, one second of omitted warm-up and five
seconds of measured traffic with one-second reporting. Each ran once.

| Test | Upload received | Download received | Combined process CPU | Peak combined RSS |
| --- | ---: | ---: | ---: | ---: |
| TCP, 128 KiB blocks | 199.80 Gbit/s | 198.04 Gbit/s | 20.26 cores | 7.55 MiB |
| UDP, 1,200-byte datagrams at 12.5 Mbit/s per stream | 100.01 Mbit/s | 100.02 Mbit/s | 0.22 cores | 4.38 MiB |

The TCP run recorded zero sender retransmissions. The UDP run recorded zero
loss in both directions. These observations describe two individual runs.
The [published performance comparison](../2026-12-25-grouped-tcp/REPORT.md)
uses repeated measurements.

The monitor collected 30 samples per run at 200 ms intervals. Its CSV
summary excludes startup, warm-up and shutdown samples. The CPU column
above combines both processes. The dashboard's CPU metric comes from the
client JSON and covers the client process only. The `eth0` and `sdd`
counters include unrelated guest activity. The payload traversed loopback.

## What was reused

The two iperf3 tabs use the first archived duplex TCP and UDP trials at
eight streams from the [3.22.2 comparison](../2026-12-25-iperf3-comparison/REPORT.md).
The `start.test_start` fields matched the new tests. Guest load and capture
times differed. These single trials illustrate the import format and cannot
establish a performance ranking.

The importer read 18 saved iperf3 reports. All 30 directions matched their
source rates, CPU and available retransmission, loss and jitter metrics.
The HTML excludes upstream cookies, host addresses and system descriptions.
No upstream executable ran. Interoperability with live upstream endpoints
remains unverified for the new options.

## Reproduce with saved files

From the source root, substitute the paths to two saved iperf3 client
reports. The dashboard needs a new output filename.

```sh
dir=results/2026-12-26-compatibility/raw
./bloodyiperf --dashboard "$dir/bloodyiperf-duplex8-1.json,iperf3-duplex8-1.json,$dir/bloodyiperf-udp8-1.json,iperf3-udp8-1.json" --graph repeat.html
```

To capture just the two BloodyiPerf workloads again, use a fresh directory
and select the interface and disk for your host.

```sh
make build monitor
mkdir results/compat-repeat
./bench/monitor ./bloodyiperf results/compat-repeat/tcp eth0 sdd -4P8 --bidir -O1 -t5 -i1
./bench/monitor ./bloodyiperf results/compat-repeat/udp eth0 sdd -4uP8 --bidir --bandwidth=12500K -l1200 -O1 -t5 -i1
./bench/monitor --summary "$(getconf CLK_TCK)" 1 results/compat-repeat/tcp results/compat-repeat/udp
```
