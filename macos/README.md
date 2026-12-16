# macOS 侧栏补丁与可选启动器

只需修复圆环显示时，应用侧栏补丁即可。已有额度助手的用户也可以单独使用 [Dock 启动器](#dock)。两项均为实验功能。

## 侧栏补丁

适用于 [上游 v0.9.4 Beta](https://github.com/Lorie7813/codex-usage-card/releases/tag/v0.9.4-beta.1) 的原始 `agent.cjs`。补丁基于 Codex Usage Badge contributors 的 [MIT 许可](../LICENSE)，仅更新额度格式和侧栏显示。它不包含安装器，也不会自动更新已安装的助手。

## 验证和应用

在仓库根目录运行以下命令。需要 Git、Node.js 24+ 和下载到当前目录的原版 ZIP。请先阅读[上游安装说明及本机调试端口风险](../docs/macos.md)。

```bash
(
  set -e
  zip=CodexUsageCard-macOS-0.9.4.zip
  echo "e41cbb00fd01b785eb0cac73a946115a35dd2d9a2410c196ec7287ce4b1737f8  $zip" | shasum -a 256 -c -
  work=$(mktemp -d)
  unzip -q "$zip" -d "$work"
  dir="$work/CodexUsageCard-macOS-0.9.4"
  patch="$PWD/macos/sidebar.patch"
  git -C "$dir" apply --check "$patch"
  git -C "$dir" apply "$patch"
  node --check "$dir/agent.cjs"
  echo "$dir"
)
```

命令只修改临时副本。原始校验值仅用于下载的 ZIP。确认差异后，如需使用，在输出目录按上游说明运行 `node manage.cjs install`。已自行修改的安装请先备份。回退可从原始 ZIP 重新解压并按上游说明安装。

验证范围包括原版 ZIP、补丁应用和模拟侧栏。未在全新 Mac 上验证安装与重启。

## Dock

仅适用于 macOS 图形登录会话。Windows 请使用[原有启动助手](../windows/README.md)。Dock 启动器负责打开客户端，额度读取依赖已安装的 macOS 助手。这里不包含其他桌面主题或背景扩展。

| 模式 | 完全退出时 | 运行时 |
| --- | --- | --- |
| 原版，未装启动器 | 官方入口 | 官方入口显示运行指示点 |
| 双图标，安装默认值 | 官方入口和蓝色加号「Codex 增强」 | 两个入口都保留，运行指示点在官方图标下 |
| 单图标，实验性 | 蓝色加号入口 | 切换到官方图标和系统运行指示点 |

运行指示点取决于系统的 Dock 设置。启动器读取本机客户端图标并添加蓝色加号，不写入官方应用。单图标模式监听应用启动和退出事件，完全退出约 3 秒后切回增强入口。每次切换会刷新 Dock，可能短暂闪动或出现两个图标。希望布局稳定时请保留双图标。

### 安装双图标

需要 Xcode 命令行工具、Swift、Python 3 和已安装的官方客户端。先把官方客户端固定在 Dock，再在仓库根目录运行以下命令。

```bash
bash macos/dock/dock.sh install
```

安装脚本会本地编译并临时签名，保存官方 Dock 项到 `~/Library/Application Support/CodexUsageCardDock/original.plist`，再将 `~/Applications/Codex 增强.app` 固定在旁边。已存在同名应用、安装目录或切换任务时会停止，避免覆盖。不要上传本机生成的 plist 文件。

点击增强入口以本机调试端口 `127.0.0.1:39222` 启动。已有连接时复用窗口。客户端已运行但未开启连接时，启动器默认保留窗口，只有明确选择重开才会请求正常退出。重开可能打断任务，请先保存工作。上游自动启动助手有独立的接管策略。调试接口允许本机程序访问客户端，请勿转发端口。

### 切换与回退

以下命令分别执行，按需选择。

| 操作 | 仓库根目录命令 |
| --- | --- |
| 启用单图标登录任务 | `bash macos/dock/dock.sh single` |
| 停用自动切换，恢复双图标 | `bash macos/dock/dock.sh dual` |
| 仅移除 Dock 增强功能，保留官方入口和额度助手 | `bash macos/dock/dock.sh remove` |

移除时会把增强应用和配置移到终端显示的备份目录。若官方应用移动或更名，先恢复双图标并核对官方入口。官方客户端未来的签名、启动参数或界面变化可能影响兼容性。

### 验证

在 Mac 上运行 `bash macos/dock/build.sh` 编译并执行布局测试，运行 `bash macos/dock/test.sh` 用临时用户目录和模拟登录任务测试切换与回退。两项均不安装应用或改写实际 Dock。已在一台 Mac 验证双图标布局和原型的启停切换，仓库安装脚本仅做隔离测试。
