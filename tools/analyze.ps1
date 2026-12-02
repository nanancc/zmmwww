Add-Type -AssemblyName System.Drawing

$cs = @'
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;
using System.Text;

public static class LensDetect
{
    public static string Analyze(string yjPath, string maskOut)
    {
        using (var bmp = new Bitmap(yjPath))
        {
            int w = bmp.Width, h = bmp.Height;
            var rect = new Rectangle(0, 0, w, h);
            var data = bmp.LockBits(rect, ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
            int stride = data.Stride;
            byte[] px = new byte[stride * h];
            Marshal.Copy(data.Scan0, px, 0, px.Length);
            bmp.UnlockBits(data);

            // state: 0 = solid (frame/hands), 1 = empty unvisited, 2 = outer background, 3 = enclosed (lens)
            byte[] state = new byte[w * h];
            for (int y = 0; y < h; y++)
            {
                int row = y * stride;
                for (int x = 0; x < w; x++)
                {
                    int i = row + x * 4;
                    byte b = px[i], g = px[i + 1], r = px[i + 2], a = px[i + 3];
                    bool empty = a < 16 || (r > 232 && g > 232 && b > 232);
                    state[y * w + x] = empty ? (byte)1 : (byte)0;
                }
            }

            // Flood fill empty pixels connected to image border -> outer background
            var q = new Queue<int>();
            Action<int, int> seed = (x, y) =>
            {
                int idx = y * w + x;
                if (state[idx] == 1) { state[idx] = 2; q.Enqueue(idx); }
            };
            for (int x = 0; x < w; x++) { seed(x, 0); seed(x, h - 1); }
            for (int y = 0; y < h; y++) { seed(0, y); seed(w - 1, y); }

            while (q.Count > 0)
            {
                int idx = q.Dequeue();
                int x = idx % w, y = idx / w;
                if (x > 0) { int n = idx - 1; if (state[n] == 1) { state[n] = 2; q.Enqueue(n); } }
                if (x < w - 1) { int n = idx + 1; if (state[n] == 1) { state[n] = 2; q.Enqueue(n); } }
                if (y > 0) { int n = idx - w; if (state[n] == 1) { state[n] = 2; q.Enqueue(n); } }
                if (y < h - 1) { int n = idx + w; if (state[n] == 1) { state[n] = 2; q.Enqueue(n); } }
            }

            // Connected components among remaining enclosed empties
            var comps = new List<int[]>(); // {minX,minY,maxX,maxY,count}
            var cq = new Queue<int>();
            for (int p = 0; p < state.Length; p++)
            {
                if (state[p] != 1) continue;
                state[p] = 3;
                cq.Enqueue(p);
                int minX = w, minY = h, maxX = 0, maxY = 0, count = 0;
                while (cq.Count > 0)
                {
                    int idx = cq.Dequeue();
                    int x = idx % w, y = idx / w;
                    count++;
                    if (x < minX) minX = x; if (x > maxX) maxX = x;
                    if (y < minY) minY = y; if (y > maxY) maxY = y;
                    int n;
                    if (x > 0 && state[n = idx - 1] == 1) { state[n] = 3; cq.Enqueue(n); }
                    if (x < w - 1 && state[n = idx + 1] == 1) { state[n] = 3; cq.Enqueue(n); }
                    if (y > 0 && state[n = idx - w] == 1) { state[n] = 3; cq.Enqueue(n); }
                    if (y < h - 1 && state[n = idx + w] == 1) { state[n] = 3; cq.Enqueue(n); }
                }
                comps.Add(new[] { minX, minY, maxX, maxY, count });
            }

            // Keep sizeable components, sort left -> right
            double minArea = w * h * 0.004;
            var kept = new List<int[]>();
            foreach (var c in comps) if (c[4] >= minArea) kept.Add(c);
            kept.Sort((a, b2) => a[0].CompareTo(b2[0]));

            // Build alpha mask: opaque white at lens pixels, transparent elsewhere
            using (var mask = new Bitmap(w, h, PixelFormat.Format32bppArgb))
            {
                var md = mask.LockBits(rect, ImageLockMode.WriteOnly, PixelFormat.Format32bppArgb);
                byte[] mo = new byte[stride * h]; // all zero = fully transparent
                for (int p = 0; p < state.Length; p++)
                {
                    if (state[p] == 3)
                    {
                        int i = (p / w) * stride + (p % w) * 4;
                        mo[i] = 255; mo[i + 1] = 255; mo[i + 2] = 255; mo[i + 3] = 255;
                    }
                }
                Marshal.Copy(mo, 0, md.Scan0, mo.Length);
                mask.UnlockBits(md);
                mask.Save(maskOut, ImageFormat.Png);
            }

            var sb = new StringBuilder();
            sb.AppendLine("size=" + w + "x" + h);
            sb.AppendLine("components=" + comps.Count + " kept=" + kept.Count);
            foreach (var c in kept)
            {
                sb.AppendLine(string.Format(
                    "lens x={0} y={1} w={2} h={3} area={4} fx={5:F4} fy={6:F4} fw={7:F4} fh={8:F4}",
                    c[0], c[1], c[2] - c[0] + 1, c[3] - c[1] + 1, c[4],
                    (double)c[0] / w, (double)c[1] / h,
                    (double)(c[2] - c[0] + 1) / w, (double)(c[3] - c[1] + 1) / h));
            }
            return sb.ToString();
        }
    }
}
'@

Add-Type -TypeDefinition $cs -ReferencedAssemblies System.Drawing, System.Drawing.Primitives

$base = 'c:\Users\user\.trae-cn\attachments'
$a1 = Join-Path $base '4eac5ef3-076d-4a07-93d7-04305601b543_cce2d6a2-5c14-4a1c-bac5-10c787e8ed54_a1.png'
$a2 = Join-Path $base 'f745b381-93bf-418b-9b65-3807fd39e53c_7753e7dd-540f-4752-9d76-dac09e3b99a8_a2.png'
$yj = Join-Path $base '3d3a06e8-4629-4ad0-b1c8-56f8fc75c685_7872ad02-51a4-4039-a0f3-cad04c370859_yj.png'

foreach ($f in @(@('a1', $a1), @('a2', $a2), @('yj', $yj))) {
    $img = [System.Drawing.Image]::FromFile($f[1])
    Write-Output ("{0}: {1}x{2}" -f $f[0], $img.Width, $img.Height)
    $img.Dispose()
}

$maskOut = 'C:\Users\user\Documents\Trae-CN\temp_20261202_02\tools\lens-mask.png'
[LensDetect]::Analyze($yj, $maskOut)
