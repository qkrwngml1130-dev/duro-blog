param(
  [string]$InPath,
  [string]$OutPath = "C:\Users\samsung\Desktop\thumb_out.png",
  [string]$Brand   = "#오늘의 기록",
  [string]$Title   = "우리 아기|첫 백일 기록",
  [string]$Tags    = "#백일 #육아일기",
  [string]$LogoPath = "C:\Users\samsung\Documents\블로그_썸네일\flower_icon.png",
  [int]$Size = 1080,
  [int]$MiniArchSize = 70,
  [string]$TitleFont = "NanumGothic",
  [string]$BrandFont = "NanumGothic",
  [string]$TitleFontFile = "C:\Users\samsung\Documents\블로그_썸네일\NanumPenScript-Regular.ttf",
  [int]$CardAlpha = 170,
  [string]$CardShape = "arch"            # rounded | arch | circle
)

Add-Type -AssemblyName System.Drawing
$S = $Size

$privFonts = New-Object System.Drawing.Text.PrivateFontCollection
$titleFamily = $null
if($TitleFontFile -and (Test-Path $TitleFontFile)){
  $privFonts.AddFontFile($TitleFontFile)
  $titleFamily = $privFonts.Families[0]
}

function New-CardPath($shape,$x,$y,$w,$h,$r){
  $p = New-Object System.Drawing.Drawing2D.GraphicsPath
  switch($shape){
    "circle" { $p.AddEllipse($x,$y,$w,$h) }
    "arch" {
      $br=$r
      $p.AddArc($x,$y,$w,$w,180,180)
      $p.AddArc(($x+$w-2*$br),($y+$h-2*$br),(2*$br),(2*$br),0,90)
      $p.AddArc($x,($y+$h-2*$br),(2*$br),(2*$br),90,90)
      $p.CloseFigure()
    }
    default {
      $d=$r*2
      $p.AddArc($x,$y,$d,$d,180,90)
      $p.AddArc(($x+$w-$d),$y,$d,$d,270,90)
      $p.AddArc(($x+$w-$d),($y+$h-$d),$d,$d,0,90)
      $p.AddArc($x,($y+$h-$d),$d,$d,90,90)
      $p.CloseFigure()
    }
  }
  return $p
}

# ---------- background ----------
if($InPath -and (Test-Path $InPath)){
  $srcImg = [System.Drawing.Bitmap]::FromFile($InPath)
}else{
  $srcImg = New-Object System.Drawing.Bitmap($S,$S)
  $gg = [System.Drawing.Graphics]::FromImage($srcImg)
  $lb = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
        (New-Object System.Drawing.Rectangle(0,0,$S,$S)),
        [System.Drawing.Color]::FromArgb(247,240,231),
        [System.Drawing.Color]::FromArgb(228,214,199), 70)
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

# ---------- card ----------
$m = [int]($S*0.145)
$cw = $S-2*$m; $ch = $S-2*$m
$rad = [int]($S*0.028)
$cardPath = New-CardPath $CardShape $m $m $cw $ch $rad
$cardBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb($CardAlpha,255,255,255))
$g.FillPath($cardBrush,$cardPath)

$frameOff=[int]($S*0.022)
$framePath = New-CardPath $CardShape ($m+$frameOff) ($m+$frameOff) ($cw-2*$frameOff) ($ch-2*$frameOff) ([int]($rad*0.7))
$framePen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(70,110,110,110),1.4)
$g.DrawPath($framePen,$framePath)

$cx = [int]($S/2)

# ---------- logo / mini arch ----------
$logoY = $m + [int]($S*0.055)
$logoSize = [int]($S*0.075)
if($LogoPath -and (Test-Path $LogoPath)){
  $logo=[System.Drawing.Bitmap]::FromFile($LogoPath)
  $g.DrawImage($logo, ($cx-[int]($logoSize/2)), $logoY, $logoSize, $logoSize)
  $logo.Dispose()
}elseif($MiniArchSize -gt 0){
  $maW=$MiniArchSize; $maH=[int]($MiniArchSize*1.15); $maR=[int]($maW*0.16)
  $maX=$cx-[int]($maW/2); $maY=$logoY
  $miniPath = New-CardPath $CardShape $maX $maY $maW $maH $maR
  $miniPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(200,150,130,110),2.6)
  $g.DrawPath($miniPen,$miniPath)
  $logoSize = $maH
}else{
  $logoSize = 0
}

# ---------- text ----------
$sf = New-Object System.Drawing.StringFormat
$sf.Alignment=[System.Drawing.StringAlignment]::Center
$sf.LineAlignment=[System.Drawing.StringAlignment]::Center
$sf.FormatFlags=[System.Drawing.StringFormatFlags]::NoClip

$brandSpaced = ($Brand.ToCharArray() -join ' ')
$bFont=New-Object System.Drawing.Font($BrandFont,[float]($S*0.0235),[System.Drawing.FontStyle]::Regular,[System.Drawing.GraphicsUnit]::Pixel)
$bBrush=New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(230,90,90,90))
$brandY=$logoY+$logoSize+[int]($S*0.022)
$g.DrawString($brandSpaced,$bFont,$bBrush,(New-Object System.Drawing.RectangleF([single]0,[single]$brandY,[single]$S,[single]($S*0.05))),$sf)

$lines=$Title -split '[|\\]'
$tFontSize=[float]($S*0.072)

function New-TitleFont($size){
  if($titleFamily){ return New-Object System.Drawing.Font($titleFamily,($size*1.25),[System.Drawing.FontStyle]::Regular,[System.Drawing.GraphicsUnit]::Pixel) }
  else { return New-Object System.Drawing.Font($TitleFont,$size,[System.Drawing.FontStyle]::Bold,[System.Drawing.GraphicsUnit]::Pixel) }
}

# 아치형 카드는 위쪽이 원호로 좁아지므로, 그 줄의 y위치에서 실제 곡선 폭을 계산
$archR = $cw/2
$archCenterY = $m + $cw/2
function Get-LineAvailWidth($lineTopY){
  if($CardShape -eq "arch"){
    $dy = $archCenterY - $lineTopY
    if($dy -gt 0 -and $dy -lt $archR){
      $halfW = [math]::Sqrt([math]::Pow($archR,2) - [math]::Pow($dy,2))
      return (2*$halfW*0.84)
    }
  }
  return ($cw*0.82)
}

function Measure-InkWidth($text, $font){
  $path = New-Object System.Drawing.Drawing2D.GraphicsPath
  $sf2 = New-Object System.Drawing.StringFormat([System.Drawing.StringFormat]::GenericDefault)
  $path.AddString($text, $font.FontFamily, [int]$font.Style, $font.Size, (New-Object System.Drawing.PointF(0,0)), $sf2)
  $b = $path.GetBounds()
  $path.Dispose()
  return [Math]::Max($b.Width, $b.X + $b.Width)
}

$tFont=New-TitleFont $tFontSize
for($try=0;$try -lt 20;$try++){
  $lineH=$tFontSize*1.32
  $blockH=$lineH*$lines.Count
  $titleTop=($S/2)-($blockH/2)+[int]($S*0.045)
  $worstRatio=0
  for($i=0;$i -lt $lines.Count;$i++){
    $lineTopY=$titleTop+$i*$lineH
    $avail=Get-LineAvailWidth $lineTopY
    $w=Measure-InkWidth $lines[$i].Trim() $tFont
    $ratio=$w/$avail
    if($ratio -gt $worstRatio){$worstRatio=$ratio}
  }
  if($worstRatio -le 1.0){ break }
  $tFontSize = $tFontSize * (1/$worstRatio) * 0.97
  $tFont.Dispose()
  $tFont = New-TitleFont $tFontSize
}
$tBrush=New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255,74,74,74))
for($i=0;$i -lt $lines.Count;$i++){
  $ly=$titleTop+$i*$lineH
  $g.DrawString($lines[$i].Trim(),$tFont,$tBrush,(New-Object System.Drawing.RectangleF([single]0,[single]$ly,[single]$S,[single]$lineH)),$sf)
}

$tagFont=New-Object System.Drawing.Font($BrandFont,[float]($S*0.022),[System.Drawing.FontStyle]::Regular,[System.Drawing.GraphicsUnit]::Pixel)
$tagBrush=New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(220,120,120,120))
$tagY=$m+$ch-[int]($S*0.075)
$g.DrawString($Tags,$tagFont,$tagBrush,(New-Object System.Drawing.RectangleF([single]0,[single]$tagY,[single]$S,[single]($S*0.05))),$sf)

$g.Dispose()
$out.Save($OutPath,[System.Drawing.Imaging.ImageFormat]::Png)
$out.Dispose()
"SAVED ($CardShape) -> $OutPath"

