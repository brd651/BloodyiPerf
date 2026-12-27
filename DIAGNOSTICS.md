# BloodyiPerf network diagnostics

[Open the combined dashboard](results/2026-12-27-tcp-efficiency/dashboard.html),
[try the ten features in 2.0](V2.md)
or see the [ten tuning and validation tests](TUNING.md).
This guide covers the first eleven diagnostics and their
[original 1.0.0 examples](results/2026-12-24-diagnostics/REPORT.md)
on 64-bit Linux. The tester,
statistics and report generator are written in Blood. The generated HTML
uses embedded JavaScript for interaction. It needs no web server, external
libraries or network access.

Use only authorized endpoints on a trusted network. Use `--local` to run
both ends in one process, optionally with `-6` for IPv6. For two hosts start
a persistent server with `./bloodyiperf -s -B 192.168.1.20` and replace
`--local` with `-c 192.168.1.20` in the examples. Allow TCP and UDP on the
selected port. Multi-session tests require the server to stay running.

## Reports

Add `--graph new.html` to any diagnostic. Choose the metric and series,
point at a sample or use the slider and arrow keys, then expand Measurements
for exact rows. Long tables show 200 rows around the current page. The chart
places categories and samples in order at equal spacing. Missing readings
are marked with a dash or cross and excluded from the mean. Save JSON
downloads the selected report. Use `-J > run.json` for the same report from
the command line. The graph path must be new. The [live server](V2.md#10-live-server-dashboard) displays on stderr while collecting a report. Diagnostic modes use one final
JSON document and do not accept `--json-stream`, byte limits or file transfers.

Throughput measures payload. Rates supplied with `-b` are per stream per
direction. Timed load trials default to one measured second unless specified
below. Tests with concurrent latency probes add two seconds of idle sampling,
three seconds of recovery and one second for late replies per trial.
`-O` adds warm-up time. Account for these overheads in server duration limits.

CPU is process time divided by elapsed load time, with 100% per logical
CPU. RSS is the largest client process reading from Linux `VmRSS` sampled
about once per second during load and at its end. Short peaks can be missed.
For `--local`, both endpoints share these figures. A stream or direction
shows session resources, so do not sum them across rows. Setup-only tests
use CPU across the series and RSS at the end. History uses the source
readings. Unavailable resource fields are omitted.

## 1. MTU discovery and packet sizes

```sh
./bloodyiperf -c 192.168.1.20 --discover-mtu --bidir \
  --packet-sizes 64,512,1280,1400,1500,9000 --mtu-max 9000 \
  -t 3 -b 20M --graph mtu.html -J > mtu.json
```

Sizes are whole IP packets. With ordinary headers, subtract 28 bytes for
IPv4 UDP payload and 48 for IPv6. The default sizes are 64, 512, 1400, 1500
and 9000, plus each verified boundary. Specify up to 32 distinct sizes and a
search ceiling in 64..65535. Either size option enables discovery. Use
`-R` for download, `--bidir` for both paths or omit both for upload.

The sender uses Linux PMTU probe mode to prevent source fragmentation
and bypass stale path-MTU cache entries. It checks a 64-byte reference,
then the ceiling, then bisects a failed range. The receiver verifies the
nonce, sequence and length and acknowledges via TCP. Each direction is
searched separately. The discovery result is the largest delivered size
found under the assumption that smaller packets also pass. A success at the
ceiling is a lower bound. An immediate message-too-large error differs from
three silent attempts with a 400 ms receive deadline each. Timeouts can
indicate a black hole, filtering, transient congestion or packet loss.
If UDP setup fails, verify reachability before interpreting any sizes.

The second phase paces UDP with fragmentation disabled. It skips oversized
rows and runs only the verified direction if needed. The graph includes
received rate, packets/s, loss, UDP jitter, concurrent small-probe P95 RTT,
CPU, RSS and rate per CPU core. The suggested TCP MSS subtracts 40 or 60
bytes for basic IPv4 or IPv6 and TCP headers. Consider tunnel and extension
headers before applying settings. No interface changes are made. The test
cannot observe fragmentation within an encapsulating tunnel or identify
the limiting router.

## 2. Long-duration soak

```sh
./bloodyiperf --local --soak 86400 -t 300 -u -b 10M --graph day.html -J > day.json
```

`--soak` specifies scheduled load seconds, up to seven days and 10,000
windows. `-t` is the window length in seconds, default 300, maximum 3600.
The final window can be shorter. Each opens a new session. The x-axis labels
give actual elapsed start times including inter-window overhead. Reports
retain one row per window per direction with throughput, probe loss, P95
RTT, outage counts and longest gaps. The summary compares first and last
completed windows. Probe gaps are consecutive missing 50 ms probes with a
one-second reply deadline. They can include slow replies and host stalls.
Monitoring has gaps between windows. Failed sessions are flagged and the
next scheduled window retries. The final document is saved at completion.

## 3. History and regression checks

```sh
./bloodyiperf --history baseline.json,weekly.json,today.json \
  --max-drop-pct 5 --graph history.html -J > history.json
./bloodyiperf --history baseline.json,today.json \
  --metric 'P95 RTT (ms)' --max-rise-pct 20 --graph delay-history.html
```

Supply 2..100 individual files in chronological order. The first is the
baseline. Use the exact name in the graph's metric menu. By default the
first measured metric is compared with a 10% drop limit. Providing either
limit replaces this default. Specify both for a two-sided check. A zero
baseline uses zero as the threshold and has no percentage change.

The comparison uses an unweighted mean after checking feature, target,
protocol, stream count, duration, settings, directions, trial labels and
metric coverage. Row order can differ. Elapsed sample timestamps are
excluded from the matching keys. A different trial selection is rejected
before calculating a trend. Earlier diagnostic files without setup metadata
can be compared with each other using the fields available in them. Check
conditions absent from the source files yourself. A failed source or
threshold violation writes the report and exits 1. The
importer also reads BloodyiPerf client throughput, latency-load and capacity
JSON, including older saved runs. Files without endpoint or timestamp
metadata show an archived endpoint and their filename. No tests are rerun.

## 4. Microbursts

```sh
./bloodyiperf --local --microburst 1,4,16,64,256 -b 50M -l 1200 -t 5 --graph bursts.html
```

Compare up to 32 burst lengths of 1..1000 UDP datagrams. The sender issues
each group back-to-back as socket readiness allows. Pacing targets a
constant mean payload rate per stream, default 10 Mbit/s. Include 1 as a
reference. Compare delivered rate, loss and jitter as the burst grows.
Target spacing is calculated from burst bytes and rate. Host scheduling,
offloads and queueing affect actual wire spacing. A loss increase alone
cannot locate the congested queue or measure its depth.

## 5. Stream fairness

```sh
./bloodyiperf --local --fairness --bidir -P 8 -t 10 --graph fairness.html
```

Use 2..128 streams, default four. Compare individual receiver rates,
shares and retransmits for TCP, or loss and jitter with `-u`. Jain's
index is the square of the sum of rates divided by the stream count times
the sum of squared rates. Equal positive rates score 1. All-zero rates are
reported as no traffic. Upload and download are evaluated separately.

## 6. QoS and DSCP validation

```sh
./bloodyiperf --local -6 --qos CS0,AF41,EF --bidir -b 4M -t 5 --graph classes.html
```

Use 2..32 distinct symbolic or numeric DSCP values. Each gets one concurrent
UDP stream per direction. The example targets 12 Mbit/s each way. The
receiver peeks at the first data packet's IPv4 TOS or IPv6 traffic class
using Linux ancillary data. It ignores ECN bits and compares observed
DSCP against the requested code. Changed or unavailable markings flag the
report and cause exit 1. Sampling the first packet cannot detect later
remarking. For priority testing compare shares, jitter and loss on a
controlled congested path with a known queueing policy. An uncongested
loopback run checks markings only.

## 7. Application traffic profiles

```sh
./bloodyiperf --local --profile all -t 5 --graph profiles.html
./bloodyiperf --local --profile voip,gaming -b 96K -l 200 --graph custom.html
```

| Profile | Transport | Block or payload | Per-stream target | Writes per group |
| --- | --- | ---: | ---: | ---: |
| `voip` | UDP | 160 B | 64 kbit/s | 1 |
| `video` | UDP | 1200 B | 2.4 Mbit/s | 8 |
| `gaming` | UDP | 100 B | 48 kbit/s | 1 |
| `streaming` | TCP | 16 KiB | 8 Mbit/s | 4 |
| `file` | TCP | 128 KiB | Unlimited | Continuous |

Profiles run sequentially with small latency probes. These are synthetic
traffic shapes. They do not implement codecs or application protocols.
`-l` overrides size. `-b RATE[/BURST]` replaces both rate and burst.
`-P`, `-R`, `--bidir` and `-t` apply to every selected profile. The
file profile can saturate the link.

## 8. One-way delay

```sh
./bloodyiperf -c 192.168.1.20 --one-way --clock-error-us 250 -t 15 --graph delay.html
```

Synchronize both clocks externally. Supply an independently established
bound for their combined clock error in microseconds. The example assumes
250 µs. Local mode uses a shared clock and defaults to zero clock offset
uncertainty. Timestamp resolution and scheduling still affect measurements.

Each UDP probe uses client send, server receive, server send and client
receive wall-clock timestamps. The two time differences give directional
delay. RTT is independently measured on the client's monotonic clock.
The displayed offset estimate assumes symmetric delay at minimum RTT.
It is a diagnostic and does not correct the values. A delay below the
negative bound or above RTT plus the bound and 0.1 ms tolerance flags a
clock check. Echo loss cannot be assigned to an individual direction.
Default load is 5 seconds of TCP at 10 Mbit/s. Both probe directions are
recorded regardless of load direction.

## 9. Failover and recovery

```sh
./bloodyiperf -c 192.168.1.20 --failover -t 60 -b 10M --graph recovery.html
```

Trigger the planned change externally during measured load. The default
is 30 seconds of TCP at 10 Mbit/s. The chart shows client-side data
activity, probe RTT, consecutive missed-probe gaps and recovery events.
Three consecutive replies confirm recovery after a loss. The confirmation
time starts at the first missed probe. The 50 ms probe interval and one
second reply deadline limit resolution. A TCP sender can continue buffering
during a disruption.

If a remote session fails, BloodyiPerf records the error and tries to
verify a new control session up to 30 times, checking a 30 s budget between
attempts. A successful reconnect still reports that the original session
failed. This recovery timer starts at error detection. Probes held by a
failed session are unavailable. No routes, interfaces or VPNs are changed.

## 10. TCP connection performance

```sh
./bloodyiperf --local --connections 100 --graph setup.html
```

Run 1..10000 serial attempts. Connection latency covers TCP opening before
the application handshake. Success requires the BloodyiPerf acknowledgment.
The report includes individual times, P50 and P95, failed attempts and
successful connections per elapsed second including verification. Local
mode also includes listener creation in the rate. Use a persistent remote
server for deployment measurements.

## 11. Mesh and unified dashboard

Start an agent at each test location. This three-site example uses a
controller at 192.0.2.10. Each command runs on its respective host.

```sh
./bloodyiperf -s -B 192.0.2.11 --mesh-controller 192.0.2.10 --mesh-peers 192.0.2.12,192.0.2.13
./bloodyiperf -s -B 192.0.2.12 --mesh-controller 192.0.2.10 --mesh-peers 192.0.2.11,192.0.2.13
./bloodyiperf -s -B 192.0.2.13 --mesh-controller 192.0.2.10 --mesh-peers 192.0.2.11,192.0.2.12

# Controller
./bloodyiperf --mesh 192.0.2.11,192.0.2.12,192.0.2.13 -t 5 -b 10M \
  --graph mesh.html -J > mesh.json
./bloodyiperf --dashboard mtu.json,history.json,mesh.json --graph dashboard.html
```

Use 2..16 numeric addresses of one family. Optional endpoints use
`IP:port` or `[IPv6]:port`. Otherwise use a shared `-p` port. Use the
same spelling on the controller and in each agent's peer list. Agents
check the controller source IP and exact configured destination before
opening a connection. Ordinary servers cannot initiate mesh tests.
The mesh agents do not forward credentials to their peers. The mesh
controller uses the IP allowlist and cannot supply an RSA login. Isolate
agents on a trusted test network and restrict access at the network boundary.

The controller schedules each ordered pair in turn. The source sends to
the destination using one paced TCP or `-u` stream, default 10 Mbit/s,
for 1..60 seconds. Every off-diagonal cell is a separate trial. Click a
cell to see the source resources and path metrics. Failed paths remain
visible. No load traverses the controller unless it is itself an endpoint.

`--dashboard` combines up to 100 individual report JSON files and needs
no live agents. Open the resulting HTML locally and use the tabs to switch
tests. Add `-J` for the combined JSON array. Use individual JSON files as
inputs to history and dashboards.

Starting in 1.8.0 you can include complete iperf3 client `-J` reports in
the dashboard. The [offline example](results/2026-12-26-compatibility/dashboard.html)
includes TCP and UDP from both tools. Throughput tabs show the version,
protocol and stream count. The importer uses separate sender and receiver
totals, including both directions for duplex tests. CPU refers to the
reporting process. Missing CPU, retransmission, loss and jitter measurements
stay unavailable. The dashboard omits upstream system descriptions, IP
addresses and cookies. Use filenames suitable for sharing.

Upstream summary files do not record all the settings used by
`--history`, so that command continues to require BloodyiPerf reports.
Save the full JSON document for each run. For live output with
`--json-stream-full-output`, the last line is the full document.
