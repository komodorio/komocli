#!/bin/bash
# Installs the latest komocli release to /usr/local/bin, after checking the
# binary against the release's published SHA-256 checksums.
set -euo pipefail

REPO="komodorio/komocli"

case "$OSTYPE" in
    linux*)  os="linux";;
    darwin*) os="darwin";;
    *)       echo "Unsupported OS: $OSTYPE" >&2; exit 1;;
esac
arch=$(uname -m)
case "$arch" in
    x86_64)        arch="amd64";;
    aarch64|arm64) arch="arm64";;
esac

# The release tag is the version (e.g. 0.0.13); /releases/latest redirects to it.
version=$(curl -fsSLI -o /dev/null -w '%{url_effective}' "https://github.com/$REPO/releases/latest")
version=${version##*/}
binary="komocli_${version}_${os}_${arch}"
base="https://github.com/$REPO/releases/download/$version"
# macOS binaries are re-signed and notarized after the build, so they have
# their own checksum file.
if [[ "$os" == "darwin" ]]; then sums="komocli_checksums_mac.txt"; else sums="komocli_${version}_checksums.txt"; fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

echo "Downloading $binary ($version)..."
curl -fsSL -o "$tmp/$binary" "$base/$binary"
curl -fsSL -o "$tmp/checksums.txt" "$base/$sums"

expected=$(awk -v f="$binary" '$2 == f { print $1 }' "$tmp/checksums.txt")
if command -v sha256sum >/dev/null; then
    actual=$(sha256sum "$tmp/$binary" | awk '{ print $1 }')
else
    actual=$(shasum -a 256 "$tmp/$binary" | awk '{ print $1 }')
fi
if [[ -z "$expected" || "$expected" != "$actual" ]]; then
    echo "Checksum verification failed for $binary (expected '${expected:-none}', got '$actual'). Not installing." >&2
    exit 1
fi
echo "Checksum OK."

echo "Installing komocli..."
chmod +x "$tmp/$binary"
sudo mv "$tmp/$binary" /usr/local/bin/komocli
echo "komocli installation completed!"
