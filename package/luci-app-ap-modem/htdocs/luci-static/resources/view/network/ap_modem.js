'use strict';
'require view';
'require uci';
'require form';
'require rpc';
'require ui';

var applyConfig = rpc.declare({
	object: 'luci.ap_modem',
	method: 'apply',
	expect: { ok: false }
});

var getStatus = rpc.declare({
	object: 'luci.ap_modem',
	method: 'status',
	expect: { ok: true }
});

function notifyFailure() {
	ui.addNotification(null, E('p', {},
		_('AP / modem configuration could not be applied. Check the management addresses and the system log.')), 'error');
}

return view.extend({
	load: function() {
		return Promise.all([uci.load('ap_modem'), getStatus()]);
	},

	handleSaveApply: function(ev, mode) {
		return this.handleSave(ev).then(function() {
			document.addEventListener('uci-applied', function() {
				applyConfig().then(function(ok) {
					if (!ok)
						notifyFailure();
				}, notifyFailure);
			}, { once: true });
			ui.changes.apply(mode == '0');
		});
	},

	render: function(data) {
		var m, s, o, ss;
		if (!data[1])
			notifyFailure();

		m = new form.Map('ap_modem', _('Access AP / Modem'),
			_('Allows clients in the local network to access AP or modem on different subnet.'));

		/* --- 全局开关 -------------------------------------------------- */

		s = m.section(form.NamedSection, 'config', 'ap_modem', _('Global Settings'));
		s.anonymous = true;
		s.addremove = false;

		o = s.option(form.Flag, 'enabled', _('Enable'));
		o.rmempty = false;

		/* --- LAN / WAN 两个标签页 -------------------------------------- */

		s = m.section(form.NamedSection, 'config', 'ap_modem', _('Interface Settings'));
		s.anonymous = true;
		s.addremove = false;

		[
			{
				id: 'lan',
				title: _('LAN'),
				subtitle: _('AP on LAN side'),
				placeholder: '192.168.31.254',
				example: _('<br>For example, you want to access the AP, its IP address is 192.168.31.1, ' +
					'but the client and the router are not in its subnet, so it cannot be connected. ' +
					'Then you can add 192.168.31.254 here, the client will be able to access 192.168.31.1 ' +
					'after saving and applying.')
			},
			{
				id: 'wan',
				title: _('WAN'),
				subtitle: _('AP / Modem on WAN side'),
				placeholder: '192.168.1.254',
				example: _('<br>For example, you want to access the modem, its IP address is 192.168.1.1, ' +
					'but because it uses PPPoE bridge mode, so it cannot be connected. ' +
					'Then you can add 192.168.1.254 here, the client will be able to access 192.168.1.1 ' +
					'after saving and applying.')
			}
		].forEach(function(vif) {
			s.tab(vif.id, vif.title);

			o = s.taboption(vif.id, form.SectionValue, '__' + vif.id + '__',
				form.NamedSection, vif.id, null,
				vif.subtitle,
				_('Here add the IP address of the same subnet as the target device, but not the same as the target device. ' +
				  '<br>Do not add IPs already used by other devices.') + vif.example);

			ss = o.subsection;
			ss.anonymous = true;

			/*
			 * 接受裸地址、IP/前缀、IP/掩码三种写法，ipmask4 正好是这个并集。
			 * init 脚本会把裸地址按 /24 归一，和 placeholder 保持一致。
			 */
			o = ss.option(form.DynamicList, 'ipaddr', _('Virtual IP'),
				_('Supports "IP/MASK", "IP/PREFIX", and pure "IP" format, pure "IP" assumes a prefix of 24 bits'));
			o.datatype = 'ipmask4';
			o.placeholder = vif.placeholder;
		});

		return m.render();
	}
});
