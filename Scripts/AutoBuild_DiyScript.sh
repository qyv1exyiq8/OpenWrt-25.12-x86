#!/bin/bash
# AutoBuild Module by Hyy2001 <https://github.com/Hyy2001X/AutoBuild-Actions-BETA>
# AutoBuild DiyScript — openwrt/openwrt:openwrt-25.12 x86_64 only

Firmware_Diy_Core() {
	Author=AUTO
	Author_URL=AUTO
	Default_Flag=AUTO
	Default_IP="192.168.9.1"
	Default_Title="Powered by AutoBuild-Actions"
	# 保留 Compile_Date 的时分，同一天多次编译才能被 AutoUpdate 识别为新版本
	Short_Fw_Date=false
	x86_Full_Images=false
	Fw_MFormat=AUTO
	# 只发布 UEFI 镜像；跳过 BIOS 的 combined.img(.gz)，避免 AutoUpdate 按 updated_at 选错启动方式
	Regex_Skip="packages|buildinfo|sha256sums|manifest|kernel|rootfs|factory|itb|profile|ext4|json|combined\.img(\.gz)?$"
	AutoBuild_Features=true
	AutoBuild_Features_Patch=false
	AutoBuild_Features_Kconfig=false
}

Firmware_Diy() {
	case "${OP_AUTHOR}/${OP_REPO}:${OP_BRANCH}" in
	openwrt/openwrt:openwrt-25.12)
		case "${TARGET_PROFILE}" in
		x86_64)
			# AdGuardHome: 使用 OpenWrt 官方 feed 的 luci-app-adguardhome + adguardhome
			# OpenClash: https://github.com/vernesong/OpenClash
			git clone --depth 1 -b master https://github.com/vernesong/OpenClash /tmp/openclash-src
			cp -a /tmp/openclash-src/luci-app-openclash package/luci-app-openclash
			# 用自定义配置覆盖 OpenClash 包默认 /etc/config/openclash
			mkdir -p package/luci-app-openclash/root/etc/config
			cp -f ${CustomFiles}/etc/config/openclash package/luci-app-openclash/root/etc/config/openclash
			chmod 644 package/luci-app-openclash/root/etc/config/openclash
			# 订阅更新后移除代理组中的占位节点（127.0.0.1:80 等）
			mkdir -p package/luci-app-openclash/root/etc/openclash/custom
			cp -f ${CustomFiles}/etc/openclash/custom/openclash_custom_overwrite.sh package/luci-app-openclash/root/etc/openclash/custom/openclash_custom_overwrite.sh
			chmod 755 package/luci-app-openclash/root/etc/openclash/custom/openclash_custom_overwrite.sh
			rm -rf /tmp/openclash-src

			# AdGuardHome: 下载 GitHub Releases 最新预编译二进制，跳过 Go 源码编译
			AGH_TAG="$(curl -fsSL --retry 3 https://api.github.com/repos/AdguardTeam/AdGuardHome/releases/latest | sed -n 's/.*"tag_name":[[:space:]]*"v\?\([^"]*\)".*/\1/p')"
			AGH_TAG="${AGH_TAG#v}"
			[ -n "${AGH_TAG}" ] || { echo "::error::获取 AdGuardHome 最新版本失败"; exit 1; }
			ECHO "AdGuardHome 最新版本: v${AGH_TAG}"
			cat > feeds/packages/net/adguardhome/Makefile <<'AGH_EOF'
include $(TOPDIR)/rules.mk

PKG_NAME:=adguardhome
PKG_VERSION:=__AGH_VERSION__
PKG_RELEASE:=1
PKG_LICENSE:=GPL-3.0-only
PKG_MAINTAINER:=George Sapkin <george@sapk.in>

AGH_BASE_URL:=https://github.com/AdguardTeam/AdGuardHome/releases/download/v$(PKG_VERSION)

include $(INCLUDE_DIR)/package.mk

define Package/adguardhome
  SECTION:=net
  CATEGORY:=Network
  TITLE:=Network-wide ads and trackers blocking DNS server
  URL:=https://github.com/AdguardTeam/AdGuardHome
  DEPENDS:=+ca-bundle
  USERID:=adguardhome=853:adguardhome=853
endef

define Package/adguardhome/conffiles
/etc/adguardhome/adguardhome.yaml
/etc/config/adguardhome
endef

define Package/adguardhome/description
  Free and open source, powerful network-wide ads and trackers blocking DNS server.
endef

define Build/Prepare
	mkdir -p $(PKG_BUILD_DIR)
	curl -fsSL --retry 3 "$(AGH_BASE_URL)/AdGuardHome_linux_amd64.tar.gz" \
		-o "$(PKG_BUILD_DIR)/AdGuardHome_linux_amd64.tar.gz"
	curl -fsSL --retry 3 "$(AGH_BASE_URL)/checksums.txt" \
		-o "$(PKG_BUILD_DIR)/checksums.txt"
	grep 'AdGuardHome_linux_amd64.tar.gz' "$(PKG_BUILD_DIR)/checksums.txt" \
		| (cd "$(PKG_BUILD_DIR)" && sha256sum -c -)
	tar -xzf "$(PKG_BUILD_DIR)/AdGuardHome_linux_amd64.tar.gz" \
		-C "$(PKG_BUILD_DIR)" AdGuardHome/AdGuardHome
endef

define Build/Compile
endef

define Package/adguardhome/install
	$(INSTALL_DIR) $(1)/usr/bin
	$(INSTALL_BIN) $(PKG_BUILD_DIR)/AdGuardHome/AdGuardHome $(1)/usr/bin/AdGuardHome
	$(INSTALL_DIR) $(1)/etc/capabilities
	$(INSTALL_CONF) ./files/adguardhome.json $(1)/etc/capabilities/adguardhome.json
	$(INSTALL_DIR) $(1)/etc/config
	$(INSTALL_CONF) ./files/adguardhome.conf $(1)/etc/config/adguardhome
	$(INSTALL_DIR) $(1)/etc/init.d
	$(INSTALL_BIN) ./files/adguardhome.init $(1)/etc/init.d/adguardhome
	$(INSTALL_DIR) $(1)/etc/sysctl.d
	$(INSTALL_CONF) ./files/adguardhome.sysctl $(1)/etc/sysctl.d/50-adguardhome.conf
	$(INSTALL_DIR) $(1)/etc/uci-defaults
	$(INSTALL_BIN) ./files/adguardhome.defaults $(1)/etc/uci-defaults/adguardhome
endef

define Package/adguardhome/postinst
#!/bin/sh
[ -z "$${IPKG_INSTROOT}" ] || exit 0
[ "$${PKG_UPGRADE}" = "1" ] || exit 0
service adguardhome enabled || exit 0
echo 'Restarting AdGuard Home...'
service adguardhome restart
exit 0
endef

$(eval $(call BuildPackage,adguardhome))
AGH_EOF
			sed -i "s#__AGH_VERSION__#${AGH_TAG}#" feeds/packages/net/adguardhome/Makefile

			# AdGuardHome 配置：预置到 rootfs，DNS 5335、Web 3000、上游 127.0.0.1:7874
			mkdir -p ${BASE_FILES}/etc/adguardhome
			cp -f ${CustomFiles}/etc/adguardhome/adguardhome.yaml ${BASE_FILES}/etc/adguardhome/adguardhome.yaml
			chmod 700 ${BASE_FILES}/etc/adguardhome
			chmod 600 ${BASE_FILES}/etc/adguardhome/adguardhome.yaml

			# 将 OpenClash Meta 内核预置进固件（core 分支现用 clash-linux-amd64.tar.gz）
			ClashDL amd64-compatible meta

			# luci-app-harbor-file: https://github.com/destan19/luci-app-harbor-file
			cd ${WORK}
			git clone --depth 1 -b main https://github.com/destan19/luci-app-harbor-file /tmp/harbor-src
			cp -a /tmp/harbor-src package/luci-app-harbor-file
			rm -rf /tmp/harbor-src

			# luci-app-diskman: https://github.com/lisaac/luci-app-diskman
			cd ${WORK}
			git clone --depth 1 -b master https://github.com/lisaac/luci-app-diskman /tmp/diskman-src
			cp -a /tmp/diskman-src/applications/luci-app-diskman package/luci-app-diskman
			rm -rf /tmp/diskman-src

			# MaoFan 主题与仪表盘，并设为默认主题
			cd ${WORK}
			git clone --depth 1 -b main https://github.com/huladabang/luci-theme-maofan /tmp/maofan-src
			cp -a /tmp/maofan-src/packages/luci-theme-maofan package/
			cp -a /tmp/maofan-src/packages/luci-app-maofan package/
			cp -a /tmp/maofan-src/packages/maofan-data package/
			cp -a /tmp/maofan-src/packages/maofan-stun package/
			rm -rf /tmp/maofan-src
			sed -i 's/luci-theme-bootstrap/luci-theme-maofan/g' feeds/luci/collections/luci/Makefile
			sed -i 's|/luci-static/bootstrap|/luci-static/maofan|g' feeds/luci/modules/luci-base/root/etc/config/luci

			# 默认网络：LAN 192.168.9.1/24、WAN(eth1=物理网口1) PPPoE、关闭 LAN IPv6
			mkdir -p ${BASE_FILES}/etc/config
			cat > ${BASE_FILES}/etc/config/network <<'NETWORK_EOF'
config interface 'loopback'
	option device 'lo'
	option proto 'static'
	option ipaddr '127.0.0.1/8'

config globals 'globals'
	option ula_prefix 'auto'

config device 'br_lan'
	option name 'br-lan'
	option type 'bridge'
	option ipv6 '0'

config interface 'lan'
	option device 'br-lan'
	option proto 'static'
	option ipaddr '192.168.9.1/24'
	option netmask '255.255.255.0'
	option ipv6 '0'

config device 'eth1_dev'
	option name 'eth1'
	option ipv6 '0'

config interface 'wan'
	option device 'eth1'
	option proto 'pppoe'
	option username '039605681396'
	option password '123456'
	option ipv6 '1'
	option peerdns '1'

config interface 'wan6'
	option device '@wan'
	option proto 'dhcpv6'
NETWORK_EOF

			# DHCP 由 dnsmasq-full 安装默认 /etc/config/dhcp，
			# 地址池与 LAN IPv6 关闭在首次开机 uci-defaults 中修改，
			# 避免 base-files 与 dnsmasq-full 的 conffile 冲突。

			# 首次开机自动检测除 eth1 外的物理网口并加入 br-lan
			cat > ${BASE_FILES}/etc/uci-defaults/99-custom-lan-ports <<'UCI_EOF'
#!/bin/sh
[ -f /etc/config/network ] || exit 0

lan_ports=""
for dev in /sys/class/net/eth*; do
	[ -d "$dev" ] || continue
	p="$(basename "$dev")"
	[ "$p" = "eth1" ] && continue
	[ -L "$dev/device" ] || continue
	lan_ports="$lan_ports $p"
done
for dev in /sys/class/net/lan[0-9]*; do
	[ -d "$dev" ] || continue
	lan_ports="$lan_ports $(basename "$dev")"
done

if [ -n "$lan_ports" ]; then
	uci -q delete network.br_lan.ports
	for p in $lan_ports; do uci -q add_list network.br_lan.ports="$p"; done
fi
uci -q set network.lan.ipaddr='192.168.9.1/24'
uci -q delete network.lan.ip6assign
uci -q set network.lan.ipv6='0'
uci -q set network.br_lan.ipv6='0'
uci -q set network.wan.device='eth1'
uci -q set network.wan.proto='pppoe'
uci -q set network.wan.username='039605681396'
uci -q set network.wan.password='123456'
uci -q set network.wan6.device='@wan'
uci -q set dhcp.lan.start='122'
uci -q set dhcp.lan.limit='101'
uci -q set dhcp.lan.leasetime='12h'
uci -q set dhcp.lan.dhcpv4='server'
uci -q set dhcp.lan.ra='disabled'
uci -q set dhcp.lan.dhcpv6='disabled'
uci -q set dhcp.lan.ndp='disabled'
uci -q set dhcp.wan.ignore='1'
uci -q set dhcp.@dnsmasq[0].sequential_ip='1'
uci -q delete dhcp.@dnsmasq[0].server
uci -q add_list dhcp.@dnsmasq[0].server='127.0.0.1#5335'
uci -q set dhcp.@dnsmasq[0].noresolv='1'
uci -q set dhcp.@dnsmasq[0].localuse='1'
uci -q set luci.diag=internal
uci -q set luci.diag.dns='google.com'
uci -q set luci.diag.ping='google.com'
uci -q set luci.diag.route='google.com'
uci commit network
uci commit dhcp
uci commit luci
rm -f /etc/uci-defaults/99-custom-lan-ports
exit 0
UCI_EOF
			chmod 755 ${BASE_FILES}/etc/uci-defaults/99-custom-lan-ports
		;;
		esac
	;;
	esac
}
