# 发布 ReBlood

[发布工作流](../../.github/workflows/release.yml) 仅在推送 `vX.Y.Z` 标签时触发，单次运行完成验证、打包、汇总与公开发布。

1. 确认 `package.blood` 和 `main.blood` 中的 `VERSION` 相同，然后推送对应的 `vX.Y.Z` 标签。
2. CI 在三个原生平台（macOS arm64、Linux arm64、Linux x86_64）运行测试、构建并执行安装演练，生成六个附件：`reblood-<version>-<host>.tar.gz`（三份）、绑定当前版本的 `install.sh`、`reblood.rb` 和 `SHA256SUMS.txt`。
3. 所有平台构建并校验通过后，自动创建 GitHub Release 并同步 `Chanzhaoyu/homebrew-tap`。

发布任务使用 `contents: write` 创建 GitHub Release。若它是最新版，且仓库 Secrets 中已配置 `HOMEBREW_TAP_TOKEN`（对 `Chanzhaoyu/homebrew-tap` 有 `Contents: Read and write` 权限），工作流还会自动把 Linux Formula 和 macOS Cask 推送到 [Chanzhaoyu/homebrew-tap](https://github.com/Chanzhaoyu/homebrew-tap) 的 `Formula/reblood.rb` 和 `Casks/reblood.rb`。配方中的三组 SHA-256 均来自本次归档。安装命令见[安装说明](../install.md)。

如果未配置 `HOMEBREW_TAP_TOKEN` 或推送失败，Release 仍会公开。请从该 Release 下载 `reblood.rb` 和 `SHA256SUMS.txt`，校验后用 `sh scripts/homebrew-cask.sh reblood.rb > Casks/reblood.rb` 生成 Cask，手动提交到 `Chanzhaoyu/homebrew-tap`，无需重复发布。首次发布后应在干净环境验证 README 中的安装命令。
