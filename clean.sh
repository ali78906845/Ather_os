#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

rm -rf target sbom/phase0-manifest.json
echo "[AETHER] Cleaned build artifacts (disks/partitions untouched)."
