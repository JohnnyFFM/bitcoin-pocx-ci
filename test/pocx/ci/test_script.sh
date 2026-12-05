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

exec "${BASE_ROOT_DIR}/ci/test/03_test_script.sh"
