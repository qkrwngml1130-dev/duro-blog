param(
  [string]$InFile,
  [string]$OutFile,
  [string]$Rects,          # "x,y,w,h; x,y,w,h; ..."
  [int]$Radius = 0,        # 0 = 영역 크기에 맞춰 자동 (판독 불가 수준)
  [switch]$Mosaic,         # 옛 방식(축소-확대 모자이크). 기본은 가우시안 블러
  [int]$BlockSize = 10,    # -Mosaic 일 때만 사용
  [switch]$Solid,          # 블러 대신 단색으로 완전히 덮음
  [string]$FillColor = "#DCDCDC"
)

Add-Type -AssemblyName System.Drawing

Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @"
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public class RegionBlur
{
    // 박스 블러 3회 = 가우시안 근사. 영역 안쪽 픽셀만 사용하므로 경계 밖으로 번지지 않는다.
    public static void Blur(Bitmap bmp, int rx, int ry, int rw, int rh, int radius)
    {
        Rectangle rect = new Rectangle(rx, ry, rw, rh);
        BitmapData bd = bmp.LockBits(rect, ImageLockMode.ReadWrite, PixelFormat.Format24bppRgb);
        int stride = bd.Stride;
        byte[] buf = new byte[stride * rh];
        Marshal.Copy(bd.Scan0, buf, 0, buf.Length);

        double[] ch = new double[rw * rh];
        double[] tmp = new double[rw * rh];

        for (int c = 0; c < 3; c++)
        {
            for (int y = 0; y < rh; y++)
                for (int x = 0; x < rw; x++)
                    ch[y * rw + x] = buf[y * stride + x * 3 + c];

            for (int pass = 0; pass < 3; pass++)
            {
                // 가로
                for (int y = 0; y < rh; y++)
                {
                    for (int x = 0; x < rw; x++)
                    {
                        double sum = 0; int cnt = 0;
                        int x0 = x - radius; if (x0 < 0) x0 = 0;
                        int x1 = x + radius; if (x1 > rw - 1) x1 = rw - 1;
                        for (int k = x0; k <= x1; k++) { sum += ch[y * rw + k]; cnt++; }
                        tmp[y * rw + x] = sum / cnt;
                    }
                }
                // 세로
                for (int x = 0; x < rw; x++)
                {
                    for (int y = 0; y < rh; y++)
                    {
                        double sum = 0; int cnt = 0;
                        int y0 = y - radius; if (y0 < 0) y0 = 0;
                        int y1 = y + radius; if (y1 > rh - 1) y1 = rh - 1;
                        for (int k = y0; k <= y1; k++) { sum += tmp[k * rw + x]; cnt++; }
                        ch[y * rw + x] = sum / cnt;
                    }
                }
            }

            for (int y = 0; y < rh; y++)
                for (int x = 0; x < rw; x++)
                {
                    double v = ch[y * rw + x];
                    if (v < 0) v = 0; if (v > 255) v = 255;
                    buf[y * stride + x * 3 + c] = (byte)(v + 0.5);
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

foreach($r in ($Rects -split ';')){
  $r = $r.Trim()
  if(-not $r){ continue }
  $p = $r -split ','
  $x=[int]$p[0]; $y=[int]$p[1]; $w=[int]$p[2]; $h=[int]$p[3]
  if($x -lt 0){$x=0}; if($y -lt 0){$y=0}
  if($x+$w -gt $src.Width){ $w=$src.Width-$x }
  if($y+$h -gt $src.Height){ $h=$src.Height-$y }
  if($w -le 0 -or $h -le 0){ continue }

  if($Solid){
    $col=[System.Drawing.ColorTranslator]::FromHtml($FillColor)
    $g.FillRectangle((New-Object System.Drawing.SolidBrush($col)),$x,$y,$w,$h)
    continue
  }

  if($Mosaic){
    # 주의: 축소본이 1px 이하면 GDI+가 그리지 않으므로 최소 2px 보장
    $sw=[Math]::Max(2,[int]([Math]::Floor($w/$BlockSize)))
    $sh=[Math]::Max(2,[int]([Math]::Floor($h/$BlockSize)))
    $small=New-Object System.Drawing.Bitmap($sw,$sh)
    $sg=[System.Drawing.Graphics]::FromImage($small)
    $sg.InterpolationMode=[System.Drawing.Drawing2D.InterpolationMode]::HighQualityBilinear
    $sg.PixelOffsetMode=[System.Drawing.Drawing2D.PixelOffsetMode]::Half
    $sg.DrawImage($src,(New-Object System.Drawing.Rectangle(0,0,$sw,$sh)),$x,$y,$w,$h,[System.Drawing.GraphicsUnit]::Pixel)
    $sg.Dispose()
    # dest-rect 전용 오버로드 사용 (srcRect 오버로드는 작은 원본에서 렌더링 누락 발생)
    $g.InterpolationMode=[System.Drawing.Drawing2D.InterpolationMode]::HighQualityBilinear
    $g.PixelOffsetMode=[System.Drawing.Drawing2D.PixelOffsetMode]::Half
    $g.DrawImage($small,(New-Object System.Drawing.Rectangle($x,$y,$w,$h)))
    $small.Dispose()
    continue
  }

  # 기본: 가우시안 블러. 반경은 영역 짧은 변의 절반 정도면 글자 형태가 완전히 사라진다.
  $rad = $Radius
  if($rad -le 0){ $rad = [int][Math]::Max(4,[Math]::Ceiling([Math]::Min($w,$h)/2.0)) }
  [RegionBlur]::Blur($out,$x,$y,$w,$h,$rad)
}
$g.Dispose(); $src.Dispose()

$enc=[System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
$ep=New-Object System.Drawing.Imaging.EncoderParameters(1)
$ep.Param[0]=New-Object System.Drawing.Imaging.EncoderParameter([System.Drawing.Imaging.Encoder]::Quality,[long]95)
$out.Save($OutFile,$enc,$ep)
$out.Dispose()
"BLURRED -> $OutFile"

