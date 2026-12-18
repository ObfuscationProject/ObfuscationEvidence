#!/bin/bash
# The CI hosted-models suites (sanitized) plus named runners, in one kernel worktree.
#   K=<worktree> EXTRA_RUNNERS="name:args ..." hosted_models.sh
set -u
cd $K
TC=/home/tab/.cache/systoolchain-0.1.0/tc
for s in boot_memory e820_memory fdt_memory physical_map frame_allocator slab page_cache native_page_pool \
         native_mapping_pages mapping_view process_resources irq_wait_time run_queues cpu_topology smp_locks ${SUITES:-}; do
  if timeout 2400 python3 -B scripts/test_$s.py --sanitize > /tmp/hm-$$-$s.log 2>&1; then echo "$s pass"
  else echo "$s FAIL"; tail -5 /tmp/hm-$$-$s.log; fi
  rm -f /tmp/hm-$$-$s.log
done
for r in ${EXTRA_RUNNERS:-}; do
  name=${r%%:*}; args=${r#*:}; [ "$args" = "$r" ] && args=""
  args=${args//,/ }; args=${args//@TC/$TC}
  if timeout 3600 python3 -B scripts/test_$name.py $args > /tmp/hm-$$-$name.log 2>&1; then echo "$name pass $(tail -1 /tmp/hm-$$-$name.log | cut -c1-150)"
  else echo "$name FAIL"; tail -8 /tmp/hm-$$-$name.log; fi
  rm -f /tmp/hm-$$-$name.log
done
