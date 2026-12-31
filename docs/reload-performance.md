# ReBlood v0.1.7

## Performance

The table shows median time from saving a file to receiving the first HTTP response from the restarted application. It includes debounce, compilation and startup.

| Edit | Baseline (200 ms debounce) | v0.1.7 (50 ms debounce) | Runs per build |
| --- | ---: | ---: | ---: |
| Save without changes | 1,598 ms | 276 ms | 4 |
| Add a comment | 1,450 ms | 487 ms | 4 |
| Change the HTTP response body | 1,738 ms | 1,747 ms | 12 |

Both builds used `blood build --dev` with Blood 0.0.26 on macOS arm64. The largest reductions occurred when Blood could reuse cached output. Response body edits showed little change.

[Raw measurements](reload-v0.1.7.csv) include the 40 runs above and 7 additional runs with v0.1.7 at 200 ms. The baseline was commit `046684a`.

## 重载性能

下表为保存文件到收到重启后应用首次 HTTP 响应的耗时中位数，包含防抖、编译和启动时间。

| 操作 | 基线（防抖 200 毫秒） | v0.1.7（防抖 50 毫秒） | 每版测试次数 |
| --- | ---: | ---: | ---: |
| 原样保存 | 1,598 毫秒 | 276 毫秒 | 4 |
| 添加注释 | 1,450 毫秒 | 487 毫秒 | 4 |
| 修改 HTTP 响应内容 | 1,738 毫秒 | 1,747 毫秒 | 12 |

两个版本均在 macOS arm64 上使用 Blood 0.0.26 执行 `blood build --dev`。耗时下降主要集中在可复用缓存的场景。修改响应内容时，两版耗时接近。

[原始记录](reload-v0.1.7.csv)包含表中的 40 次测试和新版使用 200 毫秒防抖的 7 次对照测试。基线提交为 `046684a`。
