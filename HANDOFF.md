# SHANHAI 项目交接总档案

> 本文件是跨 ChatGPT 窗口 / Agent 的项目事实入口。接手前先读本文件，再读各平台仓库的 workflow 和最近提交。不要依赖聊天记录推测状态。
> 更新时间：2026-12-28（初版）

## 1. 仓库与职责

- Android 主构建仓库（含共享 overlay）：https://github.com/caper62985/shanhai-build
- macOS Universal 2 构建仓库：https://github.com/caper62985/shanhai-mac
- Windows x64 构建仓库：https://github.com/caper62985/shanhai-win

Android 仓库的 `overlay/` 是桌面端 workflow 复制/叠加的共享定制来源。三个仓库均以 GitHub main 分支、实际 Commit SHA 和 Actions Run 为准。

## 2. 接手流程（每个 Agent 必须执行）

1. 阅读本文件及对应平台仓库的 `HANDOFF.md`。
2. 查询三个仓库 main 最新 commit、最近 Actions runs、jobs、steps、artifacts；不可沿用旧聊天中的状态。
3. 打开失败 job 的日志，定位第一个真实失败点；不要只根据最终红叉猜测。
4. 修改前确认目标文件当前内容和 SHA；不要覆盖其他 Agent 的新提交。
5. 每项修改单独提交，记录完整 Commit SHA、修改文件、目的。
6. 重新触发构建并记录新的 Run ID / URL；不得把“提交成功”说成“编译成功”。
7. 构建成功后检查 artifact 存在、文件名/大小/校验信息及架构；无产物不算交付。
8. 实机验证由用户完成或提供结果；CI 成功不等于功能实测通过。

## 3. 版本与当前构建快照

### Android
- 目标版本：`2026.12.28.37`
- 仓库：https://github.com/caper62985/shanhai-build
- 当前已知 Run：[#71](https://github.com/caper62985/shanhai-build/actions/runs/52227988410)
- Commit：`fbd48ee71dae77a587011f2e34334375f5799193`
- 最近已知状态：`in_progress`（本文件初版时）；必须重新查询实时状态。
- 本版本变更：规则页收费权限判断改为复用真实会员套餐判断逻辑。此项尚未由用户实机确认解决“规则/预设按钮无响应”。

### macOS
- 目标：一个 Universal 2 DMG，Intel x86_64 + Apple Silicon arm64；最低 macOS 13。
- 仓库：https://github.com/caper62985/shanhai-mac
- 已知失败 Run 3：https://github.com/caper62985/shanhai-mac/actions/runs/52228844918
- 失败原因：Flutter 3.50.3 不支持 `--no-codesign` 参数。
- 已提交 workflow 修正：`ba3167b942595bc3ba425765828ba90f877d2949`，删除不受支持的参数。
- 修正后的新 Run 状态：初版档案时未确认；接手者必须查询。
- 目标产物：`Shanhai-macOS-Universal-2026.12.28.dmg`。必须检查所有相关 Mach-O 同时包含 x86_64 和 arm64，且最低系统版本不高于 13.0；不能为过 CI 而降级成单架构。

### Windows
- 目标：Windows x64 ZIP。
- 仓库：https://github.com/caper62985/shanhai-win
- 已知 Run 2：https://github.com/caper62985/shanhai-win/actions/runs/52228896676
- 初版档案时状态未最终确认；接手者必须查询。
- 目标产物：`Shanhai-Windows-x64-2026.12.28.zip`；检查 PE 架构为 x64 并验证 ZIP 内容。

## 4. 不可破坏的产品要求

### 收费版 / 免费版
- 0415 是收费版规则页可用基准。规则页、预设页和相关依赖优先按 0415 已验证实现恢复/对照，不要另起炉灶重写。
- 收费版范围：国家优选、自定义规则分组新建/编辑、AI 分组编辑、导入规则、预设选择等。
- 免费版现有逻辑必须保持不变；不得为了修收费版而改变免费版行为。
- 当前用户反馈：12.28.36 编译成功但规则和预设按钮无响应；12.28.37 只修正了会员套餐判断，仍须实机验证。若仍无响应，沿入口、导航、回调、状态及服务调用链排查。

### 自动优选
- 收费版选定国家后，只测速该国家节点并切换到最低延迟节点。
- 每 10 分钟复测；当前节点比最快节点慢 100ms 以上才切换；当前节点失效则立即切换。
- 免费版自动优选现有逻辑不可改。

### 节点 / 网络 / UI
- 同域名不同名称或不同配置的节点全部保留、显示、可切换；禁止按入口域名、服务器域名或 IP 去重。只有完全相同配置才可去重。
- Tailscale 必须保留；不得为了缩小包或规避构建问题擅自删除。
- App 自身订阅/流量请求必须绕过 VPN（DIRECT）；VPN 连接时也能刷新，并明确提示成功/失败。
- 选中节点同时显示“当前使用”和延迟值。
- App 名称、桌面标签和 App 内名称统一为“山海”，不显示“山海 SH”。
- App Logo 使用已确定的蓝色玻璃风格图；会员中心底部移除 FlClash 字样。
- 关于页参考 0415；版本检查地址：`https://shanhai.xyz.ci/shanhai/update.json`。

## 5. 交付与验证标准

每个构建任务都要记录：
- 平台、版本号、目标架构、需求/问题编号
- 修改文件与简述
- Commit SHA 和 GitHub commit URL
- Actions workflow、Run ID、Run URL
- Job / step 结果及失败日志关键原因
- Artifact 名称、下载地址、文件大小、SHA-256（若 workflow 提供）
- 静态/自动验证结果
- 用户实机测试结果（未测必须明确写“待实测”）

状态只能使用：待开始 / 排队 / 运行中 / 编译成功 / 编译失败 / 产物已核验 / 实机通过 / 实机未通过。禁止把不同阶段混为一谈。

## 6. 每次构建记录模板

```md
### YYYY-MM-DD | 平台 | 版本
- 需求：
- 修改：
- 文件：
- Commit：
- Actions Run：
- 编译状态：
- 失败原因/修复：
- Artifact：
- SHA-256：
- 自动验证：
- 实机验证：
- 下一步：
```

## 7. 安全与协作

- 不要把密码、Token、私钥、订阅链接、客户数据写进交接文档或提交。
- 不要假设不同 Agent 的聊天上下文共享；GitHub 中的文档、提交、workflow 和 artifacts 才是可交接依据。
- 多 Agent 并行时，先确认文件所有权和最新 SHA；避免同时改同一文件。涉及同一功能时先协调再写。
- 每次结束工作前更新本文件及平台子档案；重要失败也要记录，避免重复踩坑。

## App 版本号规则（正式构建强制执行）
- Android 正式 App 版本号按对应正式 APK workflow 的运行次数递增，格式为 `MM.DD.RUN`。
- 例如 2026-12-28 的第 74 次正式 APK workflow 运行，版本号为 `12.28.74`。
- 只计算正式 App 构建 workflow 的 run number；HANDOFF/README/BUILD-LOG 等文档提交触发的 Actions 运行、桌面端 workflow 运行、测试 workflow、取消的非正式任务均不占用 Android App 版本号。
- 如某次正式 App 构建失败，该正式构建 run number 仍然消耗，不回收、不复用；下一次正式构建使用下一个 run number，确保版本唯一且可追溯。
- 开始正式构建前，先查询正式 APK workflow 的最新 run number，并按当日日期生成版本号；不得拿仓库总提交数、跨平台 Actions 次数或其他 workflow 的 run number 代替。
- 同一正式构建的 APK 文件名、应用 build-name/build-number、关于页版本和发布记录必须一致。若桌面端版本另有约定，单独记录，不擅自套用 Android 版本号。
