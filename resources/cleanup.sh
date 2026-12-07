#!/bin/sh

set -exu

cleanup() {
  pkg purge-history
  rm -rf /var/pkg/publisher/*/file
}

# The installer snapshots the boot environment, and the snapshot of /var keeps
# everything provisioning has since replaced or removed, about 1 GB.
destroy_install_snapshots() {
  zfs destroy -r rpool/ROOT/openindiana@install
}

# The dedicated dump device is fully allocated, 2 GB, and a crash dump is of
# no use in a VM that only lives for one job.
remove_dump_device() {
  dumpadm -d none
  zfs destroy rpool/dump
}

trim_free_space() {
  zpool trim rpool
  wait_for_trim
  fail_unless_trim_completed
}

# illumos' `zpool wait` can't wait for a trim.
wait_for_trim() {
  while zpool status -t rpool | grep -q 'trimmed, started at'; do
    sleep 5
  done
}

fail_unless_trim_completed() {
  zpool status -t rpool
  zpool status -t rpool | grep -q '100% trimmed, completed at'
}

cleanup
destroy_install_snapshots
remove_dump_device
trim_free_space
