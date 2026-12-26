# BloodyiPerf 0.9.0 · Capacity discovery

24 December 2026 · IPv4 loopback on WSL2 · Two processes

Open the [TCP duplex graph](tcp-duplex.html), [reverse UDP graph](udp-reverse.html)
or [controlled delay and loss graph](controlled.html) in a browser. The
graphs include the measurements and work offline.

## Observed capacity

| Workload | Peak received | Confirmed offer | Sustainable | Recommended |
| --- | ---: | ---: | ---: | ---: |
| TCP upload during duplex | 24.736 Gbit/s | 25.000 Gbit/s | 24.469 Gbit/s | 23.245 Gbit/s |
| TCP download during duplex | 24.703 Gbit/s | 25.000 Gbit/s | 24.417 Gbit/s | 23.196 Gbit/s |
| UDP download | 1.254 Gbit/s | 1.200 Gbit/s | 1.172 Gbit/s | 1.113 Gbit/s |

**TCP** passed twice at 25 Gbit/s offered each way. Both senders
missed the 95% minimum at 26 Gbit/s. The lowest rate with a CPU pressure
warning was 24 Gbit/s, when server CPU reached 92.2% of one logical CPU.

**UDP** passed once at 1.3 Gbit/s but delivered only 1.188 Gbit/s on
confirmation. The fallback test confirmed the earlier 1.2 Gbit/s offer.
Server CPU was close to 100% at that rate.

Neither sweep crossed the configured probe loss, data loss, retransmission,
jitter or P95 increase thresholds. A sender shortfall alone did not
trigger a congestion finding. These are short tests of paced application
traffic on one host. They cannot establish the capacity of a physical
network or the maximum throughput of the unpaced TCP workers.

## Reproduction

Use a persistent server in one terminal. Run both client commands in
a second terminal with unused output paths. Only the latest binary ran.

```sh
./bloodyiperf -s -B 127.0.0.1 -p 27806 -i 0

./bloodyiperf -c 127.0.0.1 -p 27806 --discover-capacity --bidir -P 2 -t 2 \
  --capacity-start 2G --capacity-max 64G --capacity-steps 9 \
  --capacity-graph tcp-duplex.html --json-stream > tcp-duplex.jsonl

./bloodyiperf -c 127.0.0.1 -p 27806 --discover-capacity -u -R -P 2 -t 1 \
  --capacity-start 200M --capacity-max 3G --capacity-steps 9 \
  --capacity-graph udp-reverse.html --json-stream > udp-reverse.jsonl
```

[Server output](listener.txt) · [TCP events](tcp-duplex.jsonl) ·
[TCP report](tcp-duplex.json) · [UDP events](udp-reverse.jsonl) ·
[UDP report](udp-reverse.json)

Each JSON report contains the final event's data. The search used the
[default quality limits and confirmation rules](../../README.md#capacity-discovery).
Both directions ran simultaneously during each TCP trial. The UDP test
used 1,200-byte datagrams. Each trial had its own idle baseline.

## Controlled delay and loss

A separate local test relay forwarded TCP traffic and deliberately
changed the timing of UDP probe replies. It measured client traffic
over the preceding 200 ms and added 0.15 ms of delay per Mbit/s.
Above 23 Mbit/s it added another 18 ms. Above 34 Mbit/s it also
dropped every fifth reply while the condition held. No network or
kernel settings changed. These effects were injected for verification.

The client used one forward TCP stream, 4 KiB blocks, one measured
second per offer, a 10 Mbit/s start, an 80 Mbit/s ceiling and eight
search rounds. Both tests at **22.5 Mbit/s** passed. At **23.125 Mbit/s**
the P95 increase was 22.399 ms, over the 10 ms limit. The client
recommended 21.375 Mbit/s. The 40 Mbit/s trial lost 3 of 20 probes.
This was the only tested offer above the relay's loss threshold.
Onsets in the report identify measured offers and have finite resolution.

[Controlled graph](controlled.html) · [Events](controlled.jsonl) ·
[JSON](controlled.json) · [Server output](controlled.log)

## Verification

All 29 trials across the three examples matched the client events,
server rates and graph data. The pass criteria and estimates were
independently recalculated. The standalone reports were tested in
Chromium at widths from 320 to 1,280 pixels, including trial selection,
direction switching where applicable, the log axis, the table and dark mode.

The [tests](../../iperf/capacity_tests.blood) include simultaneous unequal
UDP offers of 4 Mbit/s upload and 10 Mbit/s download. The complete suite
passed all 48 application and two monitor tests. No prior build or iperf3
was rerun. The static Linux 0.9.0 binary had SHA-256
`f22e3e0802eb168f3edb5e2e40fdf564fb811187a443b7ef01c54f07b82078f2`.
