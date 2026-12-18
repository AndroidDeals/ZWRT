# Honk 节点与分流模板

这套配置来自 SR1010 Max 上使用的 Honk r4 设置。`node.dae` 包含订阅和 13 个策略组，`route.dae` 包含流量规则，`dns.dae` 包含 DNS 规则。三个文件配套使用。

**Honk 首次安装默认关闭。** 在 LuCI 的 daeuniverse 插件中选择 Honk 核心。固件不预设服务组或出口；模板需要手动导入。公开源码和镜像不包含私人订阅、节点凭据或面板令牌。

1. 把 [`node.dae`](node.dae) 里的 `https://subscription.example.invalid/replace-me` 换成自己的订阅地址，保留 `自用` 标签和 `route: direct`。地区组按节点名中的国旗筛选，没有匹配时回退到 `Proxy`。
2. 备份路由器 `/etc/daeuniverse/honk/config.d/` 中原有的 `node.dae`、`route.dae` 和 `dns.dae`，再将模板的三个文件放入该目录。默认主配置 `config.dae` 会加载 `config.d/*.dae`；备份文件请放在这个目录之外，避免重复加载。
3. 在 LuCI 的 daeuniverse 页面应用设置，确认订阅已加载节点、`Proxy` 有可用出口，再检查客户端上网是否正常。如果启用后上网异常，可先关闭 Honk，再恢复备份。

订阅下载走直连，不依赖订阅里的节点。流量规则保留内网管理、国内网络和 Windows 更新直连，其余流量按服务分组或默认走 `Proxy`。DNS 保留 IPv6 优先；`自用` 订阅产生的节点域名通过直连 DoH 解析，以便节点服务器优先使用 IPv6，并保留 IPv4 回退。其他域名的本地上游走直连、远程上游走 `Proxy`，所以代理组没有可用节点时，远程 DNS 也可能不可用。这套规则使用 Honk 的 GeoIP 和 Geosite 数据，路由器需已有这两份数据。

实机曾验证 AnyTLS、VLESS 和 Hysteria2 节点可用，AI、Telegram、YouTube、Netflix、GitHub、Microsoft 和 Cloudflare CDN 流量能命中各自规则。Netflix 的验证覆盖网页连通和规则命中。Cloudflare CDN 规则按明确域名匹配，避免把共享 IP 上的其他网站一起划入该组。

如果旧版核心因 Hysteria2 分享链接里的空 `pinSHA256=` 拒绝加载，可以移除这个空参数。已有的有效 pin、SNI 和证书校验选项应保留。
