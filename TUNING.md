# BloodyiPerf 1.7.1 tuning and validation

[Explore the 1.7.1 dashboard](results/2026-12-25-grouped-tcp/dashboard/dashboard.html) ·
[Review the benchmark results](results/2026-12-25-grouped-tcp/REPORT.md) ·
[Earlier diagnostics](DIAGNOSTICS.md)

## Start with a stream sweep

```sh
make build
./bloodyiperf --local --optimize-streams --bidir -t 1 --graph streams.html -J > streams.json
./bloodyiperf --local --optimize-buffers -t 2 --graph buffers.html -J > buffers.json
./bloodyiperf --dashboard streams.json,buffers.json --graph tuning.html
```

Open `tuning.html` in a browser. Choose a report, direction and metric.
Use **Inspect recommendation** to jump to the selected trial. Move the
slider or use the arrow keys to compare nearby points. Switch to
**Peak throughput (%)** to see the 95% cutoff, then inspect endpoint CPU
and socket memory for the same trial. Expand **Measurements** for the
exact rows. **Save JSON** exports the selected report.

Each `--graph` needs a new file path. The HTML includes the measurements and
JavaScript for offline interaction. Blood performs the measurements, ranking
and report generation. `-J` prints a single JSON document. Build a dashboard
from 1 to 100 individual report files, including earlier diagnostics, without
starting a network test. For multiple files, adding `-J` to `--dashboard`
prints a JSON array. Retain individual files to build other dashboards.

## Measuring a path

Use `--local` for one-process loopback tests. For a real link, run
`./bloodyiperf -s -B 192.0.2.10` on a trusted, authorized server and replace
`--local` with `-c 192.0.2.10` on the client. Substitute the actual address.
Use BloodyiPerf 1.7.1 at both ends. Leave the server running across trials
and allow TCP and UDP on the selected port (default 5201). The example accepts unauthenticated clients. From 1.9.0 you can
[require an RSA login](README.md#rsa-authentication-daemon-mode-and-debug-levels).

- Choose one diagnostic per invocation. `-t` sets measured seconds **per
  trial**, normally one. TCP timeline, deadlines and SLA default to five.
  `-O` adds warm-up time where supported.
- TCP defaults to unlimited throughput. UDP diagnostics default to 10 Mbit/s
  and a 1,200-byte payload unless the mode selects its own rate. `-b` applies
  per stream per direction. `-P` counts streams in each active direction.
  Upload is the default. Use `-R` for download or `--bidir` for simultaneous
  traffic when the mode permits.
- CPU of 100% means one logical core. CPU and RSS cover the client process,
  including both endpoints in local mode. RSS samples Linux `VmRSS` about
  once per second and at the end. A short spike may fall between samples.
  Session resources repeat across rows. Count them once per session.
- Dual stack, deadlines and SLA use [latency under load](README.md#latency-under-load).
  Each trial adds two seconds of idle probing, three seconds of recovery and
  one second for late replies. Shared RTT and probe loss cover the round trip.

## 1. Automatic stream optimization

[Interactive stream sweep](results/2026-12-25-grouped-tcp/dashboard/streams.html)

```sh
./bloodyiperf --local --stream-sweep 1,2,4,8,16,24,32,64,128 --bidir -t 3 --graph selected.html
```

`--optimize-streams` tests every count from 1 to 32. `--stream-sweep`
accepts up to 32 distinct values from 1 to 128 and replaces `-P`. The task pool accommodates the
largest trial. Each count uses a fresh session. Compare unpaced TCP first.
With paced traffic, increasing the count increases the total offered load.

The optimizer sums received payload rates across active directions.
Among trials reaching at least 95% of peak, it chooses the lowest endpoint
CPU, counting the local process once or adding both remote-test processes.
Ties favor lower socket memory, fewer retransmissions and then fewer
streams. A trial with missing CPU, socket or required TCP counters cannot
win. If none of the qualifying trials has complete telemetry the command
returns 1 and leaves the recommendation empty. The graph highlights the choice. The JSON `recommendation` gives
the `-P` argument to reuse. Check each direction for asymmetry before
adopting it. Repeat close results with a longer `-t`.

## 2. Live TCP diagnostics

[Interactive TCP timeline](results/2026-12-25-grouped-tcp/dashboard/timeline.html)

```sh
./bloodyiperf --local --tcp-timeline -P 4 --bidir -i 0.1 -t 5 --graph tcp.html
```

Text mode streams sender readings from both ends over the course of the
test. `-J` suppresses live lines and retains the complete series. The HTML
is available after the run. The default interval is one second. Use `-i`
from 0.1 to 60 seconds in whole milliseconds with at most 3,600 scheduled
intervals. Omit `--latency-load` for live terminal output.

The graph uses actual elapsed time to compute interval send rates and
shows retransmits per interval. Live retransmit counts are cumulative.
Smoothed RTT and RTT variation are means over sending sockets. Congestion
window bytes and unacknowledged segments are totals. These Linux `TCP_INFO`
samples describe the senders. They can differ from independent UDP probes.

## 3. TCP socket buffer optimization

[Interactive buffer sweep](results/2026-12-25-grouped-tcp/dashboard/buffers.html)

```sh
./bloodyiperf --local --window-sweep auto,64K,256K,1M -P 4 -t 3 --graph windows.html
```

`--optimize-buffers` tries `auto,64K,128K,256K,512K,1M,2M,4M`.
`--window-sweep` accepts up to 32 distinct settings through 512 MiB.
Omit `-w`. The recommendation minimizes sampled socket memory among
trials reaching 95% of peak, breaking ties by endpoint CPU, retransmits
and requested size. `auto` leaves the kernel buffer sizes alone. The sweep disables
special loopback segment sizing, wake thresholds and queue tuning for
every case. The chart includes the measured sender MSS, send method,
chunk and requested receive threshold. A zero send chunk means the
worker uses the configured payload length without a chunk override.
A zero wake request leaves the socket's threshold unchanged. Linux may
vary the actual MSS.
To use `auto` omit `-w`. Ordinary bulk loopback runs can then enable their
own optimizations. Neither optimizer persists changes.

Both optimizers sample Linux `SO_MEMINFO` around every 200 ms as scheduling
allows and at the end. They add receive allocation, forward allocation,
option memory and queued transmit memory (allocated transmit memory for
UDP). The reported footprint sums separately observed endpoint peaks.
It can miss short spikes or combine peaks from different times. The final
per-socket send and receive limits are averages. Linux can double or cap
requested buffer sizes. Limits, live socket allocations and process RSS
measure different things.

## 4. UDP packet forensics

[Interactive packet delivery](results/2026-12-25-grouped-tcp/dashboard/sequence.html)

```sh
./bloodyiperf --local --udp-sequence --bidir -b 10M -l 160 -t 3 --graph delivery.html
```

`--udp-sequence` (also `--udp-forensics`) uses one paced stream per
direction, 64-bit sequence numbers, at least 16 payload bytes and up to
10 million packets per direction. Omit warm-up and bursts.

The receiver tracks unique arrivals in a bounded bitset. A first arrival
below the highest sequence seen is reordered. Depth is the difference
between those sequence numbers. Repeated arrivals count as duplicates.
Up to 100 ranges show missing packets and loss runs, including gaps that
cross ranges and missing packets at the sender's tail. The receiver
allows 200 ms after load for late packets. Later arrivals count as missing.

## 5. TCP congestion control comparison

[Interactive algorithm comparison](results/2026-12-25-grouped-tcp/dashboard/congestion.html)

```sh
./bloodyiperf --local --cc-sweep reno,cubic,bbr -t 3 --graph algorithms.html
```

`--compare-cc` reads the local kernel's available TCP algorithms.
`--cc-sweep` selects up to 16 distinct names. Omit `-C`. Both endpoints
apply the algorithm to test sockets, preserving system defaults. Compare
receiver rate, retransmits, final mean smoothed RTT and total congestion
window. Locally unavailable algorithms are marked and skipped. A failed
session or no tested algorithms causes the diagnostic to fail.

## 6. Sustainable packet rate

[Interactive packet rate search](results/2026-12-25-grouped-tcp/dashboard/pps.html)

```sh
./bloodyiperf --local --discover-pps -l 256 --pps-start 1K --pps-max 100K --pps-loss 1 --pps-steps 16 --graph rate.html
```

This UDP search requires 16 or more payload bytes for the 64-bit sequence
header. It sets its own bitrate from payload size and packets per
second. Omit `-b`. The example shows the default search bounds, loss
percentage and step budget. Start and ceiling are **per stream**. The
graph shows total target, sent and received packets/s per direction.
Use 1 to 40 search steps and a ceiling up to 1 billion packets/s, subject
to 10 Tbit/s per stream.

Each direction must send at least 99% of target, deliver some packets and
stay within the loss limit. The search doubles the target, then bisects
a bracket until it reaches about 1% precision, one packet/s or the budget.
A fresh session confirms the highest passing candidate. If it fails,
the next lower passing candidate gets one confirmation attempt. Inspect
sender shortfalls separately from excess loss. The confirmed target is a
repeatable result within this search, subject to host pacing and CPU limits.

## 7. Duplex throughput penalty

[Interactive duplex comparison](results/2026-12-25-grouped-tcp/dashboard/duplex.html)

```sh
./bloodyiperf --local --duplex-penalty -P 4 -t 3 --graph contention.html
```

Leave out `-R` and `--bidir`. The test runs upload, download and then
both simultaneously. Each direction's retained percentage is its duplex
receiver rate divided by its isolated rate times 100. Penalty equals 100
minus retention. A negative penalty means the duplex trial was faster.
A low pacing target can hide contention.

## 8. IPv4 and IPv6 comparison

[Interactive dual-stack comparison](results/2026-12-25-grouped-tcp/dashboard/dual-stack.html)

```sh
./bloodyiperf --local --dual-stack -u -b 20M --bidir -t 2 --graph families.html
./bloodyiperf -c 192.0.2.10 --dual-stack --ipv6-peer 2001:db8::10 --graph remote.html
```

For remote tests, use a name resolving to both families or specify the
IPv6 address or hostname separately. Start a listener for each family on
the same port, for example `-s -4 -B 192.0.2.10` and `-s -6 -B 2001:db8::10`
in separate processes. Omit `-4`, `-6` and `-B` on the client.

IPv4 runs first. Compare rates, loaded P95 RTT, probe loss, CPU, RSS
and either UDP data loss and jitter or TCP retransmits. Routes may differ.
An unavailable family is flagged, successful rows are retained and the
command returns 1.

## 9. Latency deadlines

[Interactive deadline curves](results/2026-12-25-grouped-tcp/dashboard/deadlines.html)

```sh
./bloodyiperf --local --latency-budget --deadlines-ms 0.1,1,5,10,20,50 --bidir --graph budget.html
```

Default deadlines are 1, 5, 10, 20 and 50 ms. Supply up to 32 strictly
increasing positive values through 1,000 ms. The graph compares idle,
loaded and recovery phases using a UDP probe every 50 ms. A reply at the
deadline counts as on time. All sent probes are in the denominator, so a
missing reply misses every deadline. Warm-up and unsent slots are excluded.
The notes record how many slots the client skipped.

## 10. Automated service-level checks

[Interactive SLA results](results/2026-12-25-grouped-tcp/dashboard/sla.html)

```sh
./bloodyiperf --local --sla 8M,20,5,1 -u -b 10M --bidir -t 5 --graph check.html -J > check.json
```

`--sla RATE,P95_MS,JITTER_MS,LOSS_PCT` checks a minimum aggregate receiver
rate **in each direction** and maximum loaded P95 RTT, jitter and loss.
The example offers 10 Mbit/s per stream and requires 8 Mbit/s per direction,
P95 RTT at most 20 ms, jitter at most 5 ms and loss at most 1%.

Both protocols use shared UDP probes. Probe jitter is the mean absolute
change between successive successful RTTs. UDP tests also enforce the
jitter and loss limits on each direction's data traffic. Limits are inclusive.
Missing readings fail. Strict UDP checks use a 16-byte minimum payload,
exclude duplicates and require at least two unique measured datagrams
per stream to assess jitter. Packets older than the retained sequence
ranges invalidate the delivery check. See [delivery accounting](HARDENING.md).
For nonzero limits the margin graph shows how far
each check cleared or missed its target.

A passing session returns 0. A failed check writes its report with
`passed: false` and returns 1. I/O errors can also return 1, so verify
the JSON exists and is complete in automation. Invalid arguments return
2. Each check describes one test session.
