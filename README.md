# ARQOP Quark image

[![Image build](https://github.com/arqop/docker-quark/actions/workflows/publish.yml/badge.svg)](https://github.com/arqop/docker-quark/actions/workflows/publish.yml)

This repository builds Quark Core `v0.10.8.0` for `linux/amd64` from the existing source fork [`arqop/quark`](https://github.com/arqop/quark), pinned to commit `b3dc5f2f37732b49b581572a041931df1484e329`. The codeload archive SHA-256 is `8d2afd89105be860ecc75ecc77fbeb19fee20c3520d106c5b89c3a859149c50b`.

The Dockerfile uses the pinned Ubuntu 18.04 build and runtime base, with the existing GCC linker and `chainparams.cpp` compatibility edits. It checks both executables' runtime links and version, and runs `quarkd` as UID/GID 10001 with a real `/home/quarkcoin`. Image materials use MIT; the source `COPYING` notice is retained in `/usr/share/doc/quark/`.

## Compose

`compose.yaml` publishes only P2P TCP 14821. RPC TCP 8372 remains private. For a fresh node, create `quark-data/quarkcoin.conf` from the example and replace its RPC credential placeholders. Then set the intended `generate` and `genproclimit` options explicitly before startup.

```sh
mkdir -p quark-data
cp quarkcoin.conf.example quark-data/quarkcoin.conf
chmod 600 quark-data/quarkcoin.conf
chown -R 10001:10001 quark-data
docker compose up -d
```

For migrations, preserve the existing config, wallet and full datadir. In particular, check CPU mining settings before starting the new container. The Elias node's existing wallet and 12-thread mining configuration are part of its current behavior. The published image is `ghcr.io/arqop/quark:v0.10.8.0`.


The Elias deployment variant v0.10.8.0-arqop1-pos uses Quark’s existing wallet staking worker alongside the configured PoW miner. The daemon starts that worker automatically; staking needs an available wallet and UTXOs that meet Quark mainnet stake age.
