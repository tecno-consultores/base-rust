# sinfallas/base-rust

**Non-Root Ephemeral Rust QA & DevSecOps Docker Image for [`QA-11X`](https://github.com/tecno-consultores/qa-11x) (`Rule Zero` Compliant).**

[![License: GPL v2](https://img.shields.io/badge/License-GPL--2.0--only-blue.svg)](https://github.com/tecno-consultores/base-rust/blob/main/LICENSE)
[![Docker Pulls](https://img.shields.io/docker/pulls/sinfallas/base-rust)](https://hub.docker.com/r/sinfallas/base-rust)
[![Rule Zero: Ephemeral Docker](https://img.shields.io/badge/Rule%20Zero-Non--Root%20%7C%20Offline--Ready-0db7ed)](https://github.com/tecno-consultores/qa-11x)
[![Multi-Arch](https://img.shields.io/badge/Arch-linux%2Famd64%20%7C%20linux%2Farm64-informational)](https://hub.docker.com/r/sinfallas/base-rust)
[![Trivy Scan](https://img.shields.io/badge/Trivy-HIGH%2FCRITICAL%20%3D%200-brightgreen)](https://github.com/tecno-consultores/base-rust)

`sinfallas/base-rust` is the official zero-host-contamination Rust execution environment for the **QA-11X** standard. It packages the Rust stable toolchain (`rust:1-slim-trixie`) alongside strict static analysis, LCOV code coverage, incremental mutation testing, supply-chain auditing, CycloneDX SBOM generation, PostgreSQL (`rustls`) SQLx CLI, and compilation caching—engineered to run deterministically under arbitrary non-root UIDs (`-u "$(id -u):$(id -g)"`) and air-gapped networks (`--network none --read-only`).

---

## 📦 Pre-Baked Tooling Matrix

| Layer (QA-11X Pyramid) | Tool / Component | Purpose in `FULL_11X` / `standard` |
| :--- | :--- | :--- |
| **Toolchain & Compiler** | `rustup` (`stable`), `cargo`, `rustc`, `llvm-tools-preview` | Core compilation, inline `#[cfg(test)]` & integration test execution |
| **L1–L2: Formatting & SAST** | `rustfmt`, `clippy` | Strict formatting (`--check`), cognitive complexity (`clippy::cognitive_complexity`), and `unsafe` block auditing (`-D warnings`) |
| **L3: Coverage (`>= 95%`)** | `cargo-llvm-cov` (`/usr/local/bin`) | Deterministic source-based coverage exporting directly to `lcov.info` |
| **L4: DB Parity (Optional)** | `sqlx-cli` (`postgres` + `rustls`, `/usr/local/bin`) | Offline query verification (`cargo sqlx prepare --check`) & PostgreSQL 17 migration parity |
| **L5: SCA & Supply Chain** | `cargo-deny`, `cargo-cyclonedx` (`/usr/local/bin`) | License/advisory/ban enforcement and CycloneDX SBOM generation |
| **L8: Mutation (`MSI >= 80%`)** | `cargo-mutants` (`/usr/local/bin`) | Incremental AST/diff-aware mutation testing (`--in-diff`) |
| **Build Acceleration** | `sccache` (`/usr/local/bin`) | Compiler caching optimized for ephemeral container runs and CI anti-freeze budgets |

---

## 🏷️ Supported Tags & Architectures

Built for **`linux/amd64`** and **`linux/arm64`** with continuous vulnerability gating (`Trivy HIGH/CRITICAL = 0`) using `Dockerfile-stable` orchestrated by `docker-bake.hcl`:

| Tag | Rust Toolchain / Base OS | Architectures | Notes / Channel |
| :--- | :--- | :--- | :--- |
| `latest`, `stable` | Rust `stable` (`rust:1-slim-trixie`) | `linux/amd64`, `linux/arm64` | Active stable toolchain + full QA-11X binary suite in `/usr/local/bin` |

---

## ⚡ Quickstart (`Rule Zero` Ephemeral Execution)

Nothing is installed on your workstation. Mount your workspace, map your host UID/GID so build artifacts never pollute permissions, and run hermetically:

### 1. Pre-Fetch Dependencies (Online Warm-Up)

Populate a local or volume-backed Cargo cache once before switching to `--network none`:

```bash
docker run --rm --restart=no \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -e CARGO_HOME=/cargo \
  -v "$(pwd):/workspace" \
  -v "${HOME}/.cache/qa-11x-cargo:/cargo" \
  -w /workspace \
  sinfallas/base-rust:stable \
  cargo fetch --locked
```

### 2. Air-Gapped Lint, Strict Clippy & Formatting (`--network none`)

```bash
docker run --rm --restart=no --network none --read-only \
  --tmpfs /tmp:rw,exec,nosuid,nodev \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -e CARGO_HOME=/cargo \
  -e CARGO_TARGET_DIR=/tmp/target \
  -v "$(pwd):/workspace:ro" \
  -v "${HOME}/.cache/qa-11x-cargo:/cargo:ro" \
  -w /workspace \
  sinfallas/base-rust:stable \
  sh -c "cargo fmt --all -- --check && cargo clippy --frozen --offline --all-targets -- -D warnings -W clippy::cognitive_complexity"
```

### 3. Unit Tests & LCOV Coverage (`>= 95%` Gate)

```bash
docker run --rm --restart=no --network none --read-only \
  --tmpfs /tmp:rw,exec,nosuid,nodev \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -e CARGO_HOME=/cargo \
  -e CARGO_TARGET_DIR=/tmp/target \
  -v "$(pwd):/workspace" \
  -v "${HOME}/.cache/qa-11x-cargo:/cargo:ro" \
  -w /workspace \
  sinfallas/base-rust:stable \
  cargo llvm-cov --frozen --offline --all-features --workspace --lcov --output-path lcov.info
```

### 4. Incremental Mutation Testing (`--in-diff`)

Avoid CI timeouts on compiled crates by scoping mutations strictly to your PR blast radius:

```bash
git diff origin/main...HEAD > /tmp/pr.diff

docker run --rm --restart=no --network none --read-only \
  --tmpfs /tmp:rw,exec,nosuid,nodev \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -e CARGO_HOME=/cargo \
  -e CARGO_TARGET_DIR=/tmp/mutants-target \
  -v "$(pwd):/workspace" \
  -v "/tmp/pr.diff:/tmp/pr.diff:ro" \
  -v "${HOME}/.cache/qa-11x-cargo:/cargo:ro" \
  -w /workspace \
  sinfallas/base-rust:stable \
  cargo mutants --in-diff /tmp/pr.diff --output /tmp/mutants-out -- --frozen --offline
```

### 5. Supply-Chain Audit & CycloneDX SBOM

```bash
docker run --rm --restart=no --network none --read-only \
  --tmpfs /tmp:rw,exec,nosuid,nodev \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -e CARGO_HOME=/cargo \
  -v "$(pwd):/workspace" \
  -v "${HOME}/.cache/qa-11x-cargo:/cargo:ro" \
  -w /workspace \
  sinfallas/base-rust:stable \
  sh -c "cargo deny --offline check licenses bans sources && cargo cyclonedx --format json --override-filename bom"
```

---

## 🔧 Critical Environment Variables for Offline & Non-Root Mode

To guarantee smooth execution under `-u "$(id -u):$(id -g)"` with `--network none --read-only` and read-only caches, the image standardizes the following paths:

| Variable | Recommended Value | Rationale |
| :--- | :--- | :--- |
| `HOME` | `/tmp` | Prevents permission errors for tools writing dotfile metadata under arbitrary host UIDs. |
| `RUSTUP_HOME` | `/usr/local/rustup` | Keeps the system Rust toolchain readable across arbitrary host UIDs. |
| `CARGO_HOME` | `/cargo` | Decouples registry/crate cache from `$HOME` so pre-fetched crates can be mounted `:ro` during `--network none` runs without hiding `/usr/local/bin` QA tools. |
| `CARGO_TARGET_DIR` | `/tmp/target` *(or named volume)* | Keeps heavy Rust build artifacts out of the host repository tree and avoids root-owned `target/` pollution. |
| `SCCACHE_DIR` | `/tmp/sccache` *(or mounted cache)* | Accelerates repeated workspace builds while respecting workstation anti-freeze constraints (`QA_MAX_CONCURRENT_CONTAINERS=1`). |

---

## 🛡️ Security & Rule Zero Guarantees

* **Zero Host Pollution:** No local `rustup`, `llvm`, or C linker toolchain required on developer workstations or CI runners.
* **Non-Root by Design:** Default `UID 10001:10001` (`appuser`) and world-readable `/usr/local/rustup`, `/usr/local/cargo`, and `/usr/local/bin` allow seamless execution with any unprivileged UID/GID.
* **Anti-Evasion Ready:** Compatible with QA-11X differential coverage gates blocking `#[coverage(off)]` and unjustified `unsafe` blocks.
* **Zero High/Critical CVEs:** Continuously scanned with Aqua Trivy (`0.76.2`, `HIGH,CRITICAL = 0` blocking gate before image publication).

---

## 🛠️ Local Build, `docker-bake.hcl` & Trivy Certification

The embedded `example/` crate includes a real pinned dependency (`itoa`), validating `cargo fetch --locked`, read-only `/cargo:ro`, `cargo-llvm-cov`, `cargo-mutants`, `sccache` (`Compile requests > 0`), `cargo deny`, `cargo cyclonedx`, and a negative `clippy -- -D warnings` fixture:

```bash
# Preview resolved Bake plan and audit Dockerfile-stable IaC
./build.sh --print
./build.sh --check

# Build, run offline/read-only positive + negative validation and Trivy gate locally without pushing
./build.sh --local

# Verify linux/arm64 execution explicitly
./build.sh --arm64-check

# Certify zero HIGH/CRITICAL vulnerabilities (Rule Zero gate)
docker run --rm --restart=no \
  -v /var/run/docker.sock:/var/run/docker.sock:ro \
  -v qa11x_trivy_cache:/root/.cache/trivy \
  aquasec/trivy:0.76.2@sha256:8f6bb947dbc528902e11f2f5be52f7b519f6a39d5d148f41166f2040499768fb image \
  --severity HIGH,CRITICAL \
  --ignore-unfixed \
  --exit-code 1 \
  sinfallas/base-rust:stable
```

---

## 📄 Source Code, Author, Copyright & License

* **GitHub Repository:** [https://github.com/tecno-consultores/base-rust](https://github.com/tecno-consultores/base-rust)
* **Docker Hub:** [https://hub.docker.com/r/sinfallas/base-rust](https://hub.docker.com/r/sinfallas/base-rust)
* **Author:** Jesus Palencia (`<sinfallas@gmail.com>`)
* **Copyright:** `Copyright (C) 2026 Jesus Palencia <sinfallas@gmail.com> (Creado en Tecno Consultores)`
* **License:** Distributed under the [GNU General Public License v2.0 only (`GPL-2.0-only`)](https://github.com/tecno-consultores/base-rust/blob/main/LICENSE).
