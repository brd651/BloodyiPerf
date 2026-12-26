# BloodyiPerf 1.5.0 review fixes

[Dashboard](results/2026-12-24-hardening/dashboard.html) ·
[Benchmark results](results/2026-12-24-hardening/REPORT.md) ·
[Regression tests](iperf/hardening_tests.blood)

Use 1.5.0 or later at both ends for the delivery and buffer checks.
Starting in 1.9.0, [optional RSA authentication](README.md#rsa-authentication-daemon-mode-and-debug-levels)
can restrict the iperf3 listener. The default accepts unauthenticated connections. Restrict it to authorized peers
on a trusted network. Server policy is local and is never taken from a
remote file path.

## Data integrity and server limits

1. **Transfer and log isolation.** The [file checks](iperf/file.blood)
   compare the directories and final path components before creating a
   receiver file. For existing files they also compare device and file
   identity. When both options are present, the log must be a regular
   file. The process holds it open and verifies the identity of each
   later append. Use different paths for `-F` and `--logfile` and keep
   their directories stable while the server runs.

2. **UDP verdicts.** SLA, packet-rate discovery and UDP capacity discovery
   negotiate 64-bit sequence numbers. They require a payload of at least
   16 bytes. The [delivery tracker](iperf/delivery.blood) retains two
   ranges of 65,536 numbers per receiving stream, at most 16 KiB of
   sequence bits per stream. Warm-up datagrams carry a reserved zero.
   Each measured packet contributes at most once, including during the
   200 ms receive window. Reordered unique packets count. A packet older
   than the retained ranges makes the delivery result unavailable.
   A strict loss check cannot pass without valid counts. For an SLA,
   every receiving stream needs at least two unique measured packets
   for jitter. Ordinary throughput mode retains its lower-cost byte
   estimate. Use `--udp-sequence` for a detailed audit.

3. **Server-owned budgets.** The [budget](iperf/budget.blood) covers
   both directions, warm-up, timed traffic and the final partial interval.
   With `--server-bitrate-limit` the server checks the declared total rate
   before accepting the test. It then charges each data operation against
   a shared allowance. The allowance refills at 105% of the cap to allow
   pacing variation and holds at most 100 ms of the configured rate or one
   payload block per socket, whichever is larger. An excess ends the session.
   In 1.8.0 an explicit `RATE/SECONDS` adds a rolling average check using
   actual elapsed time and at most 600 checkpoints. The per-operation
   allowance remains active even with interval reporting disabled.
   This measures payload processed by BloodyiPerf. Network-layer shaping
   and control traffic are outside its scope.

   A server writing a file has a separate default limit of 1 GiB including
   warm-up. Use `--server-max-file-bytes` with `-s -F` for a different
   positive amount. The server rejects known oversize byte or block targets
   and checks each write. Crossing the budget fails the transfer and can
   leave a partial destination. Use a fresh name for a retry.

```sh
./bloodyiperf -s -1 -B 127.0.0.1 -F received.bin --logfile server.log \
  --server-max-file-bytes 128M --server-max-duration 15 --server-bitrate-limit 50M
# In another terminal
./bloodyiperf -c 127.0.0.1 -b 20M -t 5
```

## Measurements and resource use

4. **Final TCP counters.** The [coordinator](iperf/transfer.blood) captures
   the end time and process CPU, signals the [workers](iperf/workers.blood)
   and waits for the group to acknowledge completion before reading final
   counters. An in-progress successful send contributes its bytes. The
   wait stays outside the measured load. Sender and receiver counts can
   still differ because of in-flight data and separate warm-up boundaries.

5. **Controlled buffer sweep.** During [buffer tests](iperf/optimize.blood)
   all candidates use the same transfer and receive policy. The normal
   loopback shortcuts are disabled throughout the sweep. `auto` means the
   kernel's defaults. Examine sender MSS, sendfile selection, chunk size
   and receiver wake requests alongside actual socket limits. Kernel
   behavior can vary with the requested buffers. Earlier results used a
   different policy for `auto`.

6. **Comparable history.** The [history check](iperf/stability.blood)
   matches settings, stream count, duration, direction, trial identity
   and metric coverage before calculating a mean. Reordered rows are
   allowed. A comparison between a full sweep and only its fastest rows
   is rejected. Recorded settings omit output labels and user metadata.
   For older reports, matching uses the metadata actually present.
   Missing and populated setup records cannot be mixed.

7. **Missing telemetry.** A measured zero is valid. Missing endpoint CPU,
   socket peaks or required TCP retransmit counters disqualify a trial
   from [optimizer ranking](iperf/optimize.blood). The 95% throughput
   cutoff still includes the fastest measured rate. If no eligible trial
   remains, the report explains why and the command returns 1.

8. **Server text.** Human-readable `--get-server-output` prefixes each
   line, escapes terminal controls and special direction characters, and
   caps the displayed text at 64 KiB. The [JSON report](iperf/report.blood)
   preserves the original string. Structured server output is parsed as
   one object with a maximum depth of 32 and re-encoded before inclusion
   in a line-delimited event. The complete control frame remains limited
   to 4 MiB.

9. **Control reads.** [TCP framing](tcp.blood) reuses the connection's
   poll registration and scratch buffer. Parallel load measurement keeps
   a separate reader local to its coordinator. Control buffers grow on
   demand. Bounded reads stop at frame boundaries and retain their timeout.

The optional PID file uses exclusive creation and stays open throughout
the test. Cleanup checks that its name still refers to the original file.
Store it in a private directory because checking an inode and unlinking
a path are separate operations. Check for a live process after an abrupt
exit before removing a stale PID file.

## Verification

```sh
make check
BLOOD_NO_VERDICT_CACHE=1 make test
make build monitor
```

The tests include file aliases, independent rate and file budgets, missing
and duplicate UDP packets, window rollover, per-stream jitter, late worker
updates, buffer policy, history matching, missing telemetry, text rendering
and consecutive control frames. The [resource report](bench/report.blood)
calculates medians from the saved repetitions, adding the two directions
of each run before taking the median.
