# OpenWrt 25.12 x86_64 AutoBuild

基于 [Hyy2001X/AutoBuild-Actions-BETA](https://github.com/Hyy2001X/AutoBuild-Actions-BETA) 精简，仅保留 x86_64 编译。

| 项 | 值 |
|---|---|
| 源码 | `openwrt/openwrt:openwrt-25.12` |
| 配置文件 | `Configs/x86_64` |
| 工作流 | `.github/workflows/AutoBuild-x86_64.yml` |
| 在线更新固件 | `AutoBuild_Features=true` → `Hyy2001X/AutoBuild-Packages` 的 `autoupdate` + `luci-app-autoupdate` |
| AdGuardHome | OpenWrt 官方源 `adguardhome` + `luci-app-adguardhome`，下载预编译 `AdGuardHome_linux_amd64.tar.gz`；Web `http://192.168.9.1:3000`，账号 `admin`，密码 `AdGuard2026!`；DNS 5335，上游 `127.0.0.1:7874`，界面 `theme: dark` |
| OpenClash | `https://github.com/vernesong/OpenClash`（master，预置 `amd64-compatible` Meta 内核），订阅开启 `sub_convert='1'`，自定义模板 `https://raw.githubusercontent.com/qyv1exyiq8/kua/refs/heads/master/Scripts/metafenliu.ini` |
| Harbor File | `https://github.com/destan19/luci-app-harbor-file`（main，内置 `zh_Hans` 中文） |
| 镜像格式 | 仅 UEFI `combined-efi.img.gz`（`Regex_Skip` 跳过 `combined.img.gz`，适配 AutoUpdate 不区分 BIOS/UEFI） |
| 界面与语言 | LuCI + 简体中文（`CONFIG_LUCI_LANG_zh_Hans=y`、`luci-i18n-*-zh-cn`） |
| 主题 | `luci-theme-maofan`（`https://github.com/huladabang/luci-theme-maofan` main，v1.3.4，默认 `/luci-static/maofan`，默认深色模式 `maofan-mode=dark`） |
| IPv6 | `CONFIG_IPV6=y`、`odhcpd-ipv6only`、`odhcp6c`、`luci-proto-ipv6`、`6in4`/`6rd`/`6to4` |
| 默认网络 | LAN `192.168.9.1/24`，WAN 物理网口 1（`eth1`）PPPoE 用户名 `039605681396` / 密码 `123456`，其余物理网口（含 `eth0`）首次开机自动加入 `br-lan` |
| DHCP 与 LAN IPv6 | 地址池 `192.168.9.122-192.168.9.222`（`start=122`、`limit=101`），LAN 关闭 IPv6（`ipv6=0`、`ra/dhcpv6/ndp=disabled`） |

## AdGuardHome

| 项 | 值 |
|---|---|
| 管理地址 | `http://192.168.9.1:3000` |
| 用户名 | `admin` |
| 密码 | `AdGuard2026!` |
| DNS 监听 | `192.168.9.1:5335`（dnsmasq 53 转发到 5335） |
| 上游 DNS | `127.0.0.1:7874`（OpenClash） |
| 配置文件 | `/etc/adguardhome/adguardhome.yaml`（`theme: dark`，权限 600） |
| 工作目录 | `/var/lib/adguardhome` |
| DNS 缓存 | 开：`cache_enabled: true`、`cache_optimistic: true`、`cache_size: 4194304`（4 MB）、最小 TTL 60 秒、最大 TTL 3600 秒、乐观应答 TTL 30 秒、乐观最大时长 12 小时 |

## 编译

Actions → `x86_64` → `Run workflow`。触发方式可取消 `.github/workflows/AutoBuild-x86_64.yml` 中 `schedule` / `watch` 行注释开启定时或 Star 编译。

## 固件定制

- 软件包选择：编辑 `Configs/x86_64`
- 插件拉取与额外定制：编辑 `Scripts/AutoBuild_DiyScript.sh` 的 `Firmware_Diy()`
- 默认 IP：在 `Scripts/AutoBuild_DiyScript.sh` 的 `Default_IP`，或手动编译时填写 `Tempoary_IP`

## 在线更新

固件内执行 `autoupdate` 更新；`autoupdate -n` 不保留配置更新；`autoupdate -x` 更新脚本；`autoupdate --help` 查看全部选项。
