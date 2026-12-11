// SPDX-License-Identifier: GPL-2.0-only
/*
 * zte-fwslot - verify and flash the SR1010 Max kernel partition.
 *
 *   `check-kernel` validates a kernel-only SR1010 slot package (`H_FS_SIZE=0`).
 *   `flash-single <mtd_dev> <package.bin>` erases the dedicated `kernel` MTD
 *   partition at `0x600000`, writes stage-2 U-Boot + AES-128-ECB(FIT) skipping
 *   bad blocks, writes the 512-byte version header to the next good block, and
 *   read-back verifies the slot before UBI rootfs upgrade proceeds.
 *
 * Never touches bootloader (`mtd0`), tags, usercfg, or defcfg partitions.
 */
#include <ctype.h>
#include <errno.h>
#include <fcntl.h>
#include <mtd/mtd-user.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/stat.h>
#include <unistd.h>

#define VER_HDR_SIZE	0x200
#define UBOOT_SIZE	0x180000
#define OUTER_HDR_SIZE	0x14
#define MAX_ERASE_SIZE	0x40000

#define KERNEL_MAGIC_SIZE 32	/* in front of the kernel, behind the U-Boot */

#define H_VERSION	0x10
#define H_FW_SIZE	0x30
#define H_KERNEL_SIZE	0x34
#define H_KERNEL_FILEOFS 0x38
#define H_KERNEL_CRC	0x3c
#define H_FS_SIZE	0x40
#define H_FS_FILEOFS	0x44
#define H_FS_CRC	0x48
#define H_PRODUCT	0x6c
#define H_UBOOT_CRC	0x98
#define H_CRC		0xa4
#define H_BUILD		0xa8
#define H_INNER_MAGIC	0xf4
#define H_SLOT_START	0x1f0
#define H_SERIAL	0x1f4
#define H_NEW		0x1f8
#define H_CRC2		0x1fc

#define PRODUCT		"ZXSLC SR1010"

static const uint8_t outer_magic[16] = {
	0x99,0x99,0x99,0x99, 0x44,0x44,0x44,0x44,
	0x55,0x55,0x55,0x55, 0xaa,0xaa,0xaa,0xaa,
};
static const uint8_t inner_magic[16] = {
	0x33,0x33,0x33,0x33, 0x66,0x66,0x66,0x66,
	0x99,0x99,0x99,0x99, 0xcc,0xcc,0xcc,0xcc,
};

#define KERNEL_SLOT_OFFSET 0x600000

static uint32_t crc_table[256];

static void crc_init(void)
{
	for (uint32_t i = 0; i < 256; i++) {
		uint32_t c = i;
		for (int k = 0; k < 8; k++)
			c = (c & 1) ? 0xedb88320u ^ (c >> 1) : c >> 1;
		crc_table[i] = c;
	}
}

/* Running CRC: start from 0xffffffff and invert the result at the end. */
static uint32_t crc32_update(uint32_t c, const void *buf, size_t len)
{
	const uint8_t *p = buf;

	while (len--)
		c = crc_table[(c ^ *p++) & 0xff] ^ (c >> 8);
	return c;
}

static uint32_t crc32(const void *buf, size_t len)
{
	return crc32_update(0xffffffffu, buf, len) ^ 0xffffffffu;
}

static uint32_t rd32(const uint8_t *p, size_t ofs)
{
	return p[ofs] | ((uint32_t)p[ofs + 1] << 8) |
	       ((uint32_t)p[ofs + 2] << 16) | ((uint32_t)p[ofs + 3] << 24);
}

static void wr32(uint8_t *p, size_t ofs, uint32_t v)
{
	p[ofs] = v;
	p[ofs + 1] = v >> 8;
	p[ofs + 2] = v >> 16;
	p[ofs + 3] = v >> 24;
}

__attribute__((noreturn)) static void die(const char *msg)
{
	fprintf(stderr, "zte-fwslot: %s: %s\n", msg, strerror(errno));
	exit(1);
}

/* Read a sysfs attribute of an MTD device as an unsigned value. */
static long mtd_sysfs_u(int index, const char *attr)
{
	char path[64], buf[32];
	int fd, n;

	snprintf(path, sizeof(path), "/sys/class/mtd/mtd%d/%s", index, attr);
	fd = open(path, O_RDONLY);
	if (fd < 0)
		return -1;
	n = read(fd, buf, sizeof(buf) - 1);
	close(fd);
	if (n <= 0)
		return -1;
	buf[n] = 0;
	return strtol(buf, NULL, 0);
}

/* Parse /dev/mtdN or mtdN into an MTD index, or -1 if non-standard path. */
static int mtd_parse_index(const char *dev)
{
	const char *p = strrchr(dev, '/');
	char *end = NULL;
	long idx;

	p = p ? p + 1 : dev;
	if (strncmp(p, "mtd", 3) != 0 || !isdigit((unsigned char)p[3]))
		return -1;
	idx = strtol(p + 3, &end, 10);
	if (!end || *end != '\0' || idx < 0 || idx > 255)
		return -1;
	return (int)idx;
}

struct mtd {
	int fd;
	struct mtd_info_user info;
};

static void mtd_open_path(struct mtd *m, const char *path, bool writable)
{
	m->fd = open(path, writable ? O_RDWR : O_RDONLY);
	if (m->fd < 0)
		die(path);
	if (ioctl(m->fd, MEMGETINFO, &m->info) < 0)
		die("MEMGETINFO");
	if (!m->info.erasesize || m->info.erasesize > MAX_ERASE_SIZE) {
		errno = EINVAL;
		die("unsupported MTD erasesize");
	}
}

static bool mtd_bad(struct mtd *m, uint64_t ofs)
{
	long long o = ofs;

	return ioctl(m->fd, MEMGETBADBLOCK, &o) > 0;
}

/*
 * Both the vendor U-Boot and the kernel locate the payload by skipping the
 * blocks the bad block table lists, so a block that cannot be written must be
 * listed there, or everything behind it would be read from the wrong place.
 */
static void mtd_mark_bad(struct mtd *m, uint64_t ofs)
{
	long long o = ofs;

	if (ioctl(m->fd, MEMSETBADBLOCK, &o) < 0)
		perror("  could not mark the block bad");
}

static int mtd_erase(struct mtd *m, uint64_t ofs)
{
	struct erase_info_user e = { .start = ofs, .length = m->info.erasesize };

	ioctl(m->fd, MEMUNLOCK, &e);
	return ioctl(m->fd, MEMERASE, &e);
}

static void mtd_read(struct mtd *m, uint64_t ofs, void *buf, size_t len)
{
	if (lseek(m->fd, ofs, SEEK_SET) < 0 || read(m->fd, buf, len) != (ssize_t)len)
		die("mtd read");
}

/*
 * Scan a slot for its version header. The header is a single block carrying
 * the inner magic at +0xf4 and a CRC over [0:0xa4] at +0xa4. Returns the
 * block offset within the slot, or -1, and fills *serial when found.
 */
static long slot_scan(struct mtd *m, uint32_t *serial)
{
	uint8_t hdr[VER_HDR_SIZE];
	uint32_t bs = m->info.erasesize;

	for (uint64_t ofs = 0; ofs + VER_HDR_SIZE <= m->info.size; ofs += bs) {
		if (mtd_bad(m, ofs))
			continue;
		mtd_read(m, ofs, hdr, sizeof(hdr));
		if (memcmp(hdr + H_INNER_MAGIC, inner_magic, 16))
			continue;
		if (crc32(hdr, H_CRC) != rd32(hdr, H_CRC))
			continue;
		if (serial)
			*serial = rd32(hdr, H_SERIAL);
		return ofs;
	}
	return -1;
}

/* A part of the payload and the CRC its version header promises. */
struct region {
	const char *fail;
	uint64_t start, len;
	uint32_t want, crc;
};

static void region_feed(struct region *r, uint64_t pos, const uint8_t *buf,
			size_t n)
{
	uint64_t lo = pos > r->start ? pos : r->start;
	uint64_t end = r->start + r->len;
	uint64_t hi = pos + n < end ? pos + n : end;

	if (lo < hi)
		r->crc = crc32_update(r->crc, buf + (lo - pos), hi - lo);
}

/*
 * Check a slot against the version header the bootloader goes by: the header
 * itself, then the U-Boot, the kernel and (when H_FS_SIZE > 0) the root
 * filesystem. Returns NULL for an intact slot, otherwise what is wrong with it.
 */
static const char *slot_verify(struct mtd *m, const uint8_t *hdr)
{
	uint32_t bs = m->info.erasesize;
	uint64_t body_len = rd32(hdr, H_FW_SIZE);
	uint32_t koff = rd32(hdr, H_KERNEL_FILEOFS);
	uint32_t foff = rd32(hdr, H_FS_FILEOFS);
	uint32_t fsz = rd32(hdr, H_FS_SIZE);
	uint64_t kstart = UBOOT_SIZE + KERNEL_MAGIC_SIZE;
	uint64_t pos = 0, ofs = 0;
	const char *bad = NULL;
	struct region r[3];
	int nr = fsz ? 3 : 2;
	uint8_t *buf;

	if (crc32(hdr, H_CRC) != rd32(hdr, H_CRC) ||
	    crc32(hdr, H_CRC2) != rd32(hdr, H_CRC2))
		return "version header CRC mismatch";
	if (foff < koff)
		return "bad firmware layout";

	r[0] = (struct region){ "U-Boot CRC mismatch", 0, UBOOT_SIZE,
				rd32(hdr, H_UBOOT_CRC), 0xffffffffu };
	r[1] = (struct region){ "kernel CRC mismatch", kstart,
				rd32(hdr, H_KERNEL_SIZE),
				rd32(hdr, H_KERNEL_CRC), 0xffffffffu };
	r[2] = (struct region){ "root filesystem CRC mismatch",
				kstart + (foff - koff), fsz,
				rd32(hdr, H_FS_CRC), 0xffffffffu };
	if (body_len > m->info.size)
		return "bad firmware layout";
	for (int i = 0; i < nr; i++)
		if (r[i].start + r[i].len > body_len)
			return "bad firmware layout";

	buf = malloc(bs);
	if (!buf)
		return "out of memory";
	while (pos < body_len) {
		size_t n = body_len - pos < bs ? body_len - pos : bs;

		if (ofs + bs > m->info.size) {
			bad = "payload runs past the end of the slot";
			break;
		}
		if (mtd_bad(m, ofs)) {
			ofs += bs;
			continue;
		}
		if (pread(m->fd, buf, n, ofs) != (ssize_t)n) {
			bad = "read error";
			break;
		}
		for (int i = 0; i < nr; i++)
			region_feed(&r[i], pos, buf, n);
		pos += n;
		ofs += bs;
	}
	free(buf);
	if (bad)
		return bad;
	for (int i = 0; i < nr; i++)
		if ((r[i].crc ^ 0xffffffffu) != r[i].want)
			return r[i].fail;
	return NULL;
}

/* Map the package file and verify the CRCs the bootloader checks. */
struct package {
	uint8_t *data;
	size_t size;
	const uint8_t *hdr;	/* version header */
	const uint8_t *body;
	uint32_t body_len;
};

static void package_load(struct package *p, const char *path)
{
	FILE *f = fopen(path, "rb");
	long size = 0;
	uint32_t hdr_ofs, body_ofs;

	if (!f)
		die(path);
	if (fseek(f, 0, SEEK_END) < 0 || (size = ftell(f)) < 0 ||
	    fseek(f, 0, SEEK_SET) < 0) {
		fclose(f);
		die("stat package");
	}
	if (size < OUTER_HDR_SIZE + VER_HDR_SIZE) {
		fclose(f);
		errno = EINVAL;
		die("package too small");
	}
	p->data = malloc((size_t)size);
	if (!p->data || fread(p->data, 1, (size_t)size, f) != (size_t)size) {
		fclose(f);
		die("read package");
	}
	fclose(f);
	p->size = (size_t)size;

	if (memcmp(p->data, outer_magic, 16))
		errno = EINVAL, die("not an SR1010 upgrade package");
	hdr_ofs = 0x14 + rd32(p->data, 0x10);
	body_ofs = hdr_ofs + VER_HDR_SIZE;
	if (body_ofs > p->size)
		errno = EINVAL, die("truncated header");
	p->hdr = p->data + hdr_ofs;
	p->body = p->data + body_ofs;
	p->body_len = p->size - body_ofs;

	if (memcmp(p->hdr + H_INNER_MAGIC, inner_magic, 16))
		errno = EINVAL, die("bad version header");
	if (crc32(p->hdr, H_CRC) != rd32(p->hdr, H_CRC) ||
	    crc32(p->hdr, H_CRC2) != rd32(p->hdr, H_CRC2))
		errno = EINVAL, die("header CRC mismatch");
	if (strncmp((const char *)p->hdr + H_PRODUCT, PRODUCT, sizeof(PRODUCT) - 1))
		errno = EINVAL, die("package is not for this product");
	if (rd32(p->hdr, H_FW_SIZE) != p->body_len || p->body_len < UBOOT_SIZE + KERNEL_MAGIC_SIZE)
		errno = EINVAL, die("body size mismatch");

	uint32_t koff = rd32(p->hdr, H_KERNEL_FILEOFS);
	uint32_t ksz = rd32(p->hdr, H_KERNEL_SIZE);
	uint32_t foff = rd32(p->hdr, H_FS_FILEOFS);
	uint32_t fsz = rd32(p->hdr, H_FS_SIZE);

	if (!ksz || (uint64_t)koff + ksz > p->size || (uint64_t)foff + fsz > p->size)
		errno = EINVAL, die("region outside package");
	if (crc32(p->body, UBOOT_SIZE) != rd32(p->hdr, H_UBOOT_CRC))
		errno = EINVAL, die("U-Boot CRC mismatch");
	if (crc32(p->data + koff, ksz) != rd32(p->hdr, H_KERNEL_CRC))
		errno = EINVAL, die("kernel CRC mismatch");
	if (fsz > 0) {
		if (crc32(p->data + foff, fsz) != rd32(p->hdr, H_FS_CRC))
			errno = EINVAL, die("rootfs CRC mismatch");
	} else if (rd32(p->hdr, H_FS_CRC) != 0) {
		errno = EINVAL;
		die("non-zero rootfs CRC on kernel-only package");
	}
}

/*
 * Write one full erase block at or after @ofs, skipping bad blocks, and return
 * the offset after it. The slot is erased beforehand and @buf must hold a full
 * erase block, padded with 0xff by the caller.
 */
static uint64_t write_block(struct mtd *m, uint64_t ofs, const uint8_t *buf)
{
	uint32_t bs = m->info.erasesize;

	while (ofs < m->info.size) {
		if (mtd_bad(m, ofs)) {
			fprintf(stderr, "  skip bad block at %#llx\n",
				(unsigned long long)ofs);
			ofs += bs;
			continue;
		}
		if (lseek(m->fd, ofs, SEEK_SET) < 0 ||
		    write(m->fd, buf, bs) != (ssize_t)bs) {
			fprintf(stderr, "  write failed at %#llx, marking the block bad\n",
				(unsigned long long)ofs);
			mtd_mark_bad(m, ofs);
			ofs += bs;
			continue;
		}
		return ofs + bs;
	}
	errno = ENOSPC;
	die("ran out of good blocks");
	return 0;
}

static uint32_t count_good_blocks(struct mtd *m)
{
	uint32_t bs = m->info.erasesize, good = 0;

	for (uint64_t ofs = 0; ofs < m->info.size; ofs += bs) {
		if (!mtd_bad(m, ofs))
			good++;
	}
	return good;
}

/*
 * Erase every good block of the slot, as the vendor flasher does. A header left
 * behind by an older firmware would otherwise still look valid to the
 * bootloader and take precedence over the new one. Any block that refuses to
 * erase is marked bad so subsequent writes and bootloader reads skip it.
 */
static void erase_slot(struct mtd *m)
{
	uint32_t bs = m->info.erasesize;

	for (uint64_t ofs = 0; ofs < m->info.size; ofs += bs) {
		if (mtd_bad(m, ofs))
			continue;
		if (mtd_erase(m, ofs) < 0) {
			fprintf(stderr, "  erase failed at %#llx, marking the block bad\n",
				(unsigned long long)ofs);
			mtd_mark_bad(m, ofs);
		}
	}
}

static void write_and_verify_slot(struct mtd *m, const struct package *p,
				  uint32_t slot_ofs, uint32_t serial)
{
	uint8_t hdr[VER_HDR_SIZE];
	uint8_t blk[MAX_ERASE_SIZE];
	uint32_t bs = m->info.erasesize, read_serial = 0;
	uint32_t needed_blocks, good_blocks;
	uint64_t ofs = 0, left = p->body_len;
	const uint8_t *src = p->body;
	const char *why;

	needed_blocks = (uint32_t)(((uint64_t)p->body_len + bs - 1) / bs) + 1;
	good_blocks = count_good_blocks(m);
	if (good_blocks < needed_blocks) {
		fprintf(stderr,
			"zte-fwslot: need %u good eraseblocks, only %u available; flash untouched\n",
			needed_blocks, good_blocks);
		errno = ENOSPC;
		die("insufficient good blocks in slot");
	}

	memcpy(hdr, p->hdr, VER_HDR_SIZE);
	wr32(hdr, H_SLOT_START, slot_ofs);
	wr32(hdr, H_SERIAL, serial);
	wr32(hdr, H_NEW, 1);
	/* H_CRC covers [0:0xa4] and is unaffected; H_CRC2 covers the serial. */
	wr32(hdr, H_CRC2, crc32(hdr, H_CRC2));

	erase_slot(m);

	good_blocks = count_good_blocks(m);
	if (good_blocks < needed_blocks) {
		fprintf(stderr,
			"zte-fwslot: only %u good eraseblocks remain after erase (need %u)\n",
			good_blocks, needed_blocks);
		errno = ENOSPC;
		die("ran out of good blocks after erase");
	}

	while (left) {
		const uint8_t *chunk = src;

		if (left < bs) {
			memset(blk, 0xff, bs);
			memcpy(blk, src, (size_t)left);
			chunk = blk;
		}
		ofs = write_block(m, ofs, chunk);
		if (left < bs)
			left = 0;
		else
			left -= bs;
		src += bs;
	}

	/* Version header goes in the next good block after the body. */
	memset(blk, 0xff, bs);
	memcpy(blk, hdr, VER_HDR_SIZE);
	write_block(m, ofs, blk);

	/* Verify both the header scan and payload CRCs read back intact. */
	if (slot_scan(m, &read_serial) < 0 || read_serial != serial)
		errno = EIO, die("header verify failed after flash");
	why = slot_verify(m, hdr);
	if (why) {
		fprintf(stderr, "zte-fwslot: verify after flash failed: %s\n", why);
		exit(1);
	}
}

static int cmd_check_kernel(const char *path)
{
	struct package p;

	package_load(&p, path);
	if (rd32(p.hdr, H_FS_SIZE) != 0) {
		free(p.data);
		errno = EINVAL;
		die("expected kernel-only SR1010 slot package (H_FS_SIZE=0)");
	}
	free(p.data);
	fprintf(stderr, "ok: valid SR1010 kernel-slot package for %s\n", PRODUCT);
	return 0;
}

/*
 * Flash a kernel-only (`sr1010-max`, `H_FS_SIZE=0`) SR1010 slot package
 * directly into a named MTD device (typically `/dev/mtd4` `kernel` @ `0x600000`).
 */
static int cmd_flash_single(const char *dev, const char *path)
{
	struct package p;
	struct mtd m;
	char devpath[64];
	int idx;
	long sys_ofs = -1;
	uint32_t slot_ofs = KERNEL_SLOT_OFFSET;
	uint32_t serial = 0;

	package_load(&p, path);
	if (rd32(p.hdr, H_FS_SIZE) != 0) {
		free(p.data);
		errno = EINVAL;
		die("flash-single only accepts kernel-only SR1010 Max packages (H_FS_SIZE=0)");
	}

	idx = mtd_parse_index(dev);
	if (idx >= 0 && strchr(dev, '/') == NULL)
		snprintf(devpath, sizeof(devpath), "/dev/mtd%d", idx);
	else
		snprintf(devpath, sizeof(devpath), "%s", dev);

	if (idx >= 0) {
		sys_ofs = mtd_sysfs_u(idx, "offset");
		if (sys_ofs >= 0)
			slot_ofs = (uint32_t)sys_ofs;
	}

	mtd_open_path(&m, devpath, true);
	if (p.body_len > m.info.size - m.info.erasesize)
		errno = ENOSPC, die("package larger than target MTD partition");

	slot_scan(&m, &serial);
	serial += 1;

	fprintf(stderr, "flashing single slot %s (start %#x), serial %u, body %#x, fs %#x\n",
		devpath, slot_ofs, serial, p.body_len, rd32(p.hdr, H_FS_SIZE));

	write_and_verify_slot(&m, &p, slot_ofs, serial);

	close(m.fd);
	free(p.data);
	fprintf(stderr, "ok: %s now holds serial %u\n", devpath, serial);
	return 0;
}

#ifdef ZTE_CORE_MULTICALL
int zte_fwslot_main(int argc, char **argv)
#else
int main(int argc, char **argv)
#endif
{
	crc_init();
	if (argc == 4 && !strcmp(argv[1], "flash-single"))
		return cmd_flash_single(argv[2], argv[3]);
	if (argc == 3 && !strcmp(argv[1], "check-kernel"))
		return cmd_check_kernel(argv[2]);

	fprintf(stderr,
		"usage: zte-fwslot check-kernel <kernel-slot.bin>    verify the kernel slot package\n"
		"       zte-fwslot flash-single <mtd> <package.bin>  write the kernel slot package\n");
	return 1;
}
