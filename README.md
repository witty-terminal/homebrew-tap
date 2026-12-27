# Witty Homebrew Tap

[![CI](https://github.com/witty-terminal/homebrew-tap/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/witty-terminal/homebrew-tap/actions/workflows/ci.yml)
[![Witty Release](https://img.shields.io/github/v/release/witty-terminal/witty?include_prereleases&style=flat&color=6546EF&label=witty)](https://github.com/witty-terminal/witty/releases/latest)

Official Homebrew tap for the [Witty](https://github.com/witty-terminal/witty) terminal emulator.
Track upcoming releases and milestones on the
[Witty Roadmap](https://github.com/orgs/witty-terminal/projects/1).

## Install

```bash
brew tap witty-terminal/tap
brew install witty
```

## Platform Support

| Release | macOS (`arm64`) | Linux (`x86_64`) | Linux (`aarch64`) |
|---------|-----------------|------------------|-------------------|
| `0.0.9+` | Supported (`Witty.app` + `witty`) | Supported (`witty` + resources) | Supported (`witty` + resources) |
| `0.0.8` | Supported (`Witty.app` + `witty`) | Supported (`witty` + resources) | Not shipped |

## Usage

```bash
witty --version
witty +list-themes --plain
witty +validate-config
```

## Other Channels

| Channel | How |
|---------|-----|
| GitHub Releases | [`witty-terminal/witty` releases](https://github.com/witty-terminal/witty/releases) |
| Arch Linux AUR | [`witty-terminal/aur-package`](https://github.com/witty-terminal/aur-package) (`witty-bin`, `witty`) |
| Source | Build from [`witty-terminal/witty`](https://github.com/witty-terminal/witty) |

## Automated Formula Updates

New `witty` releases update `Formula/witty.rb` via
[`.github/workflows/update-formula.yml`](.github/workflows/update-formula.yml)
(`repository_dispatch` `new-release`, daily `schedule`, or manual `workflow_dispatch`):

```bash
gh workflow run "Update formula" --repo witty-terminal/homebrew-tap
```

### Release Verification

`scripts/verify-release.sh` supports `WITTY_REPO` overrides and enforces fail-closed
`REQUIRE_SIGNATURES=1` verification by default (failing whenever `SHA256SUMS` or Sigstore
bundles are missing or invalid):

1. `SHA256SUMS` verifies against `SHA256SUMS.sigstore.json` (Cosign keyless, signer is the
   `witty` release workflow).
2. Each archive matches its entry in `SHA256SUMS`.
3. Each archive's `.sigstore.json` bundle verifies with Cosign.
4. Each archive's SLSA build provenance verifies with `gh attestation verify`.

For earlier unsigned releases (such as `0.0.8`), pass `REQUIRE_SIGNATURES=0` explicitly so
`scripts/verify-release.sh` verifies downloaded archives against GitHub release asset digests
and `sha256sum`.
