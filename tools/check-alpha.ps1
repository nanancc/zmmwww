Add-Type -AssemblyName System.Drawing

function Get-AlphaStats($path) {
    $bmp = New-Object System.Drawing.Bitmap($path)
    $w = $bmp.Width; $h = $bmp.Height
    $rect = New-Object System.Drawing.Rectangle 0,0,$w,$h
    $data = $bmp.LockBits($rect, [System.Drawing.Imaging.ImageLockMode]::ReadOnly, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $bytes = New-Object byte[] ($data.Stride * $h)
    [System.Runtime.InteropServices.Marshal]::Copy($data.Scan0, $bytes, 0, $bytes.Length) | Out-Null
    $bmp.UnlockBits($data)
    $bmp.Dispose()
    $transparent = 0; $translucent = 0; $opaque = 0
    for ($i = 3; $i -lt $bytes.Length; $i += 4) {
        $a = $bytes[$i]
        if ($a -lt 16) { $transparent++ } elseif ($a -lt 240) { $translucent++ } else { $opaque++ }
    }
    $total = $w * $h
    Write-Output ("{0}: {1}x{2} transparent={3:P1} translucent={4:P1} opaque={5:P1}" -f `
        (Split-Path $path -Leaf), $w, $h, ($transparent/$total), ($translucent/$total), ($opaque/$total))
}

$base = 'c:\Users\user\.trae-cn\attachments'
Get-AlphaStats (Join-Path $base '3d3a06e8-4629-4ad0-b1c8-56f8fc75c685_7872ad02-51a4-4039-a0f3-cad04c370859_yj.png')
Get-AlphaStats 'C:\Users\user\Documents\Trae-CN\temp_20261202_02\tools\lens-mask.png'
