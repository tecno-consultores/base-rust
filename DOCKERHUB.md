# sinfallas/base-rust

[![Docker Pulls](https://img.shields.io/docker/pulls/sinfallas/base-rust?style=flat&logo=docker&color=blue)](https://hub.docker.com/r/sinfallas/base-rust)
[![Multi-Arch](https://img.shields.io/badge/Arch-linux%2Famd64%20%7C%20linux%2Farm64-informational)](https://hub.docker.com/r/sinfallas/base-rust)
[![Non-Root](https://img.shields.io/badge/User-10001%3A10001%20non--root-brightgreen)](https://hub.docker.com/r/sinfallas/base-rust)
[![License: GPL-2.0-only](https://img.shields.io/badge/License-GPL--2.0--only-blue.svg)](https://github.com/tecno-consultores/base-rust/blob/main/LICENSE)
[![Docs](https://img.shields.io/badge/Docs-EN%20%7C%20ES-0db7ed)](https://docs-11x.tecnoconsultores.net/qa-11x/docker-images/)

A ready-to-use, non-root, multi-architecture **Rust** container image (`rust:1-slim-trixie`) preloaded with **`rustfmt`**, **`clippy`**, **`cargo-llvm-cov`**, **`cargo-mutants`**, **`cargo-deny`**, **`cargo-cyclonedx`**, **`sqlx-cli`** (PostgreSQL + rustls), and **`sccache`** — so you can build, lint, test, and audit Rust crates without installing `rustup` or LLVM tools on your host.

**Works 100% standalone** in any local project or CI/CD pipeline. It is also used as an official execution image by the [QA-11X](https://docs-11x.tecnoconsultores.net/qa-11x/) ecosystem, though **no QA-11X setup is required**.

---

## Quick Start (Standalone Usage)

### 1. Format, lint with Clippy, and run tests

```bash
docker run --rm \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -e CARGO_HOME=/cargo \
  -e CARGO_TARGET_DIR=/tmp/target \
  -v "$(pwd):/workspace" \
  -v "${HOME}/.cache/cargo:/cargo" \
  -w /workspace \
  sinfallas/base-rust:stable \
  bash -euo pipefail -c "cargo fmt --all -- --check && cargo clippy --all-targets -- -D warnings && cargo test"
```

### 2. Optional: Air-gapped offline coverage with `cargo-llvm-cov` (`--network none`)

After fetching crates once (`cargo fetch --locked`), run fully offline with a read-only root filesystem:

```bash
docker run --rm --restart=no --network none --read-only \
  --cap-drop=ALL --security-opt=no-new-privileges:true \
  --tmpfs /tmp:rw,exec,nosuid,nodev \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -e CARGO_HOME=/cargo \
  -e CARGO_TARGET_DIR=/tmp/target \
  -v "$(pwd):/workspace" \
  -v "${HOME}/.cache/cargo:/cargo:ro" \
  -w /workspace \
  sinfallas/base-rust:stable \
  cargo llvm-cov --frozen --offline --all-features --workspace --lcov --output-path lcov.info
```

---

## Supported Tags & Architectures

| Tag | Rust Toolchain / Base OS | Architectures | Channel |
| :--- | :--- | :--- | :--- |
| `latest`, `stable` | Rust `stable` (`rust:1-slim-trixie`) | `linux/amd64`, `linux/arm64` | Active stable toolchain + QA binaries |

---

## What's Included

- **Toolchain & Formatting:** `rustc`, `cargo`, `rustup` (`stable`), `rustfmt`, `clippy`, `llvm-tools-preview`.
- **Coverage & Mutation Testing:** `cargo-llvm-cov` (LCOV / source-based coverage), `cargo-mutants` (supports `--in-diff` incremental mutation).
- **Supply Chain, DB & Caching:** `cargo-deny` (licenses/advisories/bans), `cargo-cyclonedx` (SBOM), `sqlx-cli` (PostgreSQL + rustls), `sccache`.
- **Container Defaults:** `USER 10001:10001` (`appuser`), `WORKDIR /workspace`, `HOME=/tmp`, `RUSTUP_HOME=/usr/local/rustup`, prebuilt QA binaries in `/usr/local/bin` (not shadowed when mounting a custom `CARGO_HOME=/cargo`).

---

## Documentation, Source & Support

- **Full Standalone Guide, CI/CD & Mutation Recipes:** [English](https://docs-11x.tecnoconsultores.net/qa-11x/docker-images/) · [Español](https://docs-11x.tecnoconsultores.net/es/qa-11x/docker-images/)
- **Docker Troubleshooting (UID/GID, caches & read-only tips):** [docs-11x.tecnoconsultores.net/qa-11x/docker-troubleshooting/](https://docs-11x.tecnoconsultores.net/qa-11x/docker-troubleshooting/)
- **Source Code, Dockerfile & Local Build Guide:** [github.com/tecno-consultores/base-rust](https://github.com/tecno-consultores/base-rust)
- **License:** [GPL-2.0-only](https://github.com/tecno-consultores/base-rust/blob/main/LICENSE) — Copyright (C) 2026 Jesus Palencia (Tecno Consultores)
