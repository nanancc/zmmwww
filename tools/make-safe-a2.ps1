Add-Type -AssemblyName System.Drawing

$cs = @'
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public static class NightVision
{
    public static void Convert(string srcPath, string dstPath)
    {
        using (var bmp = new Bitmap(srcPath))
        {
            int w = bmp.Width, h = bmp.Height;
            var rect = new Rectangle(0, 0, w, h);
            var data = bmp.LockBits(rect, ImageLockMode.ReadWrite, PixelFormat.Format32bppArgb);
            int stride = data.Stride;
            byte[] px = new byte[stride * h];
            Marshal.Copy(data.Scan0, px, 0, px.Length);

            for (int p = 0; p < w * h; p++)
            {
                int i = p * 4;
                byte b = px[i], g = px[i + 1], r = px[i + 2], a = px[i + 3];
                if (a == 0) continue;

                // luminance
                double l = 0.299 * r + 0.587 * g + 0.114 * b;
                // contrast boost around mid-gray
                l = (l - 128.0) * 1.25 + 128.0;
                if (l < 0) l = 0; if (l > 255) l = 255;

                // night-vision green grade
                double nr = l * 0.12;
                double ng = Math.Min(255.0, l * 1.05 + 46.0);
                double nb = l * 0.22;

                px[i] = (byte)nb;
                px[i + 1] = (byte)ng;
                px[i + 2] = (byte)nr;
            }

            Marshal.Copy(px, 0, data.Scan0, px.Length);
            bmp.UnlockBits(data);
            bmp.Save(dstPath, ImageFormat.Png);
        }
    }
}
'@

Add-Type -TypeDefinition $cs -ReferencedAssemblies System.Drawing, System.Drawing.Primitives

$src = 'C:\Users\user\Documents\Trae-CN\temp_20261202_02\glass-reveal\assets\a1.png'
$dst = 'C:\Users\user\Documents\Trae-CN\temp_20261202_02\tools\a2-safe.png'
[NightVision]::Convert($src, $dst)

$img = [System.Drawing.Image]::FromFile($dst)
Write-Output ("saved: {0} ({1}x{2}, {3} bytes)" -f $dst, $img.Width, $img.Height, (Get-Item $dst).Length)
$img.Dispose()
