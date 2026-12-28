# BloodyiPerf 2.1.0 on Windows with native diagnostics

[Interactive comparison](dashboard.html) · [Build comparison](comparison.csv) · [Medians](summary.csv) · [45 trials](trials.csv) · [40 interoperability checks](interop.csv) · [21 feature checks](features.csv)

**One stream was enough to reach the highest forward TCP median over
Tailscale in this run.** The five medians ranged from 112.4 to 118.3 Mbit/s
and their trial ranges overlapped. At 16 streams the measured median rose
31.0% compared with the [first Windows build](../2026-12-27-windows/REPORT.md).

**Windows loopback slowed down.** At 16 streams, receiver throughput fell
15.4% while process CPU rose from 118.0% to 150.0% of one logical processor.
The largest drop was four-stream reverse TCP, down 30.4%. The new results
warrant investigating loopback CPU cost. These short sequential runs cannot
isolate the effect of the code changes from VM scheduling and network
variability. The Linux peer also changed between runs.

## Forward TCP

Rates are receiver medians of three two-second trials. Ranges are observed
minima and maxima for the expanded build. The first build's numbers come
from its [archived summary](../2026-12-27-windows/summary.csv).

| Streams | First loopback Gbit/s | New loopback Gbit/s | New range Gbit/s | First Tailscale Mbit/s | New Tailscale Mbit/s | New range Mbit/s |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | 16.50 | 13.80 | 13.25–14.72 | 78.1 | 118.3 | 113.1–118.9 |
| 2 | 19.39 | 15.75 | 15.75–17.37 | 79.3 | 117.3 | 111.8–119.8 |
| 4 | 18.30 | 15.84 | 14.30–18.13 | 111.5 | 116.4 | 114.9–119.3 |
| 8 | 19.88 | 17.68 | 17.15–18.67 | 110.6 | 112.4 | 112.2–120.0 |
| 16 | 21.98 | 18.59 | 15.07–18.92 | 87.8 | 115.0 | 112.2–118.7 |

## Four streams per direction

The client ran on Windows. In network reverse mode Linux sent the data.
Duplex rates sum both receivers within each trial before taking the median.

| Direction | First loopback Gbit/s | New loopback Gbit/s | First Tailscale Mbit/s | New Tailscale Mbit/s | New Windows client CPU over Tailscale |
| --- | ---: | ---: | ---: | ---: | ---: |
| TCP forward | 18.30 | 15.84 | 111.5 | 116.4 | 1.6% |
| TCP reverse | 22.69 | 15.80 | 178.4 | 233.8 | 10.9% |
| TCP duplex | 24.98 | 23.50 | 117.1 | 134.3 | 3.1% |
| UDP duplex | — | — | 79.92 | 79.96 | 7.8% |

UDP targeted 40 Mbit/s each way. Median reported loss was 0% forward and
0.048% reverse. Reverse loss reached 2.160% in one trial, visible in the
[UDP chart data](udp.json). Median jitter was 0.089 ms forward and
0.054 ms reverse. Short tests can end with packets still in flight.

## CPU, memory, network and storage

| Streams | Loopback CPU | Loopback working set MiB | Network client CPU | Network client working set MiB |
| ---: | ---: | ---: | ---: | ---: |
| 1 | 128.9% | 7.98 | 0.8% | 7.75 |
| 2 | 133.6% | 7.98 | 1.6% | 7.80 |
| 4 | 143.0% | 7.98 | 1.6% | 7.52 |
| 8 | 146.1% | 8.00 | 1.6% | 7.54 |
| 16 | 150.0% | 8.02 | 2.3% | 7.54 |

- These are forward TCP medians. Windows process time counts 100% per
  logical processor. Loopback includes both endpoints. Network client
  figures exclude the Tailscale service and hypervisor. CPU can round to
  zero on light workloads. At 16 streams on loopback, median kernel CPU
  increased from 103.1% to 135.9%, while user CPU went from 18.0% to 20.3%.
  Each metric is summarized independently.
- The largest sampled tester working set in any trial was 8.25 MiB.
  Windows exposes configured socket buffer limits. Live kernel socket
  allocations and per-connection retransmitted segment counts remain
  unavailable. All 39 trials with a Windows TCP sender reported zero
  retransmitted bytes. Linux reported four retransmitted segments
  (4,960 bytes total) across its six TCP sender trials.
- The native Blood monitor captured adapter and disk counters before and
  after every invocation, including setup and teardown. Four-stream forward
  TCP had a median 2.32 s counter window, 29.55 MiB transmitted and 0.47 MiB
  received on the Tailscale adapter, 0 MiB physical reads and 0.066 MiB
  physical writes. The adapter counted no discards across the trials.
  Adapter discards and end-to-end UDP loss measure different events.
- Disk totals cover all processes on the VM. The first build used PowerShell
  and CIM. The new monitor uses Windows IP Helper and PDH. Differences in
  VM-wide disk activity cannot be attributed to the tester. The payloads
  stayed in memory. A [separate monitor check](monitor-summary.csv) used
  two loopback processes and ten samples. Its memory figures cover both
  processes, and disk busy percentage is unavailable.

## Verification

- Windows served and initiated sessions against Linux BloodyiPerf 2.1.0
  and Linux iperf3 3.22.2. Each combination covered TCP and UDP forward,
  reverse and duplex, TCP byte and reverse block targets, plus RSA TCP
  forward and RSA UDP reverse. All 40 pairs produced valid client and server
  JSON. The client recorded positive delivery in each requested direction
  and exact counts of 100,003 and 163,840 bytes for the count tests.
  iperf3 ran only in these short interoperability checks.
- The [feature checks](features.csv) cover loopback IPv4 and IPv6 ICMP
  echo, IPv4 traceroute and MTR, CPU selection and refusal, adapter binding,
  optimizers, live reporting, the background server and native monitoring.
  Multi-hop routes and cross-host IPv6 remain unverified. The live chart
  omits private addresses. The optimizer examples were rate-limited and
  illustrate the new scoring mode.
- Both cross-platform UDP load checks received 40 idle, 20 loaded and
  60 recovery probes each. With Windows serving, the probes used a separate
  negotiated UDP port. Use updated BloodyiPerf builds on both ends.
- The background server accepted 10,003 bytes and removed its PID file
  on normal exit. Closing a Windows SSH session terminated a separate
  background test and left its PID file behind. See [Windows server
  operation](../../WINDOWS.md#windows-server).
- Both packages passed Blood check and lint. Linux native tests passed
  157 tester cases and 11 monitor cases. The WSL2 kernel lacked MPTCP,
  so one case skipped. The 40 live sessions ran separately.
- The Windows and Linux programs produced identical HTML from the 13 saved
  reports. Chromium rendered all views and 131 metric selections offline.

## Reproduce

The Windows 11 x64 VM had four virtual CPUs and 8 GiB RAM. TCP loopback
stayed on the VM. For each network trial, start a fresh Linux server on
WSL2, bound to the test IP. See [the build guide](../../WINDOWS.md).

```sh
taskset -c 0-3 ./bloodyiperf -s -1 -B "$TEST_IP" -p "$PORT" --idle-timeout 8 --json-extended -i 0
```

Choose one client command per trial. Set `$Peer` and `$Port` for the
remote server. Run three serial sweeps with 1, 2, 4, 8 and 16 streams,
reversing the order for the middle sweep. Add `-R` or `--bidir` at four
streams for TCP direction checks. For network UDP use `-P 4 --bidir -u
-b 10M -l 1200`. Pause between trials.

```powershell
$Streams = 4
.\bloodyiperf-monitor.exe --snapshot Tailscale
.\bloodyiperf.exe --local --json-extended -t 2 -P $Streams -i 0 --connect-timeout 3500
.\bloodyiperf-monitor.exe --snapshot Tailscale

.\bloodyiperf-monitor.exe --snapshot Tailscale
.\bloodyiperf.exe -c $Peer -p $Port --json-extended -t 2 -P $Streams -i 0 --connect-timeout 3500
.\bloodyiperf-monitor.exe --snapshot Tailscale
```

Use `end.sum_received.bits_per_second` and the corresponding
`sum_received_bidir_reverse` field for duplex. Use the receiver's actual
measurement interval. Subtract the two snapshots for the adapter and disk
deltas. Regenerate the dashboard from this directory with a fresh filename.

```sh
../../bloodyiperf --dashboard tailscale.json,loopback.json,tailscale-directions.json,loopback-directions.json,udp.json,probe-rtt.json,live.json,streams.json,buffers.json,ping.json,traceroute.json,mtr.json,monitor.json --graph new.html
```

| Binary | SHA-256 |
| --- | --- |
| Windows tester | `278b7256b93aff76733d3ab8f08545c34e93375793142abef0803d09491e505f` |
| Windows monitor | `4b5856b877934d881ae26381f8dc9928d66f7b5fba093747c3f5d273359e5349` |
| Linux tester | `12faac9116f56bec9963438117cca1800cb6a19f5f326e6379c5f0a464fa3959` |
| Linux iperf3 | `70d5124610d91d4bd5361249f16235ae66a31bcda7b99bdb6808c1ac36792707` |
