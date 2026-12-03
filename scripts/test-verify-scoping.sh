#!/usr/bin/env bash
# Tests probe() in verify-scoping.sh against stubbed `aws` outcomes, so the
# exit status is checked without a running stack. Run by CI.
set -euo pipefail
cd "$(dirname "$0")"

pass=0 fail=0
check() { # name  expect  stub-exit  stub-output  want(0=ok,1=failed)
  local got
  got="$(
    export VERIFY_SCOPING_LIB=1 S3_ENDPOINT=http://stub
    # shellcheck source=/dev/null
    . ./verify-scoping.sh
    # shellcheck disable=SC2329  # called by probe()
    aws() { printf '%s\n' "$STUB_OUT"; return "$STUB_RC"; }
    STUB_RC="$3" STUB_OUT="$4"
    probe "$2" "$1" "s3://stub/" >/dev/null
    echo "$FAILED"
  )"
  if [ "$got" = "$5" ]; then pass=$((pass + 1)); echo "ok    $1"
  else fail=$((fail + 1)); echo "FAIL  $1 (FAILED=$got, want $5)"; fi
}

LISTING=$'2026-12-03 05:00:00  123 data/a.parquet\n2026-12-03 05:00:00  456 metadata/b.json'
DENIED='An error occurred (AccessDenied) when calling the ListObjectsV2 operation: Access Denied'
CONN='Could not connect to the endpoint URL: "http://stub/"  (EndpointConnectionError)'

check "own prefix lists objects"          allow 0 "$LISTING" 0
check "own prefix lists nothing"          allow 0 ""         1
check "own prefix denied"                 allow 1 "$DENIED"  1
check "own prefix connection error"       allow 255 "$CONN"  1
check "sibling denied with AccessDenied"  deny  1 "$DENIED"  0
check "sibling listed (isolation broken)" deny  0 "$LISTING" 1
check "sibling connection error"          deny  255 "$CONN"  1
check "sibling empty but allowed"         deny  0 ""         1

echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
