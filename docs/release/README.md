# 发布 ReBlood

[发布工作流](../../.github/workflows/release.yml) 分为打包与公开发布两步。默认分支和目标标签都需要包含该工作流。

1. 确认 `package.blood` 和 `reblood --version` 的版本相同。推送对应的 `vX.Y.Z` 标签后，CI 在三个原生平台构建并执行安装演练，只生成候选附件。
2. 检查 Actions 工件。共六个文件，包括 macOS arm64、Linux arm64、Linux x86_64 三份归档，以及绑定当前版本的 `install.sh`、Homebrew 配方 `reblood.rb` 和 `SHA256SUMS.txt`。
3. 确定公开发布后，用下面的命令在同一个远程标签上启动发布。该操作重新运行测试和打包，发布本次构建的附件。版本号以实际标签为准。

```sh
gh workflow run release.yml --ref v0.1.2 -f publish=true
```

发布任务使用 `contents: write` 创建 GitHub Release。若它是最新版，且仓库 Secrets 中已配置 `HOMEBREW_TAP_TOKEN`（对 `Chanzhaoyu/homebrew-tap` 有 `Contents: Read and write` 权限），工作流还会自动把 Linux Formula 和 macOS Cask 推送到 [Chanzhaoyu/homebrew-tap](https://github.com/Chanzhaoyu/homebrew-tap) 的 `Formula/reblood.rb` 和 `Casks/reblood.rb`。配方中的三组 SHA-256 均来自本次归档。安装命令见[安装说明](../install.md)。

如果未配置 `HOMEBREW_TAP_TOKEN` 或推送失败，Release 仍会公开。请从该 Release 下载 `reblood.rb` 和 `SHA256SUMS.txt`，校验后用 `sh scripts/homebrew-cask.sh reblood.rb > Casks/reblood.rb` 生成 Cask，手动提交到 `Chanzhaoyu/homebrew-tap`，无需重复发布。首次发布后应在干净环境验证 README 中的安装命令。
