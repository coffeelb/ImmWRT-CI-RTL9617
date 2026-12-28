#!/bin/sh
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 coffeelb

# Wrapper around daeuniverse/openwrt-packages honk/build.sh to reuse a verified
# prebuilt honk-core binary when the CI Honk binary cache hits, or build via
# upstream build.sh and populate the cache on a miss.
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
HONK_SRC="${HONK_SRC:?HONK_SRC is not set}"
HONK_GIT_TAG="${HONK_GIT_TAG:?HONK_GIT_TAG is not set}"
CACHE_BIN="${HONK_BIN_CACHE:-}"
EXPECT_DOONA="${HONK_EXPECT_DOONA:-1}"

verify_honk_binary() {
	binary="$1"

	if [ ! -s "${binary}" ]; then
		echo "honk: ${binary} is missing or empty" >&2
		return 1
	fi

	if ! grep -aq "${HONK_GIT_TAG}" "${binary}"; then
		echo "honk: ${binary} does not embed the expected version ${HONK_GIT_TAG}" >&2
		return 1
	fi
	echo "honk: ${binary} embeds version ${HONK_GIT_TAG}"

	if [ "${EXPECT_DOONA}" = "1" ]; then
		if ! grep -aq 'index.html' "${binary}"; then
			echo "honk: ${binary} does not contain the embedded doona UI" >&2
			return 1
		fi
		echo "honk: ${binary} contains the embedded doona UI"
	fi

	if readelf -l "${binary}" | grep -q 'program interpreter'; then
		interpreter="$(readelf -l "${binary}" \
			| sed -n 's/.*program interpreter: *\([^]]*\)\].*/\1/p' | head -n1)"
		echo "honk: dynamic loader ${interpreter}"
		case "${interpreter}" in
			/lib/ld-musl-*) ;;
			*)
				echo "honk: ${interpreter} is not the OpenWrt musl loader" >&2
				return 1
				;;
		esac
	fi

	if readelf -d "${binary}" | grep -q NEEDED; then
		readelf -d "${binary}" | grep NEEDED
		if readelf -d "${binary}" | grep -q 'libsystemd'; then
			echo "honk: honk-core links against libsystemd, which OpenWrt does not have" >&2
			return 1
		fi
		unexpected="$(readelf -d "${binary}" | grep NEEDED \
			| grep -Ev 'libc\.so|libgcc_s\.so|libstdc\+\+\.so' || true)"
		if [ -n "${unexpected}" ]; then
			echo "honk: honk-core needs libraries besides libc and the C++ runtime:" >&2
			echo "${unexpected}" >&2
			return 1
		fi
		echo "honk: only libc, the C++ runtime and the compiler runtime are needed"
	else
		echo "honk: honk-core is statically linked"
	fi
}

if [ -n "${CACHE_BIN}" ] && [ -s "${CACHE_BIN}" ]; then
	echo "honk: reusing cached prebuilt binary ${CACHE_BIN}"
	verify_honk_binary "${CACHE_BIN}"
	cp "${CACHE_BIN}" "${HONK_SRC}/honk-core"
	chmod +x "${HONK_SRC}/honk-core"
	exit 0
fi

sh "${SCRIPT_DIR}/build.sh"

if [ -n "${CACHE_BIN}" ] && [ -s "${HONK_SRC}/honk-core" ]; then
	mkdir -p "$(dirname -- "${CACHE_BIN}")"
	cp "${HONK_SRC}/honk-core" "${CACHE_BIN}.tmp"
	mv -f "${CACHE_BIN}.tmp" "${CACHE_BIN}"
	echo "honk: saved prebuilt binary to ${CACHE_BIN}"
fi
