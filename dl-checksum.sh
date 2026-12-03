#!/usr/bin/env sh
set -e
MIRROR=https://github.com/kubernetes-sigs/bom/releases/download
DIR=$(mktemp -d)
trap 'rm -rf "$DIR"' EXIT

dl()
{
    local ver="$1"
    local lchecksums="$2"
    local os="$3"
    local arch="$4"
    local dotexe="${5:-}"
    local platform="${arch}-${os}"
    local file="bom-${platform}${dotexe}"
    # https://github.com/kubernetes-sigs/bom/releases/download/v0.5.1/bom-arm64-linux
    local url="${MIRROR}/v${ver}/${file}"
    local shasum
    shasum=$(awk -v f="$file" '$2 == f || $2 == "*" f {print $1}' "$lchecksums")
    if [ -z "$shasum" ]; then
        echo "ERROR: $file not found in checksums.txt for $ver" >&2
        exit 1
    fi
    if ! printf '%s' "$shasum" | grep -Eq '^[0-9a-f]{64}$'; then
        echo "ERROR: invalid sha256 '$shasum' for $file in $ver" >&2
        exit 1
    fi
    printf "    # %s\n" "$url"
    printf "    %s: sha256:%s\n" "$platform" "$shasum"
}

dlver () {
    local ver="$1"
    # https://github.com/kubernetes-sigs/bom/releases/download/v0.8.0/checksums.txt
    local rchecksums="${MIRROR}/v${ver}/checksums.txt"
    local lchecksums="${DIR}/bom-${ver}-checksums.txt"
    if ! curl -fsSL --proto '=https' --tlsv1.2 -o "$lchecksums" "$rchecksums"; then
        echo "ERROR: failed to download $rchecksums" >&2
        exit 1
    fi
    printf "  '%s':\n" "$ver"
    dl "$ver" "$lchecksums" darwin amd64
    dl "$ver" "$lchecksums" darwin arm64
    dl "$ver" "$lchecksums" linux amd64
    dl "$ver" "$lchecksums" linux arm64
}

for v in "${@:-0.8.0}"; do
    dlver "$v"
done
