# zerotier-one

Custom Alpine `apk` build of [ZeroTier One](https://www.zerotier.com/) — a
virtual-network / VPN daemon. Built from the aports-style recipe in [`alpine/`](alpine/)
on `alpine:edge` (C++/Rust: `make` + `cargo`, links OpenSSL 3).

Current version: **1.16.2-r0**.

## Install

From the apk repository:
```sh
wget -O /etc/apk/keys/igk1972-f66c23ba.rsa.pub \
     https://igk1972.github.io/builds/igk1972-f66c23ba.rsa.pub
apk add --repository https://igk1972.github.io/builds/community zerotier-one
```
Or pull the apk as an OCI artifact: `oras pull ghcr.io/igk1972/zerotier-one-apk:1.16.2-r0`.

## Packages

- `zerotier-one` — `zerotier-one`, `zerotier-cli`, `zerotier-idtool` binaries; autoloads
  the `tun` kernel module.
- `zerotier-one-openrc` — OpenRC service.
- `zerotier-one-doc` — man pages.

Because it dynamically links OpenSSL 3 / libstdc++, it's best consumed on `alpine:edge`
and is **not** shipped as a standalone binary — install the apk.

## Container image

`ghcr.io/igk1972/zerotier-one:<pkgver>-r<pkgrel>` (also `:<pkgver>`): `alpine:edge` plus the
apk above, assembled by [`image/build.sh`](image/build.sh) with buildah; the workflow builds it
from the apk of the same run. The entrypoint runs `zerotier-one` in the foreground as the main
process; extra arguments go to `zerotier-one`, and `ZEROTIER_JOIN_NETWORKS` (space-separated
network IDs) creates the join files before start.

```sh
podman run -d --name zerotier --restart always \
  --network host --cap-add NET_ADMIN --device /dev/net/tun \
  -v /var/lib/zerotier-one:/var/lib/zerotier-one \
  ghcr.io/igk1972/zerotier-one:1.16.2-r0
podman exec zerotier zerotier-cli info
```

Local build without pushing: `PUSH=false ./image/build.sh` (installs the published apk).
