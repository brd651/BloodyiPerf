# BloodyiPerf 1.7.0 performance tests

[Open the offline dashboard](dashboard/dashboard.html) · [Dashboard JSON](dashboard/dashboard.json) · [Standard trials](resources/summary.csv) · [Additional trials](resources/extended/summary.csv)

The 16-stream duplex test delivered **457.62 Gbit/s** combined on IPv4
loopback, 13.5% above the archived 1.6.0 median. Four-stream duplex
throughput was 2.6% lower. The three 1.7.0 four-stream trials ranged
from 249.82 to 268.91 Gbit/s, spanning the earlier 256.76 Gbit/s median.

Only BloodyiPerf 1.7.0 ran for this update. The
[interactive comparison](dashboard/comparison.html) includes measurements
from [iperf3 3.22.2 and BloodyiPerf 1.6.0](../2026-12-25-iperf3-comparison/REPORT.md),
[1.5.1](../2026-12-24-tcp-recovery/REPORT.md) and
[1.5.0](../2026-12-24-hardening/REPORT.md). Those measurements came
from separate sessions with different background loads. The comparisons
describe these runs and cannot isolate the effect of the code changes.

![TCP medians for the latest build, 1.6.0 and iperf3](throughput.svg)

## TCP throughput and retransmissions

Rates are median received Gbit/s. The change column compares 1.7.0 with
1.6.0. The last three columns count sender retransmissions across all
three trials. Both endpoint processes contribute to duplex totals.
Transfer volumes differ between runs.

| Streams each way | 1.7.0 | 1.6.0 | iperf3 | Change | Retransmits 1.7.0 | 1.6.0 | iperf3 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Forward 1 | 44.38 | 42.50 | 30.21 | +4.4% | 0 | 32 | 1 |
| Forward 4 | 154.08 | 150.19 | 86.10 | +2.6% | 7 | 31 | 0 |
| Forward 8 | 244.04 | 227.40 | 117.09 | +7.3% | 8 | 68 | 34 |
| Forward 16 | 357.79 | 344.40 | 210.63 | +3.9% | 0 | 31 | 122 |
| Duplex 4 | 250.17 | 256.76 | 127.99 | -2.6% | 42 | 31 | 2 |
| Duplex 8 | 368.64 | 362.82 | 225.25 | +1.6% | 5 | 34 | 68 |
| Duplex 16 | 457.62 | 403.06 | 169.84 | +13.5% | 37 | 153 | 926 |

The 16-stream duplex trials measured 457.62, 459.90 and 448.76 Gbit/s
with 10, 12 and 15 retransmissions. At four streams each way, one trial
accounted for 38 of 42 retransmissions. The 12 default TCP tests at 8
and 16 streams recorded 50 retransmissions overall.

### Ordinary-send controls

The default Linux loopback path used a shared memory file and aligned
TCP segments. `--copy-tx` used ordinary sends and disabled those queue
adjustments. Both columns use the same 1.7.0 build. The remaining
columns show the medians for the ordinary-send trials.

| Streams each way | Default Gbit/s | Copy Gbit/s | CPU cores | Peak RSS MiB | Retransmits |
| --- | ---: | ---: | ---: | ---: | ---: |
| Forward 1 | 44.38 | 35.39 | 1.36 | 4.50 | 0 |
| Forward 4 | 154.08 | 107.07 | 5.87 | 5.05 | 0 |
| Duplex 4 | 250.17 | 154.52 | 11.79 | 5.90 | 1 |
| Forward 8 | 244.04 | 158.60 | 11.85 | 5.80 | 1 |
| Duplex 8 | 368.64 | 283.62 | 19.25 | 7.31 | 2 |
| Forward 16 | 357.79 | 288.13 | 19.26 | 7.22 | 3 |
| Duplex 16 | 457.62 | 419.87 | 22.82 | 10.20 | 51 |

The additional 16-stream duplex control with `BLOOD_THREADS=34`
delivered 453.64 Gbit/s. The automatically sized run used 34 slots on
the client and 66 on the server. Both used 32 stream workers per endpoint.

## Host resources

[Interactive resource report](dashboard/benchmarks.html) · [Per-trial CSV](resources/summary.csv)

The table uses medians across the default trials and the single file
write. CPU cores are combined process CPU divided by 100. Peak RSS sums
simultaneous samples of both processes and excludes kernel socket buffers.
The NIC columns measure guest-wide `eth0` traffic in Mbit/s. The disk
columns measure guest-wide `sdd` activity in MiB/s and percent busy.

| Workload | CPU cores | Peak RSS MiB | Guest CPU % | NIC RX | NIC TX | Disk read | Disk write | Busy % |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| TCP forward 1 | 1.50 | 4.37 | 13.09 | 0.10 | 0.09 | 0.00 | 0.03 | 0.00 |
| TCP forward 4 | 6.20 | 4.94 | 33.61 | 0.09 | 0.17 | 0.00 | 1.96 | 0.35 |
| TCP duplex 4 | 11.90 | 5.64 | 56.68 | 0.05 | 0.03 | 0.00 | 1.34 | 0.17 |
| TCP forward 8 | 11.76 | 5.66 | 55.13 | 0.12 | 0.08 | 0.00 | 8.44 | 1.13 |
| TCP duplex 8 | 19.48 | 7.07 | 87.10 | 0.10 | 0.25 | 0.00 | 1.02 | 0.26 |
| TCP forward 16 | 19.31 | 7.08 | 86.20 | 0.08 | 0.10 | 0.00 | 0.46 | 0.00 |
| TCP duplex 16 | 23.06 | 9.94 | 99.82 | 0.10 | 0.08 | 0.00 | 2.72 | 0.52 |
| UDP 2 | 0.48 | 3.89 | 8.55 | 0.11 | 0.11 | 0.00 | 0.08 | 0.35 |
| UDP 8 | 0.20 | 3.90 | 5.91 | 0.10 | 0.08 | 0.00 | 2.58 | 0.35 |
| UDP 16 | 0.18 | 3.91 | 7.40 | 0.06 | 0.06 | 0.00 | 0.47 | 0.00 |
| File write | 0.02 | 3.96 | 5.26 | 0.06 | 0.06 | 0.00 | 134.66 | 68.17 |

All network tests used loopback. The guest's virtual interface counters
include unrelated activity. During the synchronized file transfer the
receiver delivered 39.88 Mbit/s. The endpoint processes wrote 4.77 MiB/s.
The higher guest-wide disk rate includes other writes. The WSL2 block
device does not identify the underlying physical drive.

The baseline UDP tests targeted 100 Mbit/s in each direction at 2, 8
and 16 streams. At two streams the reverse receiver counted 3, 2 and 3
missing datagrams. The 8- and 16-stream trials reported no missing packets.
Ordinary UDP tests estimate loss from the payload received before the
measurement ends, so packets in flight at shutdown can affect the result.

## High stream counts, offload and SCTP

[Performance options](dashboard/options.html) · [Per-trial resource CSV](resources/extended/summary.csv)

Every workload below ran three times, with simultaneous traffic in both
directions. The TCP counts above 32 use groups of two or four sockets
per worker. All 256 data connections transferred payload in each
128-stream duplex trial. In this series 32 streams each way gave the
highest median TCP rate. Adding more streams increased retransmissions
and resident memory while aggregate throughput fell.

| TCP streams per direction | Active sockets | Received Gbit/s | Combined CPU cores | Peak RSS MiB | Median retransmissions |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 32 | 64 | 498.82 | 23.25 | 15.63 | 155 |
| 64 | 128 | 493.66 | 23.51 | 23.94 | 5,297 |
| 128 | 256 | 482.51 | 23.45 | 24.00 | 14,016 |

### UDP offload at 1 Gbit/s each way

We matched the packet size (1200 bytes), requested socket buffers
(1 MiB), pacing timer (250 µs) and stream count (one per direction).
The only change was `--gsro`. Combined CPU use fell **77.0%** with
approximately the same aggregate rate. The median of the worse direction's
estimated loss was slightly higher with offload. One unbatched trial
reached 0.2823% estimated loss.

| Mode | Received Mbit/s | CPU cores | Peak RSS MiB | Worst-direction loss % |
| --- | ---: | ---: | ---: | ---: |
| Paced | 1999.73 | 1.53 | 3.89 | 0.0083 |
| Paced with GSRO | 1999.92 | 0.35 | 4.02 | 0.0100 |

Offload recorded a median of 48,080 multi-datagram sends and 48,078
coalesced receives including warm-up. Per-datagram sequence numbers are
preserved. Timestamps reflect the batch. In a separate UDP scaling test
with 128 streams each way, receivers reported 200.03 Mbit/s combined
and no missing datagrams.

### Transport checks

Two SCTP associations each way with `--nstreams 4 -N -l 16K` delivered
a combined median of 3.28 Gbit/s using 1.12 CPU cores and 3.97 MiB peak
combined RSS. Directional rates varied considerably. The SCTP test uses
one-to-one associations and the event loop. The outbound stream request
does not distribute writes across streams within an association.

The WSL2 host has `CONFIG_MPTCP` disabled. We booted a temporary
Ubuntu 7.0.0-14-generic kernel in a two-vCPU QEMU guest with no external
network interface. The [guest log](mptcp-guest.txt) records the same
tester SHA-256, a local MPTCP duplex transfer, a separate client and
server MPTCP duplex transfer, and an ordinary TCP transfer on the
same persistent listener afterward. The tests checked for fallback.
They exercised loopback only and did not measure multiple physical paths.
No emulated rate enters the WSL2 comparison.

## Diagnostics and verification

The [dashboard](dashboard/dashboard.html) combines three benchmark reports
with 21 diagnostics. Its 24 tabs cover 793 measurements. We checked tab
selection, chart controls and sample details in Chromium at desktop and
mobile widths.

- The separate one-second [stream sweep](dashboard/streams.html)
  from 1 to 32 streams recommended `-P 30`. It delivered 481.79 Gbit/s,
  97.88% of the sweep peak, with the lowest CPU use among settings
  reaching 95% of peak. The five-second repeated trials above rank
  settings by throughput alone.
- The [UDP packet rate test](dashboard/pps.html) confirmed 99,218
  packets/s with a 256-byte payload and a 1% loss ceiling.
- The [congestion control test](dashboard/congestion.html) exercised
  Reno and CUBIC. The host kernel did not offer BBR.
- During the [failover test](dashboard/failover.html), the receiver
  paused for 1.45 seconds. The TCP session survived, nine probes missed
  their deadlines and three replies confirmed recovery. This simulates
  a process interruption on loopback.

All 76 resource trials recorded payload on every data socket and yielded
2,280 host samples. Regenerating all three benchmark reports from the
saved inputs produced byte-identical JSON. The comparison also rejected
an incomplete iperf3 archive. No live iperf3 peer was used.

`make check` and all 97 tests in `make test` passed, including 13 new
regression tests. The suite covered 91 tester and six monitor cases.
`make test-install` also passed the packaging, upgrade and removal checks.

## Test conditions and reproduction

The suite ran on December 25, 2026 in Chicago (December 26 UTC). The
host was one 24-logical-CPU AMD Ryzen 9 5900X WSL2 guest, Linux
6.18.58.1-microsoft-standard-WSL2. Capture used separate client and
server processes, 200 ms samples and five measured seconds after one
warm-up second. The monitor excludes startup and the final sample from
resource deltas. Individual trials also include full measurement JSON.
The [capture hashes](capture.sha256) identify both programs used during
sampling. The [package hashes](build.sha256) match the same tester.
Only the monitor's offline report code changed after capture.

Recreate the 55-session baseline with the current binaries in a new
directory. Adjust the interface and disk for the capture machine.

```sh
make build monitor
sh bench/run-streams.sh results/repeat-streams eth0 sdd
```

To include the optional high-stream, UDP and SCTP results, run the
following on a Linux host with SCTP and UDP offload available. Only the
newly built BloodyiPerf runs here.

```sh
set -eu
dir=results/repeat-streams
test "$(./bloodyiperf --version)" = 'BloodyiPerf 1.7.0'
test -s "$dir/summary.csv"
test "$(wc -l <"$dir/summary.csv")" -eq 56
unset BLOOD_THREADS
out="$dir/extended"
mkdir "$out"
measure_option() {
    name=$1
    shift
    ./bench/monitor ./bloodyiperf "$out/bloodyiperf-$name-$pass" eth0 sdd -t 5 -O 1 --bidir "$@"
}
for pass in 1 2 3; do
    for n in 32 64 128; do measure_option "duplex$n" -P "$n" -l 128K; done
    measure_option udp128 -u -P 128 -l 1200 -b 781250
    measure_option paced -u -l 1200 -w 1M -b 1G --pacing-timer 250
    measure_option gsro -u -l 1200 -w 1M -b 1G --pacing-timer 250 --gsro
    measure_option sctp2 --sctp -P 2 --nstreams 4 -l 16K -N
done
monitor=$PWD/bench/monitor
(cd "$out"
set --
for file in *.csv; do set -- "$@" "${file%.csv}"; done
"$monitor" --summary "$(getconf CLK_TCK)" 1 "$@" >summary.csv)
```

Read the reference trials and previous BloodyiPerf captures from disk.
The script measures the 21 diagnostics using the current executable.
The history report flags drops of more than 10% in the recorded TCP
trials, so a run can produce a dashboard and still return a review flag.

```sh
sh bench/run-diagnostics.sh results/repeat-dashboard results/repeat-streams \
  results/2026-12-25-iperf3-comparison/trials.csv \
  results/2026-12-24-hardening/resources \
  results/2026-12-24-tcp-recovery/resources \
  results/2026-12-25-iperf3-comparison
```
