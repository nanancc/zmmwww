$ErrorActionPreference = 'Stop'

$proj = 'C:\Users\user\Documents\Trae-CN\temp_20261202_02\glass-reveal'
$htmlPath = Join-Path $proj 'index.html'
$out = 'C:\Users\user\Documents\Trae-CN\temp_20261202_02\index-standalone.html'

function ConvertTo-DataUri($file) {
    $bytes = [System.IO.File]::ReadAllBytes($file)
    $b64 = [Convert]::ToBase64String($bytes)
    return 'data:image/png;base64,' + $b64
}

$html = [System.IO.File]::ReadAllText($htmlPath, [System.Text.Encoding]::UTF8)

$map = [ordered]@{
    'assets/scene1-bg.png'     = ConvertTo-DataUri (Join-Path $proj 'assets\scene1-bg.png')
    'assets/scene1-hidden.png' = ConvertTo-DataUri (Join-Path $proj 'assets\scene1-hidden.png')
    'assets/scene2-bg.png'     = ConvertTo-DataUri (Join-Path $proj 'assets\scene2-bg.png')
    'assets/scene2-hidden.png' = ConvertTo-DataUri (Join-Path $proj 'assets\scene2-hidden.png')
    'assets/yj.png'            = ConvertTo-DataUri (Join-Path $proj 'assets\yj.png')
    'assets/lens-mask.png'     = ConvertTo-DataUri (Join-Path $proj 'assets\lens-mask.png')
}

foreach ($k in $map.Keys) {
    $html = $html.Replace($k, $map[$k])
}

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($out, $html, $utf8NoBom)

# 校验：不应再有外部 assets 引用，且四个 data URI 均存在
$leftover = [regex]::Matches($html, 'assets/[A-Za-z0-9._-]+')
$dataUris = [regex]::Matches($html, 'data:image/png;base64,').Count
$info = Get-Item $out
Write-Output ("output: {0}" -f $out)
Write-Output ("size: {0:N2} MB" -f ($info.Length / 1MB))
Write-Output ("leftover asset refs: {0}" -f $leftover.Count)
Write-Output ("embedded data URIs: {0}" -f $dataUris)
