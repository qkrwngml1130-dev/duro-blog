param(
  [string]$InDir,                 # 원본 사진 폴더
  [string]$OutDir,                # 비우면 <원본폴더>\사이즈조정
  [string]$Rects,                 # "파일명접두어=x,y,w,h; ..."  (★회전 후★ 픽셀 기준)
  [string]$Rotate,                # "파일명접두어=90; 파일명접두어=270"  (시계방향 각도, 90/180/270)
  [int]$Side = 1600               # 출력 정사각형 한 변
)

Add-Type -AssemblyName System.Drawing

if(-not $OutDir){ $OutDir = Join-Path $InDir "사이즈조정" }
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

function Parse-Map($s){
  $m = @{}
  if(-not $s){ return $m }
  foreach($entry in ($s -split ';')){
    $entry = $entry.Trim()
    if(-not $entry){ continue }
    $kv = $entry -split '=',2
    $m[$kv[0].Trim()] = $kv[1].Trim()
  }
  return $m
}
function Match-Key($map,$name){
  # 가장 긴(구체적인) 접두어 우선 — "1-1."이 "1."보다 먼저 잡히도록
  return ($map.Keys | Where-Object { $name.StartsWith($_) } | Sort-Object -Property Length -Descending | Select-Object -First 1)
}

$rectMap = Parse-Map $Rects
$rotMap  = Parse-Map $Rotate

foreach($f in (Get-ChildItem -LiteralPath $InDir -File | Where-Object { $_.Extension -match '^\.(jpg|jpeg|png)$' })){
  $rKey = Match-Key $rectMap $f.Name
  if(-not $rKey){ "SKIP $($f.Name)  (좌표 없음)"; continue }
  $c = ($rectMap[$rKey] -split ',')

  $src = [System.Drawing.Bitmap]::FromFile($f.FullName)

  # 회전 먼저 — 좌표는 회전 후 기준
  $rotKey = Match-Key $rotMap $f.Name
  $deg = 0
  if($rotKey){
    $deg = [int]$rotMap[$rotKey]
    switch($deg){
      90  { $src.RotateFlip([System.Drawing.RotateFlipType]::Rotate90FlipNone) }
      180 { $src.RotateFlip([System.Drawing.RotateFlipType]::Rotate180FlipNone) }
      270 { $src.RotateFlip([System.Drawing.RotateFlipType]::Rotate270FlipNone) }
    }
  }

  $x=[int]$c[0]; $y=[int]$c[1]; $w=[int]$c[2]; $h=[int]$c[3]
  if($x -lt 0){$x=0}; if($y -lt 0){$y=0}
  if($x+$w -gt $src.Width){ $w = $src.Width-$x }
  if($y+$h -gt $src.Height){ $h = $src.Height-$y }
  $piece = $src.Clone((New-Object System.Drawing.Rectangle($x,$y,$w,$h)),[System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
  $src.Dispose()

  # 주의: $Side/$dst 이름 주의 — PowerShell은 대소문자 구분 안 하므로 $out/$OUT 같은 충돌 금지
  $dst = New-Object System.Drawing.Bitmap($Side,$Side,[System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
  $g = [System.Drawing.Graphics]::FromImage($dst)
  $g.InterpolationMode=[System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $g.PixelOffsetMode=[System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
  $g.SmoothingMode=[System.Drawing.Drawing2D.SmoothingMode]::HighQuality
  $g.DrawImage($piece,(New-Object System.Drawing.Rectangle(0,0,$Side,$Side)))
  $g.Dispose(); $piece.Dispose()

  $enc=[System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
  $ep=New-Object System.Drawing.Imaging.EncoderParameters(1)
  $ep.Param[0]=New-Object System.Drawing.Imaging.EncoderParameter([System.Drawing.Imaging.Encoder]::Quality,[long]93)
  $outPath = Join-Path $OutDir ([System.IO.Path]::GetFileNameWithoutExtension($f.Name) + ".jpg")
  $dst.Save($outPath,$enc,$ep); $dst.Dispose()
  "OK  $rKey  회전 ${deg}도 -> crop $x,$y,$w,$h  =>  ${Side}x${Side}"
}
""
"완료 -> $OutDir"

