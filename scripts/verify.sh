#!/usr/bin/env bash
# One-shot quality gate for agents and humans. Prints ONE line per step and
# keeps full logs in .build/verify/ — read a log only when its step fails.
#
#   scripts/verify.sh            # macOS build + tests (the default gate)
#   scripts/verify.sh --ios      # + compile the iOS app path
#   scripts/verify.sh --app      # + build and validate dist/PromptPad.app
#   scripts/verify.sh --all      # everything above
#
# Exit code is non-zero if ANY step fails. Do not pipe this script through
# tail/grep and trust the pipe's exit code.

set -uo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="${ROOT_DIR}/.build/verify"
export CLANG_MODULE_CACHE_PATH="${CLANG_MODULE_CACHE_PATH:-"${ROOT_DIR}/.build/module-cache"}"
mkdir -p "${LOG_DIR}" "${CLANG_MODULE_CACHE_PATH}"
cd "${ROOT_DIR}"

RUN_IOS=0
RUN_APP=0
for arg in "$@"; do
  case "${arg}" in
    --ios) RUN_IOS=1 ;;
    --app) RUN_APP=1 ;;
    --all) RUN_IOS=1; RUN_APP=1 ;;
    -h|--help) sed -n 2,12p "$0"; exit 0 ;;
    *) echo "unknown option: ${arg}" >&2; exit 2 ;;
  esac
done

FAILED=0

step() {
  local name="$1"; shift
  local log="${LOG_DIR}/${name}.log"
  local start=$SECONDS
  if "$@" >"${log}" 2>&1; then
    printf 'PASS  %-10s (%ss)\n' "${name}" "$((SECONDS - start))"
    return 0
  fi
  printf 'FAIL  %-10s (%ss) — log: %s\n' "${name}" "$((SECONDS - start))" "${log#"${ROOT_DIR}/"}"
  # Surface only the useful lines: compiler errors and failing assertions.
  grep -E 'error:|failed|XCTAssert|Fatal' "${log}" | head -20 || tail -20 "${log}"
  FAILED=1
  return 1
}

step build swift build --disable-sandbox

if step test swift test --disable-sandbox; then
  # swift test prints swift-testing's "0 tests ... passed" LAST; the XCTest
  # summary is the real count. Report it so nobody misreads "0 tests".
  summary="$(grep -E 'Executed [0-9]+ tests' "${LOG_DIR}/test.log" | tail -1 | sed -E 's/^[[:space:]]+//')"
  [[ -n "${summary}" ]] && echo "      ${summary}"
fi

if [[ ${RUN_IOS} -eq 1 ]]; then
  step ios swift build --disable-sandbox \
    --sdk "$(xcrun --sdk iphoneos --show-sdk-path)" --triple arm64-apple-ios17.0 \
    --scratch-path "${ROOT_DIR}/.build/ios"
fi

if [[ ${RUN_APP} -eq 1 ]]; then
  step app "${ROOT_DIR}/scripts/build-app.sh"
fi

exit ${FAILED}
