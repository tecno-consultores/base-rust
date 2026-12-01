#!/usr/bin/env bash
# Made by Sinfallas <sinfallas@gmail.com>
# Licence: GPL-2.0-only

set -euo pipefail

if [[ "$EUID" -eq 0 ]]; then
	printf '\033[0;31mERROR: NO debe ejecutarse como root.\033[0m\n' >&2
	exit 1
fi

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

readonly IMAGE_NAME="sinfallas/base-rust"
readonly BUILDER_NAME="container-builder"
readonly PLATFORMS="linux/arm64,linux/amd64"
readonly TRIVY_IMAGE="aquasec/trivy:0.76.2@sha256:8f6bb947dbc528902e11f2f5be52f7b519f6a39d5d148f41166f2040499768fb"
readonly TRIVY_DB_REPOS="public.ecr.aws/aquasecurity/trivy-db:2,ghcr.io/aquasecurity/trivy-db:2,mirror.gcr.io/aquasec/trivy-db:2"
readonly TRIVY_JAVA_DB_REPOS="public.ecr.aws/aquasecurity/trivy-java-db:1,ghcr.io/aquasecurity/trivy-java-db:1,mirror.gcr.io/aquasec/trivy-java-db:1"

LOCAL_ONLY=0
while [[ $# -gt 0 ]]; do
	case "$1" in
		--local)
			LOCAL_ONLY=1
			shift
			;;
		-h|--help)
			printf 'Uso: %s [--local]\n' "${BASH_SOURCE[0]}"
			printf '  --local  Compila y certifica localmente (smoke + Trivy) sin publicar multi-arch.\n'
			exit 0
			;;
		*)
			printf '\033[0;31mERROR: Opción desconocida: %s\033[0m\n' "$1" >&2
			exit 1
			;;
	esac
done
readonly LOCAL_ONLY

case "$(uname -m)" in
	x86_64|amd64)
		HOST_PLATFORM="linux/amd64"
		;;
	aarch64|arm64)
		HOST_PLATFORM="linux/arm64"
		;;
	*)
		printf '\033[0;31mERROR: Arquitectura de host no soportada: %s.\033[0m\n' "$(uname -m)" >&2
		exit 1
		;;
esac
readonly HOST_PLATFORM

ACTIVE_TEST_TAG=""
ACTIVE_TMP_DIR=""
CREATED_BUILDER=0

limpiar_recursos_temporales() {
	if [[ -n "$ACTIVE_TMP_DIR" && -d "$ACTIVE_TMP_DIR" ]]; then
		rm -rf "$ACTIVE_TMP_DIR" >/dev/null 2>&1 || true
	fi
	if [[ -n "$ACTIVE_TEST_TAG" ]]; then
		docker image rm -f "$ACTIVE_TEST_TAG" >/dev/null 2>&1 || true
	fi
	if [[ "$CREATED_BUILDER" -eq 1 ]]; then
		docker buildx rm -f "$BUILDER_NAME" >/dev/null 2>&1 || true
		CREATED_BUILDER=0
	fi
}

trap limpiar_recursos_temporales EXIT

if ! docker info >/dev/null 2>&1; then
	printf '\033[0;31mERROR: El demonio de Docker no está disponible o el usuario no tiene permisos.\033[0m\n' >&2
	exit 1
fi

if [[ ! -f "${SCRIPT_DIR}/example/Cargo.toml" || ! -f "${SCRIPT_DIR}/example/Cargo.lock" ]]; then
	printf '\033[0;31mERROR: Faltan artefactos example/Cargo.toml o example/Cargo.lock en %s.\033[0m\n' "$SCRIPT_DIR" >&2
	exit 1
fi

if [[ -t 1 ]]; then
	clear || true
fi

CURRENT_DATE="$(date -u +'%Y-%m-%dT%H:%M:%SZ')"
readonly CURRENT_DATE

validar_imagen() {
	local test_tag="$1"
	local host_uid
	local host_gid
	local tmp_dir
	host_uid="$(id -u)"
	host_gid="$(id -g)"

	tmp_dir="$(mktemp -d)"
	ACTIVE_TMP_DIR="$tmp_dir"
	mkdir -p "${tmp_dir}/work" "${tmp_dir}/cargo"
	cp -a "${SCRIPT_DIR}/example/." "${tmp_dir}/work/"

	printf '\033[1;33m==> Validando %s en modo no-root, read-only y air-gapped...\033[0m\n' "$test_tag"
	docker run --rm --restart=no "$test_tag" bash -euo pipefail -c '
		[[ "$(id -u)" -eq 10001 ]]
		rustc --version
		cargo --version
		rustfmt --version
		cargo clippy --version
		cargo llvm-cov --version
		cargo mutants --version
		cargo deny --version
		cargo cyclonedx --version
		sqlx --version
		sccache --version
	'

	printf '\033[1;33m==> Warm-up Cargo (cargo fetch --locked) para example/...\033[0m\n'
	docker run --rm --restart=no \
		-u "${host_uid}:${host_gid}" \
		-e HOME=/tmp \
		-e CARGO_HOME=/cargo \
		-v "${tmp_dir}/work:/workspace" \
		-v "${tmp_dir}/cargo:/cargo" \
		-w /workspace \
		"$test_tag" \
		cargo fetch --locked

	printf '\033[1;33m==> Ejecutando ciclo offline/read-only sobre example/...\033[0m\n'
	cat <<-'EOF' > "${tmp_dir}/pr.diff"
	diff --git a/src/lib.rs b/src/lib.rs
	--- a/src/lib.rs
	+++ b/src/lib.rs
	@@ -1,5 +1,5 @@
	 /// Applies a bounded percentage discount to an integer amount.
	 pub fn apply_discount(amount: u32, percent: u32) -> Result<u32, &'static str> {
	+    if percent > 100 {
	         return Err("percent must be in 0..=100");
	     }
	EOF

	docker run --rm --restart=no \
		--network none \
		--read-only \
		--tmpfs /tmp:rw,exec,nosuid,nodev \
		-u "${host_uid}:${host_gid}" \
		-e HOME=/tmp \
		-e CARGO_HOME=/cargo \
		-e CARGO_TARGET_DIR=/tmp/target \
		-e SCCACHE_DIR=/tmp/sccache \
		-v "${tmp_dir}/work:/workspace" \
		-v "${tmp_dir}/pr.diff:/tmp/pr.diff:ro" \
		-v "${tmp_dir}/cargo:/cargo:ro" \
		-w /workspace \
		"$test_tag" \
		bash -euo pipefail -c '
			cargo fmt --all -- --check
			cargo clippy --frozen --offline --all-targets -- -D warnings -W clippy::cognitive_complexity
			cargo llvm-cov --frozen --offline --lcov --output-path /tmp/lcov.info
			[[ -s /tmp/lcov.info ]]
			grep -q "SF:" /tmp/lcov.info
			CARGO_TARGET_DIR=/tmp/mutants-target cargo mutants --in-diff /tmp/pr.diff --output /tmp/mutants-out -- --frozen --offline
			CARGO_INCREMENTAL=0 RUSTC_WRAPPER=sccache cargo test --frozen --offline
			sccache --show-stats >/dev/null
			cargo deny --offline check licenses bans sources
			cargo cyclonedx --format json --override-filename bom
			[[ -s bom.json ]]
			grep -q "CycloneDX" bom.json
		'

	rm -rf "$tmp_dir"
	ACTIVE_TMP_DIR=""

	printf '\033[1;33m==> Auditando %s con Trivy (HIGH/CRITICAL = 0)...\033[0m\n' "$test_tag"
	docker run --rm --restart=no \
		-v /var/run/docker.sock:/var/run/docker.sock:ro \
		-v qa11x_trivy_cache:/root/.cache/trivy \
		"$TRIVY_IMAGE" image \
		--db-repository "${TRIVY_DB_REPOS}" \
		--java-db-repository "${TRIVY_JAVA_DB_REPOS}" \
		--severity HIGH,CRITICAL \
		--ignore-unfixed \
		--exit-code 1 \
		"$test_tag"
}

construir_imagen() {
	local dockerfile="$1"
	shift
	local primary_tag="$1"
	local test_tag="${IMAGE_NAME}:validate-${primary_tag}"
	local tags=()
	local tag

	if [[ ! -f "$dockerfile" ]]; then
		printf '\033[0;31mERROR: No se encontró %s en %s.\033[0m\n' "$dockerfile" "$SCRIPT_DIR" >&2
		exit 1
	fi

	for tag in "$@"; do
		tags+=(-t "${IMAGE_NAME}:${tag}")
	done

	ACTIVE_TEST_TAG="$test_tag"
	printf '\033[1;34m==> [1/3] Compilando %s en local (%s) para validación...\033[0m\n' "$dockerfile" "$HOST_PLATFORM"
	if [[ "$LOCAL_ONLY" -eq 1 ]]; then
		DOCKER_BUILDKIT=1 docker build \
			--pull \
			--build-arg "BUILD_DATE=${CURRENT_DATE}" \
			-t "$test_tag" \
			-f "$dockerfile" \
			.
	else
		docker buildx build \
			--builder="$BUILDER_NAME" \
			--platform="$HOST_PLATFORM" \
			--pull \
			--build-arg "BUILD_DATE=${CURRENT_DATE}" \
			--load \
			-t "$test_tag" \
			-f "$dockerfile" \
			.
	fi

	printf '\033[1;34m==> [2/3] Ejecutando pruebas smoke y Trivy sobre %s...\033[0m\n' "$test_tag"
	validar_imagen "$test_tag"

	if [[ "$LOCAL_ONLY" -eq 1 ]]; then
		for tag in "$@"; do
			docker tag "$test_tag" "${IMAGE_NAME}:${tag}"
		done
		docker image rm -f "$test_tag" >/dev/null 2>&1 || true
		ACTIVE_TEST_TAG=""
		printf '\033[1;32m==> [3/3] Modo --local completado sin push. Tags locales: %s\033[0m\n' "$*"
		return 0
	fi

	docker image rm -f "$test_tag" >/dev/null 2>&1 || true
	ACTIVE_TEST_TAG=""

	printf '\033[1;34m==> [3/3] Publicando %s multi-arch (%s) con tags: %s...\033[0m\n' "$dockerfile" "$PLATFORMS" "$*"
	docker buildx build \
		--builder="$BUILDER_NAME" \
		--platform="$PLATFORMS" \
		--pull \
		--build-arg "BUILD_DATE=${CURRENT_DATE}" \
		--push \
		"${tags[@]}" \
		-f "$dockerfile" \
		.
}

if [[ "$LOCAL_ONLY" -eq 0 ]]; then
	if ! docker buildx ls 2>/dev/null | grep -q 'linux/arm64'; then
		docker run --privileged --rm tonistiigi/binfmt --install all >/dev/null 2>&1 || true
	fi
	docker buildx rm -f "$BUILDER_NAME" >/dev/null 2>&1 || true
	docker buildx create --name "$BUILDER_NAME" --driver docker-container --bootstrap --use
	CREATED_BUILDER=1
fi

construir_imagen Dockerfile-stable stable latest

limpiar_recursos_temporales
if [[ "$LOCAL_ONLY" -eq 0 ]]; then
	docker builder prune -af
	docker buildx prune -af
fi

printf '\033[1;32mfinalizado...\033[0m\n'
