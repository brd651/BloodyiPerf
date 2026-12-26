# BloodyiPerf 1.9.0 live interoperability

On 26 December 2026, BloodyiPerf and an authentication-enabled
[iperf3 3.22.2](https://github.com/esnet/iperf/releases/tag/3.22.2) exchanged
traffic in both client and server roles on Linux x86-64, IPv4 loopback
(WSL2). All 18 mixed-peer cases behaved as expected. The
[case results](summary.csv) record receiver bytes by direction.
The short, rate-limited sessions test protocol compatibility. The historical
throughput comparisons are unchanged.

| Client | Server | RSA TCP | RSA UDP | Plain TCP | Bad password | Missing credentials |
| --- | --- | --- | --- | --- | --- | --- |
| BloodyiPerf | iperf3 | 3/3 | 3/3 | Passed | Rejected | Rejected |
| iperf3 | BloodyiPerf | 3/3 | 3/3 | Passed | Rejected | Rejected |

Each authenticated transport ran forward, reverse (`-R`) and simultaneous
(`--bidir`) transfers. Plain TCP used `--bidir`. Successful runs used
`-P 2 -t 1 -b 8M -J --get-server-output`, plus `-u -l 1200` for UDP.
The [Blood tests](../../iperf/live_tests.blood) checked both exit codes,
both JSON reports' protocol, direction and stream count, a structured
server report and positive receiver bytes in every requested direction.
Diagnostics at level 4 stayed separate from JSON. Captured output was
checked for credential material. Raw upstream JSON includes machine
identifiers and stays out of the published results.

The authenticated cases required an RSA-OAEP login using temporary
2048-bit keys and a synthetic user. For each negative case the client had to fail
without a timeout. The BloodyiPerf server returned iperf3 error 142.
This iperf3 build closed the control connection during negotiation
without sending a specific code. BloodyiPerf reports that closure
and suggests checking authentication and server policy.

## Daemon and regression coverage

A separate BloodyiPerf daemon test verified the new session ID, lack of
controlling terminal, immediate readiness, duplicate PID and busy port
errors, authenticated data transfer, log output, PID cleanup after
one-off completion and SIGTERM, hard-link rejection and invalid-key
startup failure. Additional manual checks exercised the hidden password
prompt, an iperf3 reverse client with a one-off daemon and an iperf3
bidirectional client with a persistent daemon.

The native suite passed 110 tester and seven monitor tests. The two live
tests cover the matrix and daemon scenarios. The [authentication tests](../../iperf/auth_tests.blood)
also check account parsing, password digests, replay rejection, clock
boundaries, malformed credentials and diagnostic thresholds.
Installation checks covered the archive, manuals, upgrade, rollback and
removal. This matrix excludes physical links, other iperf3 versions,
IPv6, SCTP and MPTCP. BloodyiPerf does not implement legacy PKCS#1 v1.5
padding.

## Reproduce

Follow the [build instructions](../../INSTALL.md#install-from-the-source-tree).
Use a reference executable whose `--version` output lists `authentication`.
The tester uses OpenSSL 3 libcrypto directly. Only test setup uses the
`openssl` command. The live tests bind ephemeral ports on `127.0.0.1`
and use the Linux listener table to wait for readiness.

```sh
make check
BLOOD_NO_VERDICT_CACHE=1 make test
make test-install
make test-interop IPERF3=/path/to/iperf3
```

The local static build linked OpenSSL 3.5.10. The reference executable
linked the host's OpenSSL 3 library. The following SHA-256 digests
identify the files used here.

```text
69fceb46e2fe9a5ca6638bb9df9de6d1ea6775d0c543245c473bde8adff6aa67  bloodyiperf-1.9.0-linux-x86_64
a09d4bbe2ff1ba623dac31d7e2d8c3397fa95412d724c0336133e28ad1a323a8  bloodyiperf-1.9.0-linux-x86_64.tar.gz
70d5124610d91d4bd5361249f16235ae66a31bcda7b99bdb6808c1ac36792707  iperf3-3.22.2-with-openssl
```
