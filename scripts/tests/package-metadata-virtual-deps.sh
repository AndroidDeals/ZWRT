#!/bin/sh
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
tmp=$(mktemp -d)
trap 'rm -f "$tmp/packages" "$tmp/config"; rmdir "$tmp"' EXIT

cat > "$tmp/packages" <<'EOF'
Source-Makefile: package/test/Makefile

Package: impl-a
Version: 1
Depends: @!riscv64
Provides: virtual-runtime
Section: utils
Category: Utilities
Title: First provider
Type: ipkg
Description: First provider
@@

Package: impl-b
Version: 1
Depends:
Provides: virtual-runtime
Section: utils
Category: Utilities
Title: Second provider
Type: ipkg
Description: Second provider
@@

Package: consumer
Version: 1
Depends: +virtual-runtime
Section: utils
Category: Utilities
Title: Consumer
Type: ipkg
Description: Consumer
@@
EOF

perl "$root/scripts/package-metadata.pl" config "$tmp/packages" > "$tmp/config"
grep -q 'config PACKAGE_consumer' "$tmp/config"
grep -q 'select PACKAGE_impl-a if PACKAGE_impl-b<PACKAGE_consumer' "$tmp/config"
grep -q 'depends on !(!PACKAGE_impl-b) || !riscv64' "$tmp/config"
if grep -q 'depends on .*<PACKAGE_consumer' "$tmp/config"; then
	echo 'Provider rank leaked into consumer dependencies' >&2
	exit 1
fi
echo 'Virtual-provider dependency regression: PASS'
