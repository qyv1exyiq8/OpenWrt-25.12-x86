#!/bin/bash
# AutoBuild Module by Hyy2001 <https://github.com/Hyy2001X/AutoBuild-Actions-BETA>
# AutoBuild DiyScript — openwrt/openwrt:openwrt-25.12 x86_64 only

Firmware_Diy_Core() {
	Author=AUTO
	Author_URL=AUTO
	Default_Flag=AUTO
	Default_IP="192.168.9.1"
	Default_Title="Powered by AutoBuild-Actions"
	Short_Fw_Date=true
	x86_Full_Images=false
	Fw_MFormat=AUTO
	Regex_Skip="packages|buildinfo|sha256sums|manifest|kernel|rootfs|factory|itb|profile|ext4|json"
	AutoBuild_Features=true
	AutoBuild_Features_Patch=false
	AutoBuild_Features_Kconfig=false
}

Firmware_Diy() {
	case "${OP_AUTHOR}/${OP_REPO}:${OP_BRANCH}" in
	openwrt/openwrt:openwrt-25.12)
		case "${TARGET_PROFILE}" in
		x86_64)
			# AdGuardHome: https://github.com/qyv1exyiq8/luci-app-adguardhome
			git clone --depth 1 -b master https://github.com/qyv1exyiq8/luci-app-adguardhome /tmp/adguardhome-src
			cp -a /tmp/adguardhome-src/luci-app-adguardhome package/luci-app-adguardhome
			rm -rf /tmp/adguardhome-src

			# OpenClash: https://github.com/vernesong/OpenClash
			git clone --depth 1 -b master https://github.com/vernesong/OpenClash /tmp/openclash-src
			cp -a /tmp/openclash-src/luci-app-openclash package/luci-app-openclash
			rm -rf /tmp/openclash-src

			# 将 OpenClash Meta 内核预置进固件（core 分支现用 clash-linux-amd64.tar.gz）
			ClashDL amd64 meta

			# luci-app-harbor-file: https://github.com/destan19/luci-app-harbor-file
			cd ${WORK}
			git clone --depth 1 -b main https://github.com/destan19/luci-app-harbor-file /tmp/harbor-src
			cp -a /tmp/harbor-src package/luci-app-harbor-file
			rm -rf /tmp/harbor-src

			# luci-theme-argon 主题并设为默认
			cd ${WORK}
			git clone --depth 1 -b master https://github.com/jerrykuku/luci-theme-argon /tmp/argon-src
			cp -a /tmp/argon-src package/luci-theme-argon
			rm -rf /tmp/argon-src
			sed -i 's/luci-theme-bootstrap/luci-theme-argon/g' feeds/luci/collections/luci/Makefile
			sed -i 's|/luci-static/bootstrap|/luci-static/argon|g' feeds/luci/modules/luci-base/root/etc/config/luci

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

			# DHCP 地址池 192.168.9.122-192.168.9.222，关闭 LAN 的 RA / DHCPv6 / NDP
			cat > ${BASE_FILES}/etc/config/dhcp <<'DHCP_EOF'
config dnsmasq
	option domainneeded '1'
	option localise_queries '1'
	option rebind_protection '1'
	option rebind_localhost '1'
	option local '/lan/'
	option domain 'lan'
	option expandhosts '1'
	option cachesize '1000'
	option authoritative '1'
	option readethers '1'
	option leasefile '/tmp/dhcp.leases'
	option resolvfile '/tmp/resolv.conf.d/resolv.conf.auto'
	option localservice '1'
	option ednspacket_size '4096'

config dhcp 'lan'
	option interface 'lan'
	option start '122'
	option limit '101'
	option leasetime '12h'
	option dhcpv4 'server'
	option ra 'disabled'
	option dhcpv6 'disabled'
	option ndp 'disabled'

config dhcp 'wan'
	option interface 'wan'
	option ignore '1'

config odhcpd 'odhcpd'
	option maindhcp '0'
	option leasefile '/tmp/hosts/odhcpd'
	option leasetrigger '/usr/sbin/odhcpd-update'
	option loglevel '4'
DHCP_EOF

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
uci -q set dhcp.lan.ra='disabled'
uci -q set dhcp.lan.dhcpv6='disabled'
uci -q set dhcp.lan.ndp='disabled'
uci commit network
uci commit dhcp
rm -f /etc/uci-defaults/99-custom-lan-ports
exit 0
UCI_EOF
			chmod 755 ${BASE_FILES}/etc/uci-defaults/99-custom-lan-ports
		;;
		esac
	;;
	esac
}
