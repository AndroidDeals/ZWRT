# Honk 节点与分流模板

这套配置来自 SR1010 Max 上使用的 Honk r4 设置。`node.dae` 包含订阅和 13 个策略组，`route.dae` 包含流量规则，`dns.dae` 包含 DNS 规则。三个文件配套使用。

**Honk 首次安装默认关闭。** 在 LuCI 的 daeuniverse 插件中选择 Honk 核心。固件不预设服务组或出口；模板需要手动导入。公开源码和镜像不包含私人订阅、节点凭据或面板令牌。

1. 把 [`node.dae`](node.dae) 里的 `https://subscription.example.invalid/replace-me` 换成自己的订阅地址，保留 `自用` 标签和 `route: direct`。地区组按节点名中的国旗筛选，没有匹配时回退到 `Proxy`。
2. 备份路由器 `/etc/daeuniverse/honk/config.d/` 中原有的 `node.dae`、`route.dae` 和 `dns.dae`，再将模板的三个文件放入该目录。默认主配置 `config.dae` 会加载 `config.d/*.dae`；备份文件请放在这个目录之外，避免重复加载。
3. 在 LuCI 的 daeuniverse 页面应用设置，确认订阅已加载节点、`Proxy` 有可用出口，再检查客户端上网是否正常。如果启用后上网异常，可先关闭 Honk，再恢复备份。

订阅下载走直连，不依赖订阅里的节点。流量规则保留内网管理、国内网络和 Windows 更新直连，其余流量按服务分组或默认走 `Proxy`。DNS 使用 `ipversion_prefer: 0`，不偏好任一地址族，保留 IPv4 和 IPv6 查询结果；`自用` 订阅产生的节点域名通过直连 DoH 解析。其他域名的本地上游走直连、远程上游走 `Proxy`，所以代理组没有可用节点时，远程 DNS 也可能不可用。这套规则使用 Honk 的 GeoIP 和 Geosite 数据，路由器需已有这两份数据。

## 双栈 DNS 修复与已知问题

2026-12-26 在 SR1010 Max、Honk `c0c9de7` 上验证：旧模板的 `ipversion_prefer: 6` 对 Google Play、百度等双栈域名返回有地址的 AAAA 响应，但 A 响应为 `NOERROR` 且无地址，导致需要 IPv4 的客户端解析失败。将该项改为 `0` 并重启服务后，LAN 客户端的 A 查询恢复，正常 DNS 下 Google Play（IPv4 和双栈）、Google 登录、Google 首页及百度均返回 HTTP 200；用户也确认恢复。无需关闭 IPv6，也未更换订阅或代理节点。

已有部署需要备份并修改路由器 `/etc/daeuniverse/honk/config.d/dns.dae`，然后重启 `daeuniverse`；更新仓库模板不会自动覆盖设备配置。备份请放在 `config.d/` 外。此修复只调整模板，不修改 Honk 核心，也不声称已修复所有 DNS 或连接问题。

另有独立的运行时健康状态问题尚未解决：实际 TCP 请求命中 `Proxy` 后，手选节点被判为 `selected_member_unavailable` / `capability_or_health_unavailable`，最终以 `no_available_nodes` 失败；同节点的独立连接及手动 IPv4 HTTP 探测却成功。重启 Honk 后，保持同一节点，指定正常 IPv4 的 Google Play 请求恢复。需要继续调查健康状态与选路恢复机制，重启仅是临时缓解，不能据此认定具体源码缺陷已修复。Ozon 的 HTTP 403 反机器人响应也不属于本次 DNS 修复的验证范围。

实机曾验证 AnyTLS、VLESS 和 Hysteria2 节点可用，AI、Telegram、YouTube、Netflix、GitHub、Microsoft 和 Cloudflare CDN 流量能命中各自规则。Netflix 的验证覆盖网页连通和规则命中。Cloudflare CDN 规则按明确域名匹配，避免把共享 IP 上的其他网站一起划入该组。

如果旧版核心因 Hysteria2 分享链接里的空 `pinSHA256=` 拒绝加载，可以移除这个空参数。已有的有效 pin、SNI 和证书校验选项应保留。
