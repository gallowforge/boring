#!/usr/bin/env bash
# Proof for rsa_key_usage_mismatch: base vs fix, run twice each, with the
# handshake error printed. Usage: run.sh <base-sha> <fix-sha> [feature]
set -uo pipefail
BASE=$1 FIX=$2 FEAT=${3:-}
ARGS=(-p boring --lib)
[ -n "$FEAT" ] && ARGS+=(--features "$FEAT")
T=boring/src/ssl/test/verify.rs
debug() {
  # proof only: print the error the client gets in the "enforced" branch
  sed -i 's|configure_client(&server).connect_err();|eprintln!("PROOF handshake error: {:?}", configure_client(\&server).connect_err());|' "$T"
  grep -c 'PROOF handshake error' "$T"
}
for v in base fix; do
  sha=$BASE; [ $v = fix ] && sha=$FIX
  git checkout -q "$sha" -- "$T"; debug
  for r in 1 2; do
    echo "=== $v ($sha) feature='${FEAT:-default}' run $r"
    cargo test "${ARGS[@]}" rsa_key_usage_mismatch -- --nocapture 2>&1 | grep -E 'PROOF|panicked|X509VerifyError|KEY_USAGE|test ssl::test::verify::rsa_key_usage_mismatch|test result' 
    echo "RESULT $v feature='${FEAT:-default}' run $r exit ${PIPESTATUS[0]}"
  done
done
git checkout -q "$FIX" -- "$T"
echo "=== full boring lib tests at fix, feature='${FEAT:-default}'"
cargo test "${ARGS[@]}" 2>&1 | grep -E '^test result|FAILED|panicked'
echo "RESULT full-lib fix feature='${FEAT:-default}' exit ${PIPESTATUS[0]}"
git checkout -q "$BASE" -- "$T"
echo "=== full boring lib tests at base, feature='${FEAT:-default}'"
cargo test "${ARGS[@]}" 2>&1 | grep -E '^test result|FAILED|panicked'
echo "RESULT full-lib base feature='${FEAT:-default}' exit ${PIPESTATUS[0]}"
git checkout -q "$FIX" -- "$T"
