#!/usr/bin/env bash
# Copyright (c) 2026 The Bitcoin PoCX developers
# Distributed under the MIT software license; see COPYING.
#
# Single CI hook: ci/test/02_run_container.py runs this inside the container in
# place of ci/test/03_test_script.sh. The first argument is the product to test:
# "bitcoin" for ENABLE_POCX=OFF, anything else for PoCX. Both run the unchanged
# upstream recipe; ENABLE_POCX is the only difference.

export LC_ALL=C.UTF-8
set -o errexit -o pipefail

if [ "${1:-}" = "bitcoin" ]; then
  export BITCOIN_CONFIG="${BITCOIN_CONFIG} -DENABLE_POCX=OFF"
fi

# The bare-metal job builds libbitcoin_consensus without threads or an OS. The PoCX
# consensus sources need both (std::mutex, std::thread, chain and coins state), so
# that job only applies to ENABLE_POCX=OFF.
if [ "${1:-}" != "bitcoin" ] && [ "${BARE_METAL_RISCV:-}" = "true" ]; then
  echo "Skipped: the PoCX consensus library is not a bare-metal target."
  exit 0
fi

# Temporary, remove once upstream has the fix: CMake 4.5 on the macOS runners fails
# upstream's -Werror=dev on upstream's own files (bitcoin/bitcoin#36913, not in v31.3).
if [ "$(uname)" = "Darwin" ]; then
  export BITCOIN_CONFIG="${BITCOIN_CONFIG} -Wno-error=non-target-directive"
fi

# WIP while porting to v32, remove before release: run every unit and functional
# test instead of stopping at the first failure, so one CI run reports them all.
# The job still fails when any test failed.
POCX_CI_KEEP_GOING=1
if [ "${1:-}" != "bitcoin" ] && [ "${POCX_CI_KEEP_GOING}" = "1" ]; then
  keep_going_script="$(mktemp)"
  unit_failed_marker="$(mktemp -u)"
  sed -e '/^    --stop-on-failure [\]$/d' \
      -e 's/^    --quiet [\]$/    --quiet/' \
      -e '/^    --failfast$/d' \
      -e "s|^    --timeout [$](( TEST_RUNNER_TIMEOUT_FACTOR [*] 60 ))\$|& \|\| touch '${unit_failed_marker}'|" \
      "${BASE_ROOT_DIR}/ci/test/03_test_script.sh" > "${keep_going_script}"
  if grep -q -e '--stop-on-failure' -e '--failfast' "${keep_going_script}" || ! grep -q -F "|| touch '${unit_failed_marker}'" "${keep_going_script}"; then
    echo "The keep-going edit of 03_test_script.sh did not apply."
    exit 1
  fi
  bash "${keep_going_script}"
  if [ -e "${unit_failed_marker}" ]; then
    echo "Unit tests failed, see above."
    exit 1
  fi
  exit 0
fi

exec "${BASE_ROOT_DIR}/ci/test/03_test_script.sh"
