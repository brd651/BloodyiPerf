# BloodyiPerf 2.0.0 validation

[Open the interactive dashboard](dashboard.html) · [Run the commands](../../V2.md) ·
[Individual reports](raw/)

All ten features ran on Linux loopback. The dashboard opens with 13 new
views. Choose BloodyiPerf 1.7.1 in **Reports** for the 26 archived views.
The earlier measurements came from the [previous dashboard](../2026-12-25-grouped-tcp/dashboard/).
No earlier release or iperf3 performance benchmark was rerun.

## Measurements

| Feature | Loopback observation |
| --- | --- |
| [External endpoint](raw/endpoint.json) | Eight successful TCP opens. Resolution ran once. The client sent no application payload. |
| Ping | [TCP](raw/tping.json) on IPv4 and [ICMP](raw/iping.json) on IPv6 each reached the destination in 12 of 12 measured rounds. |
| Traceroute | [TCP](raw/ttrace.json) and [ICMP](raw/itrace.json) each reached IPv4 loopback at hop one. |
| MTR | [TCP](raw/tmtr.json) and [ICMP](raw/imtr.json) each recorded ten rounds. The live suite separately checked continuous operation and shutdown. |
| [Established TCP latency](raw/latency.json) | Five batches of 10,000 exchanges of one byte each way. Per-batch P99.99 ranged from 0.231 to 0.265 ms. |
| [Connection rate](raw/cps.json) | Four workers completed 49,067 opens in four seconds. Four more were in progress at the cutoff. |
| [UDP packet rate](raw/pps.json) | Sender and receiver each counted 50,000 one-byte datagrams over five seconds. Some per-second counts differed by one. |
| [Concurrent clients](raw/clients.json) | A single port served one duplex TCP test, one reverse TCP test and one UDP test. All three completed. |
| [Stream scaling](raw/streams.json) | Duplex TCP ran at 1, 4, 8, 16, 32, 64, 128, 256, 512 and 1,024 streams per direction. Every stream delivered payload. |
| [Live server](raw/live.json) | Two overlapping clients, application rates, loopback interface bytes and packets, host TCP retransmissions and both session summaries. |

The unpaced TCP sweep used one second per count. At 1,024 streams each
way it reported 2,789 upload and 5,543 download retransmissions. This run
checks that all 2,048 data connections carry payload. It is too short
to establish sustained capacity or a performance improvement. Separate
paced TCP and UDP runs using two processes also delivered payload on all
1,024 streams in both directions. The host allowed 10,240 open descriptors
per process.

The tests did not traverse routers, use a physical NIC or contact outside
services. IPv4 and IPv6 fixtures exercise the intermediate-hop decoders,
including truncated messages and unrelated TCP tuples. Real multi-hop
behavior, router filtering and hardware rates remain unverified.

## Verification

- `make check` passed for both Blood packages with zero lint findings.
- `BLOOD_NO_VERDICT_CACHE=1 make test` passed 129 tester and seven monitor tests.
- `make test-interop` passed eight live groups. An authentication-enabled
  iperf3 3.22.2 ran as client and server. Cases cover TCP, UDP, reverse,
  duplex, authenticated and rejected logins, byte and block completion,
  JSON, exit status and daemon behavior. An authenticated iperf3 TCP
  session overlapped a BloodyiPerf UDP session on the same port while
  another login was rejected.
- The [new regression tests](../../iperf/v2_tests.blood) and
  [live tests](../../iperf/v2_live_tests.blood) cover parsing, wire
  negotiation, echo percentiles, one-byte accounting, server counters,
  continuous ICMP shutdown, dashboard import and 1,024-stream TCP and UDP.
- Headless Chromium exercised 39 reports, 395 metric selections and 64
  series filters at widths of 1,400 and 390 pixels. The checks also
  exercised both report selectors, the sample slider and measurement tables.
- `make test-install` passed for Linux x86-64, including package checksums,
  manual pages, upgrades and removal.

## Rebuild the dashboard offline

From the repository root, use Bash with a new output filename.
The first block selects the ten features in implementation order.
The archived data is optional.

```bash
new=results/2026-12-26-v2/raw
old=results/2026-12-25-grouped-tcp/dashboard
reports=("$new"/{endpoint,tping,iping,ttrace,itrace,tmtr,imtr,latency,cps,pps,clients,streams,live}.json)
reports+=("$old"/{scaling,study,comparison,benchmarks,options,streams,timeline,buffers,sequence,congestion,pps,duplex,dual-stack,deadlines,sla,mtu,soak,history,microburst,fairness,qos,profiles,one-way,connections,failover,mesh}.json)
./bloodyiperf --dashboard "$(IFS=,; echo "${reports[*]}")" --graph local-dashboard.html
```

To use fresh measurements, replace the corresponding paths with individual
`-J` diagnostic reports. The HTML embeds its data and can be moved by itself.
