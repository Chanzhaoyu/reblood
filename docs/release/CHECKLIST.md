# ReBlood 打包、Git Tag 与发布自用清单

> 面向维护者自己查看的速查手册。仓库当前工具链固定为 `blood 0.0.26`，支持三平台：`macos-arm64`、`linux-x86_64`、`linux-arm64`。

---

## 一、发布前检查与改版本号

1. 确认在干净的默认分支（`main`）上且已同步远端：
   ```sh
   git status
   git pull --ff-only
   ```
2. 同步修改版本号（两处必须一致，格式必须是 `X.Y.Z` 稳定版）：
   - `package.blood` 中的 `version: "X.Y.Z"`
   - `main.blood` 中的 `priv const VERSION: str = "X.Y.Z"`
3. 更新 `CHANGELOG.md`（如有变更记录需要）。
4. 跑完整本地检查（会依次执行 `blood pkg fetch`、`check`、`test`、`lint`、release 构建以及全部 shell 端到端测试）：
   ```sh
   bash scripts/check.sh
   ```
   > 只改了代码想快速验证时，也可以先跑 `blood check && blood test`。
5. 确认版本号一致：
   ```sh
   grep -n 'version:' package.blood
   grep -n 'const VERSION' main.blood
   ```
6. 提交发布准备 commit 并推送到 `main`：
   ```sh
   git add -A
   git commit -m "Release v0.1.3"
   git push origin main
   ```

---

## 二、打 Git Tag 并触发 CI 打包（阶段 1：只生成候选包）

推送 `vX.Y.Z` 标签会自动触发 [`.github/workflows/release.yml`](../../.github/workflows/release.yml)：
- `ci`：跑完整 CI 检查
- `package`：在 `macos-15`、`ubuntu-24.04`、`ubuntu-24.04-arm` 三个原生 runner 上各自执行 `bash scripts/package.sh vX.Y.Z dist` 和 `bash tests/install.sh "$PWD/dist"`
- `assemble`：下载三端包，执行 `bash scripts/assemble-release.sh dist`，生成统一校验清单和 Homebrew Formula

```sh
# 替换成你要发布的版本号
VERSION=v0.1.3

git tag -a "$VERSION" -m "ReBlood $VERSION"
git push origin "$VERSION"
```

> 标签推送**不会**直接公开发布 GitHub Release，只会上传名为 `reblood-vX.Y.Z-candidates` 的 Actions Artifact（保留 14 天）。

### 校验 Artifacts 内容
打开 GitHub Actions 对应 run，或用 `gh` 查看，确认 `reblood-vX.Y.Z-candidates` 里包含 **6 个文件**：
- `reblood-X.Y.Z-macos-arm64.tar.gz`
- `reblood-X.Y.Z-linux-x86_64.tar.gz`
- `reblood-X.Y.Z-linux-arm64.tar.gz`
- `install.sh`（已锁定 `release_version=X.Y.Z`）
- `reblood.rb`（内嵌三端 SHA-256）
- `SHA256SUMS.txt`（共 5 行校验值）

---

## 三、公开发布 Release & 同步 Homebrew Tap（阶段 2）

确认候选包无误后，**在同一个远程 tag 上**手动触发 `publish=true`：

```sh
gh workflow run release.yml --ref v0.1.3 -f publish=true
```

查看运行状态：
```sh
gh run list --workflow=release.yml --limit 5
gh run watch
```

该工作流会重新执行测试与打包，然后：
1. 校验 `SHA256SUMS.txt` 与 `ruby -c dist/reblood.rb`。
2. 创建 GitHub Release `v0.1.3` 并上传全部 6 个资产。
3. 若该版本是 `releases/latest`，自动更新默认分支的：
   - `Formula/reblood.rb`（Linux Homebrew Formula）
   - `Casks/reblood.rb`（macOS Homebrew Cask，通过 `sh scripts/homebrew-cask.sh dist/reblood.rb` 生成）
   - 并以 `github-actions[bot]` 提交 push 到 `main`。

---

## 四、发布后验证

1. 检查 Release 页面与资产：
   ```sh
   gh release view v0.1.3
   ```
2. 本机/干净环境验证安装与版本：
   ```sh
   # Shell 安装
   curl -fsSL https://github.com/Chanzhaoyu/reblood/releases/latest/download/install.sh | sh
   reblood --version

   # 或自更新
   reblood update

   # 或 Homebrew
   brew update
   brew upgrade --cask reblood   # macOS
   brew upgrade --formula reblood # Linux
   ```
3. 把 bot 更新 Homebrew 的提交拉回本地：
   ```sh
   git pull --ff-only
   ```

---

## 五、本地手动打包（仅用于调试当前平台）

如需在本地验证打包脚本（**不要**用全新目录以外的位置，脚本要求输出目录不存在）：

```sh
# 1. 打当前平台的包（如 macos-arm64）
bash scripts/package.sh v0.1.2 dist-local

# 2. 用该包做本地安装演练
bash tests/install.sh "$PWD/dist-local"

# 3. 验证三端合包逻辑（需要先凑齐三端归档）
bash scripts/assemble-release.sh /path/to/staging_dir

# 4. 清理临时输出
rm -rf dist-local
```

> `scripts/package.sh` 只会构建当前运行机器对应的平台，且会严格校验：
> - tag 必须符合 `^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$`
> - tag 版本必须等于 `package.blood` 和构建出的 `./reblood --version`
> - `blood --version` 必须匹配 `blood 0.0.26 `

---

## 六、常见问题与回滚

### 1. 打错 tag（还没公开发布）
```sh
git tag -d v0.1.3
git push origin :refs/tags/v0.1.3
# 修复问题并重新 push commit 后，重新打 tag 推送
```

### 2. 默认分支开了保护，bot 推送 Formula/Cask 失败
此时 GitHub Release 可能已经公开，无需重发。手动同步并提 PR：
```sh
gh release download v0.1.3 -p reblood.rb -p SHA256SUMS.txt -D /tmp/reblood-rel
(cd /tmp/reblood-rel && grep ' reblood.rb$' SHA256SUMS.txt | shasum -a 256 -c -)
cp /tmp/reblood-rel/reblood.rb Formula/reblood.rb
sh scripts/homebrew-cask.sh Formula/reblood.rb > Casks/reblood.rb
ruby -c Formula/reblood.rb && ruby -c Casks/reblood.rb
git checkout -b chore/homebrew-v0.1.3
git add Formula/reblood.rb Casks/reblood.rb
git commit -m "Update Homebrew formula for v0.1.3"
git push -u origin chore/homebrew-v0.1.3
```

### 3. `package.sh` 报错 `Tag differs from package.blood` 或 `executable version`
检查 `package.blood` 的 `version` 和 `main.blood` 的 `VERSION` 常量是否都改成了和 tag 一致的 `X.Y.Z`。
