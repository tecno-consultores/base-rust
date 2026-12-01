# sinfallas/base-rust

**Non-Root Ephemeral Rust QA & DevSecOps Docker Image for [`QA-11X`](https://github.com/tecno-consultores/qa-11x) (`Rule Zero` Compliant).**

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Docker Pulls](https://img.shields.io/docker/pulls/sinfallas/base-rust)](https://hub.docker.com/r/sinfallas/base-rust)
[![Rule Zero: Ephemeral Docker](https://img.shields.io/badge/Rule%20Zero-Non--Root%20%7C%20Offline--Ready-0db7ed)](https://github.com/tecno-consultores/qa-11x)
[![Multi-Arch](https://img.shields.io/badge/Arch-linux%2Famd64%20%7C%20linux%2Farm64-informational)](#supported-tags--architectures)
[![Trivy Scan](https://img.shields.io/badge/Trivy-HIGH%2FCRITICAL%20%3D%200-brightgreen)](#security--rule-zero-guarantees)

`sinfallas/base-rust` is the official zero-host-contamination Rust execution environment for the **QA-11X** standard. It packages the Rust toolchain alongside strict static analysis, LCOV code coverage, incremental mutation testing, supply-chain auditing, CycloneDX SBOM generation, and compilation caching—engineered to run deterministically under arbitrary non-root UIDs (`-u "$(id -u):$(id -g)"`) and air-gapped networks (`--network none`).

---

## 📦 Pre-Baked Tooling Matrix

| Layer (QA-11X Pyramid) | Tool / Component | Purpose in `FULL_11X` / `standard` |
| :--- | :--- | :--- |
| **Toolchain & Compiler** | `rustup` (`stable`), `cargo`, `rustc`, `llvm-tools` | Core compilation, inline `#[cfg(test)]` & integration test execution |
| **L1–L2: Formatting & SAST** | `rustfmt`, `clippy` | Strict formatting (`--check`), cognitive complexity (`clippy::cognitive_complexity`), and `unsafe` block auditing (`-D warnings`) |
| **L3: Coverage (`>= 95%`)** | `cargo-llvm-cov` | Deterministic source-based coverage exporting directly to `lcov.info` |
| **L4: DB Parity (Optional)** | `sqlx-cli` | Offline query verification (`cargo sqlx prepare --check`) & PostgreSQL 17 migration parity |
| **L5: SCA & Supply Chain** | `cargo-deny`, `cargo-cyclonedx` | License/advisory/ban enforcement and CycloneDX SBOM generation |
| **L8: Mutation (`MSI >= 80%`)** | `cargo-mutants` | Incremental AST/diff-aware mutation testing (`--in-diff`) |
| **Build Acceleration** | `sccache` | Compiler caching optimized for ephemeral container runs and CI anti-freeze budgets |

---

## 🏷️ Supported Tags & Architectures

Built for **`linux/amd64`** and **`linux/arm64`** with continuous vulnerability gating (`Trivy HIGH/CRITICAL = 0`):

* `sinfallas/base-rust:stable` / `sinfallas/base-rust:latest` — Latest stable Rust toolchain + full QA-11X binary suite.
* `sinfallas/base-rust:1.XX` — Pinned minor Rust releases for reproducible enterprise pipelines.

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
docker run --rm --restart=no --network none \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -e CARGO_HOME=/cargo \
  -e CARGO_TARGET_DIR=/tmp/target \
  -v "$(pwd):/workspace" \
  -v "${HOME}/.cache/qa-11x-cargo:/cargo:ro" \
  -w /workspace \
  sinfallas/base-rust:stable \
  sh -c "cargo fmt --all -- --check && cargo clippy --frozen --offline --all-targets -- -D warnings -W clippy::cognitive_complexity"
```

### 3. Unit Tests & LCOV Coverage (`>= 95%` Gate)

```bash
docker run --rm --restart=no --network none \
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

docker run --rm --restart=no --network none \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -e CARGO_HOME=/cargo \
  -e CARGO_TARGET_DIR=/tmp/target \
  -v "$(pwd):/workspace" \
  -v "/tmp/pr.diff:/tmp/pr.diff:ro" \
  -v "${HOME}/.cache/qa-11x-cargo:/cargo:ro" \
  -w /workspace \
  sinfallas/base-rust:stable \
  cargo mutants --in-diff /tmp/pr.diff -- --frozen --offline
```

### 5. Supply-Chain Audit & CycloneDX SBOM

```bash
docker run --rm --restart=no --network none \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -e CARGO_HOME=/cargo \
  -v "$(pwd):/workspace" \
  -v "${HOME}/.cache/qa-11x-cargo:/cargo:ro" \
  -w /workspace \
  sinfallas/base-rust:stable \
  sh -c "cargo deny --offline check && cargo cyclonedx --format json --override-filename bom.json"
```

---

## 🔧 Critical Environment Variables for Offline & Non-Root Mode

To guarantee smooth execution under `-u "$(id -u):$(id -g)"` with `--network none` and read-only caches, the image standardizes the following paths:

| Variable | Recommended Value | Rationale |
| :--- | :--- | :--- |
| `HOME` | `/tmp` | Prevents permission errors for tools writing dotfile metadata under arbitrary host UIDs. |
| `CARGO_HOME` | `/cargo` | Decouples registry/crate cache from `$HOME` so pre-fetched crates can be mounted `:ro` during `--network none` runs. |
| `CARGO_TARGET_DIR` | `/tmp/target` *(or named volume)* | Keeps heavy Rust build artifacts out of the host repository tree and avoids root-owned `target/` pollution. |
| `SCCACHE_DIR` | `/tmp/sccache` *(or mounted cache)* | Accelerates repeated workspace builds while respecting workstation anti-freeze constraints (`QA_MAX_CONCURRENT_CONTAINERS=1`). |

---

## 🛡️ Security & Rule Zero Guarantees

* **Zero Host Pollution:** No local `rustup`, `llvm`, or C linker toolchain required on developer workstations or CI runners.
* **Non-Root by Design:** World-readable toolchain permissions under `/usr/local/rustup` and `/usr/local/cargo` allow seamless execution with any unprivileged UID/GID.
* **Anti-Evasion Ready:** Compatible with QA-11X differential coverage gates blocking `#[coverage(off)]` and unjustified `unsafe` blocks.
* **Zero High/Critical CVEs:** Continuously scanned with Aqua Trivy (`HIGH,CRITICAL = 0` blocking gate before image publication).

---

## 🛠️ Local Build & Trivy Certification

```bash
# Build local target
docker build -t sinfallas/base-rust:stable .

# Certify zero HIGH/CRITICAL vulnerabilities (Rule Zero gate)
docker run --rm \
  -v /var/run/docker.sock:/var/run/docker.sock \
  aquasec/trivy:0.76.2 image \
  --severity HIGH,CRITICAL \
  --exit-code 1 \
  sinfallas/base-rust:stable
```

---

## 📄 Author, Copyright & License

* **Author:** Jesus Palencia (`<sinfallas@gmail.com>`)
* **Copyright:** `Copyright (C) 2026 Jesus Palencia <sinfallas@gmail.com> (Creado en Tecno Consultores)`
* **License:** Distributed under the [MIT License](LICENSE).
