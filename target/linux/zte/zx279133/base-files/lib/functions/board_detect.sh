# SPDX-License-Identifier: GPL-2.0-only

validate_board_json() {
	local ports

	# LuCI derives the MAX physical ports from these board definitions.
	ports="$(jsonfilter -q -i "$1" \
		-e '@.network.wan.device' \
		-e '@.network.lan.ports[0]' -e '@.network.lan.ports[1]' \
		-e '@.network.lan.ports[2]' -e '@.network.lan.ports[3]')" || return 1
	printf '%s\n' "$ports" | grep -q '^$' && return 1
	[ "$(printf '%s\n' "$ports" | wc -l)" -eq 5 ]
}
