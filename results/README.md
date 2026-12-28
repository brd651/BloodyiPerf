# BloodyiPerf benchmarks

These measurements cover BloodyiPerf on Linux and Windows.
The Windows reports separate native loopback from transfers to a WSL2
peer over Tailscale. Earlier throughput benchmarks use IPv4 loopback.
The HV01 comparison repeats
the WSL2 workloads inside an Ubuntu VM on KVM. The diagnostic examples
since 1.0.0 also use IPv6 loopback.
Run new benchmarks only on the latest BloodyiPerf build. For version
comparisons, use the archived results below for earlier builds and iperf3.

The repository includes reports, dashboards, summaries and BloodyiPerf
measurement JSON. Raw iperf3 and ordinary BloodyiPerf throughput JSON since 1.10.0 can include host names and session cookies. Those files,
per-run server logs and individual resource traces stay out of the
published reports, apart from the [disk activity example](2026-12-24/raw/bloodyiperf-tcp4-3.csv).

| Report | Coverage | Data |
| --- | --- | --- |
| [2.2.0 repeat with lower background CPU use](2026-12-28-runtime-repeat/REPORT.md) | Same Linux binaries, 52 WSL2 trials, CPU activity outside the tester and [both 2.2.0 sessions](2026-12-28-runtime-repeat/repeat.svg) | [Dashboard](2026-12-28-runtime-repeat/dashboard.html) · [Trials](2026-12-28-runtime-repeat/trials.csv) · [Medians](2026-12-28-runtime-repeat/medians.csv) |
| [2.2.0 Blood-runtime integration](2026-12-28-runtime/REPORT.md) | WSL2 TCP through 1,024 streams each way, UDP offload, resource usage, Windows smoke tests and live iperf3 interoperability | [Dashboard](2026-12-28-runtime/dashboard.html) · [Trials](2026-12-28-runtime/trials.csv) · [Medians](2026-12-28-runtime/medians.csv) |
| [2.1.0 Windows diagnostics and monitor](2026-12-27-windows-features/REPORT.md) | Repeat of the Windows tests with native resource counters and a comparison with the first build | [Dashboard](2026-12-27-windows-features/dashboard.html) · [Trials](2026-12-27-windows-features/trials.csv) · [Compatibility](2026-12-27-windows-features/interop.csv) |
| [2.1.0 first Windows build](2026-12-27-windows/REPORT.md) | Native Windows TCP and UDP, Tailscale to Linux, both roles with Linux BloodyiPerf and iperf3 | [Dashboard](2026-12-27-windows/dashboard.html) · [Trials](2026-12-27-windows/trials.csv) · [Compatibility](2026-12-27-windows/interop.csv) |
| [2.1.0 Blood upgrade](2026-12-27-blood-upgrade/REPORT.md) | Blood 0.0.25, IPv4 and IPv6 interoperability with iperf3 3.22.2, output pipes, report schemas and packaging | [Regression tests](../iperf/upgrade_tests.blood) · [Live suite](../iperf/live_tests.blood) |
| [2.0.2 on HV01 and WSL2](2026-12-27-hv01/REPORT.md) | Same binaries on two 24-CPU Ubuntu guests, 120 completed HV01 trials and 133 saved WSL2 trials through 1,024 streams per direction | [Comparison](2026-12-27-hv01/comparison.html) · [HV01 dashboard](2026-12-27-hv01/dashboard.html) · [Differences](2026-12-27-hv01/comparison.csv) |
| [2.0.2 TCP efficiency](2026-12-27-tcp-efficiency/REPORT.md) | 94 resource trials and a separate 39-run TCP repeat through 1,024 streams per direction | [Dashboard](2026-12-27-tcp-efficiency/dashboard.html) · [TCP repeat](2026-12-27-tcp-efficiency/dashboard/tcp-repeat.html) · [Six-trial medians](2026-12-27-tcp-efficiency/tcp-medians.csv) |
| [2.0.1 TCP tuning](2026-12-26-tcp-tuning/REPORT.md) | 94 resource trials, 16-stream recovery and a 2.0.0 comparison through 1,024 streams | [Dashboard](2026-12-26-tcp-tuning/dashboard.html) · [Performance](2026-12-26-tcp-tuning/performance.html) · [Trials](2026-12-26-tcp-tuning/trials.csv) · [Medians](2026-12-26-tcp-tuning/medians.csv) |
| [2.0.0 full benchmark rerun](2026-12-26-v2-retest/REPORT.md) | 94 resource trials, TCP and UDP through 1,024 streams each way, 31 diagnostics, latency and capacity | [Full dashboard](2026-12-26-v2-retest/dashboard.html) · [Performance](2026-12-26-v2-retest/performance.html) · [Medians](2026-12-26-v2-retest/medians.csv) |
| [2.0.0 diagnostics and live tests](2026-12-26-v2/REPORT.md) | Thirteen new views across ten features, plus 26 archived reports | [Interactive dashboard](2026-12-26-v2/dashboard.html) |
| [1.10.0 interoperability](2026-12-26-counts/REPORT.md) | Byte and block targets, standard JSON, server policy and CLI exit codes in both roles | [Blood regression tests](../iperf/parity_tests.blood) · [Live suite](../iperf/live_tests.blood) |
| [1.9.0 live interoperability](2026-12-26-interop/REPORT.md) | iperf3 3.22.2 in both roles, RSA TCP and UDP, plain TCP, rejected logins and daemon tests | [Case results](2026-12-26-interop/summary.csv) |
| [1.8.0 JSON compatibility](2026-12-26-compatibility/REPORT.md) | Eight streams each way over TCP and UDP with saved iperf3 reports | [Dashboard](2026-12-26-compatibility/dashboard.html) · [Resources](2026-12-26-compatibility/summary.csv) |
| [BloodyiPerf 1.7.1](2026-12-25-grouped-tcp/REPORT.md) | TCP retransmissions at 64 and 128 streams each way, 32 controlled trials on one instrumented build, 76 packaged trials and 21 diagnostics | [Dashboard](2026-12-25-grouped-tcp/dashboard/dashboard.html) · [TCP scaling](2026-12-25-grouped-tcp/dashboard/scaling.html) · [Controls](2026-12-25-grouped-tcp/study.csv) · [Resource CSV](2026-12-25-grouped-tcp/resources/summary.csv) · [Extended CSV](2026-12-25-grouped-tcp/resources/extended/summary.csv) |
| [BloodyiPerf 1.7.0](2026-12-25-performance/REPORT.md) | 55 baseline trials, 21 additional trials through 128 streams per direction, UDP offload, SCTP and 21 diagnostics. MPTCP was checked in a separate guest. | [Dashboard](2026-12-25-performance/dashboard/dashboard.html) · [TCP comparison](2026-12-25-performance/throughput.svg) · [Baseline CSV](2026-12-25-performance/resources/summary.csv) · [Additional CSV](2026-12-25-performance/resources/extended/summary.csv) |
| [BloodyiPerf 1.6.0 vs iperf3 3.22.2](2026-12-25-iperf3-comparison/REPORT.md) | TCP and paced UDP through 16 streams per direction, CPU, memory and retransmissions. 51 BloodyiPerf runs and 30 iperf3 runs | [Chart](2026-12-25-iperf3-comparison/throughput.svg) · [All 81 trials](2026-12-25-iperf3-comparison/trials.csv) · [BloodyiPerf resources](2026-12-25-iperf3-comparison/summary.csv) · [iperf3 at 8 and 16 streams](2026-12-25-iperf3-comparison/iperf3.csv) |
| [BloodyiPerf 1.5.1](2026-12-24-tcp-recovery/REPORT.md) | TCP receive batching, matched trials, socket memory, 55 resource runs and 21 diagnostics | [Dashboard](2026-12-24-tcp-recovery/dashboard.html) · [TCP comparison](2026-12-24-tcp-recovery/comparison.html) · [Resource CSV](2026-12-24-tcp-recovery/resources/summary.csv) |
| [BloodyiPerf 1.5.0](2026-12-24-hardening/REPORT.md) | Hardening release, 55 resource runs and all 21 diagnostics | [Dashboard](2026-12-24-hardening/dashboard.html) · [JSON](2026-12-24-hardening/dashboard.json) · [Resource CSV](2026-12-24-hardening/resources/summary.csv) |
| [BloodyiPerf 1.4.0](2026-12-24-tuning/REPORT.md) | Stream and buffer optimization, TCP timeline, UDP sequence analysis, congestion control, packet rate, duplex, dual stack, deadlines and SLA checks | [21 interactive reports](2026-12-24-tuning/dashboard.html) · [Combined JSON](2026-12-24-tuning/dashboard.json) |
| [BloodyiPerf 1.0.0](2026-12-24-diagnostics/REPORT.md) | MTU and packet sizes, stability, regression history, traffic patterns, delay, recovery, TCP setup and mesh | [Interactive dashboard](2026-12-24-diagnostics/dashboard.html) · [All reports as JSON](2026-12-24-diagnostics/dashboard.json) |
| [BloodyiPerf 0.9.0](2026-12-24-capacity/REPORT.md) | Capacity discovery with independent duplex pacing and rate confirmation | [Interactive TCP](2026-12-24-capacity/tcp-duplex.html) · [Interactive UDP](2026-12-24-capacity/udp-reverse.html) · [TCP JSON](2026-12-24-capacity/tcp-duplex.json) · [UDP JSON](2026-12-24-capacity/udp-reverse.json) |
| [BloodyiPerf 0.8.0](2026-12-24-latency/REPORT.md) | Latency under load and controlled echo loss | [Duplex graph](2026-12-24-latency/duplex8.svg) · [JSON](2026-12-24-latency/duplex8.json) · [Controlled test](2026-12-24-latency/controlled.svg) |
| [BloodyiPerf 0.7.0](2026-12-24-queues/REPORT.md) | Socket memory, throughput and retransmissions at 4, 8 and 16 streams per direction | [Medians](2026-12-24-queues/comparison.csv) · [Runs](2026-12-24-queues/runs.csv) · [Sockets](2026-12-24-queues/socket-comparison.csv) · [Samples](2026-12-24-queues/socket-samples.csv) |
| [BloodyiPerf 0.6.0](2026-12-24-retransmissions/REPORT.md) | TCP reordering, retransmitted bytes and receive buffering at 8 and 16 streams | [Medians](2026-12-24-retransmissions/comparison.csv) · [Runs](2026-12-24-retransmissions/runs.csv) · [Diagnostics](2026-12-24-retransmissions/diagnostics.csv) · [Sockets](2026-12-24-retransmissions/socket-comparison.csv) |
| [BloodyiPerf 0.5.0](2026-12-24-autoscale/REPORT.md) | Automatic task pool sizing and a manual 34-slot control on the same build | [Medians](2026-12-24-autoscale/comparison.csv) · [Runs](2026-12-24-autoscale/runs.csv) · [Sockets](2026-12-24-autoscale/socket-comparison.csv) |
| [Stream scaling](2026-12-24-streams/REPORT.md) | Up to 16 streams per direction, including CPU, memory, retransmissions and device counters | [Medians](2026-12-24-streams/comparison.csv) · [Runs](2026-12-24-streams/runs.csv) · [Sockets](2026-12-24-streams/socket-comparison.csv) |
| [BloodyiPerf 0.4.0](2026-12-24-sockets/REPORT.md) | TCP segment sizing, receive allocation and queued sends | [Summary](2026-12-24-sockets/summary.csv) · [Medians](2026-12-24-sockets/comparison.csv) |
| [BloodyiPerf 0.3.0](2026-12-24-optimized/REPORT.md) | Static build, shared payload, receive batching and pacing | [Summary](2026-12-24-optimized/summary.csv) · [Medians](2026-12-24-optimized/comparison.csv) |
| [BloodyiPerf 0.2.0](2026-12-24/REPORT.md) | Earlier event loop, threaded TCP, iperf3 3.22.2 reference and interoperability checks | [Early runs](2026-12-24/initial-summary.csv) · [Reported runs](2026-12-24/summary.csv) |

## Result labels and provenance

BloodyiPerf is the application. Its Linux command and result file prefix
are `bloodyiperf`. Blood 0.0.22 is the compiler version. Application
version numbers are unchanged by the rename.

The earlier releases use the current name throughout these reports. The
only changes to archived data are filenames, the corresponding CSV run
prefixes, display labels, the `bloodyiperf_version` column heading and
the application name in JSON `start.client_version`. The same JSON label
normalization applies to new captures made using earlier executables.
The numerical samples, stream records, server logs and executable
checksums remain as measured. Original copies of the relabeled inputs
are available on the benchmark host under
`.tools/benchmark-originals-20261224/` with matching paths relative to
this directory. Historical binary hashes identify the builds used at the
time. The commands in the reports use the current executable name.

The 1.6.0 comparison keeps the 12 original iperf3 measurements and adds
18 iperf3 runs at 8 and 16 streams on December 25. Earlier reports retain
their original coverage. No iperf3 kernel socket memory samples are available.

The [current benchmark commands](../README.md#capture-cpu-ram-network-and-disk-usage)
use two processes. Each diagram and table labels stream counts per
direction. A 16-stream duplex test opens 32 data connections, plus a
control connection.
