#!/bin/sh
# Run from the project root after bench/run-streams.sh. All peers use loopback.
set -eu
out=${1:?Usage: sh bench/run-diagnostics.sh NEW_DIRECTORY RESOURCE_DIRECTORY [TRIALS.csv] [ARCHIVED_RESOURCE_DIRECTORY...]}
resources=${2:?Supply the directory with the current summary.csv and raw runs}
version=$(awk -F '"' '/^[[:space:]]*version:/ {print $2}' package.blood)
test "$(./bloodyiperf --version)" = "BloodyiPerf $version" || { echo 'Rebuild BloodyiPerf first' >&2; exit 1; }
mkdir "$out"
unset BLOOD_THREADS
files=''
failed=0

add_report() {
    if test -n "$files"; then files="$files,"; fi
    files="$files$out/$1.json"
}

compare_streams() {
    # Only releases with an extended suite have comparable 32/64/128 data.
    # Save the matching arguments without splitting paths containing spaces.
    for previous in "$@"; do
        shift
        if test -f "$previous/extended/summary.csv"; then set -- "$@" "$previous"; fi
    done
    if test "$#" -eq 0; then return; fi
    ./bench/monitor --compare-streams "$@" "$resources" > "$out/scaling-data.json"
    grep -Fq "\"version\":\"BloodyiPerf $version\"" "$out/scaling-data.json" || { echo "Use the current build's extended measurements" >&2; exit 1; }
    ./bloodyiperf --dashboard "$out/scaling-data.json" --graph "$out/scaling.html" -J > "$out/scaling.json"
    add_report scaling
}

capture() {
    name=$1
    shift
    echo "$name"
    if ! ./bloodyiperf "$@" --graph "$out/$name.html" -J > "$out/$name.json"; then
        test -s "$out/$name.html" && test -s "$out/$name.json" || exit 1
        echo "Review required for $name" >&2
        failed=1
    fi
    add_report "$name"
}

./bench/monitor --report "$resources" > "$out/medians.json"
grep -Fq "\"version\":\"BloodyiPerf $version\"" "$out/medians.json" || { echo "Use the current build's measurements" >&2; exit 1; }
# Compare the stored counters only. No archived executable is needed.
if test "$#" -gt 2; then
    shift 2
    if test -f "$resources/extended/summary.csv"; then compare_streams "$@"; fi
    ./bench/monitor --compare "$@" "$resources" > "$out/versions.json"
    ./bloodyiperf --dashboard "$out/versions.json" --graph "$out/comparison.html" -J > "$out/comparison.json"
    add_report comparison
fi
./bloodyiperf --dashboard "$out/medians.json" --graph "$out/benchmarks.html" -J > "$out/benchmarks.json"
add_report benchmarks
if test -f "$resources/extended/summary.csv"; then
    ./bench/monitor --options-report "$resources/extended" > "$out/options.json"
    grep -Fq "\"version\":\"BloodyiPerf $version\"" "$out/options.json" || { echo "Use the current build's extended measurements" >&2; exit 1; }
    ./bloodyiperf --dashboard "$out/options.json" --graph "$out/options.html" -J > "$out/performance.json"
    add_report performance
fi
capture streams --local --optimize-streams --bidir -t 1
capture timeline --local --tcp-timeline --bidir -P 4 -t 4 -i 0.1
capture buffers --local --optimize-buffers -6 -t 2
capture sequence --local --udp-sequence -6 --bidir -b 80M -l 160 -w 32K -t 2
capture congestion --local --cc-sweep reno,cubic,bbr -t 3
capture pps --local --discover-pps --pps-start 25K --pps-max 250K --pps-steps 12 --pps-loss 1 -l 256 -t 1
capture duplex --local --duplex-penalty -P 4 -t 2
capture dual-stack --local --dual-stack -u -b 20M --bidir -t 2
capture deadlines --local --latency-budget --deadlines-ms 0.025,0.05,0.1,0.25,0.5,1,5,10,20,50 -t 4 --bidir -P 2
capture sla --local --sla 8M,20,5,1 -u -6 -b 10M --bidir -t 3
capture mtu --local --discover-mtu --bidir -b 10M
capture soak --local -6 --soak 6 -t 2 -u -b 5M
base="$resources/raw/bloodyiperf-tcp8"
capture history --history "$base-1.json,$base-2.json,$base-3.json" --max-drop-pct 10
capture microburst --local --microburst 1,4,16,32,64,128,256 -w 48K -b 50M
capture fairness --local --fairness -P 4 --bidir -t 2
capture qos --local -6 --qos CS0,AF41,EF --bidir -b 4M
capture profiles --local --profile all
capture one-way --local -6 --one-way -t 3 --bidir
capture connections --local --connections 50

# Stop only the one-off receiver started here. Always resume it on exit.
receiver=''
timer=''
agents=''
finish_peers() {
    if test -n "$timer"; then kill "$timer" 2>/dev/null || true; fi
    if test -n "$receiver"; then
        kill -CONT "$receiver" 2>/dev/null || true
        kill "$receiver" 2>/dev/null || true
    fi
    for pid in $agents; do kill "$pid" 2>/dev/null || true; done
    wait
}
trap finish_peers EXIT
trap 'exit 1' INT TERM HUP
port=$((26000 + $$ % 10000))
./bloodyiperf -s -1 -B 127.0.0.1 -p "$port" > "$out/failover.server.txt" 2>&1 &
receiver=$!
sleep .25
kill -0 "$receiver"
(sleep 3.2; kill -STOP "$receiver"; sleep 1.45; kill -CONT "$receiver") &
timer=$!
capture failover -c 127.0.0.1 -p "$port" --failover -t 5
wait "$timer"
timer=''
wait "$receiver"
receiver=''

port=$((port + 1))
for node in 2 3 4; do
    case "$node" in
        2) peers=127.0.0.3,127.0.0.4 ;;
        3) peers=127.0.0.2,127.0.0.4 ;;
        4) peers=127.0.0.2,127.0.0.3 ;;
    esac
    ./bloodyiperf -s -B "127.0.0.$node" -p "$port" --mesh-controller 127.0.0.1 --mesh-peers "$peers" > "$out/mesh-$node.server.txt" 2>&1 &
    agents="$agents $!"
done
sleep .25
for pid in $agents; do kill -0 "$pid"; done
capture mesh --mesh 127.0.0.2,127.0.0.3,127.0.0.4 -p "$port" -u -b 12M
./bloodyiperf --dashboard "$files" --graph "$out/dashboard.html" -J > "$out/dashboard.json"
exit "$failed"
