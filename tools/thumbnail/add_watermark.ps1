param(
  [string]$InDir,                                                                  # 원본 사진 폴더 (또는 -InFile 로 단일 파일)
  [string]$InFile,
  [string]$OutDir,                                                                 # 비우면 <원본폴더>\워터마크완료
  [string]$WatermarkPath = "C:\Users\samsung\Desktop\워터마크_한줄_최종.png",
  [double]$WidthRatio = 0.35,                                                      # 워터마크 가로 = 사진 가로의 몇 %
  [int]$Opacity = 30,                                                              # 0~100 (%)
  [string]$Position = "center"                                                     # center | bottomright | bottomleft
)

Add-Type -AssemblyName System.Drawing

if(-not $OutDir){
  if($InDir){ $OutDir = Join-Path $InDir "워터마크완료" }
  else { $OutDir = Join-Path (Split-Path $InFile -Parent) "워터마크완료" }
}
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

$wm = [System.Drawing.Bitmap]::FromFile($WatermarkPath)

# 워터마크의 실제 내용 영역만 사용 (투명 여백 제거)
function Get-TrimmedWatermark($src){
  $W=$src.Width; $H=$src.Height
  $minX=$W; $minY=$H; $maxX=-1; $maxY=-1
  for($y=0;$y -lt $H;$y++){
    for($x=0;$x -lt $W;$x++){
      if($src.GetPixel($x,$y).A -gt 8){
        if($x -lt $minX){$minX=$x}; if($x -gt $maxX){$maxX=$x}
        if($y -lt $minY){$minY=$y}; if($y -gt $maxY){$maxY=$y}
      }
    }
  }
  if($maxX -lt 0){ return $src.Clone() }
  $rect = New-Object System.Drawing.Rectangle($minX,$minY,($maxX-$minX+1),($maxY-$minY+1))
  return $src.Clone($rect,[System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
}
$wmTrim = Get-TrimmedWatermark $wm
$wm.Dispose()

# 투명도 적용용 ImageAttributes
$cm = New-Object System.Drawing.Imaging.ColorMatrix
$cm.Matrix33 = [single]($Opacity/100.0)
$ia = New-Object System.Drawing.Imaging.ImageAttributes
$ia.SetColorMatrix($cm,[System.Drawing.Imaging.ColorMatrixFlag]::Default,[System.Drawing.Imaging.ColorAdjustType]::Bitmap)

$files = @()
if($InFile){ $files += Get-Item -LiteralPath $InFile }
elseif($InDir){ $files += Get-ChildItem -LiteralPath $InDir -File | Where-Object { $_.Extension -match '^\.(jpg|jpeg|png)$' } }

$n=0
foreach($f in $files){
  try{
    $src = [System.Drawing.Bitmap]::FromFile($f.FullName)
    $out = New-Object System.Drawing.Bitmap($src.Width,$src.Height,[System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($out)
    $g.SmoothingMode=[System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.InterpolationMode=[System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.PixelOffsetMode=[System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $g.DrawImage($src,0,0,$src.Width,$src.Height)

    # 사진 가로 대비 비율로 워터마크 크기 결정
    $wW = [int]($src.Width * $WidthRatio)
    $wH = [int]($wmTrim.Height * $wW / $wmTrim.Width)

    switch($Position){
      "bottomright" { $x = $src.Width-$wW-[int]($src.Width*0.03); $y = $src.Height-$wH-[int]($src.Width*0.03) }
      "bottomleft"  { $x = [int]($src.Width*0.03);                 $y = $src.Height-$wH-[int]($src.Width*0.03) }
      default       { $x = [int](($src.Width-$wW)/2);              $y = [int](($src.Height-$wH)/2) }
    }

    $dest = New-Object System.Drawing.Rectangle($x,$y,$wW,$wH)
    $g.DrawImage($wmTrim,$dest,0,0,$wmTrim.Width,$wmTrim.Height,[System.Drawing.GraphicsUnit]::Pixel,$ia)
    $g.Dispose()
    $src.Dispose()

    $outPath = Join-Path $OutDir $f.Name
    if($f.Extension -match '^\.(jpg|jpeg)$'){
      $enc = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
      $ep = New-Object System.Drawing.Imaging.EncoderParameters(1)
      $ep.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter([System.Drawing.Imaging.Encoder]::Quality,[long]92)
      $flat = New-Object System.Drawing.Bitmap($out.Width,$out.Height,[System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
      $fg=[System.Drawing.Graphics]::FromImage($flat); $fg.DrawImage($out,0,0); $fg.Dispose()
      $flat.Save($outPath,$enc,$ep); $flat.Dispose()
    } else {
      $out.Save($outPath,[System.Drawing.Imaging.ImageFormat]::Png)
    }
    $out.Dispose()
    $n++
    "OK  $($f.Name)"
  } catch {
    "FAIL $($f.Name) : $($_.Exception.Message)"
  }
}
$wmTrim.Dispose()
""
"완료: $n 개 -> $OutDir"

