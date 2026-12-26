# BloodyiPerf 1.4.0 tuning results

[Open the interactive dashboard](dashboard.html) · [Combined JSON](dashboard.json) ·
[Usage and methodology](../../TUNING.md)

These ten measurements ran on December 24, 2026 using the latest
BloodyiPerf 1.4.0 build on Linux loopback. Each test used the same process
for both endpoints. Rates measure payload delivered in memory on this host.
A physical link, its NIC and a second host can change the results.

The dashboard also includes [eleven saved 1.0.0 reports](../2026-12-24-diagnostics/REPORT.md).
Only the saved JSON was imported. Earlier executables and iperf3 were left idle.

## Choosing the stream count

[Inspect the stream sweep](streams.html) · [Raw data](streams.json)

The optimizer tried 1 through 32 TCP streams per direction in order, with
one second of simultaneous traffic per setting. Three trials reached the
95% cutoff. At **32 streams per direction**, the test delivered the highest
combined payload rate and used the least CPU of the qualifying trials.

| Streams per direction | Received both ways (Gbit/s) | Peak share | CPU (cores) | Sampled socket memory (KiB) |
| ---: | ---: | ---: | ---: | ---: |
| 19 | 474.729 | 99.08% | 23.81 | 68,432 |
| 31 | 455.742 | 95.12% | 23.79 | 113,016 |
| 32 | 479.121 | 100.00% | 23.66 | 119,768 |

The difference in measured CPU between 19 and 32 streams was under 1%.
Using 19 instead of 32 saved 42.9% of sampled socket memory while retaining
99.1% of throughput. The CPU ranking comes from one short trial at each
count. Repeat these candidates on the intended path before selecting a
production setting. The footprint sums separate endpoint peaks, so it
approximates concurrent memory use.

## Other measurements

| Interactive report | Observation | Data |
| --- | --- | --- |
| [Live TCP diagnostics](timeline.html) | Four streams each way, 40 intervals per direction and zero retransmits. Peak mean smoothed RTT was 0.042 ms up and 0.043 ms down. | [JSON](timeline.json) |
| [TCP buffer optimizer](buffers.html) | On IPv6, `auto` was the only candidate within 5% of peak. It reached 41.347 Gbit/s with 828 KiB of sampled socket memory. | [JSON](buffers.json) |
| [UDP packet delivery](sequence.html) | 124,994 packets up and 125,008 down. No missing, reordered or duplicate packets after the receive window. | [JSON](sequence.json) |
| [Congestion control](congestion.html) | Reno delivered 33.697 Gbit/s and CUBIC 33.944 Gbit/s. This kernel did not list BBR. | [JSON](congestion.json) |
| [Sustainable packet rate](pps.html) | 50,000 packets/s confirmed with 256-byte payloads. The sender fell short on the 100,000 packets/s repeat. | [JSON](pps.json) |
| [Duplex penalty](duplex.html) | Concurrent transfers retained 85.36% of isolated upload throughput and 97.29% of isolated download throughput. | [JSON](duplex.json) |
| [IPv4 vs IPv6](dual-stack.html) | At 20 Mbit/s per direction, loaded P95 RTT was 0.143 ms on IPv4 and 0.154 ms on IPv6. Both measured 0.024% download data loss and zero probe loss. | [JSON](dual-stack.json) |
| [Latency deadlines](deadlines.html) | 79 of 80 loaded probes met the 1 ms deadline and all 80 met 5 ms. | [JSON](deadlines.json) |
| [Service-level checks](sla.html) | All nine checks passed. Both directions delivered about 10 Mbit/s, loaded P95 RTT was 0.136 ms and both data and probe loss were zero. | [JSON](sla.json) |

The packet-rate search initially passed at 100,000 packets/s. On confirmation
it sent 89,535 packets/s, below the required 99,000. The lower candidate
sent 49,991 packets/s and passed with zero loss. Host pacing limited the
search. Faster targets between 50,000 and 100,000 packets/s remain unverified.

## Reproducing these tests

Run from the project root with new output filenames. The dashboard command
reads only files on disk. Append individual earlier JSON paths to the input
list to include archived reports.

```sh
./bloodyiperf --local --optimize-streams --bidir -t 1 --graph streams.html -J > streams.json
./bloodyiperf --local --tcp-timeline --bidir -P 4 -t 4 -i 0.1 --graph timeline.html -J > timeline.json
./bloodyiperf --local --optimize-buffers -6 -t 2 --graph buffers.html -J > buffers.json
./bloodyiperf --local --udp-sequence -6 --bidir -b 80M -l 160 -w 32K -t 2 --graph sequence.html -J > sequence.json
./bloodyiperf --local --cc-sweep reno,cubic,bbr -t 3 --graph congestion.html -J > congestion.json
./bloodyiperf --local --discover-pps --pps-start 25K --pps-max 250K --pps-steps 12 --pps-loss 1 -l 256 -t 1 --graph pps.html -J > pps.json
./bloodyiperf --local --duplex-penalty -P 4 -t 2 --graph duplex.html -J > duplex.json
./bloodyiperf --local --dual-stack -u -b 20M --bidir -t 2 --graph dual-stack.html -J > dual-stack.json
./bloodyiperf --local --latency-budget --deadlines-ms 0.025,0.05,0.1,0.25,0.5,1,5,10,20,50 -t 4 --bidir -P 2 --graph deadlines.html -J > deadlines.json
./bloodyiperf --local --sla 8M,20,5,1 -u -6 -b 10M --bidir -t 3 --graph sla.html -J > sla.json
./bloodyiperf --dashboard streams.json,timeline.json,buffers.json,sequence.json,congestion.json,pps.json,duplex.json,dual-stack.json,deadlines.json,sla.json --graph dashboard.html -J > dashboard.json
```
