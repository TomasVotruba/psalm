#!/bin/bash
# runs the chunk with each interval of collecting garbage (0 = never), in an order that depends on the chunk
variants=(1 10 50 0); fail=0
shift_by=$(( (CHUNK_NUMBER + ${OFFSET:-0}) % 4 ))
for i in 0 1 2 3; do
  export GC_EVERY=${variants[$(( (i + shift_by) % 4 ))]}
  mkdir -p build/phpunit; rm -f mem.txt; sampler=
  if [ -r /proc/meminfo ]; then (while sleep 1; do awk '/MemAvailable/{print int($2/1024)}' /proc/meminfo >> mem.txt; done) & sampler=$!; fi
  start=$(date +%s)
  vendor/bin/paratest --max-batch-size=1 --processes="$(nproc)" --order-by=default --testsuite="chunk_$CHUNK_NUMBER" --log-junit=build/phpunit/junit.xml; rc=$?
  t=$(( $(date +%s) - start )); [ -n "$sampler" ] && kill $sampler
  echo "RESULT every=$GC_EVERY $t rc=$rc pos=$i minfreeMB=$(sort -n mem.txt 2>/dev/null | head -1)"
  [ $rc = 0 ] || fail=1
done
exit $fail
