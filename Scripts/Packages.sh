#!/bin/bash
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 VIKINGYFY
# Modified by coffeelb

#安装和更新软件包
UPDATE_PACKAGE() {
	local PKG_NAME=$1
	local PKG_REPO=$2
	local PKG_BRANCH=$3
	local PKG_SPECIAL=$4
	local PKG_LIST=("$PKG_NAME" $5)  # 第5个参数为自定义名称列表
	local REPO_NAME=${PKG_REPO#*/}
	local REPO_PATH="./package/$REPO_NAME"

	echo " "

	# 删除本地可能存在的不同名称的软件包
	for NAME in "${PKG_LIST[@]}"; do
		# 查找匹配的目录
		echo "Search directory: $NAME"
		local FOUND_DIRS=$(find ./feeds/luci/ ./feeds/packages/ -maxdepth 3 -type d -iname "*$NAME*" 2>/dev/null)

		# 删除找到的目录
		if [ -n "$FOUND_DIRS" ]; then
			while read -r DIR; do
				rm -rf "$DIR"
				echo "Delete directory: $DIR"
			done <<< "$FOUND_DIRS"
		else
			echo "Not found directory: $NAME"
		fi
	done

	# 克隆 GitHub 仓库
	git clone --depth=1 --single-branch --branch $PKG_BRANCH "https://github.com/$PKG_REPO.git" $REPO_PATH

	# 处理克隆的仓库
	if [[ "$PKG_SPECIAL" == "pkg" ]]; then
		find $REPO_PATH/*/ -maxdepth 3 -type d -iname "*$PKG_NAME*" -prune -exec cp -rf {} ./package \;
		rm -rf $REPO_PATH
	fi
}

# 调用示例
# UPDATE_PACKAGE "OpenAppFilter" "destan19/OpenAppFilter" "master" "" "custom_name1 custom_name2"
# UPDATE_PACKAGE "open-app-filter" "destan19/OpenAppFilter" "master" "" "luci-app-appfilter oaf" 这样会把原有的open-app-filter，luci-app-appfilter，oaf相关组件删除，不会出现coremark错误。

# UPDATE_PACKAGE "包名" "项目地址" "项目分支" "pkg，可选，从大杂烩中单独提取包名插件"
# 仅保留当前配置启用及自维护仓库；其余按需临时添加
UPDATE_PACKAGE "luci-app-wolultra" "VIKINGYFY/packages" "main" "pkg"
UPDATE_PACKAGE "coffeelb-packages" "coffeelb/packages" "main" "" "miniupnpd luci-app-upnp"
UPDATE_PACKAGE "singgate" "coffeelb/singgate" "main" "" "luci-app-singgate sing-box"
UPDATE_PACKAGE "mimogate" "coffeelb/mimogate" "main" "" "luci-app-mimogate mihomo-meta"
UPDATE_PACKAGE "fastwg" "coffeelb/luci-app-fastwg" "main"
UPDATE_PACKAGE "fastovpn" "coffeelb/luci-app-fastovpn" "main"
UPDATE_PACKAGE "cddns" "coffeelb/luci-app-cddns" "main"

#更新软件包版本
UPDATE_VERSION() {
	local PKG_NAME=$1
	local PKG_MARK=${2:-false}
	local PKG_FILES=$(find ./package/ ./feeds/packages/ -maxdepth 3 -type f -wholename "*/$PKG_NAME/Makefile")

	if [ -z "$PKG_FILES" ]; then
		echo "$PKG_NAME not found!"
		return
	fi

	echo -e "\n$PKG_NAME version update has started!"

	for PKG_FILE in $PKG_FILES; do
		local PKG_REPO=$(grep -Po "PKG_SOURCE_URL:=https://.*github.com/\K[^/]+/[^/]+(?=.*)" $PKG_FILE)
		local PKG_TAG=$(curl -sL "https://api.github.com/repos/$PKG_REPO/releases" | jq -r "map(select(.prerelease == $PKG_MARK)) | first | .tag_name")

		local OLD_VER=$(grep -Po "PKG_VERSION:=\K.*" "$PKG_FILE")
		local OLD_URL=$(grep -Po "PKG_SOURCE_URL:=\K.*" "$PKG_FILE")
		local OLD_FILE=$(grep -Po "PKG_SOURCE:=\K.*" "$PKG_FILE")
		local OLD_HASH=$(grep -Po "PKG_HASH:=\K.*" "$PKG_FILE")

		local PKG_URL=$([[ "$OLD_URL" == *"releases"* ]] && echo "${OLD_URL%/}/$OLD_FILE" || echo "${OLD_URL%/}")

		local NEW_VER=$(echo $PKG_TAG | sed -E 's/[^0-9]+/\./g; s/^\.|\.$//g')
		local NEW_URL=$(echo $PKG_URL | sed "s/\$(PKG_VERSION)/$NEW_VER/g; s/\$(PKG_NAME)/$PKG_NAME/g")
		local NEW_HASH=$(curl -sL "$NEW_URL" | sha256sum | cut -d ' ' -f 1)

		echo "old version: $OLD_VER $OLD_HASH"
		echo "new version: $NEW_VER $NEW_HASH"

		if [[ "$NEW_VER" =~ ^[0-9].* ]] && dpkg --compare-versions "$OLD_VER" lt "$NEW_VER"; then
			sed -i "s/PKG_VERSION:=.*/PKG_VERSION:=$NEW_VER/g" "$PKG_FILE"
			sed -i "s/PKG_HASH:=.*/PKG_HASH:=$NEW_HASH/g" "$PKG_FILE"
			echo "$PKG_FILE version has been updated!"
		else
			echo "$PKG_FILE version is already the latest!"
		fi
	done
}

#UPDATE_VERSION "软件包名" "测试版，true，可选，默认为否"
#UPDATE_VERSION "sing-box"

#按需引入官方 honk 或自维护 HonkGate 源码包（两者互斥，避免 honk-geodata / vmlinux-btf-builtin 冲突）
HONK_ENABLED=0
if [ "${WRT_HONK:-false}" = "true" ]; then
	HONK_ENABLED=1
else
	for CFG_FILE in "${GITHUB_WORKSPACE}/Config/${WRT_CONFIG}.txt" \
	                "${GITHUB_WORKSPACE}/Config/GENERAL.txt" \
	                "${GITHUB_WORKSPACE}/Config/PRIVATE.txt"; do
		if [ -f "$CFG_FILE" ] && grep -Fqx 'CONFIG_PACKAGE_honk=y' "$CFG_FILE"; then
			HONK_ENABLED=1
			break
		fi
	done
	if [ "$HONK_ENABLED" -eq 0 ] && printf '%b\n' "${WRT_PACKAGE:-}" | grep -Fqx 'CONFIG_PACKAGE_honk=y'; then
		HONK_ENABLED=1
	fi
fi

HONKGATE_ENABLED=0
if [ "${WRT_HONKGATE:-false}" = "true" ]; then
	HONKGATE_ENABLED=1
else
	for CFG_FILE in "${GITHUB_WORKSPACE}/Config/${WRT_CONFIG}.txt" \
	                "${GITHUB_WORKSPACE}/Config/GENERAL.txt" \
	                "${GITHUB_WORKSPACE}/Config/PRIVATE.txt"; do
		if [ -f "$CFG_FILE" ] && grep -Eq '^(CONFIG_PACKAGE_honk-core|CONFIG_PACKAGE_luci-app-honkgate)=y$' "$CFG_FILE"; then
			HONKGATE_ENABLED=1
			break
		fi
	done
	if [ "$HONKGATE_ENABLED" -eq 0 ] && printf '%b\n' "${WRT_PACKAGE:-}" | grep -Eq '^(CONFIG_PACKAGE_honk-core|CONFIG_PACKAGE_luci-app-honkgate)=y$'; then
		HONKGATE_ENABLED=1
	fi
fi

if [ "$HONK_ENABLED" -eq 1 ] && [ "$HONKGATE_ENABLED" -eq 1 ]; then
	echo "ERROR: honk and honkgate cannot be enabled simultaneously" >&2
	exit 1
fi

if [ "$HONK_ENABLED" -eq 1 ]; then
	echo " "
	echo "Fetching official daeuniverse honk packages..."
	rm -rf ./package/_daeuniverse_tmp
	git clone --depth=1 --single-branch --branch main \
		"https://github.com/daeuniverse/openwrt-packages.git" ./package/_daeuniverse_tmp
	for D in honk honk-geodata luci-app-honk luci-lib-daeuniverse vmlinux-btf-builtin; do
		rm -rf "./package/$D"
		cp -rf "./package/_daeuniverse_tmp/$D" "./package/$D"
	done
	rm -rf ./package/_daeuniverse_tmp

	echo "Patching honk for native-ui + stock..."
	# 移除 clash-api 与 jemalloc，保留内置 doona UI（native-ui 自动包含 native-api）
	sed -i 's/cargo build --release -p honk-core --features ebpf,native-ui --target "\${target}"/cargo build --release -p honk-core --no-default-features --features ebpf,rprx,native-ui --target "${target}"/' ./package/honk/build.sh
	sed -i 's/^  TITLE:=.*/  TITLE:=eBPF transparent proxy engine (honk-core, native-ui, stock)/' ./package/honk/Makefile
	sed -i '/^    clash_api {$/,/^    }$/d' ./package/honk/files/config.dae
	cp -f "${GITHUB_WORKSPACE}/.github/scripts/honk-build-wrapper.sh" ./package/honk/ci-build.sh
	chmod +x ./package/honk/ci-build.sh
	sed -i 's|sh "\$(PKG_DIR)/build\.sh"|HONK_BIN_CACHE="$(TOPDIR)/.honk-bin-cache/honk-core" sh "$(PKG_DIR)/ci-build.sh"|' ./package/honk/Makefile
	grep -Fq -- '--no-default-features --features ebpf,rprx,native-ui' ./package/honk/build.sh &&
		grep -Fq 'bash ci/fetch-doona.sh' ./package/honk/build.sh &&
		grep -Fq "grep -aq 'index.html'" ./package/honk/build.sh &&
		grep -Fq 'HONK_BIN_CACHE="$(TOPDIR)/.honk-bin-cache/honk-core" sh "$(PKG_DIR)/ci-build.sh"' ./package/honk/Makefile &&
		! grep -Fq 'clash_api {' ./package/honk/files/config.dae &&
		grep -Fq "ui: 'embedded'" ./package/honk/files/config.dae ||
		{ echo "ERROR: honk native-ui/stock patch check failed" >&2; exit 1; }

	if [ "${WRT_TEST:-false}" != "true" ]; then
		HONK_TAG=$(grep -oP '^HONK_GIT_TAG:=\$\(if \$\(HONK_GIT_TAG\),\$\(HONK_GIT_TAG\),\K[^)]+' ./package/honk/Makefile || true)
		HONK_TAG=${HONK_TAG:-v0.1.0-beta.7}
		echo "Cloning daeuniverse/honk tag: $HONK_TAG"
		git clone --depth=1 --single-branch --branch "$HONK_TAG" \
			"https://github.com/daeuniverse/honk.git" ./package/honk/src
	fi
fi

if [ "$HONKGATE_ENABLED" -eq 1 ]; then
	echo " "
	echo "Fetching coffeelb/HonkGate packages..."
	rm -rf ./package/HonkGate
	git clone --depth=1 --single-branch --branch main \
		"https://github.com/coffeelb/HonkGate.git" ./package/HonkGate

	cp -f "${GITHUB_WORKSPACE}/.github/scripts/honk-build-wrapper.sh" ./package/HonkGate/honk-core/ci-build.sh
	chmod +x ./package/HonkGate/honk-core/ci-build.sh
	sed -i 's|sh "\$(PKG_DIR)/build\.sh"|HONK_EXPECT_DOONA=0 HONK_BIN_CACHE="$(TOPDIR)/.honk-bin-cache/honk-core" sh "$(PKG_DIR)/ci-build.sh"|' ./package/HonkGate/honk-core/Makefile
	grep -Fq 'HONK_EXPECT_DOONA=0 HONK_BIN_CACHE="$(TOPDIR)/.honk-bin-cache/honk-core" sh "$(PKG_DIR)/ci-build.sh"' ./package/HonkGate/honk-core/Makefile ||
		{ echo "ERROR: honkgate ci-build wrapper patch check failed" >&2; exit 1; }

	if [ "${WRT_TEST:-false}" != "true" ]; then
		HONK_TAG=$(grep -oP '^HONK_GIT_TAG:=\$\(if \$\(HONK_GIT_TAG\),\$\(HONK_GIT_TAG\),\K[^)]+' ./package/HonkGate/honk-core/Makefile || true)
		HONK_TAG=${HONK_TAG:-v0.1.0-beta.8}
		echo "Cloning daeuniverse/honk tag: $HONK_TAG"
		git clone --depth=1 --single-branch --branch "$HONK_TAG" \
			"https://github.com/daeuniverse/honk.git" ./package/HonkGate/honk-core/src
	fi
fi

#引入私有扩展脚本
if [ -f "$GITHUB_WORKSPACE/Scripts/PRIVATE.sh" ]; then
	source "$GITHUB_WORKSPACE/Scripts/PRIVATE.sh"
fi
