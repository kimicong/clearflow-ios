# App Review 审核说明

## 应用用途

ClearFlow for iOS 是 Safari Web Extension 的原生配套 App。用户通过 App 管理本地过滤规则，并在 Safari 的 x.com / twitter.com 网页中折叠或隐藏低质量内容。它不提供 VPN、设备级广告拦截，也不修改 X 官方 App。

## 审核操作步骤

1. 启动 App，完成三页引导。
2. 在 iOS 系统设置中进入 Safari > 扩展，启用净流 ClearFlow，并允许访问 x.com。
3. 在 App 的“规则 > 关键词”中添加一个测试词，例如 `review-test-keyword`。
4. 返回“总览 > 试用关键词规则”，输入包含该词的文本，可立即看到本地命中结果。
5. 使用 Safari 打开 x.com。正常公开时间线和回复会按启用的规则在本地处理。无需登录净流 ClearFlow；若审核环境没有 X 账号，可使用第 3–4 步验证规则管理功能。
6. “记录”页展示最近 200 条本地命中记录，可清空；“设置”页可恢复默认。

## macOS 补充步骤

1. 启动 Mac App，完成引导，点击“启用 Safari 扩展”。
2. 在 Mac Safari 的“设置 > 扩展”中启用净流 ClearFlow，并在“编辑网站”中将 x.com 和 twitter.com 设为“允许”。
3. 使用 Mac Safari 打开 x.com。扩展弹窗会显示本地过滤状态与统计。
4. Mac App 使用原生侧边栏，Command–1 至 Command–4 可切换总览、规则、记录和设置。

## 权限与数据

- 网站权限仅用于 x.com 和 twitter.com。
- nativeMessaging 仅用于 Safari 扩展后台脚本与随附原生扩展交换本机配置和统计。
- App Group 仅包含 App 与 Safari 扩展之间的共享设置、记录和统计。
- 无账号系统、无订阅、无第三方支付、无追踪、无广告 SDK、无分析 SDK、无远程动态代码。
- 不读取 X 密码或私信，不上传 X Cookie、授权令牌、完整 GraphQL 响应或浏览历史。
- 不额外发起 X API 请求；不下载远程规则；不提供原生 X 拉黑、静音或社区举报。
- 命中记录仅在本机保存用户名、规则原因和最多 140 字摘要，用户可清空。

## 第三方内容与许可

过滤引擎和公共规则来自 MIT 许可的 KeepXClean 开源项目：
https://github.com/KeepXClean/keepxclean

MIT 许可保留在源代码 `ThirdPartyLicenses/KeepXClean-LICENSE.txt` 和 App 的“设置 > 开源许可与致谢”中。原创图标、SwiftUI 界面与原生代码为本版本新实现。应用与 X Corp. 无隶属或背书关系。

## 发布前检查

- 隐私政策：https://kimicong.github.io/clearflow-ios/privacy.html
- 支持页面：https://kimicong.github.io/clearflow-ios/support.html
- 版权主体：2026 HuiCong Yin。
- App Privacy 选择不追踪；本应用自身不向开发者传输数据，因此本地设置和记录不作为“收集”披露。X 作为独立第三方按照其自身政策处理正常网站访问。
- 使用本目录中的原创图标、iPhone/iPad 截图及 `Mac/` 中的 macOS 截图；不要混用原 Chrome 版的黑盾 X 图标。
