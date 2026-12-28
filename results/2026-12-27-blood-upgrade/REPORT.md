# BloodyiPerf 2.1.0 verification

The tester and monitor were built with Blood 0.0.25 on Linux x86-64.
Tests ran on WSL2 loopback with four logical CPUs selected by `taskset`.
The live peer was an authentication-enabled build of iperf3 3.22.2.
The [2.0.2 throughput measurements](../2026-12-27-tcp-efficiency/REPORT.md)
remain the performance baseline. This verification collected no new benchmarks.

## Interoperability

All nine live test groups passed in the final run. One earlier combined
run had a nonzero exit during authenticated reverse UDP. That case
passed in isolation and in the final suite. The earlier failure lacked
a peer diagnostic, so the cause is unconfirmed. The tests now report
filtered peer error messages when a normally successful transfer fails.

The [live suite](../../iperf/live_tests.blood) exercises both client and server
roles. IPv4 coverage includes authenticated TCP and UDP in forward, reverse
and bidirectional modes, rejected logins, server policy, JSON and exit status.
Four explicit IPv6 cases check both peers' socket addresses and 19,200
received bytes for TCP and UDP in each role.

The 24 count cases cover sendfile, reverse blocks, short TCP reads in both
directions, duplex TCP and reverse UDP with reporting disabled and with
100 ms intervals. Two races surfaced during verification.

- A reminder could cross iperf3's end-of-test message and trigger a second
  end marker before the JSON length. The server now allows at most one
  duplicate per reminder with the original deadline and 4 MiB limit.
- An iperf3 reader could miss the end of a five-block duplex transfer, or an
  early reminder could leave the upstream interval list empty. Very short
  external count tests now allow 20 ms for startup. Timed transfer workers
  keep their existing scheduling, payload sharing and socket settings.

The short four-stream upload delivered 10,003 bytes in 12 consecutive
checks at each reporting setting. The duplex check delivered 20,480 bytes
per direction in 12 consecutive trials. These checks compare receiver byte
counts. Upstream senders can queue extra data.

## Other checks

- The [native tester tests](../../iperf/upgrade_tests.blood) passed 146 cases.
  Linux reported `EPROTONOSUPPORT` for MPTCP, so that case was skipped.
  SCTP transfer and multihoming both passed. All eight monitor tests passed.
- Closing stdout early during server startup, daemon readiness, JSON output
  and streaming returned status 1 and left no PID file.
- A draft 2020-12 validator accepted all five [report schemas](../../README.md#json-report-schemas)
  and seven sample documents. These included both dashboard forms, TCP and
  UDP capacity, latency, an MTU diagnostic and a monitor report.
- Both packages passed checking and lint. The static Linux x86-64 archive
  passed checksum, installation, man page, version switching and removal checks.

## Reproduction

Use the [build prerequisites](../../INSTALL.md) and an authentication-enabled
iperf3. Adjust the CPU list for the local host.

```sh
make check
BLOOD_NO_VERDICT_CACHE=1 taskset -c 0-3 make test
taskset -c 0-3 make test-interop IPERF3=/absolute/path/to/iperf3
taskset -c 0-3 make test-install
```
