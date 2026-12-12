# macOS 侧栏补丁（实验性）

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
