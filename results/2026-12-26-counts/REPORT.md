# BloodyiPerf 1.10.0 interoperability

On 26 December 2026, BloodyiPerf 1.10.0 and OpenSSL-enabled
[iperf3 3.22.2](https://github.com/esnet/iperf/releases/tag/3.22.2)
completed all 24 count cases below. Both programs acted as client and
server on Linux x86-64 loopback. These checks establish protocol and
reporting behavior. The archived performance benchmarks are unchanged.

## Count tests

Each row ran four times, once per client implementation with each of
`-i 0` and `-i 0.1`. Both processes returned 0. The client requested
`-J --get-server-output` and the one-off server used `-J`.

| Client options | Receiver bytes per direction | Passed |
| --- | ---: | ---: |
| `-n 16M -Z -b 100M` | 16,777,216 | 4/4 |
| `-k 200 -P 2 -l 16K -R -b 100M` | 3,276,800 | 4/4 |
| `-n 10003 -P 4 -l 4096` | 10,003 | 4/4 |
| `-n 10003 -P 4 -l 4096 -R` | 10,003 | 4/4 |
| `-k 5 -P 4 -l 4096 --bidir` | 20,480 | 4/4 |
| `-u -k 9 -l 1200 -b 2M -R` | 10,800 | 4/4 |

The [upstream client](https://github.com/esnet/iperf/blob/3.22.2/src/iperf_client_api.c)
checks totals outside its data threads. With periodic reports off it can
wait for a control event after the count is reached. BloodyiPerf bounds
each direction separately and reaffirms the running state for an upstream
client waiting to finish. The client still owns the end-of-test transition.
A TCP half-close releases the [upstream block reader](https://github.com/esnet/iperf/blob/3.22.2/src/net.c)
when the final block is short. The sender and receiver counters stay
independent, including any excess bytes queued by iperf3.

For UDP, a byte target rounds up to a whole datagram. Two 1.10.0 peers
can signal the end of reverse sends over the control connection. In a
separate `--local -uR -P2 -k10000 -l1200 -w4K -b0 -i0 -J` check,
the client received 11,851,200 bytes and reported 124 lost datagrams.
The loss count depends on scheduling and socket buffers.

## JSON, CLI and failure handling

- All **20** role-specific comparisons matched the upstream JSON object
  keys and value types, including stream events in order. The ten workloads
  covered duplex TCP, duplex UDP, reverse TCP with Reno, streaming with
  server output, ordinary TCP, streaming with a final document, TCP and UDP
  with `-i 0`, reverse UDP with 64-bit counters, and duplex UDP offload.
  Each used a one-second client run at 8 Mbit/s per stream. Socket numbers,
  measurements, timestamps, version strings and interval counts can differ.
- `-J` and `--json-stream` select the standard schema. Use
  `--json-extended` for the additional per-endpoint measurements, including
  for `--history`. The monitor detects this option before starting a capture.
  The dashboard imports either format.
- **29** invalid argument cases matched upstream stderr and status 1.
  Refused connections matched in text, JSON and streaming modes. Both
  server implementations rejected duration and bitrate violations in
  both role pairings. The client returned 1 and the one-off server returned 0.
- The [upstream parser](https://github.com/esnet/iperf/blob/3.22.2/src/iperf_api.c)
  includes two compatibility aliases now supported here.
  `--linux-congestion` selects the algorithm and the deprecated
  `--no-fq-socket-pacing` clears an earlier `--fq-rate`.
  RSA login remains OAEP-only. The tester rejects `--use-pkcs1-padding`
  explicitly.
- The live suite also passed the [1.9.0 authentication and daemon cases](../2026-12-26-interop/REPORT.md).
  Separate two-stream bidirectional checks passed in both roles with IPv6
  TCP, IPv6 UDP using 64-bit counters and IPv4 UDP using `--gsro`.

## Limits

- iperf3 3.22.2 can emit two `error` keys for a rejected request. Different
  parsers select different values. BloodyiPerf writes the final reason once
  and uses the upstream server-error prefix in text and streaming output.
  It retains its product name, help and diagnostics for extensions.
- BloodyiPerf retains measured remote totals in server reports where
  iperf3 may use zero placeholders. It keeps deprecation warnings on
  stderr during JSON output. Long histories and embedded server reports
  have the [documented size limits](../../README.md#cli-and-json-compatibility-in-180).
- An upstream client can count warm-up receives toward a reverse or
  duplex count limit. A reverse block test with `-O 1` finished with
  zero measured bytes in this pairing. Omit warm-up for mixed-peer
  count tests. For substantial UDP loss, use timed tests because an
  upstream peer does not negotiate the reverse completion marker.
- These were loopback checks. The upstream build lacked SCTP.
  Raw reports contain host and session identifiers and remain private.

## Reproduce

Use the [Blood regression tests](../../iperf/parity_tests.blood) and
[live peer tests](../../iperf/live_tests.blood). The live suite needs
a Linux host with IPv4 loopback, `/proc/net/tcp`, the OpenSSL command for
temporary fixtures and an authentication-enabled iperf3 3.22.2 executable.

```sh
make check
BLOOD_NO_VERDICT_CACHE=1 make test
make test-interop IPERF3=/absolute/path/to/iperf3
make test-install
```

All 118 tester tests, 7 monitor tests and 4 live groups passed. The
installation tests and SHA-256 verification passed for the local Linux
x86-64 package and both executables.


A two-second packaged monitor check captured ten samples. The CSV summary
and an offline dashboard combining standard and extended reports were
readable. Neither the exported dashboard data nor the HTML included either
session cookie or system description.

### Local package SHA-256

```text
16cb900edd979fbd0f79930c78443bd75de15556e340fdff89dd4f3734c5d770  bloodyiperf-1.10.0-linux-x86_64
fc0e1fdd1668923f5d1c0595a43a00a865a8b4032eeaa8e9e0127edf37c864a2  bloodyiperf-monitor-1.10.0-linux-x86_64
3bc93cef6a6fd7a9be459c17580023a652f2d1ece66f22be3822c2c8e4b387ef  bloodyiperf-1.10.0-linux-x86_64.tar.gz
```
