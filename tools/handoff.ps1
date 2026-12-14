[CmdletBinding()]
param(
    [string]$OutFile,
    [switch]$Stdout
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
if (-not $OutFile) { $OutFile = Join-Path $projectRoot 'docs\HANDOFF.md' }

# 源文件类型：真正承载逻辑与内容
$sourceExt = @('.gd', '.tres', '.tscn', '.cfg', '.md')
# 一律忽略：导入缓存、uid 旁注、二进制
$ignoreExt = @('.import', '.uid', '.png', '.svg', '.exe', '.dll', '.tmp')

function Get-OneLineSummary {
    param([string]$FullPath)
    $ext = [System.IO.Path]::GetExtension($FullPath).ToLowerInvariant()
    $lines = Get-Content -LiteralPath $FullPath -TotalCount 40 -Encoding UTF8 -ErrorAction SilentlyContinue
    if (-not $lines) { return '' }

    switch ($ext) {
        '.gd' {
            $cls = ''
            $base = ''
            foreach ($raw in $lines) {
                $t = $raw.Trim()
                if (-not $cls -and $t -match '^class_name\s+(\w+)') { $cls = $Matches[1] }
                if (-not $base -and $t -match '^extends\s+([\w"/]+)') { $base = $Matches[1] }
            }
            if ($cls -and $base) { return "class $cls : $base" }
            if ($cls) { return "class $cls" }
            if ($base) { return "extends $base" }
            return ''
        }
        '.tres' {
            $id = ''
            $cls = ''
            $type = ''
            foreach ($raw in $lines) {
                if ($raw -match '^\[gd_resource\s+type="([^"]+)"') { $type = $Matches[1] }
                if ($raw -match '^\[gd_resource\b[^\]]*script_class="([^"]+)"') { $cls = $Matches[1] }
                if (-not $id -and $raw -match '^\s*content_id\s*=\s*&?"([^"]*)"') { $id = $Matches[1] }
            }
            if ($cls -and $id) { return "$cls / $id" }
            if ($id) { return $id }
            if ($cls) { return $cls }
            if ($type) { return $type }
            return ''
        }
        '.tscn' {
            foreach ($raw in $lines) {
                if ($raw -match '^\[node\s+name="([^"]+)"\s+type="([^"]+)"') { return "节点 $($Matches[1]) ($($Matches[2]))" }
            }
            return ''
        }
        '.md' {
            foreach ($raw in $lines) {
                if ($raw -match '^#\s+(.+)$') { return $Matches[1].Trim() }
            }
            return ''
        }
        default { return '' }
    }
}

function Invoke-Git {
    param([string[]]$GitArgs)
    $out = & git -C $projectRoot @GitArgs 2>&1
    return ($out | Where-Object { "$_" -notmatch '^warning: in the working copy' })
}

$branch = (& git -C $projectRoot rev-parse --abbrev-ref HEAD 2>&1) -join ''
$baseline = (& git -C $projectRoot log --oneline -1 2>&1) -join ''

$modified = Invoke-Git @('diff', '--name-only')
$diffStat = Invoke-Git @('diff', '--stat')
$untrackedRaw = Invoke-Git @('status', '--porcelain')
$untracked = $untrackedRaw | Where-Object { "$_" -match '^\?\?' } | ForEach-Object { ("$_" -replace '^\?\?\s+', '').Trim('"') }

$modifiedSource = $modified | Where-Object { $sourceExt -contains [System.IO.Path]::GetExtension($_).ToLowerInvariant() }
$untrackedSource = $untracked | Where-Object {
    $e = [System.IO.Path]::GetExtension($_).ToLowerInvariant()
    ($sourceExt -contains $e) -and -not ($ignoreExt -contains $e) -and ($_ -ne 'docs/HANDOFF.md')
} | Sort-Object

$sb = New-Object System.Text.StringBuilder

function Add-Line { param([string]$Text = '') [void]$sb.AppendLine($Text) }

Add-Line "# 交接快照"
Add-Line ""
Add-Line "> 由 ``tools/handoff.ps1`` 生成于 $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')。新会话先读本文件，不必再手工翻 git。"
Add-Line ""
Add-Line "## 仓库状态"
Add-Line ""
Add-Line "- 分支：``$branch``"
Add-Line "- 基线提交：``$baseline``"
Add-Line "- 已修改（已跟踪）：$($modified.Count) 项，其中源码 $($modifiedSource.Count) 项"
Add-Line "- 未跟踪：$($untracked.Count) 项，其中源码 $($untrackedSource.Count) 项"
Add-Line ""

if ($modified.Count -gt 0) {
    Add-Line "### 已跟踪改动（按文件）"
    Add-Line ""
    Add-Line '```'
    $diffStat | ForEach-Object { Add-Line "$_" }
    Add-Line '```'
    Add-Line ""
}

if ($untrackedSource.Count -gt 0) {
    Add-Line "### 未跟踪源码（工作区里尚未入库的真相）"
    Add-Line ""
    Add-Line '| 文件 | 一句话说明 |'
    Add-Line '| --- | --- |'
    foreach ($rel in $untrackedSource) {
        $full = Join-Path $projectRoot $rel
        $note = ''
        if (Test-Path -LiteralPath $full -PathType Leaf) { $note = Get-OneLineSummary -FullPath $full }
        $note = $note -replace '\|', '\|'
        $relEsc = $rel -replace '\|', '\|'
        Add-Line "| ``$relEsc`` | $note |"
    }
    Add-Line ""
}

# 抽取 PROJECT.md 的进度与验收两节，保证交接时进度与文档同源
$projectDoc = Join-Path $projectRoot 'docs\PROJECT.md'
if (Test-Path -LiteralPath $projectDoc) {
    $docLines = Get-Content -LiteralPath $projectDoc -Encoding UTF8
    $sections = @('## 当前进度', '## 下一项验收')
    foreach ($sec in $sections) {
        $start = [Array]::IndexOf($docLines, $sec)
        if ($start -ge 0) {
            Add-Line "$sec"
            Add-Line ""
            $i = $start + 1
            # 跳过标题后紧跟的空行，避免出现两个连续空行
            while ($i -lt $docLines.Count -and "$($docLines[$i])".Trim() -eq '') { $i++ }
            while ($i -lt $docLines.Count -and $docLines[$i] -notmatch '^##\s') {
                Add-Line $docLines[$i]
                $i++
            }
            Add-Line ""
        }
    }
}

Add-Line "## 验收命令"
Add-Line ""
Add-Line '```powershell'
Add-Line './tools/check_project.ps1'
Add-Line "& '..\godot\Godot_v4.8-stable_win64_console.exe' --headless --path . --script res://tools/test_voyage.gd"
Add-Line '```'
Add-Line ""
Add-Line "## 已知风险"
Add-Line ""
Add-Line '- 上面这些未跟踪文件尚未提交，``git clean`` / ``git checkout .`` 会直接毁掉几十个文件的进度。'
Add-Line '- 新会话不要假定 ``main`` 上有什么，以本快照和 ``docs/PROJECT.md`` 为准。'
Add-Line ''

$text = $sb.ToString()
if ($Stdout) {
    Write-Output $text
} else {
    $utf8NoBom = New-Object System.Text.UTF8Encoding $false
    [System.IO.File]::WriteAllText($OutFile, $text, $utf8NoBom)
    Write-Output "交接快照已写入 $OutFile"
    Write-Output "未跟踪源码 $($untrackedSource.Count) 项 / 已跟踪改动 $($modified.Count) 项 / 分支 $branch"
}
