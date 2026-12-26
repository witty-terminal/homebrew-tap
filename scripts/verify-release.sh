#!/usr/bin/env bash
# Download and verify a witty release, then print "<sha256>  <asset>" lines
# (SHA256SUMS format) for the requested assets.
#
# Usage: scripts/verify-release.sh <tag> <asset-name>...
#
# Verification performed:
#   When SHA256SUMS + Sigstore bundles are present in the release (or
#   REQUIRE_SIGNATURES=1), verification fails closed unless:
#     1. SHA256SUMS verifies against SHA256SUMS.sigstore.json (cosign keyless;
#        signer must be the witty release workflow run by GitHub Actions).
#     2. Every requested archive matches SHA256SUMS (sha256sum -c).
#     3. Every requested archive's own .sigstore.json bundle verifies with cosign.
#     4. Every requested archive's SLSA build provenance verifies with
#        `gh attestation verify`.
#   When a legacy release (such as 0.0.8) has not yet published SHA256SUMS or
#   Sigstore bundles and REQUIRE_SIGNATURES=0, each archive is downloaded via
#   `gh release download`, verified against the GitHub release asset digest
#   when present, and hashed locally with sha256sum.
#
# Requires: gh (authenticated via GH_TOKEN), sha256sum, jq, and cosign when
#           signatures are present or REQUIRE_SIGNATURES=1.
# Env:
#   WITTY_REPO          (default witty-terminal/witty)
#   REQUIRE_SIGNATURES  (default 1; fail-closed unless set to 0 for legacy <= 0.0.8)
#   VERIFY_DIR          (optional directory to retain downloads)
set -euo pipefail

if [[ $# -lt 2 ]]; then
  echo "usage: $0 <tag> <asset-name>..." >&2
  exit 2
fi

tag="$1"
shift
repo="${WITTY_REPO:-witty-terminal/witty}"
require_sigs="${REQUIRE_SIGNATURES:-1}"
issuer="https://token.actions.githubusercontent.com"
escaped_repo="${repo//./[.]}"
identity_re="^https://github[.]com/${escaped_repo}/[.]github/workflows/release[.]yml@"

if [[ "$require_sigs" != "0" && "$require_sigs" != "1" ]]; then
  echo "invalid REQUIRE_SIGNATURES value: '$require_sigs' (expected 0 or 1)" >&2
  exit 2
fi
if ! [[ "$tag" =~ ^v?[0-9]+\.[0-9]+\.[0-9]+([-.][0-9A-Za-z.-]+)?$ ]]; then
  echo "invalid tag: $tag" >&2
  exit 2
fi
for tool in gh sha256sum jq; do
  command -v "$tool" >/dev/null || { echo "missing required tool: $tool" >&2; exit 2; }
done

workdir="${VERIFY_DIR:-$(mktemp -d)}"
mkdir -p "$workdir"
if [[ -z "${VERIFY_DIR:-}" ]]; then
  trap 'rm -rf "$workdir"' EXIT
fi

release_json="$(gh release view "$tag" -R "$repo" --json assets)"
has_sums="$(jq -r '.assets | any(.name == "SHA256SUMS")' <<< "$release_json")"
has_sums_sig="$(jq -r '.assets | any(.name == "SHA256SUMS.sigstore.json")' <<< "$release_json")"
has_any_sig="$(jq -r '.assets | any(.name | endswith(".sigstore.json"))' <<< "$release_json")"

if [[ "$has_sums" == "true" && "$has_sums_sig" == "true" ]]; then
  signed_mode=1
elif [[ "$has_any_sig" == "true" || "$has_sums" == "true" ]]; then
  echo "release $tag in $repo has partial checksum/signature assets; refusing to downgrade verification." >&2
  exit 1
elif [[ "$require_sigs" == "1" ]]; then
  echo "release $tag in $repo is missing SHA256SUMS or SHA256SUMS.sigstore.json and REQUIRE_SIGNATURES=1" >&2
  exit 1
else
  signed_mode=0
  echo "notice: release $tag in $repo has no SHA256SUMS/Sigstore bundles; verifying release asset digests and SHA-256." >&2
fi

if [[ "$signed_mode" -eq 1 ]]; then
  command -v cosign >/dev/null || { echo "missing required tool: cosign" >&2; exit 2; }
  patterns=(-p SHA256SUMS -p SHA256SUMS.sigstore.json)
  for asset in "$@"; do
    [[ "$asset" =~ ^[A-Za-z0-9._-]+$ ]] || { echo "invalid asset name: $asset" >&2; exit 2; }
    patterns+=(-p "$asset" -p "${asset}.sigstore.json")
  done
  gh release download "$tag" -R "$repo" -D "$workdir" --clobber "${patterns[@]}" >&2

  verify_bundle() {
    cosign verify-blob \
      --bundle "$1.sigstore.json" \
      --certificate-identity-regexp "$identity_re" \
      --certificate-oidc-issuer "$issuer" \
      "$1" >&2
  }

  (cd "$workdir" && verify_bundle SHA256SUMS)

  for asset in "$@"; do
    [[ -f "$workdir/$asset" ]] || { echo "asset not found in release $tag: $asset" >&2; exit 1; }
    awk -v a="$asset" 'NF == 2 && $1 ~ /^[0-9a-f]{64}$/ && $2 == a { print }' "$workdir/SHA256SUMS" > "$workdir/$asset.sum"
    [[ "$(wc -l < "$workdir/$asset.sum")" -eq 1 ]] || { echo "$asset missing from SHA256SUMS" >&2; exit 1; }
    (cd "$workdir" && sha256sum -c "$asset.sum" >&2)
    (cd "$workdir" && verify_bundle "$asset")
    gh attestation verify "$workdir/$asset" \
      --repo "$repo" \
      --signer-workflow "${repo}/.github/workflows/release.yml" >&2
    cat "$workdir/$asset.sum"
  done
else
  patterns=()
  for asset in "$@"; do
    [[ "$asset" =~ ^[A-Za-z0-9._-]+$ ]] || { echo "invalid asset name: $asset" >&2; exit 2; }
    patterns+=(-p "$asset")
  done
  gh release download "$tag" -R "$repo" -D "$workdir" --clobber "${patterns[@]}" >&2

  for asset in "$@"; do
    [[ -f "$workdir/$asset" ]] || { echo "asset not found in release $tag: $asset" >&2; exit 1; }
    actual_sha="$(sha256sum "$workdir/$asset" | awk '{print $1}')"
    api_digest="$(jq -r --arg name "$asset" '.assets[] | select(.name == $name) | .digest // ""' <<< "$release_json")"
    if [[ "$api_digest" == sha256:* ]]; then
      expected_sha="${api_digest#sha256:}"
      if [[ "$actual_sha" != "$expected_sha" ]]; then
        echo "SHA-256 mismatch for $asset: downloaded $actual_sha != GitHub asset digest $expected_sha" >&2
        exit 1
      fi
    fi
    printf '%s  %s\n' "$actual_sha" "$asset"
  done
fi
