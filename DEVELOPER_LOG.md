# BetterMagic 开发者日志

## 2026-06-08 - v0.3.0 发布链路

### 用户可见变更

- 增加 Sparkle 更新检查入口，为后续版本自动更新打基础。

### 发布工程变更

- 打包脚本支持 Developer ID Application 签名、公证、staple 和 DMG 公证。
- 新增 tag 触发的 GitHub Actions release workflow，用于生成 notarized
  ZIP/DMG、GitHub Release 和 Sparkle appcast。
- `v0.3.0` 是自动更新引导版本；已经安装旧版本的用户仍需手动安装一次。

## 2026-06-01 - v0.1.0 本地 MVP

### 用户可见变更

- 增加 Magic Mouse 默认五件套手势。
- 修复本地重新构建后辅助功能权限识别异常的问题。
- 修复设置窗口未自动置于前台的问题。
- 优化 Mission Control 和显示桌面的动作执行方式。
- 扩展本地诊断页面，不保存触点坐标。

### 已修复根因

- 本地 ad-hoc 签名会在每次构建后改变应用 `cdhash`，导致辅助功能信任记录
  实际失效。现在 `scripts/install-app.sh` 会使用可用的 Apple Development
  证书安装本地版本。
- Mission Control 和显示桌面最初通过模拟快捷键执行，行为受系统快捷键配置
  影响。现在改用 `CoreDockSendNotification`，实现方式参考 MIT 许可的
  LinearMouse。
- 早期轮询逻辑会重复释放多点触控设备对象。现在设备生命周期由保留的
  Core Foundation 设备列表负责管理。

### 本地验证

- `swift test`：32 个测试通过。
- 重复安装后，稳定签名要求验证通过。
- `codesign --verify --deep --strict`：通过。
- `spctl --assess --type execute`：本地通过。
- Magic Mouse 真机诊断记录：
  - 触点帧数：`14773`
  - 最大触点数量：`3`
  - 已识别手势：`6`
  - 已执行动作：`6`
  - 最近动作：`Mission Control`
  - 最近错误：无

### 后续发布工作

- 官网正式分发前仍需使用 Developer ID Application 签名并完成公证。
- 发布前需分别使用 Lightning 和 USB-C 充电款 Magic Mouse 完成回归测试。
