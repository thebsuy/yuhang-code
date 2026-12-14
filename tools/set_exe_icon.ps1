# 把 .ico 写进已有 exe 的 PE 资源（替换任务栏/文件图标），不依赖 Godot 导出模板。
# 用法：pwsh -File set_exe_icon.ps1 -Exe "D:\...\余航.exe" -Ico "D:\...\yuhang.ico"
param(
    [Parameter(Mandatory = $true)][string]$Exe,
    [Parameter(Mandatory = $true)][string]$Ico
)

Add-Type -Namespace Win32 -Name Res -MemberDefinition @'
[DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Unicode)]
public static extern IntPtr BeginUpdateResource(string pFileName, bool bDeleteExistingResources);
[DllImport("kernel32.dll", SetLastError=true)]
public static extern bool UpdateResource(IntPtr hUpdate, IntPtr lpType, IntPtr lpName, ushort wLanguage, byte[] lpData, uint cbData);
[DllImport("kernel32.dll", SetLastError=true)]
public static extern bool EndUpdateResource(IntPtr hUpdate, bool fDiscard);
'@

if (-not (Test-Path $Exe)) { throw "找不到 exe：$Exe" }
if (-not (Test-Path $Ico)) { throw "找不到 ico：$Ico" }

# --- 解析 .ico ---
$icoBytes = [System.IO.File]::ReadAllBytes((Resolve-Path $Ico))
$count = [BitConverter]::ToUInt16($icoBytes, 4)
$images = @()
for ($i = 0; $i -lt $count; $i++) {
    $off = 6 + 16 * $i
    $w = [int]$icoBytes[$off]
    $h = [int]$icoBytes[$off + 1]
    if ($w -eq 0) { $w = 256 }
    if ($h -eq 0) { $h = 256 }
    $bpp = [BitConverter]::ToUInt16($icoBytes, $off + 6)
    $size = [BitConverter]::ToUInt32($icoBytes, $off + 8)
    $dataOff = [BitConverter]::ToUInt32($icoBytes, $off + 12)
    $data = New-Object byte[] $size
    [Array]::Copy($icoBytes, $dataOff, $data, 0, $size)
    $images += [pscustomobject]@{ Width = $w; Height = $h; Bpp = $bpp; Data = $data }
}

# --- 构造 RT_GROUP_ICON（GRPICONDIR + 每条 14 字节）---
$group = New-Object System.IO.MemoryStream
$bw = New-Object System.IO.BinaryWriter($group)
$bw.Write([uint16]0)
$bw.Write([uint16]1)
$bw.Write([uint16]$images.Count)
for ($i = 0; $i -lt $images.Count; $i++) {
    $img = $images[$i]
    $bw.Write([byte]$(if ($img.Width -ge 256) { 0 } else { $img.Width }))
    $bw.Write([byte]$(if ($img.Height -ge 256) { 0 } else { $img.Height }))
    $bw.Write([byte]0)
    $bw.Write([byte]0)
    $bw.Write([uint16]1)
    $bw.Write([uint16]$img.Bpp)
    $bw.Write([uint32]$img.Data.Length)
    $bw.Write([uint16]($i + 1))   # 资源 ID，与 RT_ICON 对应
}
$bw.Flush()
$groupBytes = $group.ToArray()

# --- 写资源 ---
$h = [Win32.Res]::BeginUpdateResource((Resolve-Path $Exe), $false)
if ($h -eq [IntPtr]::Zero) { throw "BeginUpdateResource 失败，错误码 $([System.Runtime.InteropServices.Marshal]::GetLastWin32Error())" }

$RT_ICON = [IntPtr]3
$RT_GROUP_ICON = [IntPtr]14
$ok = $true
for ($i = 0; $i -lt $images.Count; $i++) {
    $ok = $ok -and [Win32.Res]::UpdateResource($h, $RT_ICON, [IntPtr]($i + 1), 0, $images[$i].Data, [uint32]$images[$i].Data.Length)
}
$ok = $ok -and [Win32.Res]::UpdateResource($h, $RT_GROUP_ICON, [IntPtr]1, 0, $groupBytes, [uint32]$groupBytes.Length)

if (-not [Win32.Res]::EndUpdateResource($h, (-not $ok))) {
    throw "EndUpdateResource 失败，错误码 $([System.Runtime.InteropServices.Marshal]::GetLastWin32Error())"
}
if (-not $ok) { throw "UpdateResource 过程中有写入失败" }

Write-Output "已写入图标：$Exe（$($images.Count) 个尺寸：$(($images | ForEach-Object { $_.Width }) -join '/')）"
