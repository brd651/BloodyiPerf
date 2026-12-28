#!/bin/sh
# Reproduce the 2.2.0 runtime comparison on Linux. Run from the project root.
set -eu
umask 077
out=${1:?Usage: sh bench/run-runtime.sh NEW_DIRECTORY [INTERFACE [DISK]]}
nic=${2:-eth0}
disk=${3:-sdd}
version=$(awk -F '"' '/^[[:space:]]*version:/ {print $2}' package.blood)
test "$(./bloodyiperf --version)" = "BloodyiPerf $version" &&
    test "$(./bench/monitor --version)" = "BloodyiPerf Monitor $version" ||
    { echo 'Run make build monitor first' >&2; exit 1; }
limit=$(ulimit -n)
if [ "$limit" != unlimited ] && [ "$limit" -lt 2100 ]; then
    echo 'Allow room for 2048 data sockets and control descriptors first' >&2
    exit 1
fi
mkdir "$out"
mkdir "$out/raw" "$out/extended" "$out/wide"
unset BLOOD_THREADS
# Only the wide trials need the one-off listener to accept more than 128.
peer=$(mktemp "$out/server.XXXXXXXX")
trap 'unlink "$peer"' EXIT
cat > "$peer" <<'SH'
#!/bin/sh
if [ "$1" = -s ]; then set -- "$@" --max-streams 1024; fi
exec ./bloodyiperf "$@"
SH
chmod 700 "$peer"

measure() {
    dir=$1
    name=$2
    shift 2
    binary=./bloodyiperf
    if [ "$dir" = wide ]; then binary=$peer; fi
    ./bench/monitor "$binary" "$out/$dir/bloodyiperf-$name-$pass" "$nic" "$disk" -t 5 -O 1 "$@"
}

for pass in 1 2 3; do
    for n in 1 4 8 16; do
        measure raw "tcp$n" -P "$n" -l 128K
        if [ "$n" -gt 1 ]; then measure raw "duplex$n" -P "$n" -l 128K --bidir; fi
    done
    measure raw udp16 -P 16 -l 1200 --bidir -u -b 6250000
    for n in 32 64 128; do
        measure extended "duplex$n" -P "$n" -l 128K --bidir
    done
    measure extended udp128 --bidir -u -P 128 -l 1200 -b 781250
    for n in 256 512 1024; do
        measure wide "duplex$n" -P "$n" -l 128K --bidir --max-streams 1024 -i 0
    done
    measure extended paced --bidir -u -l 1200 -w 1M -b 1G --pacing-timer 250
    measure extended gsro --bidir -u -l 1200 -w 1M -b 1G --pacing-timer 250 --gsro
done
pass=1
measure raw file -R -l 64K -b 40M -F "$out/sink.bin" --sync

monitor=$PWD/bench/monitor
(
    cd "$out"
    set --
    for file in raw/*.csv extended/*.csv wide/*.csv; do set -- "$@" "${file%.csv}"; done
    "$monitor" --summary "$(getconf CLK_TCK)" 1 "$@" >summary.csv
)
./bench/monitor --compare results/2026-12-25-iperf3-comparison/trials.csv "$out" > "$out/comparison.json"
./bloodyiperf --dashboard "$out/comparison.json" --graph "$out/comparison.html"
