# BloodyiPerf 1.0.0 diagnostic examples

[Open the interactive dashboard](dashboard.html) · [Download the combined JSON](dashboard.json) · [Read the guide](../../DIAGNOSTICS.md)

These are short functional runs on IPv4 and IPv6 loopback in a single
Linux guest. They exercise the measurement paths and graph controls.
They do not establish production throughput, WAN latency, switch queue
depth, network priority or the path MTU to another machine. Some checks
ran concurrently with the test suite. Only the current tester was run.
History uses three previously saved BloodyiPerf results. No iperf3 or
older BloodyiPerf executable was launched.

| Interactive graph | Observations | Data |
| --- | --- | --- |
| [MTU and packet size](mtu.html) | Both IPv4 directions passed the 65,535-byte search ceiling. Six sizes per direction were measured at a 10 Mbit/s payload target. | [JSON](mtu.json) |
| [Soak](soak.html) | Three two-second IPv6 UDP load windows completed with no missed loaded probes. This short run checks window handling. | [JSON](soak.json) |
| [History](history.html) | Archived TCP eight-stream trials 2 and 3 measured 2.52% and 1.85% below trial 1. Both passed the 10% limit. | [JSON](history.json) |
| [Microbursts](microburst.html) | Seven group sizes from 1 to 256 packets produced no observed loss. No buffer exhaustion point was found. | [JSON](microburst.json) |
| [Fairness](fairness.html) | Four TCP streams each way had Jain indices of 0.999 in both directions, rounded. | [JSON](fairness.json) |
| [QoS](qos.html) | Both IPv6 receivers observed DSCP 0, 34 and 46 on the sampled packets. There was no configured priority bottleneck. | [JSON](qos.json) |
| [Traffic profiles](profiles.html) | Five synthetic profiles ran. The log scale keeps the voice and gaming rates visible alongside the unlimited file profile. | [JSON](profiles.json) |
| [One-way delay](one-way.html) | Sixty IPv6 probe exchanges produced 120 directional readings on the same host clock. | [JSON](one-way.json) |
| [Failover and recovery](failover.html) | A 1.45 s pause of the receiver process caused nine probe timeouts. Three replies confirmed recovery 1,404.6 ms after the first missed probe. The TCP session survived. | [JSON](failover.json) |
| [TCP connection setup](connections.html) | All 50 attempts completed. Median connect latency was 0.059 ms and P95 was 0.142 ms. | [JSON](connections.json) |
| [Mesh](mesh.html) | Three local agents completed all six directed UDP tests at 11.993–11.995 Mbit/s. | [JSON](mesh.json) |

## Capture settings

The table lists the arguments used after `./bloodyiperf`. Each run also
used `--graph NAME.html -J > NAME.json`. Use fresh output paths to repeat
a test. The previous [TCP captures](../2026-12-24-queues/raw/) supplied
`bloodyiperf-tcp8-1.json`, `bloodyiperf-tcp8-2.json` and
`bloodyiperf-tcp8-3.json` in that order.

| Name | Arguments |
| --- | --- |
| mtu | `--local --discover-mtu --bidir -b 10M` |
| soak | `--local -6 --soak 6 -t 2 -u -b 5M` |
| history | `--history FILE1,FILE2,FILE3 --max-drop-pct 10` |
| microburst | `--local --microburst 1,4,16,32,64,128,256 -w 48K -b 50M` |
| fairness | `--local --fairness -P 4 --bidir -t 2` |
| qos | `--local -6 --qos CS0,AF41,EF --bidir -b 4M` |
| profiles | `--local --profile all` |
| one-way | `--local -6 --one-way -t 3 --bidir` |
| failover | `-c 127.0.0.1 -p 25483 --failover -t 5` |
| connections | `--local --connections 50` |
| mesh | `--mesh 127.0.0.2,127.0.0.3,127.0.0.4 -p 25482 -u -b 12M` |

The failover server was a separate single-session process on 127.0.0.1.
It was suspended 3.2 seconds after starting the client and resumed 1.45
seconds later. The 450 ms gap in the graph counts probes exceeding the
one-second reply deadline. Queued probes that returned within one second
appear as high RTT instead. This was a process stall with no route change.

The mesh agents each bound one IPv4 loopback address, allowed controller
127.0.0.1 and explicitly listed the other two agents as peers. See the
[mesh setup](../../DIAGNOSTICS.md#11-mesh-and-unified-dashboard).

To rebuild just the dashboard from this directory, choose a new path.

```sh
../../bloodyiperf --dashboard mtu.json,soak.json,history.json,microburst.json,fairness.json,qos.json,profiles.json,one-way.json,failover.json,connections.json,mesh.json --graph new-dashboard.html
```
