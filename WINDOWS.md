# BloodyiPerf 2.2.0 for Windows x64

The portable ZIP includes two native Windows console programs, the tester
and the resource monitor. Both use the same Blood source as the Linux
builds with direct calls to Windows APIs. The tester uses Winsock and
includes OpenSSL 3.5.10 libcrypto for RSA authentication. Neither program
needs WSL, a Blood installation, a separate OpenSSL DLL or iperf3.

The 2.2.0 build uses Blood-runtime 1.6.0 for portable worker planning,
stop requests and monitor rates. Winsock, Windows affinity, ICMP and
performance counters remain native. The compiler excludes the Linux
socket and reactor calls from the Windows executables.

## Run it

Put the ZIP and its checksum file in one directory. In PowerShell, verify
the archive, extract it to a new directory and try a local test.

```powershell
$zip = 'bloodyiperf-2.2.0-windows-x86_64.zip'
$expected = ((Get-Content "$zip.sha256" -Raw) -split '\s+')[0]
if ((Get-FileHash $zip -Algorithm SHA256).Hash -ne $expected) { throw 'Checksum mismatch' }
Expand-Archive -LiteralPath $zip -DestinationPath .\BloodyiPerf-2.2.0
Set-Location .\BloodyiPerf-2.2.0
.\bloodyiperf.exe --version
.\bloodyiperf-monitor.exe --version
.\bloodyiperf.exe --local -t 2 -P 4 --bidir
.\bloodyiperf.exe --local -6 -u -l 1200 -b 2M -P 2 -t 2
```

Each versioned EXE has its own checksum and can also run directly.
The ZIP uses shorter filenames. No service, firewall rule or
PATH entry is installed. To uninstall, stop the process, save any reports
you want to keep and remove the extracted directory.

## Test with another host

On the peer, start a one-off server with `bloodyiperf -s -1` or
`iperf3 -s -1`. Use the peer’s reachable IP in place of the example address.
Restart the one-off server for each command.

```powershell
.\bloodyiperf.exe -c 192.0.2.10 -P 4 -t 5 -J
.\bloodyiperf.exe -c 192.0.2.10 -P 4 -R -t 5 --json-extended
.\bloodyiperf.exe -c 192.0.2.10 -P 4 --bidir -t 5
.\bloodyiperf.exe -c 192.0.2.10 -u -b 10M -l 1200 -P 2 -t 5
```

To reverse the roles, bind a Windows listener to the Windows test address.
Allow the test peer to reach the control TCP port and the selected data
protocol on that port. UDP still uses a TCP control connection.

```powershell
.\bloodyiperf.exe -s -1 -B 192.0.2.20 -p 5201 --idle-timeout 30
```

From Linux, use `bloodyiperf -c 192.0.2.20 -P 2 -t 5` or
`iperf3 -c 192.0.2.20 -P 2 -t 5`. Standard `-J` emits iperf3-style JSON.
Use `--json-extended` for the additional BloodyiPerf measurements.

## Diagnostics

These examples stay on loopback. Use a test host you control to measure
a path with multiple hops. ICMP replies depend on the host and network
policy. The ICMP modes use Windows IP Helper for IPv4 and IPv6.

```powershell
.\bloodyiperf.exe --external 127.0.0.1 --ping icmp --rounds 5 -J
.\bloodyiperf.exe --external '[::1]' --ping icmp --rounds 5 -J
.\bloodyiperf.exe --external 127.0.0.1 --traceroute icmp --max-hops 4 -J
.\bloodyiperf.exe --external 127.0.0.1 --mtr icmp --rounds 3 --max-hops 4 -J
.\bloodyiperf.exe --local -P 2 -A 0,1 -t 2 --json-extended
.\bloodyiperf.exe --local --stream-sweep 1,2,4 -t 2 --graph streams.html
.\bloodyiperf.exe --local --window-sweep auto,64K,256K -t 2 --graph windows.html
.\bloodyiperf.exe --local --latency-load --bidir -u -P 2 -b 2M -l 1200 -t 2 --json-extended
```

- `-A 0,1` pins the client and server transfer threads to CPUs 0 and 1.
  Choose available indices in the process mask within one Windows
  processor group (0–63). The previous thread mask is restored on return.
- Stream and socket window sweeps involving Windows use the configured
  socket buffer limits and retransmitted bytes when ranking candidates.
  The report identifies this scoring mode. Use this build on both peers.
- When a Windows server runs UDP load with `--latency-load`, it chooses
  a second, ephemeral UDP port for probes and tells the client over the
  control connection. Use this build of BloodyiPerf on both ends and
  ensure that the test peer can reach that port. Ordinary iperf3 transfers
  do not use this extension.

## Windows server

Use the exact name of an active IPv4 adapter. Replace Tailscale with the
adapter name on your host. `--bind-dev` selects its local IPv4 address.
If several addresses match, specify the desired address with `-B` too.
Use `-B` alone with an IPv6 address. Non-ASCII aliases appear as
`if` followed by the interface index.

```powershell
.\bloodyiperf.exe -s -1 --bind-dev Tailscale --live --idle-timeout 30 --graph live.html
.\bloodyiperf.exe -s -1 -D -B 127.0.0.1 -I server.pid --logfile server.log --idle-timeout 30
```

The first command writes an interactive report on normal exit. Live NIC
traffic and TCP retransmission rates cover the host, including unrelated
traffic. Use a one-off server, session limit or idle timeout to finish
cleanly. A forced console close can interrupt report and PID file cleanup.

The second command starts a separate background process and returns after
the listener is ready. It runs under the current account. An SSH session
or job that terminates its child processes on disconnect can also stop
this server and leave its PID file behind.

## Resource monitor

```powershell
.\bloodyiperf-monitor.exe .\bloodyiperf.exe run01 Tailscale _Total -t 3 -P 2 -i 0
.\bloodyiperf-monitor.exe --summary 100 0 run01
.\bloodyiperf-monitor.exe --snapshot Tailscale
```

The first command starts two loopback processes. It samples every 200 ms
and saves `run01.csv`, `run01.json` and `run01.server.txt`. Use a fresh
prefix per run. Choose an adapter name or `lo` for loopback. The disk
argument must be `_Total`. Windows CSV files select 100 ns CPU ticks
automatically. The first summary argument is a placeholder for Windows
and the second is the warm-up time to omit in seconds.

For a remote client run, record `--snapshot` immediately before and
after the command. Subtract each pair of cumulative adapter and physical
disk counters and divide by the elapsed monotonic time for rates.
Disk totals cover the VM. Process I/O includes non-disk operations.
Unavailable disk byte counters are null in snapshots. Disk busy percentage
is unavailable and remains blank in summaries.

## Windows measurements and limits

- Windows process CPU is normalized to one logical CPU. For example, 125%
  means 1.25 logical CPUs. In local mode one process runs both endpoints.
  `local.rss_sample_mib` is the largest sampled working set during the
  measured interval. Short runs can finish within one CPU accounting tick.
- Winsock [TCP_INFO_v0](https://learn.microsoft.com/en-us/windows/win32/api/mstcpip/ns-mstcpip-tcp_info_v0)
  supplies sender MSS, RTT, windows and retransmitted **bytes**. Windows
  leaves the retransmitted segment count unavailable. The extension uses
  `-1` for unavailable counts and `null` for unavailable kernel allocation.
  Socket buffer limits are separate from live kernel memory allocation.
- One exclusive Windows UDP socket serves multiple data streams by matching
  the IP and port registered during each handshake. The socket number can
  repeat in server JSON. Concurrent UDP test sessions need distinct ports.
- The Windows runtime uses its initial Blood task pool. Extra streams use
  the event loop if the full worker team would not fit. Linux loopback queue
  tuning, shared sendfile payloads and automatic process relaunch stay on Linux.
- The Windows build excludes SCTP, MPTCP, Linux UDP offload, sendfile,
  receive-copy skipping, kernel pacing, TCP
  user timeout, explicit MSS and congestion selection, DSCP, flow labels,
  TCP traceroute and TCP MTR.

## Build from Linux

Use Blood 0.0.25, Clang and LLD 21, MinGW-w64 for x86-64, Perl, GNU Make,
Bash and Python 3 for ZIP packaging. For example, on Ubuntu with the
matching repositories, install `clang-21 lld-21 gcc-mingw-w64-x86-64-posix
mingw-w64-x86-64-dev perl make python3`. Set `BLOOD`, `BLOOD_CC` or
`LLD_LINK` if your executable names differ.

From the repository root with the OpenSSL 3.5.10 source archive present,
use a fresh extraction. The digest below is specific to that version.

```sh
set -e
printf '%s  %s\n' 809c73022dfbda5dc7c6c6908cb838d59cbbace61c02f4e6b5cbf0b3c456ca03 openssl-3.5.10.tar.gz | sha256sum -c -
mkdir -p .tools
tar -xzf openssl-3.5.10.tar.gz -C .tools
make windows-crypto OPENSSL_SRC=.tools/openssl-3.5.10
make windows-package
(cd dist && sha256sum -c *2.2.0-windows-x86_64.*.sha256)
```

`make windows` builds the tester and `make windows-monitor` builds the
sampler. `make windows-package` builds both programs, checksums and the
portable ZIP with this guide and the OpenSSL license.
Blood emits Windows x64 LLVM IR and a version resource. Clang compiles
the IR and LLD links the executable using the MinGW-w64 runtime libraries.
The build script never downloads dependencies or modifies a system sysroot.
