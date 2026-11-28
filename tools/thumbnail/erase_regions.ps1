param(
  [string]$InFile,
  [string]$OutFile,
  [string]$Rects,        # "x,y,w,h,dir; ..."   dir = h(가로보간) | v(세로보간), 생략시 h
  [int]$Seed = 7
)
# 배경이 단순한 곳(흰 벽/커튼, 단색 카드)에서 글자를 "지우는" 도구.
# 블러/모자이크는 뿌연 사각형이 남아 오히려 눈에 띄므로, 영역 바깥 배경색을 읽어
# 안쪽을 메우고 미세 노이즈를 얹어 티가 안 나게 만든다.
# 배경이 복잡하면(사진/무늬) 이 방법은 부자연스러우므로 blur_regions.ps1 을 쓸 것.

Add-Type -AssemblyName System.Drawing

Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @"
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public class RegionErase
{
    static int Median(int[] v, int n)
    {
        int[] a = new int[n];
        Array.Copy(v, a, n);
        Array.Sort(a, 0, n);
        return a[n / 2];
    }

    public static void Fill(Bitmap bmp, int rx, int ry, int rw, int rh, bool horizontal, int seed)
    {
        int m = 10;                                  // 배경을 읽을 바깥 여유
        int px = Math.Max(0, rx - m);
        int py = Math.Max(0, ry - m);
        int pw = Math.Min(bmp.Width  - px, rw + 2 * m);
        int ph = Math.Min(bmp.Height - py, rh + 2 * m);

        Rectangle reg = new Rectangle(px, py, pw, ph);
        BitmapData bd = bmp.LockBits(reg, ImageLockMode.ReadWrite, PixelFormat.Format24bppRgb);
        int stride = bd.Stride;
        byte[] buf = new byte[stride * ph];
        Marshal.Copy(bd.Scan0, buf, 0, buf.Length);

        int lx = rx - px, ly = ry - py;              // 지울 영역의 지역 좌표
        int S = 6;                                   // 한쪽에서 읽을 픽셀 수

        int nLines = horizontal ? rh : rw;
        int[,] A = new int[nLines, 3];               // 시작쪽 배경색
        int[,] B = new int[nLines, 3];               // 끝쪽 배경색
        int[] tmp = new int[S];

        for (int i = 0; i < nLines; i++)
        {
            for (int c = 0; c < 3; c++)
            {
                // 시작쪽
                int n1 = 0, n2 = 0;
                for (int k = 1; k <= S; k++)
                {
                    int a, b;
                    if (horizontal) { a = ly + i; b = lx - k; if (b >= 0) tmp[n1++] = buf[a * stride + b * 3 + c]; }
                    else            { a = ly - k; b = lx + i; if (a >= 0) tmp[n1++] = buf[a * stride + b * 3 + c]; }
                }
                A[i, c] = n1 > 0 ? Median(tmp, n1) : 128;

                // 끝쪽
                n2 = 0;
                for (int k = 0; k < S; k++)
                {
                    int a, b;
                    if (horizontal) { a = ly + i; b = lx + rw + k; if (b < pw) tmp[n2++] = buf[a * stride + b * 3 + c]; }
                    else            { a = ly + rh + k; b = lx + i; if (a < ph) tmp[n2++] = buf[a * stride + b * 3 + c]; }
                }
                B[i, c] = n2 > 0 ? Median(tmp, n2) : A[i, c];
            }
        }

        // 기준색은 A쪽/B쪽을 따로 잡는다. 둘을 합쳐서 하나로 잡으면
        // "왼쪽은 초, 오른쪽은 커튼" 처럼 원래 다른 게 정상인 경우까지
        // 이상치로 오인해 한쪽 색을 통째로 뭉개버린다.
        int[] refA = new int[3];
        int[] refB = new int[3];
        int[] all = new int[nLines];
        for (int c = 0; c < 3; c++)
        {
            for (int i = 0; i < nLines; i++) all[i] = A[i, c];
            refA[c] = Median(all, nLines);
            for (int i = 0; i < nLines; i++) all[i] = B[i, c];
            refB[c] = Median(all, nLines);
        }

        // 각자의 기준색에서 크게 벗어난 줄 = 다른 물체가 걸친 것 → 기준색으로 대체
        for (int i = 0; i < nLines; i++)
        {
            int da = 0, db = 0;
            for (int c = 0; c < 3; c++)
            {
                da += Math.Abs(A[i, c] - refA[c]);
                db += Math.Abs(B[i, c] - refB[c]);
            }
            if (da > 90) for (int c = 0; c < 3; c++) A[i, c] = refA[c];
            if (db > 90) for (int c = 0; c < 3; c++) B[i, c] = refB[c];
        }
        int[] refc = refA;

        // 배경 거칠기만큼 노이즈를 넣어야 평평한 패치처럼 보이지 않는다
        double var0 = 0; int cnt0 = 0;
        for (int i = 0; i < nLines; i++)
            for (int c = 0; c < 3; c++)
            { double d = A[i, c] - refc[c]; var0 += d * d; cnt0++; }
        double sigma = Math.Sqrt(var0 / Math.Max(1, cnt0));
        if (sigma > 4) sigma = 4;
        if (sigma < 1) sigma = 1;

        Random rnd = new Random(seed);
        int span = horizontal ? rw : rh;

        for (int i = 0; i < nLines; i++)
        {
            for (int j = 0; j < span; j++)
            {
                double t = span > 1 ? (double)(j + 1) / (span + 1) : 0.5;
                int y = horizontal ? (ly + i) : (ly + j);
                int x = horizontal ? (lx + j) : (lx + i);
                double g = rnd.NextDouble() + rnd.NextDouble() + rnd.NextDouble()
                         + rnd.NextDouble() + rnd.NextDouble() + rnd.NextDouble() - 3.0;
                for (int c = 0; c < 3; c++)
                {
                    double v = A[i, c] * (1 - t) + B[i, c] * t + g * sigma;
                    if (v < 0) v = 0; if (v > 255) v = 255;
                    buf[y * stride + x * 3 + c] = (byte)(v + 0.5);
                }
            }
        }

        Marshal.Copy(buf, 0, bd.Scan0, buf.Length);
        bmp.UnlockBits(bd);
    }
}
"@

$src = [System.Drawing.Bitmap]::FromFile($InFile)
$out = New-Object System.Drawing.Bitmap($src.Width,$src.Height,[System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
$g = [System.Drawing.Graphics]::FromImage($out)
$g.DrawImage($src,0,0,$src.Width,$src.Height)
$g.Dispose(); $src.Dispose()

$i = 0
foreach($r in ($Rects -split ';')){
  $r = $r.Trim()
  if(-not $r){ continue }
  $p = $r -split ','
  $x=[int]$p[0]; $y=[int]$p[1]; $w=[int]$p[2]; $h=[int]$p[3]
  $dir = if($p.Count -ge 5){ $p[4].Trim().ToLower() } else { "h" }
  if($x -lt 0){$x=0}; if($y -lt 0){$y=0}
  if($x+$w -gt $out.Width){ $w=$out.Width-$x }
  if($y+$h -gt $out.Height){ $h=$out.Height-$y }
  if($w -le 0 -or $h -le 0){ continue }
  [RegionErase]::Fill($out,$x,$y,$w,$h,($dir -ne "v"),($Seed+$i))
  "ERASE  $x,$y,$w,$h  ($dir)"
  $i++
}

$enc=[System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
$ep=New-Object System.Drawing.Imaging.EncoderParameters(1)
$ep.Param[0]=New-Object System.Drawing.Imaging.EncoderParameter([System.Drawing.Imaging.Encoder]::Quality,[long]95)
$out.Save($OutFile,$enc,$ep)
$out.Dispose()
"SAVED -> $OutFile"


