#!/bin/sh
# Run from the repository root after "make build monitor".
set -eu
out=${1:?Usage: sh bench/run-streams.sh NEW_DIRECTORY [INTERFACE [DISK]]}
nic=${2:-eth0}
disk=${3:-sdd}
test -x ./bloodyiperf && test -x ./bench/monitor || { echo 'Run make build monitor first' >&2; exit 1; }
version=$(awk -F '"' '/^[[:space:]]*version:/ {print $2}' package.blood)
test "$(./bloodyiperf --version)" = "BloodyiPerf $version" || { echo 'Rebuild BloodyiPerf first' >&2; exit 1; }
mkdir "$out"
mkdir "$out/raw" "$out/control" "$out/manual-pool"

# Test the current executable with automatic sizing, even from a tuned shell.
unset BLOOD_THREADS
measure_streams() {
    prefix=$1
    shift
    ./bench/monitor ./bloodyiperf "$out/$prefix" "$nic" "$disk" -t 5 -O 1 "$@"
}

tcp_suite() {
    for streams in 1 4 8 16; do
        measure_streams "$mode/bloodyiperf-tcp$streams-$pass" -P "$streams" -l 128K "$@"
        if test "$streams" -gt 1; then
            measure_streams "$mode/bloodyiperf-duplex$streams-$pass" -P "$streams" -l 128K --bidir "$@"
        fi
    done
}

for pass in 1 2 3; do
    mode=raw
    tcp_suite
    # Hold offered load constant at 100 Mbit/s per direction.
    for streams in 2 8 16; do
        measure_streams "raw/bloodyiperf-udp$streams-$pass" -P "$streams" -u -b "$((100000000 / streams))" -l 1200 --bidir
    done
done

measure_streams raw/bloodyiperf-file-1 -R -l 64K -b 40M -F "$out/sink.bin" --sync
for pass in 1 2 3; do
    mode=control
    tcp_suite --copy-tx
    # Match the previous manual configuration with this same executable.
    (export BLOOD_THREADS=34; measure_streams "manual-pool/bloodyiperf-duplex16-$pass" -P 16 -l 128K --bidir)
done

monitor=$PWD/bench/monitor
cd "$out"
set --
for file in raw/*.csv control/*.csv manual-pool/*.csv; do
    set -- "$@" "${file%.csv}"
done
"$monitor" --summary "$(getconf CLK_TCK)" 1 "$@" >summary.csv
