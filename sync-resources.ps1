param([string]$SourcesFile = "sources.json")

$ErrorActionPreference = "Stop"
$workDir = Join-Path $env:TEMP "genshin-resources-sync"
$sources = Get-Content $SourcesFile | ConvertFrom-Json

Write-Host "=== 同步资源 $($sources.version) ==="

# 按 priority 排序（数字小 = 先复制 = 底层）
$sorted = $sources.sources | Sort-Object priority

foreach ($src in $sorted) {
    Write-Host "`n[priority=$($src.priority)] 拉取 $($src.name)"
    $cloneDir = Join-Path $workDir $($src.name -replace '[^\w]','_')
    
    if (Test-Path $cloneDir) {
        git -C $cloneDir fetch origin $src.ref
        git -C $cloneDir checkout origin/$src.ref
    } else {
        git clone --depth 1 --branch $src.ref $src.repo $cloneDir
    }

    # 如果指定了 subfolder，只复制那个子目录
    if ($src.subfolder) {
        $sourceBase = Join-Path $cloneDir $src.subfolder
    } else {
        $sourceBase = $cloneDir
    }
    
    foreach ($pattern in $src.copy) {
        if ($pattern -eq "*") {
            robocopy $sourceBase $PSScriptRoot /E /NFL /NDL
        } else {
            $parts = $pattern -split '/'
            $filter = $parts[0]
            robocopy (Join-Path $sourceBase $filter) (Join-Path $PSScriptRoot $filter) /E /NFL /NDL
        }
    }
}

Remove-Item -LiteralPath $workDir -Recurse -Force -ErrorAction SilentlyContinue
Write-Host "`n=== 合并完成，检查 git diff ==="
git status
