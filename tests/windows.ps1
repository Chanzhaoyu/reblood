# Run in PowerShell 7 from the repository root with Blood and MSVC on PATH.
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
$stage = New-Item -ItemType Directory -Path (Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString()))
try {
    blood --version
    blood pkg fetch
    blood --frozen check
    blood --frozen test
    blood --frozen lint
    blood --frozen build --release -o "$stage\reblood.exe"
    $version = [regex]::Match((Get-Content package.blood -Raw), 'version:\s*"([0-9.]+)"').Groups[1].Value
    if (!$version -or (& "$stage\reblood.exe" --version) -ne "reblood $version") { throw 'Version mismatch' }
    if ($env:GITHUB_REF_TYPE -eq 'tag' -and $env:GITHUB_REF_NAME -ne "v$version") { throw 'Tag mismatch' }
    Copy-Item LICENSE $stage
    New-Item -ItemType Directory -Force dist | Out-Null
    $archive = "dist\reblood-$version-windows-x86_64.tar.gz"
    tar.exe -czf $archive -C $stage reblood.exe LICENSE
    $bin = New-Item -ItemType Directory "$stage\bin"
    tar.exe -xzf $archive -C $bin
    $project = New-Item -ItemType Directory "$stage\普通 项目"
    $source = "$project\main.blood"
    $log = "$stage\watch.log"
    Set-Content "$project\package.blood" 'Package { name: "demo", entry: "demo.main" }'
    function Write-Demo([string]$name) {
        Set-Content $source @"
namespace demo
pub fn main() needs { std.sys.Clock, std.sys.Fs } fails { std.sys.IoError } {
    std.sys.write_text("$name.txt", "ready")?
    std.sys.Clock.sleep(std.time.millis(300000))
}
"@
    }
    function Wait-ForDemo([scriptblock]$condition) {
        $until = [datetime]::UtcNow.AddSeconds(120)
        while (!(& $condition)) {
            if ($watcher.HasExited -or [datetime]::UtcNow -gt $until) { throw 'Windows reload failed' }
            Start-Sleep -Milliseconds 200
        }
    }
    Write-Demo first
    $watcher = Start-Process "$bin\reblood.exe" -WorkingDirectory $project -PassThru -NoNewWindow -RedirectStandardError $log
    try {
        Wait-ForDemo { Test-Path "$project\first.txt" }
        Wait-ForDemo { Select-String -Path $log -Pattern '^started (\d+)' }
        $appId = (Select-String -Path $log -Pattern '^started (\d+)' | Select-Object -Last 1).Matches[0].Groups[1].Value
        $first = Get-Process -Id $appId
        Set-Content $source 'invalid source'
        Wait-ForDemo { Select-String -Path $log -SimpleMatch 'Previous application is still running.' }
        if ($first.HasExited) { throw 'Build failure killed the running app' }
        Write-Demo second
        Wait-ForDemo { Test-Path "$project\second.txt" }
        if (!$first.WaitForExit(5000)) { throw 'Previous app survived the switch' }
    } finally {
        if (!$watcher.HasExited) { $watcher.Kill($true) }
        $watcher.WaitForExit()
        Get-Content $log
    }
} finally {
    Remove-Item -Recurse -Force $stage
}
