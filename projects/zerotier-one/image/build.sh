#!/usr/bin/env bash
# Assemble ghcr.io/igk1972/zerotier-one: alpine:edge plus the zerotier-one apk from this repo,
# using explicit buildah commands (NO Dockerfile). amd64 only. Rootless in CI and locally.
#
# APK_DIR set: install the apk built in this run from that directory (CI).
# APK_DIR unset: install the published apk from the igk1972 apk repository.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../../.." && pwd)"
APKBUILD="$SCRIPT_DIR/../alpine/APKBUILD"
IMAGE="${IMAGE:-ghcr.io/igk1972/zerotier-one}"
BASE_IMAGE="${BASE_IMAGE:-docker.io/library/alpine:edge}"
APK_REPO_URL="${APK_REPO_URL:-https://igk1972.github.io/builds/community}"
APK_DIR="${APK_DIR:-}"
PUSH="${PUSH:-true}"
export STORAGE_DRIVER="${STORAGE_DRIVER:-overlay}"
export BUILDAH_ISOLATION="${BUILDAH_ISOLATION:-chroot}"
export BUILDAH_FORMAT=docker

PKGVER="$(sed -n 's/^pkgver=//p' "$APKBUILD")"
PKGREL="$(sed -n 's/^pkgrel=//p' "$APKBUILD")"
VERSION="${PKGVER}-r${PKGREL}"
PUBKEY="$(ls "$REPO_ROOT"/keys/*.rsa.pub | head -n1)"
DATE="$(date -u +%Y-%m-%dT%H:%M:%SZ)"

ctr="$(buildah from "$BASE_IMAGE")"
cleanup() { buildah rm "$ctr" 2>/dev/null || true; }
trap cleanup EXIT

buildah copy --chmod 0644 "$ctr" "$PUBKEY" "/etc/apk/keys/$(basename "$PUBKEY")"
if [ -n "$APK_DIR" ]; then
  buildah copy "$ctr" "$APK_DIR/zerotier-one-${VERSION}.apk" /tmp/
  buildah run "$ctr" -- sh -eu -c "apk add --no-cache /tmp/zerotier-one-${VERSION}.apk && rm /tmp/*.apk"
else
  buildah run "$ctr" -- apk add --no-cache --repository "$APK_REPO_URL" "zerotier-one=${VERSION}"
fi
buildah run "$ctr" -- zerotier-one -v
buildah copy --chmod 0755 "$ctr" "$SCRIPT_DIR/entrypoint.sh" /usr/local/bin/entrypoint.sh

buildah config \
  --entrypoint '["/usr/local/bin/entrypoint.sh"]' \
  --cmd '[]' \
  --volume /var/lib/zerotier-one \
  --label org.opencontainers.image.title=zerotier-one \
  --label "org.opencontainers.image.description=ZeroTier One on Alpine edge (igk1972 apk build)" \
  --label org.opencontainers.image.source=https://github.com/igk1972/builds \
  --label "org.opencontainers.image.version=${VERSION}" \
  --label "org.opencontainers.image.created=${DATE}" \
  --label "org.opencontainers.image.base.name=${BASE_IMAGE}" \
  "$ctr"

buildah commit --format docker "$ctr" "${IMAGE}:${VERSION}"
buildah tag "${IMAGE}:${VERSION}" "${IMAGE}:${PKGVER}"
if [ "$PUSH" = "true" ]; then
  buildah push "${IMAGE}:${VERSION}"
  buildah push "${IMAGE}:${PKGVER}"
  echo ">> pushed: ${IMAGE}:${VERSION}, ${IMAGE}:${PKGVER}"
else
  echo ">> PUSH=false: built ${IMAGE}:${VERSION} locally, not pushing"
fi
