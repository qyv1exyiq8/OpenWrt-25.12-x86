#!/bin/bash
# AutoBuild Module by Hyy2001 <https://github.com/Hyy2001X/AutoBuild-Actions-BETA>
# AutoBuild DiyScript — openwrt/openwrt:openwrt-25.12 x86_64 only

Firmware_Diy_Core() {
	Author=AUTO
	Author_URL=AUTO
	Default_Flag=AUTO
	Default_IP="192.168.1.1"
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

			# 将 OpenClash Meta 内核预置进固件
			ClashDL x86_64 meta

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
		;;
		esac
	;;
	esac
}
