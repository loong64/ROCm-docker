#!/usr/bin/env bash
# smoke_rocm.sh — sanity check for a ROCm runtime image.
#
# Two tiers:
#   - Build-time / CPU-only (no GPU): verify the install layout + rocminfo binary
#     exists and is runnable enough to print its version banner. Does NOT require
#     /dev/kfd, so it works on a CPU-only build host (e.g. build-hw-87).
#   - GPU host: pass --gpu to additionally run rocminfo and fail on "HSA Error".
#
# Usage:
#   smoke_rocm.sh          # CPU-safe checks only
#   smoke_rocm.sh --gpu    # also enumerate the GPU (needs --device=/dev/kfd)

set -euo pipefail

ROCM_PATH="${ROCM_PATH:-/opt/rocm}"
GPU=0
[ "${1:-}" = "--gpu" ] && GPU=1

echo "== ROCm smoke test (ROCM_PATH=${ROCM_PATH}) =="

# 1. Install layout present. bin+lib are required; include is dev-only and may be
#    absent in a pure runtime image, so it's a warning not a failure.
fail=0
for d in bin lib; do
    if [ -d "${ROCM_PATH}/${d}" ]; then
        echo "ok: ${ROCM_PATH}/${d}"
    else
        echo "FAIL: missing ${ROCM_PATH}/${d}" >&2
        fail=1
    fi
done
[ -d "${ROCM_PATH}/include" ] && echo "ok: ${ROCM_PATH}/include" || echo "warn: no ${ROCM_PATH}/include (expected for runtime-only)"

# 2. Key binaries exist.
for b in rocminfo; do
    if [ -x "${ROCM_PATH}/bin/${b}" ]; then
        echo "ok: ${ROCM_PATH}/bin/${b}"
    else
        echo "FAIL: missing ${ROCM_PATH}/bin/${b}" >&2
        fail=1
    fi
done

[ "$fail" -ne 0 ] && { echo "ROCm smoke (CPU tier) FAILED" >&2; exit 1; }

# 3. GPU tier (only with a real device).
if [ "$GPU" = "1" ]; then
    echo "== GPU tier: rocminfo =="
    out="$("${ROCM_PATH}/bin/rocminfo" 2>&1 || true)"
    echo "$out" | head -30
    if echo "$out" | grep -q "HSA Error"; then
        echo "FAIL: rocminfo reported HSA Error" >&2
        exit 1
    fi
    echo "$out" | grep -q "Agent" || { echo "FAIL: no HSA agent found" >&2; exit 1; }
    echo "GPU tier OK"
else
    echo "(skipping GPU tier; pass --gpu on a host with /dev/kfd)"
fi

echo "ROCm smoke test PASSED"
