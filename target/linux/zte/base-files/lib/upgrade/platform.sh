# SPDX-License-Identifier: GPL-2.0-only
# SR1010 Max: kernel slot flashed by zte-fwslot, rootfs and overlay in UBI.

RAMFS_COPY_BIN='zte-fwslot nandwrite flash_erase ubiattach ubidetach ubiformat ubimkvol ubirmvol ubiupdatevol ubiblock'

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
