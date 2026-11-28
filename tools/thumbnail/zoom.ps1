param(
  [string]$InFile,
  [int]$X,[int]$Y,[int]$W,[int]$H,
  [int]$Scale = 3,
  [string]$OutFile
)
# 개인정보 좌표를 정확히 잡기 위한 확대 도구. 원본 픽셀 좌표를 격자로 표시한다.
Add-Type -AssemblyName System.Drawing
$src=[System.Drawing.Bitmap]::FromFile($InFile)
"src: $($src.Width)x$($src.Height)"
if($X -lt 0){$X=0}; if($Y -lt 0){$Y=0}
if($X+$W -gt $src.Width){ $W=$src.Width-$X }
if($Y+$H -gt $src.Height){ $H=$src.Height-$Y }
$piece=$src.Clone((New-Object System.Drawing.Rectangle($X,$Y,$W,$H)),[System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
$src.Dispose()
$dst=New-Object System.Drawing.Bitmap(($W*$Scale),($H*$Scale),[System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
$g=[System.Drawing.Graphics]::FromImage($dst)
$g.InterpolationMode=[System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
$g.PixelOffsetMode=[System.Drawing.Drawing2D.PixelOffsetMode]::Half
$g.DrawImage($piece,(New-Object System.Drawing.Rectangle(0,0,($W*$Scale),($H*$Scale))))
$pen2=New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(220,0,0,255),2)
$f=New-Object System.Drawing.Font("Consolas",[single]12,[System.Drawing.FontStyle]::Bold,[System.Drawing.GraphicsUnit]::Pixel)
$br=New-Object System.Drawing.SolidBrush([System.Drawing.Color]::Blue)
$step = 50
if($W -gt 600 -or $H -gt 600){ $step = 100 }
for($gx=0;$gx -le $W;$gx+=$step){
  $g.DrawLine($pen2,($gx*$Scale),0,($gx*$Scale),($H*$Scale))
  $g.DrawString(($X+$gx),$f,$br,($gx*$Scale+2),2)
}
for($gy=0;$gy -le $H;$gy+=$step){
  $g.DrawLine($pen2,0,($gy*$Scale),($W*$Scale),($gy*$Scale))
  $g.DrawString(($Y+$gy),$f,$br,2,($gy*$Scale+2))
}
$g.Dispose(); $piece.Dispose()
$dst.Save($OutFile,[System.Drawing.Imaging.ImageFormat]::Png); $dst.Dispose()
"zoom -> $OutFile  (원본좌표 $X,$Y ~ $($X+$W),$($Y+$H), 파란선 간격 ${step}px)"

