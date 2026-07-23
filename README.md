# FKCommdX

[English](README_EN.md) | 简体中文

[![CI](https://github.com/Eleven-CZ/FKCommdX/actions/workflows/ci.yml/badge.svg)](https://github.com/Eleven-CZ/FKCommdX/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/Eleven-CZ/FKCommdX)](https://github.com/Eleven-CZ/FKCommdX/releases/latest)
[![License](https://img.shields.io/github/license/Eleven-CZ/FKCommdX)](LICENSE)

FKCommdX 是一个轻量、原生的 macOS 菜单栏工具，为 Finder 增加类似 Windows 的文件剪切与粘贴体验。

在 Finder 中选中文件或文件夹后按 `Command + X`，进入目标文件夹并按 `Command + V`，所选项目就会移动到当前位置。

## 功能

- Finder 文件和文件夹支持 `Command + X` / `Command + V`
- 使用 Finder 原生“移动项目到这里”命令处理移动、冲突和错误
- 菜单栏常驻，无 Dock 图标和主窗口
- 一键开启或关闭快捷键功能
- 支持开机自动启动
- 剪贴板变化、普通复制或按下 `Esc` 时自动取消待剪切状态
- 同时支持 Apple Silicon 和 Intel Mac
- 仅使用公开的 macOS API

## 系统要求

- macOS 11 Big Sur 或更高版本
- “辅助功能”权限，用于监听和转换 Finder 快捷键

## 下载和安装

1. 从 [Releases](https://github.com/Eleven-CZ/FKCommdX/releases/latest) 下载最新的 `FKCommdX-*-universal.zip`。
2. 解压并将 `FKCommdX.app` 移动到 `/Applications`。
3. 第一次打开时，右键点击 App 并选择“打开”。
4. 根据提示前往“系统设置 → 隐私与安全性 → 辅助功能”，允许 FKCommdX。

> 当前公开构建使用临时签名，尚未使用 Apple Developer ID 公证。macOS 可能显示无法验证开发者的提示。App 更新后，如果菜单栏显示感叹号，请在“辅助功能”中删除旧的 FKCommdX 条目，再添加并允许 `/Applications/FKCommdX.app`。

## 使用

1. 在 Finder 中选中一个或多个文件、文件夹。
2. 按 `Command + X`。菜单栏会显示待剪切项目数量。
3. 在 Finder 中进入目标文件夹。
4. 按 `Command + V` 完成移动。

以下操作会取消当前待剪切状态：

- 按 `Command + C`
- 在其他应用中按 `Command + X`
- 按 `Esc`
- 使用其他内容替换系统剪贴板

点击菜单栏剪刀图标，可以切换功能状态或设置“开机自动启动”。macOS 13 及以上使用 `SMAppService`；macOS 11–12 使用当前用户的 `~/Library/LaunchAgents`。

## 工作原理

FKCommdX 使用以下公开系统 API：

- `CGEventTap`：监听 Finder 中的键盘事件
- Accessibility API：区分 Finder 文件区域和文本输入区域
- `NSPasteboard`：确认 Finder 已复制的文件项目
- `CGEvent`：将粘贴转换为 Finder 原生 `Command + Option + V`
- `NSStatusItem`：提供菜单栏状态与控制
- `SMAppService`：在 macOS 13 及以上管理登录项

移动本身由 Finder 执行，因此文件冲突、跨磁盘移动和错误提示都保持系统原生行为。

macOS 没有公开 API 可以将待剪切项目显示成 Windows 那样的半透明状态，因此 FKCommdX 在菜单栏中显示待剪切数量。

## 从源码构建

### 使用 Xcode

打开 `FKCommdX.xcodeproj`，选择 `FKCommdX` scheme 后运行或 Archive。

### 使用 Command Line Tools

```bash
chmod +x Scripts/build-app.sh
./Scripts/build-app.sh
open build/FKCommdX.app
```

构建脚本会生成同时支持 Apple Silicon 和 Intel 的 `build/FKCommdX.app`，并进行临时签名。

## 自动构建和发布

推送代码或创建 Pull Request 时，GitHub Actions 会自动编译并验证 App。

推送 `v*` 版本标签时，会自动执行以下流程：

1. 将标签版本写入 App 的 `Info.plist`
2. 构建 Apple Silicon + Intel 通用 App
3. 验证架构与代码签名
4. 生成 ZIP 和 SHA-256 校验文件
5. 创建 GitHub Release 并上传产物

发布新版本示例：

```bash
git tag v1.0.1
git push origin v1.0.1
```

也可以在 GitHub Actions 页面手动运行 Release 工作流并填写版本标签。

## 参与贡献

欢迎提交 Issue 和 Pull Request。修改后请至少运行：

```bash
./Scripts/build-app.sh
codesign --verify --deep --strict build/FKCommdX.app
lipo -info build/FKCommdX.app/Contents/MacOS/FKCommdX
```

## License

[MIT License](LICENSE)

