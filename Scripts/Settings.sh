#!/bin/bash
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 VIKINGYFY
# Modified by coffeelb

#移除luci-app-attendedsysupgrade
find ./feeds/luci/collections/ -type f -name "Makefile" -exec sed -i "/attendedsysupgrade/d" {} +
#修改默认主题
find ./feeds/luci/collections/ -type f -name "Makefile" -exec sed -i "s/luci-theme-bootstrap/luci-theme-$WRT_THEME/g" {} +
#修改immortalwrt.lan关联IP
find ./feeds/luci/modules/luci-mod-system/ -type f -name "flash.js" -exec sed -i "s/192\.168\.[0-9]*\.[0-9]*/$WRT_IP/g" {} +
#添加编译日期标识（仅显示到分钟，保留 Release 文件名与 tag 的秒数）
WRT_DISPLAY_DATE="$WRT_DATE"
[[ "$WRT_DISPLAY_DATE" =~ ^([0-9]{2}\.[0-9]{2}\.[0-9]{2}-[0-9]{2}\.[0-9]{2})\.[0-9]{2}$ ]] && WRT_DISPLAY_DATE="${BASH_REMATCH[1]}"
find ./feeds/luci/modules/luci-mod-status/ -type f -name "10_system.js" -exec sed -i "s/(\(luciversion || ''\))/(\1) + (' \/ $WRT_MARK-$WRT_DISPLAY_DATE')/g" {} +

CFG_FILE="./package/base-files/files/bin/config_generate"
#修改默认IP地址
sed -i "s/192\.168\.[0-9]*\.[0-9]*/$WRT_IP/g" $CFG_FILE
#修改默认主机名
sed -i "s/hostname='.*'/hostname='$WRT_NAME'/g" $CFG_FILE
#修改默认时区与国内NTP服务器
sed -i "s/timezone='GMT0'/timezone='CST-8'/g" "$CFG_FILE"
sed -i "s/zonename='UTC'/zonename='Asia\/Shanghai'/g" "$CFG_FILE"
sed -i "/^[[:space:]]*add_list system\.ntp\.server=/d" "$CFG_FILE"
sed -i "/set system\.ntp\.enable_server='0'/a\\
\t\tadd_list system.ntp.server='ntp.aliyun.com'\\
\t\tadd_list system.ntp.server='ntp.tencent.com'\\
\t\tadd_list system.ntp.server='ntp.ntsc.ac.cn'\\
\t\tadd_list system.ntp.server='cn.pool.ntp.org'" "$CFG_FILE"
grep -Fq "set system.@system[-1].timezone='CST-8'" "$CFG_FILE" &&
	grep -Fq "set system.@system[-1].zonename='Asia/Shanghai'" "$CFG_FILE" &&
	grep -Fq "add_list system.ntp.server='ntp.aliyun.com'" "$CFG_FILE" &&
	grep -Fq "add_list system.ntp.server='ntp.tencent.com'" "$CFG_FILE" &&
	grep -Fq "add_list system.ntp.server='ntp.ntsc.ac.cn'" "$CFG_FILE" &&
	grep -Fq "add_list system.ntp.server='cn.pool.ntp.org'" "$CFG_FILE" ||
	{ echo "ERROR: config_generate timezone/NTP patch check failed" >&2; exit 1; }

#配置文件修改
echo "CONFIG_PACKAGE_luci=y" >> ./.config
echo "CONFIG_LUCI_LANG_zh_Hans=y" >> ./.config
echo "CONFIG_PACKAGE_luci-theme-$WRT_THEME=y" >> ./.config
echo "CONFIG_PACKAGE_luci-app-$WRT_THEME=y" >> ./.config
echo "CONFIG_PACKAGE_luci-app-$WRT_THEME-config=y" >> ./.config

#引入私有扩展配置
if [ -f "$GITHUB_WORKSPACE/Config/PRIVATE.txt" ]; then
	echo "Applying private configurations from PRIVATE.txt..."
	cat $GITHUB_WORKSPACE/Config/PRIVATE.txt >> ./.config
fi

#可选插件开关（来自 workflow_dispatch 勾选框）
if [ "${WRT_SINGGATE:-false}" = "true" ]; then
	echo "CONFIG_PACKAGE_luci-app-singgate=y" >> ./.config
	echo "CONFIG_PACKAGE_sing-box=y" >> ./.config
else
	echo "CONFIG_PACKAGE_luci-app-singgate=n" >> ./.config
	echo "CONFIG_PACKAGE_sing-box=n" >> ./.config
fi
if [ "${WRT_MIMOGATE:-false}" = "true" ]; then
	echo "CONFIG_PACKAGE_luci-app-mimogate=y" >> ./.config
	echo "CONFIG_PACKAGE_mihomo-meta=y" >> ./.config
else
	echo "CONFIG_PACKAGE_luci-app-mimogate=n" >> ./.config
	echo "CONFIG_PACKAGE_mihomo-meta=n" >> ./.config
fi
if [ "${WRT_HONK:-false}" = "true" ] && [ "${WRT_HONKGATE:-false}" = "true" ]; then
	echo "ERROR: WRT_HONK and WRT_HONKGATE are mutually exclusive." >&2
	exit 1
fi
if [ "${WRT_HONK:-false}" = "true" ]; then
	echo "CONFIG_PACKAGE_honk=y" >> ./.config
	echo "CONFIG_PACKAGE_honk-core=n" >> ./.config
	echo "CONFIG_PACKAGE_honk-geodata=y" >> ./.config
	echo "# CONFIG_PACKAGE_honk-geodata-none is not set" >> ./.config
	echo "CONFIG_PACKAGE_vmlinux-btf-builtin=y" >> ./.config
	echo "# CONFIG_PACKAGE_vmlinux-btf is not set" >> ./.config
	echo "CONFIG_PACKAGE_luci-app-honk=y" >> ./.config
	echo "CONFIG_PACKAGE_luci-app-honkgate=n" >> ./.config
elif [ "${WRT_HONKGATE:-false}" = "true" ]; then
	echo "CONFIG_PACKAGE_honk=n" >> ./.config
	echo "CONFIG_PACKAGE_honk-core=y" >> ./.config
	echo "CONFIG_PACKAGE_honk-geodata=y" >> ./.config
	echo "# CONFIG_PACKAGE_honk-geodata-none is not set" >> ./.config
	echo "CONFIG_PACKAGE_vmlinux-btf-builtin=y" >> ./.config
	echo "# CONFIG_PACKAGE_vmlinux-btf is not set" >> ./.config
	echo "CONFIG_PACKAGE_luci-app-honk=n" >> ./.config
	echo "CONFIG_PACKAGE_luci-app-honkgate=y" >> ./.config
else
	echo "CONFIG_PACKAGE_honk=n" >> ./.config
	echo "CONFIG_PACKAGE_honk-core=n" >> ./.config
	echo "CONFIG_PACKAGE_honk-geodata=n" >> ./.config
	echo "CONFIG_PACKAGE_honk-geodata-none=n" >> ./.config
	echo "CONFIG_PACKAGE_vmlinux-btf-builtin=n" >> ./.config
	echo "CONFIG_PACKAGE_luci-app-honk=n" >> ./.config
	echo "CONFIG_PACKAGE_luci-app-honkgate=n" >> ./.config
fi
if [ "${WRT_FASTWG:-false}" = "true" ]; then
	echo "CONFIG_PACKAGE_luci-app-fastwg=y" >> ./.config
else
	echo "CONFIG_PACKAGE_luci-app-fastwg=n" >> ./.config
fi
if [ "${WRT_FASTOVPN:-false}" = "true" ]; then
	echo "CONFIG_PACKAGE_luci-app-fastovpn=y" >> ./.config
else
	echo "CONFIG_PACKAGE_luci-app-fastovpn=n" >> ./.config
fi
if [ "${WRT_CDDNS:-false}" = "true" ]; then
	echo "CONFIG_PACKAGE_luci-app-cddns=y" >> ./.config
else
	echo "CONFIG_PACKAGE_luci-app-cddns=n" >> ./.config
fi

#手动调整的插件
if [ -n "$WRT_PACKAGE" ]; then
	echo -e "$WRT_PACKAGE" >> ./.config
fi

# RTL9617C CPU 默认动态调频 400-1200MHz
case "$WRT_CONFIG" in
    PT1500-H01|PT1500-H10|PT1570-H10-CT)
        mkdir -p target/linux/taurus/base-files/etc/uci-defaults
        cat > target/linux/taurus/base-files/etc/uci-defaults/93-rtl9617c-cpu-default <<'CPU'
#!/bin/sh

uci -q get system.cpu >/dev/null && exit 0

uci -q set system.cpu=cpu
uci -q set system.cpu.governor='schedutil'
uci -q set system.cpu.min_freq='400000'
uci -q set system.cpu.max_freq='1200000'
uci -q commit system
CPU

        # 仅精简编译目录中的 QoS v2 界面，保留共享隧道数据和 RPC
        node <<'QOS_UI' || exit 1
const fs = require('fs');
process.chdir('feeds/rtl9617c/luci-app-rtl9617c-qos-v2');
const menu = 'root/usr/share/luci/menu.d/luci-app-rtl9617c-qos-v2.json';
const view = 'htdocs/luci-static/resources/view/rtl9617c-qos-v2/';
const po = 'po/zh_Hans/rtl9617c-qos-v2.po';
const read = path => fs.readFileSync(path, 'utf8');
const routes = JSON.parse(read(menu));
const hidden = ['mirror', 'dos', 'vpn'].map(name => 'admin/network/rtl9617c_' + name);
for (const key of hidden) {
    if (!routes[key]) throw Error('QoS v2 菜单已变化: ' + key);
    delete routes[key];
}

function removeOnce(text, pattern) {
    const matches = text.match(pattern);
    if (!matches || matches.length !== 1) throw Error('QoS v2 界面已变化: ' + pattern);
    return text.replace(pattern, '');
}

function trimGuide(text) {
    text = removeOnce(text, /\\?"VPN Hardware Offload \(L2TP \/ PPTP\)\\?" uses [^;\n]+; /g);
    return removeOnce(text, /VPN hardware offload entry, /g);
}

const te = removeOnce(read(view + 'te.js'),
    /^\t{3}E\('span', \{\}, \[\n\t{4}_\('3\. Hardware DoS Protection[^\n]*\n(?:\t{4}[^\n]*\n)*\t{3}\]\)\n/gm);
const offload = trimGuide(removeOnce(read(view + 'offload.js'),
    /^\t{3}q\.card\(_\('VPN Hardware Tunnel Offload [^\n]*\n(?:\t{4}[^\n]*\n)*\t{4}\]\),\n/gm));
let zh = trimGuide(read(po));
zh = removeOnce(zh, /「VPN 硬件加速 \(L2TP \/ PPTP\)」[^；\n]+；/g);
zh = removeOnce(zh, /VPN 硬件卸载入口、/g);

for (const source of [te, offload]) {
    if (hidden.some(key => source.includes(key))) throw Error('QoS v2 仍有失效链接');
    new Function(source); // 只检查 LuCI 脚本语法
}
fs.writeFileSync(menu, JSON.stringify(routes, null, '\t') + '\n');
fs.writeFileSync(view + 'te.js', te);
fs.writeFileSync(view + 'offload.js', offload);
fs.writeFileSync(po, zh);
QOS_UI
        ;;
esac
