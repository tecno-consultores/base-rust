# Changelog

All notable changes to `sinfallas/base-rust` are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.1.0] - 2026-12-31

### Added
- Added standalone Docker Hub overview (`DOCKERHUB.md`).

### Security
- Rebuilt multi-architecture `stable` / `latest` image with updated Debian Trixie security packages (`linux-libc-dev >= 6.12.123-1`, resolving 48 `HIGH`/`CRITICAL` kernel header CVEs).

### Changed
- Bumped `sccache` `0.21.0` → `0.23.0` with verified `amd64`/`arm64` SHA-256 checksums in `Dockerfile-stable`.

## [2026-12-18]

### Changed
- Bumped `cargo-llvm-cov` `0.9.2` → `0.9.4`, `cargo-deny` `0.22.2` → `0.22.3`, and `sccache` `0.20.1` → `0.21.0` with verified `amd64`/`arm64` SHA-256 checksums in `Dockerfile-stable`.
- Restored executable mode (`+x`) on `build.sh`.
- Migrated legacy `changelog` to Keep a Changelog format (`CHANGELOG.md`).

## [2026-12-02]

### Added
- Added `docker-bake.hcl`, locked `itoa` crate fixture in `example/`, `sccache` + negative `clippy -- -D warnings` validation, `linux/arm64` validation, and dual README documentation.

## [2026-12-01]

### Added
- Initial hardened non-root (`10001:10001`) Rust `stable` (`rust:1-slim-trixie`) QA-11X v3.0 image with `rustfmt`, `clippy`, `llvm-tools-preview`, SHA-256 verified multi-arch binaries (`cargo-llvm-cov`, `cargo-mutants`, `cargo-deny`, `cargo-cyclonedx`, `sccache`), and `sqlx-cli` (`postgres` + `rustls`).
- Added `build.sh` with `--local` mode, offline read-only validation over `example/`, and Trivy `0.76.2` (`HIGH,CRITICAL = 0`) gate.
