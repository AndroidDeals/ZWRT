# SPDX-License-Identifier: GPL-2.0-only
#
# ZTE ZX279133 / ZX279132 unified sysupgrade:
#   - SR1010 (zte,zx279133-sr1010): vendor-format package flashed to the
#     inactive slot via zte-fwslot, shared overlay in Plugin/.owrt.
#   - SR7420 (zte,zx279133-sr7420): vendor-format package (the same file the
#     vendor `fw_flashing` installs) written to the *running* 80 MiB slot via
#     `zte-fwslot flash-current`.  The 512-byte version header lives at the
#     fixed offset slot+0x43E0000; zte-fwslot erases it first, writes the
#     encrypted body, then rewrites the header, so an interrupted upgrade
#     boots the other slot.  Falling back to `-s 1` keeps sysupgrade usable
#     when the running slot cannot be reported.
#   - SR1010 Max (zte,zx279133-sr1010-max): 16 MiB SR1010 kernel slot
#     (`kernel` @ 0x600000 via `zte-fwslot flash-single`) + 106 MiB shared
#     dynamic UBI (`ubi` @ 0x1600000 via `nand_do_upgrade` with CI_KERNPART=none).
#   - Standard OpenWrt NAND/UBI boards (e.g. ZTE ZXHN F7005MV3 / G7615AV5 with raw
#     `kernel` MTD + shared `ubi` dynamic `rootfs` & `rootfs_data` volumes):
#     upstream sysupgrade-tar via /lib/upgrade/nand.sh (`nand_do_upgrade`).
#   - ZTE G100S/G100P-17N3 512M (zte,g100s-17n3): same raw `kernel` + shared
#     `ubi`, but only sysupgrade-tar images are accepted, the layout is
#     checked, UBI is written first and the kernel last with a read-back
#     check, and a half-written flash is never rebooted.
#   - Dual-UBI Syzygy boards (e.g. ZX279132 ZTE ZXHN G7615 `prod-single-104`
#     with `kernel` MTD + single-volume `rootfs` UBI + dedicated `rootfs_data`
#     UBI): atomic pre-verified `kernel` FIT + `rootfs` UBI (`UBI#` or `hsqs`)
#     flash + `rootfs_data` overlay reset.
#   - ZTE XGPON/10G-EPON ONUs using stock `zxboot` `kernel1` slot (STAR SG350H
#     and homologous models):
#       * Shared-UBI layout (`sysupgrade-tar`): 0x99999999 pure-FIT `kernel`
#         (`rootfs_size=0`) flashed to `kernel1` + dynamic `ubi0:rootfs` &
#         `ubi0:rootfs_data` volumes on concatenated `ubi` via `nand_do_upgrade`.
#       * Legacy / transit vendor layout: 0x99999999 FIT+SquashFS package
#         (`rootfs_size>0`, e.g. `initramfs-factory.bin` or Slot A rollback)
#         flashed to `kernel1` with automatic `ubi0:rootfs` cleanup.

RAMFS_COPY_BIN='zte-fwslot nandwrite nanddump flash_erase sha256sum head ubiattach ubidetach ubiformat ubimkvol ubirmvol ubirsvol ubiupdatevol ubiblock'

zte_board_name() {
	local name

	[ -r /tmp/sysinfo/board_name ] && name="$(cat /tmp/sysinfo/board_name 2>/dev/null)"
	if [ -z "$name" ] && [ -r /proc/device-tree/compatible ]; then
		name="$(/bin/busybox tr '\0' '\n' < /proc/device-tree/compatible 2>/dev/null | sed -n '1p')"
	fi
	echo "${name:-generic}"
}

zte_is_sr1010_vendor_pkg() {
	local magic

	magic="$(dd if="$1" bs=16 count=1 2>/dev/null | hexdump -v -n 16 -e '1/1 "%02x"')"
	[ "$magic" = "999999994444444455555555aaaaaaaa" ]
}

zte_sr1010_max_check_image() {
	local img="$1"
	local board cmd board_dir ktmp="/tmp/sr1010-max-kcheck.$$"
	local kmtd kpart_sz kimg_sz rootfs_type rootfs_sz rc=0

	if zte_is_sr1010_vendor_pkg "$img"; then
		v "SR1010 Max uses a one-way merged 122 MiB partition layout; dual-slot/vendor packages are permanently refused (restore backed-up MTD partitions to return to dual-slot layout)"
		return 74
	fi

	kmtd="$(find_mtd_index kernel)"
	if [ -z "$kmtd" ] || [ -z "$(find_mtd_index ubi)" ]; then
		v "SR1010 Max kernel/ubi MTD partitions not found"
		return 1
	fi

	board="$(zte_board_name)"
	nand_do_platform_check "$board" "$img" || return 1

	cmd="$(identify_if_gzip "$img")cat"
	board_dir="$($cmd < "$img" | tar tf - 2>/dev/null | grep -m 1 '^sysupgrade-.*/$')"
	board_dir="${board_dir%/}"
	if [ -z "$board_dir" ]; then
		v "sysupgrade tar is missing sysupgrade-<board>/ directory"
		return 1
	fi

	rootfs_sz="$( ($cmd < "$img" | tar xOf - "$board_dir/root" | wc -c) 2>/dev/null )"
	rootfs_type="$(identify_tar "$img" "$cmd" "$board_dir/root")"
	if [ -z "$rootfs_sz" ] || [ "$((rootfs_sz))" -le 0 ] || \
	   [ "$rootfs_type" != "squashfs" -a "$rootfs_type" != "ubifs" ]; then
		v "sysupgrade tar is missing a valid rootfs image in $board_dir/root (type=${rootfs_type:-none})"
		return 1
	fi

	if ! $cmd < "$img" | tar xOf - "$board_dir/kernel" > "$ktmp" 2>/dev/null || [ ! -s "$ktmp" ]; then
		rm -f "$ktmp"
		v "sysupgrade tar is missing $board_dir/kernel"
		return 1
	fi

	if ! zte-fwslot check-kernel "$ktmp"; then
		rm -f "$ktmp"
		v "invalid SR1010 Max kernel-slot image in $board_dir/kernel"
		return 1
	fi

	if [ -r "/sys/class/mtd/mtd${kmtd}/size" ]; then
		kpart_sz="$(cat "/sys/class/mtd/mtd${kmtd}/size" 2>/dev/null)"
		kimg_sz="$(wc -c < "$ktmp" 2>/dev/null)"
		if [ -n "$kpart_sz" ] && [ -n "$kimg_sz" ] && [ "$((kimg_sz))" -gt "$((kpart_sz))" ]; then
			v "kernel-slot image ($kimg_sz bytes) exceeds kernel partition ($kpart_sz bytes)"
			rc=1
		fi
	fi

	rm -f "$ktmp"
	return "$rc"
}

zte_sr1010_max_do_upgrade() {
	local img="$1"
	local kmtd kdev cmd board_dir ktmp="/tmp/sr1010-max-kernel.bin"
	local kpart_sz kimg_sz rootfs_type rootfs_sz

	if zte_is_sr1010_vendor_pkg "$img"; then
		v "refusing dual-slot/vendor image on SR1010 Max (one-way layout; restore backed-up MTD partitions to revert)"
		return 1
	fi

	kmtd="$(find_mtd_index kernel)"
	[ -n "$kmtd" ] || {
		v "kernel MTD partition not found"
		return 1
	}
	kdev="/dev/mtd${kmtd}"
	[ -c "$kdev" ] || {
		v "MTD character device $kdev not found"
		return 1
	}

	[ -n "$(find_mtd_index ubi)" ] || {
		v "ubi MTD partition not found"
		return 1
	}

	cmd="$(identify_if_gzip "$img")cat"
	nand_verify_tar_file "$img" "$cmd" || {
		v "sysupgrade tar integrity check failed; flash untouched"
		return 1
	}

	board_dir="$($cmd < "$img" | tar tf - 2>/dev/null | grep -m 1 '^sysupgrade-.*/$')"
	board_dir="${board_dir%/}"
	[ -n "$board_dir" ] || {
		v "sysupgrade tar is missing board directory; flash untouched"
		return 1
	}

	rootfs_sz="$( ($cmd < "$img" | tar xOf - "$board_dir/root" | wc -c) 2>/dev/null )"
	rootfs_type="$(identify_tar "$img" "$cmd" "$board_dir/root")"
	if [ -z "$rootfs_sz" ] || [ "$((rootfs_sz))" -le 0 ] || \
	   [ "$rootfs_type" != "squashfs" -a "$rootfs_type" != "ubifs" ]; then
		v "sysupgrade tar has missing or invalid $board_dir/root (type=${rootfs_type:-none}); flash untouched"
		return 1
	fi

	rm -f "$ktmp"
	if ! $cmd < "$img" | tar xOf - "$board_dir/kernel" > "$ktmp" || [ ! -s "$ktmp" ]; then
		rm -f "$ktmp"
		v "failed to extract $board_dir/kernel from sysupgrade tar; flash untouched"
		return 1
	fi

	if ! zte-fwslot check-kernel "$ktmp"; then
		rm -f "$ktmp"
		v "kernel-slot verification failed; flash untouched"
		return 1
	fi

	if [ -r "/sys/class/mtd/mtd${kmtd}/size" ]; then
		kpart_sz="$(cat "/sys/class/mtd/mtd${kmtd}/size" 2>/dev/null)"
		kimg_sz="$(wc -c < "$ktmp" 2>/dev/null)"
		if [ -n "$kpart_sz" ] && [ -n "$kimg_sz" ] && [ "$((kimg_sz))" -gt "$((kpart_sz))" ]; then
			rm -f "$ktmp"
			v "kernel-slot image ($kimg_sz bytes) exceeds kernel partition ($kpart_sz bytes); flash untouched"
			return 1
		fi
	fi

	v "Flashing SR1010 Max kernel slot ($kdev)..."
	if ! zte-fwslot flash-single "$kdev" "$ktmp"; then
		rm -f "$ktmp"
		v "failed to flash SR1010 Max kernel slot ($kdev)"
		return 1
	fi
	rm -f "$ktmp"
	sync

	CI_KERNPART="none"
	CI_UBIPART="ubi"
	nand_do_upgrade "$img"
}

platform_check_image() {
	[ "$(zte_board_name)" = zte,zx279133-sr1010-max ] || {
		v "This firmware is only for SR1010 Max"
		return 1
	}
	zte_sr1010_max_check_image "$1"
}

platform_do_upgrade() {
	[ "$(zte_board_name)" = zte,zx279133-sr1010-max ] || {
		v "This firmware is only for SR1010 Max"
		return 1
	}
	zte_sr1010_max_do_upgrade "$1"
}
