# BloodyiPerf

BloodyiPerf is a Linux throughput tester for TCP, UDP, SCTP and MPTCP written in [Blood](https://github.com/anomalyco/blood).
It supports parallel streams, simultaneous traffic in both directions and offline diagnostic reports.

[Published Linux releases](https://github.com/brd651/BloodyiPerf/releases) ·
[Install](INSTALL.md) · [Quick start](#quick-start) · [Tester manual](man/bloodyiperf.1) ·
[Monitor manual](man/bloodyiperf-monitor.1)

**In 1.10.0**, TCP byte and block tests finish with `-i 0` in both
client/server pairings. Ordinary `-J` reports use the iperf3 schema.
Use `--json-extended` for the additional BloodyiPerf measurements.
See [live tests and compatibility notes](results/2026-12-26-counts/REPORT.md).

**In 1.9.0**, [RSA authentication, daemon mode and debug levels](#rsa-authentication-daemon-mode-and-debug-levels)
join the iperf3 command set. The [live interoperability report](results/2026-12-26-interop/REPORT.md)
covers both client and server roles against iperf3 3.22.2.

**In 1.8.0**, [CLI and JSON compatibility](#cli-and-json-compatibility-in-180)
adds compact flags, per-socket interval measurements, structured server
reports and SCTP multihoming. The [offline import example](results/2026-12-26-compatibility/dashboard.html)
opens BloodyiPerf and saved iperf3 JSON in the same dashboard. The
performance comparisons below use the recorded 1.7.1 runs.

## TCP at 32, 64 and 128 streams

With 64 and 128 streams each way, **BloodyiPerf 1.7.1** reduced median
TCP retransmissions by **94.4% and 95.2%**. Combined receiver throughput
rose **3.2% and 4.5%**. The [worker study](results/2026-12-25-grouped-tcp/dashboard/study.html)
shows the effects of separating senders from receivers and, above 64
streams each way, limiting queued data on Linux loopback.

![Median TCP throughput and retransmissions at 32, 64 and 128 streams per direction](results/2026-12-25-grouped-tcp/scaling.svg)

| Duplex streams each way | 1.7.0 Gbit/s | 1.7.1 Gbit/s | Rate change | 1.7.0 retransmits | 1.7.1 retransmits | Count change |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 32 | 498.82 | 508.55 | +2.0% | 155 | 29 | -81.3% |
| 64 | 493.66 | 509.52 | +3.2% | 5,297 | 299 | -94.4% |
| 128 | 482.51 | 504.33 | +4.5% | 14,016 | 676 | -95.2% |

The [interactive comparison](results/2026-12-25-grouped-tcp/dashboard/scaling.html)
includes all nine 1.7.1 trials and the saved 1.7.0 measurements.
Both builds used the same WSL2 guest at different times. At 64 and 128
streams each way, combined peak RSS fell about 34% and combined CPU
rose by less than half a core. These loopback results use three
five-second trials per workload after one second of warm-up.

## BloodyiPerf 1.7.1 vs iperf3 3.22.2

With **16 TCP streams each way**, BloodyiPerf 1.7.1 delivered a median
**475.13 Gbit/s** combined on IPv4 loopback. The saved medians were
457.62 Gbit/s for 1.7.0 and 169.84 Gbit/s for iperf3.

![Median receiver throughput on WSL2 loopback through 16 streams per direction. The table below gives the medians.](results/2026-12-25-grouped-tcp/throughput.svg)

Each rate is the median of three five-second trials after one second of
warm-up. Duplex sums both receiver rates within a trial. The columns for
CPU and peak RSS combine both processes. RSS excludes kernel socket memory.

| TCP streams per direction | 1.7.1 Gbit/s | 1.7.0 Gbit/s | iperf3 Gbit/s | 1.7.1 cores | iperf3 cores | 1.7.1 MiB | iperf3 MiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Forward 1 | 43.62 | 44.38 | 30.21 | 1.49 | 1.59 | 4.37 | 5.58 |
| Forward 4 | 158.72 | 154.08 | 86.10 | 6.14 | 6.30 | 4.93 | 6.40 |
| Forward 8 | 261.30 | 244.04 | 117.09 | 11.82 | 12.28 | 5.66 | 7.41 |
| Forward 16 | 374.46 | 357.79 | 210.63 | 20.11 | 16.27 | 7.08 | 9.68 |
| Duplex 4 | 266.76 | 250.17 | 127.99 | 11.95 | 12.42 | 5.66 | 7.52 |
| Duplex 8 | 392.57 | 368.64 | 225.25 | 20.14 | 16.25 | 7.06 | 9.66 |
| Duplex 16 | 475.13 | 457.62 | 169.84 | 23.89 | 19.81 | 9.92 | 14.00 |

**Only BloodyiPerf 1.7.1 ran for this update.** The
[1.7.0 tests](results/2026-12-25-performance/REPORT.md) and
[iperf3 reference](results/2026-12-25-iperf3-comparison/REPORT.md) ran at
different times in the same WSL2 guest. Host load varied, particularly
during the 8- and 16-stream iperf3 tests. These results measure the
local network stack. Physical link performance can differ.

BloodyiPerf used `sendfile` and [loopback tuning](#bulk-tcp-and-pacing).
The suite includes `--copy-tx` controls with ordinary sends, as used by
iperf3. Across 12 default TCP trials at 8 and 16 streams, 1.7.1 recorded
19 retransmissions, 1.7.0 recorded 50 and iperf3 recorded 1,150.
Transfer volumes differed.

## Benchmarks and diagnostics

Open the [1.7.1 offline dashboard](results/2026-12-25-grouped-tcp/dashboard/dashboard.html)
or [read the report](results/2026-12-25-grouped-tcp/REPORT.md).
The dashboard combines the [worker study](results/2026-12-25-grouped-tcp/dashboard/study.html),
[TCP scaling](results/2026-12-25-grouped-tcp/dashboard/scaling.html),
a [TCP comparison](results/2026-12-25-grouped-tcp/dashboard/comparison.html),
the [55-session resource suite](results/2026-12-25-grouped-tcp/dashboard/benchmarks.html),
[performance options](results/2026-12-25-grouped-tcp/dashboard/options.html),
[ten tuning and validation tests](TUNING.md) and
[eleven network diagnostics](DIAGNOSTICS.md). Download the HTML and open it locally.

[Automatic capacity discovery](#capacity-discovery) also has an offline
interactive report. Each trial uses
[latency under load](#latency-under-load) to measure how the connection
responds as the requested rate changes.
The [0.7.0 benchmark report](results/2026-12-24-queues/REPORT.md) compares
throughput, kernel socket memory and retransmissions at 4, 8 and 16 streams
per direction. The [benchmark index](results/README.md) includes earlier
TCP diagnostics, task pool tests and saved iperf3 measurements.

## Install

From an extracted 1.10.0 package, run `./install.sh --user`. From this
source tree, run `make install PREFIX="$HOME/.local"` with the
[build tools](#build-and-test) installed. Then try the installed commands.

```sh
export PATH="$HOME/.local/bin:$PATH"
bloodyiperf --version
bloodyiperf --local -t 1
man 1 bloodyiperf
man 1 bloodyiperf-monitor
```

Use `bloodyiperf-1.10.0` and `bloodyiperf-monitor-1.10.0` to select this
release explicitly. Run `./uninstall.sh --user` from the archive or this
source tree to remove it. The [installation guide](INSTALL.md) covers
checksums, system-wide installs, custom prefixes, upgrades and removal.

## Quick start

To run directly from the source tree, build a local executable.

```sh
make build
./bloodyiperf --local --optimize-streams --bidir --graph streams.html -J > streams.json
./bloodyiperf --local --discover-mtu --bidir --graph mtu.html -J > mtu.json
./bloodyiperf --local -P 4 --bidir -O 1 -t 5
./bloodyiperf --local -P 8 -O 1 -t 5
./bloodyiperf --local -P 8 --bidir --latency-load --latency-graph latency.svg
./bloodyiperf --local --bidir --capacity-start 10M --capacity-max 40M --capacity-graph capacity.html
./bloodyiperf --local -P 16 --bidir -O 1 -t 5
./bloodyiperf --local -u -b 50M -P 2 --bidir -t 5 -J
./bloodyiperf --help
```

`--local` uses the iperf3 control protocol on a private loopback port in one
process. The optimizer tries 1 through 32 streams per direction. The
other TCP examples use fixed stream counts. The UDP example targets 100 Mbit/s per direction. For
separate processes or machines, use `-s` and `-c`.

## Network diagnostics

Use a persistent BloodyiPerf 1.10.0 server for remote diagnostics. Give each
`--graph` a new filename. The HTML file contains the data and runs offline.

```sh
# Server on a trusted network
./bloodyiperf -s -B 192.168.1.20

# Client
./bloodyiperf -c 192.168.1.20 --discover-mtu --bidir --graph path.html -J > path.json
./bloodyiperf -c 192.168.1.20 --fairness -P 8 --graph fairness.html -J > fairness.json
./bloodyiperf -c 192.168.1.20 --stream-sweep 1,2,4,8,16,32 --graph sweep.html -J > sweep.json
./bloodyiperf --dashboard path.json,fairness.json,sweep.json --graph comparison.html
```

The [tuning guide](TUNING.md) covers stream count, live TCP diagnostics,
socket buffers, UDP sequence analysis, congestion control, packet rate,
duplex penalty, IPv4 versus IPv6, latency deadlines and SLA checks.

See the [diagnostics guide](DIAGNOSTICS.md) for soak testing, history,
microbursts, DSCP validation, traffic profiles, one-way delay, failover,
TCP setup and opt-in mesh testing. The control extensions require
BloodyiPerf peers.

## iperf3 protocol

Run only on trusted networks where you have permission to test. By default the server
accepts unauthenticated sessions. To require a login, configure
[RSA authentication](#rsa-authentication-daemon-mode-and-debug-levels).
Replace the example address with the server's IP.
Allow TCP port 5201 for control and TCP data, plus UDP or SCTP on the same port
when testing those transports. Either end can be upstream iperf3 for the tested modes below.

```sh
# Server, one session
./bloodyiperf -s -1 -B 192.168.1.20

# Client, from a second terminal or host
./bloodyiperf -c 192.168.1.20 -P 4 --bidir -t 10 -O 2 -i 1
```

Omit `-1` to accept successive sessions. Without `-B`, the server listens on
all IPv4 addresses, or IPv6 with `-6`. The client uses the first matching DNS
address. Use `-4` or `-6` to select a family. Choose protocol and load on the
client. TCP is the default in this mode.

| Area | Supported options and behavior |
| --- | --- |
| Endpoints | `-s`, `-1`, `-c HOST`, `-p PORT`, `-B ADDRESS`, `--bind-dev NAME`, `--cport PORT` (increments per data socket), `-4`, `-6` |
| Direction | Forward by default, `-R` reverse or `--bidir` simultaneous. `-P 1..128` data sockets per direction |
| Latency under load | `--latency-load` for timed tests between BloodyiPerf 0.8.0+ peers. `--latency-graph PATH` also creates a standalone SVG |
| Capacity | `--discover-capacity` searches for a confirmed rate. `--capacity-graph PATH` also writes an interactive HTML report |
| End condition | Exactly one of `-t` seconds (default 10, 0 runs until stopped, maximum 86400), `-n` bytes or `-k` blocks. `-O 0..600` adds excluded warm-up seconds |
| Payload | `-l` bytes, TCP default 128 KiB up to 1 MiB, UDP auto-sized up to 65507, SCTP default 64 KiB. `--repeating-payload` repeats `0123456789` |
| Pacing | `-b RATE[/BURST]` per stream in bits/s. TCP defaults to unlimited, UDP to 1 Mbit/s. Zero disables pacing. `--fq-rate` requests Linux socket pacing. The deprecated `--no-fq-socket-pacing` clears an earlier rate |
| UDP | `-u`, `--udp-counters-64bit`, `--dont-fragment` for IPv4 and IPv6. Reports loss and smoothed jitter |
| TCP | `-C ALGORITHM` (also `--congestion` or `--linux-congestion`), `-N`, `-M MSS`, `-Z` sendfile, `--copy-tx` ordinary sends, `--skip-rx-copy` via Linux MSG_TRUNC. Per-interval and final TCP_INFO for local senders in JSON |
| Socket options | `-w` send and receive buffer sizes, `-S` TOS, `--dscp` numeric or symbolic, `--cntl-ka[=IDLE/INTERVAL/COUNT]` control TCP keepalive |
| Timeouts | `--connect-timeout` (5000 ms), `--rcv-timeout` (100–86400000 ms of data inactivity, default 120000, for receiving clients or servers), `--snd-timeout` (0–86400000 ms TCP user timeout). Individual control frames have a 5 s timeout |
| Server limits | `--idle-timeout` (1–86400 seconds between sessions), `--server-max-duration` seconds including warm-up, `--server-bitrate-limit RATE[/SECONDS]` aggregate bits/s, `--server-max-file-bytes` with `-s -F` (default 1 GiB) |
| Output | `-i` seconds (default 1, range 0.1–60, 0 disables periodic output), `-f kmgtKMGT` one unit, `-V`, `-T`, `--timestamps[=FORMAT]`, `--logfile` append, `--get-server-output` text or JSON, `--extra-data`, `-J`, `--json-extended`, `--json-stream`, `--json-stream-full-output`. Interval output is written immediately, so `--forceflush` is accepted |

Rates take decimal K/M/G/T suffixes and sizes use binary K/M/G/T.
Fractional quantities such as `-b 1.25M` and `-n 1.5K` are accepted.
Socket tuning is subject to kernel limits and permissions.

### Byte and block counts in 1.10.0

`-n` and `-k` apply across all streams in each direction. A block is
`-l` bytes regardless of how many socket reads it takes. For example,
`-k 200 -l 16K -P 2 -R` requests 3,276,800 bytes from the server.
TCP can finish with a partial block. UDP rounds a byte target up to a
whole datagram. Both end conditions work with periodic output disabled.

```sh
./bloodyiperf --local -n 10003 -l 4096 -P 4 --bidir -i 0 -J
./bloodyiperf -c 192.168.1.20 -k 200 -l 16K -P 2 -R -i 0 -J
```

Compare the receiver totals to check delivery. An iperf3 sender can
queue more data before it observes the stop condition. BloodyiPerf
keeps both measurements. A reverse UDP sender and receiver running
1.10.0 exchange a completion signal so that packet loss can appear in
the result even if the receiver never reaches the target.

Sender and receiver measure independently. Bytes can differ near the start
and end of the measured interval. Ordinary UDP throughput tests compare sent datagrams
with received bytes divided by payload length, so duplicates or different
warm-up cutoffs can affect the estimate. UDP SLA, packet-rate and capacity
checks use [per-stream duplicate tracking](HARDENING.md). The original protocol below tracks unique UDP
packets. CPU percentages are per process, with 100% per logical CPU. A
`--local` run shares process CPU between endpoints.

### RSA authentication, daemon mode and debug levels

BloodyiPerf 1.9.0 supports [iperf3 authentication](https://software.es.net/iperf/invoking.html)
with RSA-OAEP. Either role can use iperf3 built with OpenSSL. Check for
`authentication` in `iperf3 --version`. Our [live tests](results/2026-12-26-interop/REPORT.md)
cover TCP and UDP in both roles, including reverse and simultaneous traffic.

**Create a test account.** In a new private server directory, run these
Bash commands once. Use a unique password without whitespace. The users
file contains one `username,hex_digest` line per account. The digest is
the SHA-256 of `{username}password`, with literal braces and no newline.
Keep the file private and use a dedicated test password.

```bash
umask 077
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:3072 -out private.pem
openssl pkey -in private.pem -pubout -out public.pem
read -r -s -p 'New password for tester: ' password
printf '\n'
digest=$(printf '{tester}%s' "$password" | openssl dgst -sha256 -r | cut -d' ' -f1)
unset password
printf 'tester,%s\n' "$digest" > users.csv
unset digest
```

**Start the server.** Use a trusted copy of `public.pem` on the client.
Keep `private.pem` and `users.csv` on the server. These examples use the
installed binary and loopback. For separate hosts, change both addresses.

```sh
bloodyiperf -s -B 127.0.0.1 -D -I server.pid --logfile server.log --debug=3 \
  --rsa-private-key-path private.pem --authorized-users-path users.csv
bloodyiperf -c 127.0.0.1 -P 2 --bidir -t 2 -J \
  --username tester --rsa-public-key-path public.pem
```

The client prompts without echoing the password. For unattended runs,
supply `IPERF3_PASSWORD` through the process environment. Multi-trial
diagnostics request a password per connection if the variable is unset.
With `--local`, supply both client and server options together.

- Supply both server files to require a login before any data streams
  open. The server reads the files at startup. Restart after changing
  them. Use regular files, unencrypted PEM keys of 2048–8192 bits and
  unique usernames without whitespace, commas, `#` or braces.
- Keep clocks synchronized. `--time-skew-threshold N` allows a difference
  of up to N seconds in either direction (default 10, range 1–86400).
  Credentials must fit the selected RSA key. The server remembers up to
  4096 live token fingerprints in memory and rejects repeats and overflow.
- Authentication covers the client login. It does not authenticate the
  server, encrypt measurement traffic or protect the full control session.
  Use an authorized network. Legacy `--use-pkcs1-padding` is unsupported.
- `-D` or `--daemon` starts the server in a separate session, retaining the
  working directory. The command returns success after the listener, keys,
  requested log and PID file are ready. For startup errors, run in the
  foreground for details. `-1` exits after one session. To stop a persistent
  daemon, verify the PID in `server.pid` and send it SIGTERM. The daemon
  finishes any active session before removing its PID file on clean exit.
- `-d` and `--debug` enable level 4. `--debug=N` is cumulative. Level 0
  disables tracing, 1 reports errors, 2 adds warnings, 3 adds session
  events and 4 adds protocol, direction and stream details. Foreground
  diagnostics go to stderr. A daemon records them only in a text
  `--logfile`. JSON and JSON streams stay separate from diagnostics.

### CLI and JSON compatibility in 1.8.0

Combine short switches and attach values in iperf3 mode. The first option
that takes a value consumes the rest of its argument. Long options accept
`--name=value`. The older `loopback`, `listen` and `send` commands keep their
original syntax.

```sh
# One local process, two simultaneous directions, four streams each way
./bloodyiperf --local -4JP4 --bidir -t3 -O1 -i0.5 --get-server-output > run.json
jq '.intervals[] | select(.sum.omitted == false) | [.sum.bits_per_second, .sum_bidir_reverse.bits_per_second]' run.json

# Two terminals, using the loopback interface
./bloodyiperf -4s1J -B127.0.0.1%lo --server-bitrate-limit=50M/2
./bloodyiperf -4uRJc127.0.0.1%lo -P2 --bandwidth=10M -l1200 -t5 --get-server-output
```

- `-c HOST%DEVICE` and `-B ADDRESS%DEVICE` also select the Linux interface.
  All interface settings must agree. `--bandwidth` is an alias for `-b`.
- `--cntl-ka` enables TCP control keepalive. With `--cntl-ka=60/5/3`, the
  idle time is 60 seconds, the probe interval is 5 seconds and the count is 3.
  Leave a component blank to keep its system default. An explicit idle time
  must exceed the interval times the count when all three are given.
- `--timestamps` uses RFC 3339 UTC for text. For a custom prefix, try
  `--timestamps='[%F %T %Z]'`. Supported UTC directives are `%Y %y %m %d`,
  `%H %M %S %R %T %F`, `%a %A %b %B`, `%s %z %Z` and `%%`. JSON stays unprefixed.
- `-X HOST` or `--xbind HOST` adds a local SCTP data address. Repeat it
  for multihoming, using addresses of the same family. Set each endpoint's
  list locally. With `-X`, `-B` still selects the control bind address.
  The first data address allocates the port shared by the rest.
- `-I PATH` or `--pidfile PATH` creates a new PID file for a foreground
  process or the detached server. Use a private directory. Normal exit removes the file after an
  identity check. Abrupt termination can leave a stale file.
- `--server-bitrate-limit=50M/2` checks an additional two-second rolling
  average across both directions, including warm-up. The optional window
  accepts 0.1 to 60 seconds. Sampling uses the server's reporting cadence
  or one second with `-i 0`, shortened to divide the window evenly. Allow
  headroom for packet boundaries. The original burst budget remains active.

**Reading the JSON.** `start.connected` lists actual sockets and both
addresses and ports. `start.test_start` records the effective protocol, block
size, stream count, limits, direction and rate. `start.timestamp` records UTC. Socket buffer values come from the first
data socket. For TCP, the report includes the control MSS and the active
congestion algorithms when available.
Since 1.10.0, ordinary `-J` and `--json-stream` include the session cookie
and system description. Treat raw reports as private. They can identify
the hosts. The dashboard imports throughput data and omits these identifiers.

Use `--json-extended` to retain `start.parallel`, `local.streams`,
`peer.streams` and the extra aggregate interval fields. It implies JSON
output and works with streaming. The monitor selects this option when
available. Use it for throughput reports intended for `--history`.
Latency and other diagnostic modes keep their dedicated report formats.

Each interval has `streams`, `sum` and, in duplex tests, `sum_bidir_reverse`.
Match sockets to `start.connected`. The `sender` flag describes the local
role. Ignore intervals with `omitted: true` when totaling measured bytes.
TCP sender samples include retransmission deltas, RTT and RTT variation in
microseconds, window sizes in bytes and path MTU. UDP reports datagram
counts and receiver jitter and loss. A late datagram can correct the
final loss estimate. `end.streams` contains TCP or SCTP sender and receiver
results, or a UDP result. `end.cpu_utilization_percent` splits local and
remote CPU into user and system time.

`--json-stream` emits one JSON event per line. Combining it with
`--json-stream-full-output` now writes a separate full document **after**
the `end` event. `--get-server-output` returns `server_output_json` from a
JSON server, or `server_output_text` from a text server. In streaming mode
the requested server event precedes `end`. A server report that would exceed
the 4 MiB result frame omits interval history and sets `intervals_truncated`.

Use `-i 0` to disable periodic output. Standard JSON still includes one
final measurement interval. Extended JSON retains the earlier behavior
of omitting intervals with `-i 0`. For long runs a saved report retains up to
32,768 per-socket interval records, including warm-up. Later intervals keep
their direction totals and set `streams_truncated`. Live interval events
continue to include every socket. Saved reports stop retaining intervals at 40,000 and set
`intervals_truncated` while the test continues.

**Open saved reports together.** The dashboard reads complete iperf3
client JSON with `start.test_start`, `end.sum_sent`, `end.sum_received`
and any corresponding reverse totals. It leaves upstream host information
and session cookies out of the chart. Use the [example dashboard](results/2026-12-26-compatibility/dashboard.html)
or supply your own saved files.

```sh
./bloodyiperf --dashboard run.json,iperf3.json --graph comparison.html
```

### Performance options introduced in 1.7.0

Use these options with `-c HOST` or `--local`. A remote BloodyiPerf server
picks up the requested data transport from the TCP control connection.
Both peers need kernel support for the selected option.

```sh
./bloodyiperf --local -P 128 --bidir -t 5 -V
./bloodyiperf --local -u -b 1G -l 1200 --gsro --pacing-timer 250 -t 5 -J
./bloodyiperf --local -6 -L 0x12345 -A 0,1 -t 3
./bloodyiperf --local --sctp -P 2 --nstreams 4 --bidir -N -t 3
./bloodyiperf --local --mptcp -t 3
```

- **UDP size.** Ordinary UDP tests with no `-l` use the connected TCP
  control socket's MSS, falling back to 1460 bytes. Check `start.len` in
  JSON. This estimate assumes similar routing for control and data.
  Use `--discover-mtu` to probe delivery, or `-l 1200` to repeat the old
  default. Capacity tests and diagnostics keep their own packet sizes.
- **UDP offload.** `-u --gsro` requests Linux UDP segmentation on senders
  and receive coalescing on receivers. A send groups up to 64 datagrams
  within 65507 bytes, subject to the rate and burst limit. Sequence
  numbers and byte counts are per datagram. Each batch shares a timestamp,
  which affects jitter. Check each stream's `gso_batches` and `gro_batches`
  for multi-packet calls including warm-up. Low rates or large packets can
  yield zero batches even with offload enabled.
- **Pacing.** `--pacing-timer US` rounds cumulative `-b` send deadlines up to
  a tick relative to the start of the transfer. Zero or omission keeps exact
  deadlines. Larger intervals can increase burstiness. With offload, the
  default grouping window is 1 ms. Explicit burst sizes still limit a group.
- **CPU affinity.** `-A N` pins transfer tasks to a logical CPU allowed by
  the current thread mask. `-A N,M` requests CPU M at the other endpoint.
  In local mode a single index applies to both ends. A server started with
  `-A` rejects a conflicting request. Each thread restores its prior mask
  on return. Choose indices available on the respective hosts, from 0 to
  1023. The result records each endpoint's `affinity`, with -1 for unpinned.
- **IPv6.** `-L` or `--flowlabel` selects IPv6 and requests a label from
  1 to 0xfffff on data connections. Decimal and hexadecimal are accepted.
  The TCP control connection and diagnostic probes keep their defaults.
- **SCTP.** `--sctp` opens one Linux one-to-one association per data socket
  on the server port. Allow TCP control and SCTP data. `--nstreams N`
  requests up to 65535 outbound streams inside an association. Payload uses
  its default stream. Use `-P` for concurrent associations. The default
  message size is 64 KiB. SCTP runs on the nonblocking event loop and
  reports retransmissions as unavailable.
- **Multipath TCP.** `-m` or `--mptcp` requests Linux MPTCP for data sockets.
  The kernel manages addresses and subflows. The test checks MPTCP_INFO
  and rejects fallback to ordinary TCP. One connected socket can still use
  just one path. A persistent server reopens its TCP listener after the test.

SCTP, MPTCP and UDP offload are available for throughput tests. Run the
specialized diagnostic modes separately. These options use Linux socket
APIs from Blood. No upstream iperf3 executable or library is required.

### Capacity discovery

Run a **persistent server** on a trusted test network. Use BloodyiPerf
1.10.0 on both ends, with TCP and UDP open on the server port. UDP capacity
tests require a payload of at least 16 bytes for strict delivery tracking.
Each trial uses a new session, so leave off the server's `-1` flag.
The sweep can saturate the path. Set a suitable ceiling before testing.

```sh
# Server
./bloodyiperf -s

# Simultaneous upload and download, up to 1 Gbit/s per direction
./bloodyiperf -c 192.168.1.20 --discover-capacity --bidir \
  --capacity-max 1G --capacity-graph capacity.html

# Reverse UDP with stricter limits, JSON and an interactive report
./bloodyiperf -c 192.168.1.20 -u -R -P 2 -t 5 --capacity-start 20M \
  --capacity-max 500M --capacity-loss 0.5 --capacity-rtt 5 \
  --capacity-graph download.html -J > download.json
```

Use forward mode to test upload, `-R` to test download or `--bidir` to
test both simultaneously. Duplex rates adjust independently. Probes
measure the shared round trip, so a latency or probe-loss failure
affects both directions. Test one way at a time to isolate an issue.

| Option | Default | Meaning |
| --- | ---: | --- |
| `--capacity-start` | 10M | First offered bit rate per direction |
| `--capacity-max` | 100G | Upper bound per direction, up to 10T |
| `--capacity-steps` | 20 | Search rounds, 1–40, excluding confirmation |
| `-t` | 3 | Measured seconds per trial |
| `--capacity-loss` | 1 | Maximum loss percentage for UDP probes and, separately, UDP payload |
| `--capacity-retrans` | 1 | Maximum TCP retransmitted bytes as a percentage of sent payload bytes |
| `--capacity-rtt` | 10 | Maximum loaded P95 RTT increase over idle, in ms |
| `--capacity-jitter` | 5 | Maximum loaded probe jitter, in ms |

**Rates are totals across all streams in one direction.** Each stream
gets an equal share rounded down to whole bits/s. The ceiling limits
the pacing target. Block scheduling, headers and probe traffic affect
the actual line rate. A duplex ceiling of 1G permits 1G in each direction.
Account for the sum when configuring a server bitrate limit.

Each trial adds six seconds of probe time plus any `-O` warm-up to
`-t`. Budget up to three extra trials to check the final rates. A
default sweep can therefore take about 3½ minutes plus connection setup.
Server duration and rate limits apply to each session.

#### How to read the result

1. The search doubles passing offers until a limit is crossed or the
   ceiling is reached. It can halve an initial failing offer. It then
   bisects the passing and failing rates until the gap is at most 5% of
   the passing rate, one bit/s per stream, or the search budget runs out.
2. A pass requires both sender and receiver to reach 95% of the target,
   enough probe replies to calculate jitter, and all applicable quality
   limits to hold. Missing TCP retransmission counters prevent a pass.
   CPU pressure is a diagnostic flag and does not fail a trial by itself.
3. The client retests the candidate. Duplex confirmation requires the
   same pair to pass together twice. If needed it tries a lower previously
   passing pair. Without confirmation, the report marks the estimate
   unconfirmed and gives no operating recommendation.
4. **Peak** is the highest observed receive rate, including failed trials.
   **Sustainable** is the lower receive rate of the two verified trials,
   capped at the offer. **Recommended** reserves another 5% as headroom.
   A ceiling or search-limit result is a confirmed lower bound. Longer
   trials help distinguish persistent behavior from short bursts.

Onsets are the lowest tested offers where each indicator appeared,
including confirmation runs. Bufferbloat uses the P95 increase limit.
Congestion indicators include excess loss, retransmissions, latency,
jitter or low delivery when the sender achieved its target. Sender
shortfall alone is reported separately. These observations cannot prove
where a bottleneck is located. A zero onset in JSON means unobserved.

The paced event loop runs on one thread per endpoint. CPU pressure is
flagged at 90% of one logical CPU on either process, or 180% combined
for `--local`. A single direction can be host-limited below that combined
threshold. Paced discovery can reach a different peak from a bulk TCP
worker test. Automatic TCP writes target about 5 ms at the slower
per-stream rate, bounded to 64 bytes through 128 KiB. Use `-l` to fix
the block size. Choose a duration and starting rate that allow many
blocks per stream. UDP retains its normal 1,200-byte default.

#### Interactive report and JSON

`--capacity-graph PATH` enables discovery and writes a **new** HTML file.
Open it locally in a browser. The measurements and presentation code
are embedded, with no external requests. Select upload or download,
inspect points or choose a numbered trial, switch the rate axis to log
scale and expand the table for exact test order. Hollow circles mark
failures. The graph distinguishes UDP data loss or TCP retransmitted
byte share from probe loss. See the [example reports](results/2026-12-24-capacity/REPORT.md).

Use `-J` for a single report with the limits, direction estimates,
trial numbers used for confirmation and all per-trial measurements.
`--json-stream` emits `start`, one `capacity_trial` per trial and the full
report in `end`. The client reports one result per rate, independently
of `-i`. The HTML is generated locally from the same report. A file path
is never sent to the server. All search and measurement logic is in Blood.
The offline viewer uses JavaScript for interaction.

Discovery requires synthetic timed traffic and controls the sending rate.
It excludes `-n`, `-k`, `-b`, `--fq-rate`, `-F`, `--cport`,
`--latency-graph` and `--get-server-output`. Ordinary throughput and
latency tests still use their existing defaults.

### Latency under load

Use BloodyiPerf 0.8.0 or newer on both endpoints. Start a normal
server and request the extra measurements on the client. Allow TCP
and UDP on the same server port, including for TCP load. The server
accepts one test at a time.

```sh
# Server
./bloodyiperf -s

# Client on another machine
./bloodyiperf -c 192.168.1.20 -P 8 --bidir --latency-load

# Save a graph and machine-readable data
./bloodyiperf -c 192.168.1.20 -P 8 --bidir -t 10 -O 1 \
  --latency-graph duplex.svg -J > duplex.json

# Reverse-only TCP and paced UDP examples
./bloodyiperf -c 192.168.1.20 -R -t 15 --latency-load
./bloodyiperf -c 192.168.1.20 -u -b 50M -P 2 -t 15 --latency-load
```

`--latency-graph` enables the probes and writes a **new** file on the
client. Use a different path for each graph. Both options also work with
`--local`, IPv4 and IPv6. The test needs a time limit, so `-n` and `-k`
are incompatible. Choose a load appropriate for the path. A rate limit
can keep the link below saturation.

| Phase | Duration | What happens |
| --- | --- | --- |
| Idle | 2 s | Measure the round trip before the load starts |
| Warm-up | `-O`, default 0 s | Include traffic and probes in the graph, exclude them from loaded statistics |
| Loaded | `-t`, default 10 s | Run the requested TCP or UDP workload and continue probing |
| Recovery | 3 s | Stop the load and measure how soon RTT returns to the idle range |

Allow one more second for late replies. A test adds six seconds to
`-O` plus `-t`, also counted toward `--server-max-duration`.

The client sends a 24-byte UDP payload every 50 ms on an independent
socket using the requested traffic class. The server matches a session
nonce and the control peer's address before connecting its UDP socket.
Only the setup handshake retries. Each valid echo carries the sequence
number and original timestamp, so neither clock synchronization nor
privileged ICMP access is needed.

- **RTT** is the client-observed round trip in milliseconds. The report
  gives min, mean, nearest-rank P95 and P99, and max for each phase.
  A short phase can have the same P99 and maximum.
- **Jitter** is the mean absolute change between successive successful
  RTTs in send order. The normal UDP data-stream jitter remains separate.
- **Loss** counts sent probes with no matching reply within 1 second.
  Duplicates and late echoes cannot fill other gaps. Locally skipped
  sends are reported separately. Echo loss can occur in either direction.
- **Bufferbloat** is the signed loaded mean RTT minus idle mean RTT.
  The P95 increase is reported separately. Endpoint scheduling, packet
  classification and route differences can also affect these measurements.
- **Recovery time** starts at load stop and ends when three consecutive
  replies confirm RTT at or below idle P95 plus the larger of 1 ms or
  10% of idle P95. Even immediate recovery needs about 100 ms to confirm.
  A missing or slow probe resets the streak.

The terminal shows aligned rate, peak RTT and loss traces. Each row has
its own scale. The [example SVG](results/2026-12-24-latency/duplex8.svg)
overlays client TX + RX payload rate in blue and peak RTT in orange,
with probe loss in red on the same time axis. Client writes can lead
delivery to the peer. Use the receiver summaries for delivered throughput.

With `-J`, the client's top-level `latency_load` contains `idle`, `loaded`,
`recovery`, the phase boundaries and `timeline`. Every timeline entry
includes `time_ms` from the beginning of idle, `span_ms`, `throughput_bps`
and `rtt_ms` (-1 for loss). Negative RTT statistics and `recovery_ms`
indicate unavailable measurements. Check `has_comparison` before using
the signed `bufferbloat_ms` and `p95_increase_ms`. With `--json-stream`,
the client emits a `latency_load` event before `end`. With
`--json-stream-full-output`, the report is in the document after `end`.
`-i 0` suppresses periodic throughput output and leaves probes enabled.

### Bulk TCP and pacing

Timed TCP tests with no `-b` limit and no `-F` use up to 64 workers per
endpoint when the pool has enough slots. On Linux these receivers normally request
a wake-up after four blocks, capped at 512 KiB, unless `-w` or `--fq-rate`
is set. Each read still takes at most `-l` bytes. Workers retry after a
2 ms poll timeout so smaller transfers continue to make progress. Batching
reduces wake-ups and can increase socket queue memory and delivery latency.

For at least two streams per direction and blocks of 32 KiB or more, workers
share an in-memory file containing the synthetic payload. Each sender calls
`sendfile` with its own offset. If the anonymous file cannot be prepared,
automatic mode falls back to ordinary sends. Normal receive copies are
enabled unless explicitly disabled. Use `--copy-tx` on the client for
ordinary sends on both BloodyiPerf endpoints, or `-Z` to require sendfile.
These options are mutually exclusive. `--copy-tx` is a BloodyiPerf extension.

On Linux loopback, bulk TCP workers tune the queues for synthetic
blocks of at least 128 KiB divisible by 2 KiB. The client requests a 2 KiB
effective MSS, accounting for TCP timestamps. Each endpoint verifies the
peer address and negotiated MSS on every stream before applying the limits.
Receive batching counts all data sockets on the endpoint. An eight-stream
duplex test has 16 data sockets. A sixteen-stream duplex test has 32.
The following requests are per data socket, in KiB.

| Data sockets | Receive wake-up | Receive buffer request |
| --- | ---: | ---: |
| 1–16 | 768 | 2,048 |
| 17–128 | 512 | 3,072 |
| 130–256 (duplex) | 256 | 3,072 |

| Streams per direction | Send buffer request | `TCP_NOTSENT_LOWAT` |
| --- | ---: | ---: |
| 4–7 | 768 | 16 |
| 65–128 (duplex) | 512 | 32 |
| All others | 1,024 | 32 |

Batching reduces how often waiting readers wake. With more than 16 sockets,
the lower threshold wakes readers earlier and the larger receive limit
leaves more room for data while they wait to run. This can use more kernel
memory and add delivery latency. Linux can adjust buffer limits. The settings
apply only to the test sockets. The controlled buffer sweep disables them.

This mode uses `sendfile` even for one stream. It repeats the synthetic block
twice in one anonymous file per sending process so a 124 KiB send can wrap
across the block boundary. Offsets advance by actual bytes sent, including
short writes. The mirrored block adds 128 KiB per sending process at the
default block size, outside the socket queues. During these native Linux
sends, a scoped guard ignores `SIGPIPE` across the sending workers, avoiding
signal mask changes on each call. The guard restores the process signal
disposition when the last group exits. A peer disconnect still returns an
I/O error. Use `--copy-tx` for ordinary
sends and default MSS. An explicit `-M`, `-w`, `-N`, `-C` or `--fq-rate` also
disables automatic loopback tuning.

JSON records `tx_method`, `receive_lowat_bytes`, `receive_buffer_request_bytes`,
`send_chunk_bytes`, `send_buffer_request_bytes` and `notsent_lowat_bytes` under `local` and `peer` for
BloodyiPerf endpoints. Zero indicates no automatic override. The buffer
request is distinct from the actual kernel allocation.

Use `--json-extended` for the Linux TCP diagnostics in both `streams` arrays.
Senders report the effective `snd_mss`, `retransmits`, `retransmitted_bytes`
and `dsack_dups` (duplicate segments reported by the receiver). Receivers
report `out_of_order_segments`. The counters exclude the `-O` warm-up.
A value of -1 indicates an unavailable or inapplicable counter. A peer
running an earlier release can omit these fields. Duplicate reports can
arrive later than the retransmission, so the totals need not match.
BloodyiPerf counts all retransmissions even when a duplicate is reported.

File transfers, paced tests, byte or block targets, UDP and smaller pools
use a nonblocking event loop. Paced senders wake on their scheduled deadlines
and register for socket write readiness only when a send would block.

### Scaling up to 128 streams

`-P` counts streams per direction. With `--bidir`, 8 means 16 data sockets
and 16 means 32. From 0.5.0, BloodyiPerf sizes the Linux task pool
automatically for timed, unpaced, synthetic TCP tests in iperf3-compatible
mode. The client keeps the default width when it is sufficient. Each endpoint
uses one worker per socket through 64 sockets and two coordination slots.
Above 64 sockets, the same workers serve up to four sockets each in round-robin
order. A `--local` test shares a pool between both endpoints and needs twice
as many slots.

From 1.7.1 each duplex worker handles just one direction. At 64 streams
each way, each worker serves two senders or two receivers. At 128 it
serves four. A writable socket can no longer keep a receive worker
running before its batch is ready. On eligible loopback sessions with
more than two sockets per worker, a lower receive threshold wakes readers
earlier and a smaller send buffer limits queued data. The
[controlled trials](results/2026-12-25-grouped-tcp/REPORT.md#what-caused-the-increase)
show why the buffer changes start above 64 streams each way.

| TCP mode | Data sockets | Minimum slots per endpoint | Minimum slots for `--local` |
| --- | ---: | ---: | ---: |
| 8 forward | 8 | 10 | 20 |
| 8 each way | 16 | 18 | 36 |
| 16 forward | 16 | 18 | 36 |
| 16 each way | 32 | 34 | 68 |
| 32 each way | 64 | 66 | 132 |
| 64 each way | 128 | 66 | 132 |
| 128 each way | 256 | 66 | 132 |

For two local terminals, start the server first.

```sh
./bloodyiperf -s -1 -B 127.0.0.1
./bloodyiperf -c 127.0.0.1 -P 16 --bidir -t 5 -O 1
```

At 128 streams each way, allow space for all 256 data descriptors plus
control sockets and pollers at each endpoint. Local mode shares the
process descriptor limit.

A standalone server learns the stream count during negotiation. It allows
enough capacity for the largest valid session (66 slots) and starts only
the stream workers each session needs. File receivers and servers requiring
a bitrate limit use the event loop. A valid explicit `BLOOD_THREADS`
setting takes precedence on the process where it is set. Unset it to
restore automatic sizing. Sizing a pool does not add physical CPUs.

Blood 0.0.22 reads the width at startup. To raise it, BloodyiPerf reloads
itself once via Linux `execve("/proc/self/exe", ...)` before opening sockets.
The PID is unchanged and the setting affects only this process. If the
reload fails, BloodyiPerf warns and keeps the existing width. When an
explicit override or runtime limit leaves too few slots, the test uses
the event loop.

Use `-V` to see the local pool width and worker count. In `--json-extended` output,
`local` and `peer` include `task_pool_width` and `stream_workers`.
A worker count of zero indicates the event loop on this build. A width
of zero means sizing was unnecessary or the peer omitted this field.

### File I/O

```sh
./bloodyiperf --local -F README.md -Z -n 8M
./bloodyiperf --local -R -b 40M -t 5 -F received.bin --sync
```

`-F` supports one unidirectional TCP stream. Without an explicit end
condition, a forward client sends the length of the nonempty source file.
With an explicit end condition it repeats the file as needed. A reverse
client or a forward server creates a new
destination and refuses to overwrite existing files. `--sync` flushes the
receiver after each MiB boundary and at completion. The destination includes
warm-up traffic. Use a bounded rate and duration with adequate disk space.
The server enforces a 1 GiB file limit by default. Set
`--server-max-file-bytes` with `-s -F` to choose a different positive limit.
A stopped transfer may leave a partial file. Use separate regular files for
`-F` and `--logfile`. Aliases such as hard links are rejected and the log
identity must remain stable for the process lifetime.
Remote clients cannot select server files. Without a user-provided source,
`-Z` uses an in-memory file for workers or an unlinked temporary file in
the event loop.

### Compatibility and remaining gaps

The comparison targets [iperf3 3.22.2](https://github.com/esnet/iperf/releases/tag/3.22.2)
and its [CLI](https://software.es.net/iperf/invoking.html). This is a subset.
The [original report](results/2026-12-24/REPORT.md) lists the interoperability
cases exercised in both roles on 0.2.0. The 1.8.0 tests used BloodyiPerf
peers and saved upstream output. See the [1.9.0 live tests](results/2026-12-26-interop/REPORT.md)
for the exact mix of transports, directions and authentication outcomes.
The [1.10.0 report](results/2026-12-26-counts/REPORT.md) adds counts,
JSON and process exit checks against a live upstream peer.

- Linux x86-64 is the tested platform. SCTP multihoming depends on kernel support.
  RSA login uses OAEP only. Debug verbosity follows iperf3's levels, with
  BloodyiPerf messages and separate diagnostic output.
- Latency probes and capacity discovery are BloodyiPerf extensions.
  Upstream iperf3 cannot negotiate them. Ordinary sessions omit them.
- Default pacing, UDP batching and human-readable output can differ.
  Custom timestamps support the documented UTC subset. Argument errors
  and common connection and policy errors follow iperf3. The tester
  keeps its own version, help and extension-specific diagnostics.
- JSON field availability depends on the transport, kernel and peer.
  Server summaries retain measured peer totals, even when upstream
  would show a zero placeholder. A rejected test has a single final
  `error` field. The deprecated pacing warning goes to stderr in JSON mode.
- The server handles one session at a time. A duration cap rejects
  count-only and continuous runs. The bitrate cap requires an explicit rate, checks the requested sum
  and charges each data operation against one aggregate budget, including
  warm-up and the final partial interval. Refill includes 5% tolerance.
  Burst credit is 100 ms at the cap or one block per socket, whichever
  is larger. This bounds measured payload. It cannot shape upstream traffic.
  An optional averaging window adds a check on top of this budget.
- For count tests against iperf3, omit `-O` on reverse and bidirectional
  runs. The upstream client can count warm-up receives toward the stop
  condition. With significant UDP loss, a mixed-peer reverse count test
  can time out. Prefer a timed run for measuring loss.

## Capture CPU, RAM, network and disk usage

```sh
make build monitor
mkdir -p results/local
./bench/monitor ./bloodyiperf results/local/duplex eth0 sdd -t 5 -O 1 -P 4 --bidir
./bench/monitor --summary "$(getconf CLK_TCK)" 1 results/local/duplex
```

Replace `eth0` and `sdd` with names under `/sys/class/net` and
`/sys/class/block` on the Linux host. The sampler launches two separate
processes bound to IPv4 loopback and supplies the port and JSON flags. Pass
only workload options after the device names. Use an unused prefix in an
existing directory and a test well under 120 s. The sampler captures
cumulative counters every 200 ms, then writes `.csv`, `.json` and
`.server.txt`. The `--summary` command takes the capture host's clock ticks
per second, warm-up seconds and one or more prefixes. It prints a CSV with
the primary and optional simultaneous reverse receiver rates, CPU, RSS, guest
RAM, interfaces, disk activity and process I/O. In reverse-only mode the
primary rate is server to client. Loopback carries test traffic. Other interface and block
device counters include all activity in the guest.

Run the [full scaling suite](bench/run-streams.sh) from the project root
with an unused output directory. The suite checks that the executable
version matches the package and benchmarks only that build. It creates
an approximately 30 MB `sink.bin` for the single file test.
To measure disk writes, put the output directory on the device being
monitored. Check it with `df -T .` before running the examples. A directory
on `tmpfs` will measure memory-backed file I/O.

```sh
make build monitor
sh bench/run-streams.sh results/repeat-streams eth0 sdd
# Optional high stream counts, UDP offload and SCTP
sh bench/run-extended.sh results/repeat-streams eth0 sdd
sh bench/run-diagnostics.sh results/repeat-dashboard results/repeat-streams \
  results/2026-12-25-iperf3-comparison/trials.csv \
  results/2026-12-25-iperf3-comparison results/2026-12-25-performance/resources
```

The diagnostic script reads the measured data with `./bench/monitor --report`
and runs all 21 diagnostics on loopback, including a controlled pause of
its own failover receiver. The optional final paths supply saved results
for the TCP comparison. The [comparison tool](bench/compare.blood) reads
those files offline. Omit the archive paths to skip version comparisons.
Open `results/repeat-dashboard/dashboard.html`. Use a new directory for
each suite. The [optional 21-session suite](bench/run-extended.sh) adds
`extended/` to the standard suite and requires Linux SCTP and UDP offload.
The dashboard uses `./bench/monitor --options-report` to check the
configurations and summarize active sockets, host usage and UDP batch
counts. When the current suite and an archive both have extended results,
`--compare-streams` adds a TCP scaling tab for 32, 64 and 128 streams each way.

The suite unsets `BLOOD_THREADS` for the main runs and ordinary-send controls.
It captures three repetitions at each TCP stream count and tests UDP at
2, 8 and 16 streams each way with a 200 Mbit/s combined target. Three
additional duplex runs use a manual width of 34 at 16 streams each way.
Reuse saved data for older releases and iperf3. See the
[measurement details](results/2026-12-24-queues/REPORT.md).

## Original BloodyiPerf protocol

Use `loopback`, `listen` or `send` for the original protocol on port 5202.
Without a role, `--tcp`, `--count`, `--size` or `--pps` also select this mode. This mode defaults to UDP. Use BloodyiPerf on both ends.

### Run locally

Run `./bloodyiperf loopback` to bind an ephemeral IPv4 loopback port
and run a sender and receiver concurrently. A bare invocation now reports
a missing role, as iperf3 does.

```sh
./bloodyiperf --tcp -P 4 --bidir -t 5
./bloodyiperf --count 50000 --size 1200 --pps 10000
./bloodyiperf --help
```

The first command runs four TCP streams in each direction at the same time
for five seconds. The second targets 50,000 UDP packets over five seconds,
or 96 Mbit/s of UDP payload. Loopback measures the program and the local network
stack. To measure a physical link, use two hosts.

### Run across two hosts

Use hosts and networks you have permission to test. Start the listener first,
replacing `192.168.1.20` in both commands with its actual interface address.
Allow the selected protocol on port 5202 between the hosts. Run BloodyiPerf on
both hosts. The TCP flags resemble iperf3, but the wire protocols are incompatible.

```sh
# Server
./bloodyiperf listen 192.168.1.20:5202 --tcp

# Client
./bloodyiperf send 192.168.1.20:5202 --tcp -P 4 --bidir -t 10
```

Use numeric IP addresses, with brackets for IPv6 (for example, `[::1]:5202`).
Without an address, `listen` binds to `127.0.0.1:5202`. It waits for one run,
prints its results, then exits. Restart it before the next run. The protocol
has no authentication, so use a trusted network.

### TCP

Pass `--tcp` on both ends. Configure the test on the client (`send`) or
in loopback mode. The client initiates every connection, including reverse
streams, using the same server port.

| Option | Default | Meaning |
| --- | --- | --- |
| `-P N`, `--parallel N` | 1 | Concurrent TCP streams per direction, from 1 to 32 |
| `--bidir` | Off | Send client to server and server to client simultaneously |
| `-R`, `--reverse` | Off | Send server to client only |
| `-t N`, `--time N` | 5 | Sending duration in seconds, from 1 to 3,600 |
| `--count N` | Unset | Transfer 1 to 10,000,000 blocks per stream. Use in place of `--time` |
| `--size N` | 65536 | Application block size, from 1 to 1,048,576 bytes |

For example, use `./bloodyiperf --tcp -R -P 2 --count 256` for a reverse
transfer of 16 MiB per stream, or 32 MiB total. Choose either `--bidir` or
`--reverse`. Without either flag the client sends to the server.

**Reading TCP results** — Each direction has its own per-stream rates and a
`[SUM]` line when multiple streams are active. Each endpoint starts its
monotonic timer after socket setup. The receiver drains queued data before
reporting. BloodyiPerf checks the byte counts at both ends and uses the longer
elapsed time per stream. The total rate divides all bytes in that direction
by the longest stream interval. An incomplete transfer fails the run.

One control connection coordinates the data sockets. For example,
`-P 4 --bidir` uses eight data connections and one control connection.
Each endpoint services all its data sockets with a nonblocking event loop.
TCP reports application bytes and decimal Mbit/s. TCP segmentation and
retransmission happen below the application, so block counts do not measure
network packets or packet loss. The control connection and headers are
excluded. Timeouts allow five seconds for a control message, inactivity during
transfer, or draining after a timed run.

### UDP

Omit `--tcp` on both ends for a single UDP stream.

```sh
# Receiver
./bloodyiperf listen 192.168.1.20:5202

# Sender
./bloodyiperf send 192.168.1.20:5202 --count 50000 --size 1200 --pps 10000
```

| Sender option | Default | Meaning |
| --- | --- | --- |
| `--count N` | 50000 | Total data packets, from 1 to 10,000,000 |
| `--size N` | 1200 | UDP payload in bytes, from 24 to 65,507, including the 24-byte test header |
| `--pps N` | 0 on loopback, 10000 with `send` | Target average packets/s. Set to 0 for an unpaced run |

Start with a paced run and increase the rate to see where loss begins. The
timer can wake late, so paced packets may arrive in small bursts. Large payloads
can fragment or fail if they exceed the path MTU.

#### Reading UDP results

- **TX** counts data packets accepted by the sending socket over the measured
  sending interval, including pacing. The handshake and report are excluded.
- **RX** counts unique, correctly sized data packets from this run. Its interval
  is the longer of TX time and the span from first to last unique arrival.
  This accounts for a slow receiver and keeps missing packets at either end
  from making the rate look faster. Both sides use monotonic clocks.
- **Mbit/s** is packets/s × payload bytes × 8 ÷ 1,000,000. UDP, IP and
  link-layer headers are excluded. One packet here means one UDP datagram.
- **Lost** is sent minus unique received. Reordered packets count once. The
  receiver allows up to 200 ms for missing data after the finish message.
  Loss can occur on the network or in the receiving host's socket queue.

The sender waits for a matching receiver before transmitting data. Only
control messages are retried. A missing handshake or report fails after five
400 ms attempts, and an active receiver times out after five seconds without
new data.

## Exit codes

A completed test returns 0, including one that measured UDP loss.
A one-off server also returns 0 after handling a rejected session.
Check the client status and any reported `error` for the test outcome.

In iperf3 mode, invalid arguments, failed startup and client failures
return 1. Parameter diagnostics go to stderr even with `-J`. Runtime
errors use the selected output format. JSON streams emit `error` then
`end`. Failed diagnostics such as a missed `--sla` target return 1 after
writing their report. The original port-5202 commands retain status 2
for invalid arguments.

## Build and test

The tester and [resource sampler](bench/main.blood) are Blood programs.
The tester and monitor are written in Blood. The tester uses Blood's
standard library and calls Linux APIs and [OpenSSL 3 libcrypto](https://docs.openssl.org/3.0/man3/EVP_PKEY_encrypt/)
through Blood's FFI. OpenSSL performs PEM parsing and RSA-OAEP. The tester
has no C shim, libiperf dependency or iperf3 subprocess. Install the
OpenSSL development package (`libssl-dev` on Ubuntu) for native builds
and tests. Temporary regression fixtures use the `openssl` CLI.

The package pins [Blood 0.0.22](https://github.com/anomalyco/blood/releases/tag/v0.0.22)
and uses Linux system calls. For a fresh checkout, install Blood and
Clang 16+ using the [upstream instructions](https://github.com/anomalyco/blood#get-started).
The Makefile uses project-local tools under `.tools/` when available and otherwise
uses the tools on your path.

On x86-64 Linux, `make build` selects a static build when the musl
sysroot contains both `libc.a` and a compatible `libcrypto.a`. It checks
`BLOOD_MUSL_SYSROOT`, the project-local `.tools/musl` and the system
`/usr/lib/x86_64-linux-musl`. The fallback is the native release build.
Use `make optimized` to require static linking or `make native` for
the host libc. See the [static build instructions](INSTALL.md#static-linux-build).

```sh
make build
make monitor
make check
make test
# Optional live tests with an authentication-enabled iperf3
make test-interop IPERF3=/path/to/iperf3
make release
make test-install
```

The live target uses `IPERF3`, a project-local
`.tools/iperf3-openssl/iperf3` if present, or `iperf3` on PATH. The tests
require Linux loopback and access to `/proc/net/tcp`.

`make release` writes versioned executables, an installation archive and
SHA-256 checksums to `dist/`. `make test-install` builds a release and checks
the archive, commands, manuals, upgrades and removal in temporary directories.
It needs the Linux [installer dependencies](INSTALL.md), GNU tar, man-db and groff.

With a system toolchain you can also run `blood build -o bloodyiperf`,
`blood check`, `blood lint` and `blood test --engine native --skip-tag interop` directly.
The integration tests require local TCP and UDP sockets and Linux's loopback interface. For offline tests
only, run `blood test main_tests.blood protocol_tests.blood tcp_protocol_tests.blood`.
