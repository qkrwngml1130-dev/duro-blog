param(
  [string]$InPath,
  [string]$OutPath = "C:\Users\samsung\Desktop\thumb_out.png",
  [string]$Brand   = "오늘의 기록",                                     # 카드 상단 작은 카테고리 라벨 (비우면 숨김)
  [string]$Title   = "2026년 기저귀 바우처|신청 대상 완화",              # 줄바꿈은 | 또는 \
  [string]$Tags    = "#기저귀바우처 #2026기준중위소득",                  # 비우면 숨김
  [int]$Size = 1080,
  [string]$TitleFont = "Noto Sans KR",
  [string]$BrandFont = "Malgun Gothic",
  [int]$CardAlpha = 225                                                # 카드 투명도 0(투명)~255(불투명). 조정 가능
)

Add-Type -AssemblyName System.Drawing
$S = $Size

function New-RoundedPath($x,$y,$w,$h,$r){
  $p = New-Object System.Drawing.Drawing2D.GraphicsPath
  $d = $r*2
  $p.AddArc($x,$y,$d,$d,180,90)
  $p.AddArc(($x+$w-$d),$y,$d,$d,270,90)
  $p.AddArc(($x+$w-$d),($y+$h-$d),$d,$d,0,90)
  $p.AddArc($x,($y+$h-$d),$d,$d,90,90)
  $p.CloseFigure()
  return $p
}

function Measure-InkWidth($text, $font){
  $path = New-Object System.Drawing.Drawing2D.GraphicsPath
  $sf2 = New-Object System.Drawing.StringFormat([System.Drawing.StringFormat]::GenericDefault)
  $path.AddString($text, $font.FontFamily, [int]$font.Style, $font.Size, (New-Object System.Drawing.PointF(0,0)), $sf2)
  $b = $path.GetBounds()
  $path.Dispose()
  return [Math]::Max($b.Width, $b.X + $b.Width)
}

# ---------- 색상 (따뜻한 베이지 톤) ----------
$colCard   = [System.Drawing.Color]::FromArgb($CardAlpha,251,246,239)   # 아이보리 카드
$colTitle  = [System.Drawing.Color]::FromArgb(255,58,46,40)             # 따뜻한 다크브라운
$colAccent = [System.Drawing.Color]::FromArgb(255,191,120,86)           # 테라코타 포인트
$colTag    = [System.Drawing.Color]::FromArgb(230,150,128,110)          # 뮤트 브라운(태그)

# ---------- background (사진 cover-crop) ----------
if($InPath -and (Test-Path $InPath)){
  $srcImg = [System.Drawing.Bitmap]::FromFile($InPath)
}else{
  $srcImg = New-Object System.Drawing.Bitmap($S,$S)
  $gg = [System.Drawing.Graphics]::FromImage($srcImg)
  $lb = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
        (New-Object System.Drawing.Rectangle(0,0,$S,$S)),
        [System.Drawing.Color]::FromArgb(238,225,206),
        [System.Drawing.Color]::FromArgb(214,192,166), 60)
  $gg.FillRectangle($lb,0,0,$S,$S); $gg.Dispose()
}

$out = New-Object System.Drawing.Bitmap($S,$S)
$g = [System.Drawing.Graphics]::FromImage($out)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
$g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

$sw=$srcImg.Width; $sh=$srcImg.Height; $side=[Math]::Min($sw,$sh)
$sx=[int](($sw-$side)/2); $sy=[int](($sh-$side)/2)
$g.DrawImage($srcImg, (New-Object System.Drawing.Rectangle(0,0,$S,$S)),
             $sx,$sy,$side,$side,[System.Drawing.GraphicsUnit]::Pixel)
$srcImg.Dispose()

# ---------- text format ----------
$sfCenter = New-Object System.Drawing.StringFormat
$sfCenter.Alignment=[System.Drawing.StringAlignment]::Center
$sfCenter.LineAlignment=[System.Drawing.StringAlignment]::Center
$sfCenter.FormatFlags=[System.Drawing.StringFormatFlags]::NoClip

$sfLeft = New-Object System.Drawing.StringFormat
$sfLeft.Alignment=[System.Drawing.StringAlignment]::Near
$sfLeft.LineAlignment=[System.Drawing.StringAlignment]::Center
$sfLeft.FormatFlags=[System.Drawing.StringFormatFlags]::NoClip

$cx = [int]($S/2)

# ---------- 카드 폭/여백 (더 크게) ----------
$cardMarginX = [int]($S*0.055)
$cardW = $S - 2*$cardMarginX
$innerPad = [int]($S*0.07)
$textW = $cardW - 2*$innerPad
$availW = $textW*0.98

# ---------- 카테고리 라벨 (가운데 정렬, 위에 짧은 포인트 라인) ----------
$hasBrand = -not [string]::IsNullOrWhiteSpace($Brand)
$brandFontObjSize = [float]($S*0.026)
$brandFontObj = New-Object System.Drawing.Font($BrandFont,$brandFontObjSize,[System.Drawing.FontStyle]::Bold,[System.Drawing.GraphicsUnit]::Pixel)
$accentLineH = if($hasBrand){ [int]($S*0.05) } else { 0 }
$brandH = if($hasBrand){ $brandFontObjSize*1.4 } else { 0 }
$brandGapBelow = if($hasBrand){ [int]($S*0.032) } else { 0 }

# ---------- 제목 자동맞춤 ----------
$lines = $Title -split '[|\\]'
$tFontSize = [float]($S*0.066)
function New-TFont($size){ New-Object System.Drawing.Font($TitleFont,$size,[System.Drawing.FontStyle]::Bold,[System.Drawing.GraphicsUnit]::Pixel) }
$tFont = New-TFont $tFontSize
for($try=0;$try -lt 20;$try++){
  $worst=0
  foreach($ln in $lines){
    $w = Measure-InkWidth $ln.Trim() $tFont
    $r = $w/$availW
    if($r -gt $worst){$worst=$r}
  }
  if($worst -le 1.0){ break }
  $tFontSize = $tFontSize * (1/$worst) * 0.97
  $tFont.Dispose()
  $tFont = New-TFont $tFontSize
}
$lineH = $tFontSize*1.34
$titleBlockH = $lineH*$lines.Count

# ---------- 태그 ----------
$hasTags = -not [string]::IsNullOrWhiteSpace($Tags)
$tagFontSize = [float]($S*0.024)
$tagFont = New-Object System.Drawing.Font($BrandFont,$tagFontSize,[System.Drawing.FontStyle]::Regular,[System.Drawing.GraphicsUnit]::Pixel)
$tagGapAbove = if($hasTags){ [int]($S*0.038) } else { 0 }
$tagH = if($hasTags){ $tagFontSize*1.4 } else { 0 }

# ---------- 카드 세로 크기/위치 (화면 정중앙) ----------
$padTop    = [int]($S*0.075)
$padBottom = [int]($S*0.075)
$accentBlockH = if($hasBrand){ $accentLineH + [int]($S*0.02) + $brandH + $brandGapBelow } else { 0 }
$cardH = $padTop + $accentBlockH + $titleBlockH + $tagGapAbove + $tagH + $padBottom
$cardTop = [int](($S - $cardH)/2)
$cardRad = [int]($S*0.026)

# 은은한 그림자
$shadowPath = New-RoundedPath $cardMarginX ($cardTop+[int]($S*0.012)) $cardW $cardH $cardRad
$shadowBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(55,0,0,0))
$g.FillPath($shadowBrush,$shadowPath)

# 카드 (반투명 아이보리)
$cardPath = New-RoundedPath $cardMarginX $cardTop $cardW $cardH $cardRad
$cardBrush = New-Object System.Drawing.SolidBrush($colCard)
$g.FillPath($cardBrush,$cardPath)

$curY = $cardTop + $padTop

# 짧은 포인트 라인 + 카테고리 라벨 (가운데 정렬)
if($hasBrand){
  $accentPen = New-Object System.Drawing.Pen($colAccent,[single]($S*0.0045))
  $accentPen.StartCap=[System.Drawing.Drawing2D.LineCap]::Round; $accentPen.EndCap=[System.Drawing.Drawing2D.LineCap]::Round
  $lineY = $curY + $accentLineH*0.5
  $lineHalf = [int]($S*0.02)
  $g.DrawLine($accentPen,($cx-$lineHalf),$lineY,($cx+$lineHalf),$lineY)
  $curY += $accentLineH + [int]($S*0.02)

  $brandBrush = New-Object System.Drawing.SolidBrush($colAccent)
  $brandRect = New-Object System.Drawing.RectangleF([single]$cardMarginX,[single]$curY,[single]$cardW,[single]$brandH)
  $g.DrawString($Brand,$brandFontObj,$brandBrush,$brandRect,$sfCenter)
  $curY += $brandH + $brandGapBelow
}

# 제목 (가운데 정렬)
$tBrush = New-Object System.Drawing.SolidBrush($colTitle)
for($i=0;$i -lt $lines.Count;$i++){
  $ly = $curY + $i*$lineH
  $g.DrawString($lines[$i].Trim(),$tFont,$tBrush,(New-Object System.Drawing.RectangleF([single]$cardMarginX,[single]$ly,[single]$cardW,[single]$lineH)),$sfCenter)
}
$curY += $titleBlockH

# 태그 (가운데 정렬)
if($hasTags){
  $curY += $tagGapAbove
  $tagBrush = New-Object System.Drawing.SolidBrush($colTag)
  $g.DrawString($Tags,$tagFont,$tagBrush,(New-Object System.Drawing.RectangleF([single]$cardMarginX,[single]$curY,[single]$cardW,[single]($tagH*1.3))),$sfCenter)
}

$g.Dispose()
$out.Save($OutPath,[System.Drawing.Imaging.ImageFormat]::Png)
$out.Dispose()
"SAVED -> $OutPath"




