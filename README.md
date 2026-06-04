# BetterMaigc

BetterMaigc 是面向 macOS 15 及更高版本的 Magic Mouse 菜单栏增强工具。它在本机内存中读取触点帧，为 Lightning 和 USB-C 充电款 Magic Mouse 增加可配置手势。

## MVP 功能

首次安装默认不启用任何手势。用户可以从“三指操作”中按需添加以下手势，并为每个手势选择动作：

| 当前支持的手势 |
| --- |
| 三指轻点 |
| 三指左滑 |
| 三指右滑 |
| 三指上滑 |
| 三指下滑 |

设置窗口支持全局映射、继承全局设置的单应用覆盖、自定义快捷键录制、打开应用和登录启动。二指与四指操作已在界面中预留，后续版本再逐步加入。

## 隐私与分发

- 触点轨迹仅在内存中用于识别，不写入磁盘，不上传。
- 配置保存在 `~/Library/Application Support/BetterMaigc/config.json`。
- 项目依赖 Apple 私有 `MultitouchSupport.framework`，因此不以 Mac App Store 上架为目标。
- 私有框架可能随 macOS 更新变化，每次系统升级后都需要真机回归。

## 本地构建

要求：

- macOS 15+
- Xcode 26.3+
- 一只已连接的充电款 Magic Mouse，用于真机验证

运行测试：

```bash
swift test
```

使用 Xcode 开发时，直接打开仓库根目录的 `Package.swift`。SwiftPM 会提供
`BetterMaigcApp`、`BetterMaigcCore` 和 `BetterMaigcCoreTests` 三个 target。

生成本地签名的应用：

```bash
./scripts/build-app.sh
open build/BetterMaigc.app
```

生成当前版本 zip 和 DMG 发布包：

```bash
./scripts/package-release.sh
```

连接 Magic Mouse 后执行启动冒烟检查：

```bash
./scripts/smoke-launch.sh 10
```

安装到“应用程序”目录时，使用稳定的 Apple Development 证书签名：

```bash
./scripts/install-app.sh
```

如果此前安装过临时签名版本，首次迁移时清除旧的辅助功能记录：

```bash
./scripts/install-app.sh --reset-accessibility
```

首次打开后，根据引导在“系统设置 > 隐私与安全性 > 辅助功能”中授权 BetterMaigc。

## 官网发布

正式发布需要 `Developer ID Application` 证书和 `notarytool` keychain profile：

```bash
export DEVELOPER_ID_APPLICATION="Developer ID Application: Example (TEAMID)"
export NOTARY_KEYCHAIN_PROFILE="bettermaigc-notary"
./scripts/notarize-app.sh
```

签名前需要将临时 Bundle ID `com.bettermaigc.BetterMaigc` 和临时更新链接替换为正式值。

## 版本与发布

- 版本记录见 [CHANGELOG.md](CHANGELOG.md)。
- 发布流程见 [docs/RELEASE.md](docs/RELEASE.md)。
- GitHub Release 中的 DMG 适合下载后拖拽安装到 Applications；zip 包可作备用
  下载。`build/` 和 `.build/` 仍保持忽略，不直接提交到源码仓库。
