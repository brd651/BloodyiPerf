#!/bin/sh
# Run after run-streams.sh to add high stream counts, UDP offload and SCTP.
set -eu
resources=${1:?Usage: sh bench/run-extended.sh RESOURCE_DIRECTORY [INTERFACE [DISK]]}
nic=${2:-eth0}
disk=${3:-sdd}
version=$(awk -F '"' '/^[[:space:]]*version:/ {print $2}' package.blood)
test "$(./bloodyiperf --version)" = "BloodyiPerf $version" || { echo 'Rebuild BloodyiPerf first' >&2; exit 1; }
test "$(./bench/monitor --version)" = "BloodyiPerf Monitor $version" || { echo 'Rebuild the monitor first' >&2; exit 1; }
./bench/monitor --report "$resources" | grep -Fq "\"version\":\"BloodyiPerf $version\"" ||
    { echo "Use the current build's standard measurements" >&2; exit 1; }
out="$resources/extended"
mkdir "$out"
unset BLOOD_THREADS

measure_option() {
    name=$1
    shift
    ./bench/monitor ./bloodyiperf "$out/bloodyiperf-$name-$pass" "$nic" "$disk" -t 5 -O 1 --bidir "$@"
}

for pass in 1 2 3; do
    for n in 32 64 128; do measure_option "duplex$n" -P "$n" -l 128K; done
    measure_option udp128 -u -P 128 -l 1200 -b 781250
    measure_option paced -u -l 1200 -w 1M -b 1G --pacing-timer 250
    measure_option gsro -u -l 1200 -w 1M -b 1G --pacing-timer 250 --gsro
    measure_option sctp2 --sctp -P 2 --nstreams 4 -l 16K -N
done

monitor=$PWD/bench/monitor
cd "$out"
set --
for file in *.csv; do set -- "$@" "${file%.csv}"; done
"$monitor" --summary "$(getconf CLK_TCK)" 1 "$@" >summary.csv
