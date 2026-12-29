# ImmWRT-CI-RTL9617

## 支持机型

所有机型均调用共用核心 [`WRT-CORE.yml`](.github/workflows/WRT-CORE.yml)，编译产物自动发布至 Releases：

| Workflow | 配置文件 | 目标设备 | 机型专属包 / 硬件说明 |
|---|---|---|---|
| `PT1500-H01` | `Config/PT1500-H01.txt` | 友华 PT1500-H01 (2.5G) | `youhua_pt1500_h01_2p5g`，无电话口、无 USB |
| `PT1500-H10` | `Config/PT1500-H10.txt` | 友华 PT1500-H10 (2.5G) | `youhua_pt1500_h10_2p5g`，含 FXS 电话口 + `luci-app-rtl9617c-fxs` + `rtl9617c-fxs-h248` + `rtl9617c-fxs-sip`（无 USB） |
| `PT1570-H10-CT` | `Config/PT1570-H10-CT.txt` | 友华 PT1570-H10-CT (2.5G) | `youhua_pt1570_h10_ct_2p5g`，Wi-Fi 6 (`rtw89` + WFO) + FXS 电话口（含 `rtl9617c-fxs-h248` + `rtl9617c-fxs-sip`）+ USB 3.0（含 `kmod-usb-net-{rndis,cdc-ncm,cdc-eem}`） |

> 上游 `target/linux/taurus/image/Makefile` 的 `DEVICE_PACKAGES` 会自动按机型并入 `omcproxy`、`rtl9617c-pon-control`、`rtl9617c-pe-offload`，以及对应机型的 `wpad-mbedtls` / `rtw89` / `wfo` 和 `audio-support` / `kmod-rtl9617c-fxs` / `rtl9617c-fxs-tools`。

---

## 默认信息

| 项目 | 默认值 |
|---|---|
| 管理地址 | `192.168.6.1` |
| 主机名 | `ImmortalWrt` |
| 登录密码 | 无（空密码） |
| 界面主题 / 语言 | `bootstrap` / 简体中文（`zh_Hans`） |
| 时区 | `Asia/Shanghai` |
| CPU 默认调频 | `schedutil`，`400–1200 MHz`（`Scripts/Settings.sh` 写入首启脚本 `93-rtl9617c-cpu-default`） |

---

## 致谢

- [`VIKINGYFY/CloseWRT-CI`](https://github.com/VIKINGYFY/CloseWRT-CI) — 本仓库 CI 框架上游
- [`crysister/rtl9617c-immortalwrt`](https://github.com/crysister/rtl9617c-immortalwrt) — RTL9617C 原生 ImmortalWrt 主树（Linux 6.18）
- [`crysister/rtl9617c-packages`](https://github.com/crysister/rtl9617c-packages) & [`crysister/rtl9617c-toys`](https://github.com/crysister/rtl9617c-toys) — RTL9617C 全套硬件卸载、PON/PE/QoS-v2/FXS/WFO 与温度挂件
- [`dhxdltx/Actions-OpenWrt-RTL9617C`](https://github.com/dhxdltx/Actions-OpenWrt-RTL9617C) — 部分内核模块与 `rtl9617c-fxs-h248` 配置选型参考
- [`VIKINGYFY/packages`](https://github.com/VIKINGYFY/packages) — `luci-app-wolultra`

## License

[MIT](./LICENSE)
