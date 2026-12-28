# Blood-runtime 1.6.0

The tester and monitor use seven unmodified packages from
[Blood-runtime](https://github.com/brd651/Blood-runtime). The workspace
pins Blood 0.0.25. It resolves the dependencies from this directory
without a registry, network connection or sibling checkout.

| Input | Pin |
| --- | --- |
| Local Git revision (SHA-256) | `8029dd93c78cf23eb422be020e8b8c59b6c7426f43d4fdb6047be6dcf5d5d139` |
| `blood-runtime-1.6.0-source.zip` SHA-256 | `bfef1477b94140997761524f5ce56b32e24e87539409fd08c131340d2c241ddc` |

The source archive's `VERSION` and complete `packages/{events,io,metrics,net,reactor,system,workers}`
directories match the [file manifest](blood-runtime.sha256). Run
`make verify-runtime` from the project root to detect missing, additional
or altered files. Keep the application adapters in [iperf](../iperf/runtime.blood)
and [bench](../bench/summary.blood). Use the package names when running
Blood lint or tests to focus on the two applications.

| Package | Use in BloodyiPerf |
| --- | --- |
| `brt_workers` | Check both runnable and carrier limits, reserve two slots per endpoint, divide each direction into fixed groups and publish stop requests. |
| `brt_system` | Count permitted Linux CPUs and save, narrow and restore the calling thread's affinity. |
| `brt_io` | Validate the complete UDP GRO control message chain and own the isolated Linux TCP probe sockets. |
| `brt_net`, `brt_events`, `brt_reactor` | Connect to an IPv4 or IPv6 endpoint under an absolute deadline for plain TCP endpoint and ping tests on Linux x86-64. |
| `brt_metrics` | Compute rates from integer counter differences and elapsed nanoseconds in the Linux and Windows monitor. |

The standard Blood build continues to link OpenSSL 3 for RSA. The
optional runtime host has a restricted set of link libraries. BloodyiPerf
uses the package APIs with its existing musl, native and Windows builds.

The reactor owns one operation at a time. Parallel transfer workers,
connection-rate workers, route observers and probes with source binding,
device selection or traffic class keep their existing socket ownership.
The Windows build uses Winsock and native affinity and monitoring APIs.
No application socket borrowed from another worker is adopted by the runtime.
