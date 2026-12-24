#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

mkdir -p sbom target

{
    echo "{"
    echo "  \"project\": \"AETHER OS\","
    echo "  \"phase\": \"0\","
    echo "  \"status\": \"UNVERIFIED / NEEDS-EMULATOR-RUN\","
    echo "  \"artifacts\": ["
    first=1
    while IFS= read -r -d '' file; do
        sum="$(sha256sum "$file" | awk '{print $1}')"
        rel="${file#./}"
        if [ "$first" -eq 0 ]; then
            echo ","
        fi
        first=0
        printf "    {\"path\": \"%s\", \"sha256\": \"%s\"}" "$rel" "$sum"
    done < <(find boot crates scripts Cargo.toml .cargo -type f | sort -z)
    echo ""
    echo "  ]"
    echo "}"
} > sbom/phase0-manifest.json

cat sbom/phase0-manifest.json
