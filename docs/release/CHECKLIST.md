# ReBlood 发布清单

**推送标签后，GitHub Actions 会自动打包并公开发布。** 在推送前完成版本核对和本地检查。各任务与 Homebrew 权限见[发布流程](README.md)。

## 1. 准备发布提交

在仓库根目录确认当前分支为 `main`、工作区干净，然后同步远端。

```sh
git status --short --branch
git pull --ff-only origin main
```

把 [package.blood](../../package.blood) 的 `version` 和 [main.blood](../../main.blood) 的 `VERSION` 改为同一个稳定版号 `X.Y.Z`，更新 [CHANGELOG.md](../../CHANGELOG.md)。版本号本身不带 `v`，每段数字不加前导零。

```sh
git diff -- package.blood main.blood CHANGELOG.md
bash scripts/check.sh
```

检查通过后，从 `package.blood` 读取版本号，确认显示的标签和程序版本一致。

```sh
tag="v$(awk -F'"' '/^[[:space:]]*version:/ {print $2}' package.blood)"
echo "$tag"
grep 'const VERSION' main.blood
```

提交并推送版本变更。此时只会运行常规 CI。

```sh
git add -- package.blood main.blood CHANGELOG.md
git commit -m "chore: release $tag" && git push origin main
```

## 2. 推送标签

用 `git log -1 --oneline` 确认 `HEAD` 指向已推送的发布提交。在同一终端执行以下命令，只推送本次发布的标签。

```sh
git tag -a "$tag" -m "ReBlood $tag" &&
  git push origin "refs/tags/$tag"
```

打开 [Release ReBlood](https://github.com/Chanzhaoyu/reblood/actions/workflows/release.yml)，查看该标签对应的运行。`package` 和 `windows` 的四个平台构建全部通过后，工作流依次执行 `assemble` 和 `publish`，无需手动启动发布任务。

## 3. 核对发布结果

- [ ] 在 [GitHub Releases](https://github.com/Chanzhaoyu/reblood/releases) 确认标签和发布说明正确。可用 `gh release view "$tag"` 查看详情。
- [ ] 确认八个附件齐全，包括四个平台的归档、独立的 `reblood.exe`、`install.sh`、`reblood.rb` 和 `SHA256SUMS.txt`。可在临时目录下载并核对全部七项校验值。

  ```sh
  assets=$(mktemp -d) &&
    gh release download "$tag" --dir "$assets" &&
    (cd "$assets" && shasum -a 256 -c SHA256SUMS.txt)
  ```

- [ ] 若该版本是最新版，检查 `publish` 中的 Homebrew 同步日志，并确认 [Chanzhaoyu/homebrew-tap](https://github.com/Chanzhaoyu/homebrew-tap) 的 Formula 和 Cask 版本。按[安装说明](../install.md)在干净环境验证安装，核对 `reblood --version`。

## 异常处理

- **打包时报版本不一致**。检查标签指向的提交中 `package.blood` 的 `version` 和 `main.blood` 的 `VERSION`。修复后用新的版本号和标签发布，避免覆盖已有标签。
- **工作流失败**。先用 `gh release view "$tag"` 确认是否已经公开发布。若尚未创建 Release 且只是临时故障，可在 Actions 中重跑失败的任务。
- **Release 已公开，但最新版的 tap 未同步**。检查 `HOMEBREW_TAP_TOKEN` 和 tap 仓库的分支保护规则。确认第 3 步的校验通过后，在同一终端从 ReBlood 根目录生成并检查 Cask。

```sh
sh scripts/homebrew-cask.sh "$assets/reblood.rb" > "$assets/reblood-cask.rb" &&
  ruby -c "$assets/reblood.rb" && ruby -c "$assets/reblood-cask.rb"
```

将 `$assets/reblood.rb` 和 `$assets/reblood-cask.rb` 分别复制到 **Chanzhaoyu/homebrew-tap** 的 `Formula/reblood.rb` 和 `Casks/reblood.rb`。在 tap 仓库提交这两个文件或提 PR，无需重发 Release。

## 可选：本地演练单个平台

使用第 1 步的 `$tag` 即可在推送前演练，无需创建 Git 标签。打包脚本要求输出目录尚不存在。

```sh
(
  set -e
  dir=$(mktemp -d)
  trap 'rm -rf "$dir"' EXIT
  bash scripts/package.sh "$tag" "$dir/dist"
  bash tests/install.sh "$dir/dist"
)
```
