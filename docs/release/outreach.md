# 分发与社区草稿

以下内容均未发送、创建或提交。每一项都要先展示最终文案、具体目标与影响，再单独获得授权。OWNER 和 REPO 暂未确定。发布前复查[收录条件与链接](../research.md)，核对实际版本、可访问性及支持平台。

## GitHub 仓库资料

拟用仓库名为 `reblood`。简介和主题会在公开仓库页面展示，并可能触发第三方自动索引。

> Live reload for native Blood programs. Rebuild on save and keep the current process running when compilation fails.

候选 topics 为 `blood-lang`、`live-reload`、`developer-tools`、`cli`。先核对项目链接及公开范围。等待自动索引后再决定是否人工提交。

## GitHub Release

目标为 `OWNER/REPO` 的既有 `v0.1.0` 标签。使用[英文正文](notes.md)。三份附件在[本地演练记录](README.md)中列出。公开发布会使资产可下载并可能通知关注者。不要把本地演练的校验值当成最终值。

## Homebrew tap

拟用独立仓库 `OWNER/homebrew-tap` 和 `Formula/reblood.rb`。创建会增加一个需要持续更新的公开仓库。说明草稿如下。

> Homebrew formula for ReBlood on Apple silicon. Each version downloads a specific ReBlood release archive and checks its SHA-256 digest. The official Blood CLI is required to build your projects.

使用[配方模板](reblood.rb.in)。把 OWNER、REPO 和摘要占位符换为最终值，逐版更新 URL、版本和摘要。只引用经授权发布的归档。当前只校验了 Ruby 语法。尚未创建 tap、运行 brew install、brew test、升级或卸载。发布前先确认目标仓库是否已有同名文件。

## 社区目录

[Bloodawesome](https://github.com/eduardozf/bloodawesome#add-your-project) 优先等自动收录，符合条件仍遗漏时再申请。候选分类为 Developer Tools。若向 [Everything Blood](https://github.com/objcCodingTogether/everything-blood) 提交，可附下面的预览地址。公开提交会在对方项目留下记录。

- Name: ReBlood
- Repository: https://github.com/OWNER/REPO
- Preview: https://github.com/OWNER/REPO/blob/v0.1.0/docs/assets/demo.gif
- Category: Developer Tools
- Description: ReBlood watches native Blood projects, builds a separate executable, and restarts the application after a successful build. It can also rerun tests on save.

Blood Supply 和 Bloodbank 偏向库依赖。仅在确认独立 CLI 符合收录条件后再考虑提交，不能以安装应用依赖代替安装 CLI。

## Awesome 列表 PR

候选目标为 [build-on-blood/awesome-blood](https://github.com/build-on-blood/awesome-blood/blob/HEAD/CONTRIBUTING.md) 的开发工具分类。先确认没有重复链接，按目标项目指南检查，再提交单项 PR。检查结果必须实跑后填写。创建 Fork、推送和提 PR 分别审批。

**Title**

> Add OWNER/REPO to developer tools

**README entry**

```markdown
- [OWNER/REPO](https://github.com/OWNER/REPO) - Rebuilds native Blood programs on save and restarts them only after a successful build.
```

**PR body**

> ReBlood is an unofficial command-line tool written in Blood. It uses the official compiler and the watch and walk packages. The README includes an HTTP demo showing the same process answering requests before and after a compiler error.
>
> Project: https://github.com/OWNER/REPO
>
> Validation: [insert the actual output of the target repository's required checks]

备选为 [TechDev009/awesome-blood](https://github.com/TechDev009/awesome-blood) 的自动收录或项目表单。避免重复提交。未对任何仓库加星或发起互动。

## Discord

目标为官网链接的 Blood 社区中允许项目分享的频道。频道及规则待确认。只发一次，不提及个人或群组。

> I built ReBlood, an unofficial live reload CLI for native Blood projects. If a save breaks compilation, your last working server keeps answering requests. Fix the error and save again to restart it. There's also a test-only mode. I've tested it on macOS arm64 and on Linux arm64 and x86_64 in Docker with Blood 0.0.26. I'd appreciate feedback on real projects, especially worker cleanup and editor saves.
>
> Demo and source: https://github.com/OWNER/REPO
