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

exec "${BASE_ROOT_DIR}/ci/test/03_test_script.sh"
