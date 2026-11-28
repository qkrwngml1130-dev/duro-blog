param(
  [string]$InPath,                       # 투명 배경 PNG (일러스트)
  [string]$OutPath,
  [int]$Size = 1080,
  [double]$Fit = 0.92,                   # 일러스트가 캔버스에서 차지할 비율
  [string]$ColorA = "#F4EDE3",           # 좌상단
  [string]$ColorB = "#DCCFBE"            # 우하단
)
# 투명 PNG를 make_thumb.ps1 에 그냥 넘기면 배경이 검게 나온다.
# 반드시 이 스크립트로 베이지 그라데이션 정사각형 위에 먼저 합성할 것.
Add-Type -AssemblyName System.Drawing

$a=[System.Drawing.ColorTranslator]::FromHtml($ColorA)
$b=[System.Drawing.ColorTranslator]::FromHtml($ColorB)

$bmp=New-Object System.Drawing.Bitmap($Size,$Size,[System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g=[System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode=[System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.InterpolationMode=[System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$g.PixelOffsetMode=[System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality

$rect=New-Object System.Drawing.Rectangle(0,0,$Size,$Size)
$br=New-Object System.Drawing.Drawing2D.LinearGradientBrush($rect,$a,$b,[System.Drawing.Drawing2D.LinearGradientMode]::ForwardDiagonal)
$g.FillRectangle($br,$rect)
$br.Dispose()

$src=[System.Drawing.Bitmap]::FromFile($InPath)
$sc=[Math]::Min(($Size*$Fit/$src.Width),($Size*$Fit/$src.Height))
$dw=[int]($src.Width*$sc); $dh=[int]($src.Height*$sc)
$dx=[int](($Size-$dw)/2); $dy=[int](($Size-$dh)/2)
$g.DrawImage($src,$dx,$dy,$dw,$dh)
$src.Dispose()
$g.Dispose()

$bmp.Save($OutPath,[System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()
"BG -> $OutPath  (${Size}x${Size}, 일러스트 ${dw}x${dh})"

