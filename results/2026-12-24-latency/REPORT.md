# BloodyiPerf 0.8.0 · Latency under load

24 December 2026 · WSL2 · IPv4 loopback · Separate client and server processes

## Eight TCP streams each way

The two receivers measured **365.71 Gbit/s combined**. Mean probe RTT
increased by 0.016 ms and P95 increased by 0.404 ms. All 200 probes
sent during the measured load returned before their deadlines. The
third qualifying recovery reply arrived 101.225 ms after load stop.
These figures describe a single local run. No physical NIC carried the
workload. Host scheduling and socket queues contribute to these RTTs.

![Eight streams each way, with 1 second of warm-up](duplex8.svg)

| Phase | Lost / sent | Min ms | Mean ms | P95 ms | P99 ms | Max ms | Jitter ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Idle | 0 / 40 | 0.088 | 0.115 | 0.142 | 0.155 | 0.155 | 0.018 |
| Loaded | 0 / 200 | 0.034 | 0.131 | 0.546 | 1.052 | 2.210 | 0.151 |
| Recovery | 0 / 60 | 0.091 | 0.123 | 0.146 | 0.155 | 0.155 | 0.012 |

[Full JSON and 320 probe samples](duplex8.json) · [SVG](duplex8.svg)

The graph uses the client's combined TX and RX rate in blue and peak
probe RTT in orange. The red loss bars share the elapsed time axis.
The first second of load, between the two dashed lines near 2 and 3 s,
is warm-up. Those 20 probes appear in the timeline and are excluded
from the loaded statistics. The extra second spent waiting for late
replies is outside the plotted window.

Run these commands in separate terminals from the repository root
with unused output filenames.

```sh
./bloodyiperf -s -B 127.0.0.1 -p 27386 -i 0
./bloodyiperf -c 127.0.0.1 -p 27386 -P 8 --bidir -t 10 -O 1 \
  --latency-load --latency-graph duplex8.svg -J > duplex8.json
```

## Controlled loss and recovery check

An external test relay on loopback deliberately impaired only UDP
probe replies during a two-second, 10 Mbit/s forward TCP test. This
validates the counters and timing independently of network congestion.

![Deliberately delayed and dropped UDP echoes](controlled.svg)

[Controlled test JSON](controlled.json) · [SVG](controlled.svg)

Of 40 loaded probes, the relay dropped eight and held one for 1.15 s,
past the one-second deadline. It delayed the other replies by 35 ms,
except for one held for 125 ms to force reordering. It duplicated one
reply. The client counted **9 of 40 lost (22.5%)** and 31 distinct,
timely replies. The observed mean increase was 38.315 ms.

The first six recovery replies also received 35 ms of extra delay.
Probes returned to the baseline range at approximately 300 ms. The
third consecutive qualifying reply confirmed recovery at 400.769 ms.
The relay changed no system settings.

## Verification

Only BloodyiPerf 0.8.0 ran. All 41 application and two monitor tests
passed. Recomputing phase statistics, loss and recovery from 720 probe
records across these examples, a bidirectional UDP test and an IPv6
reverse TCP test matched the reported values. Both SVGs were checked
against the JSON. A following ordinary test on the same listener also
completed without probes.

See [measurement definitions](../../README.md#latency-under-load) and
[regression tests](../../iperf/latency_tests.blood). The static Linux
executable had SHA-256
`949de7b34603b264067d82cf94d1318a54b9436c21b8967dc4d6f6040fa2b500`.
