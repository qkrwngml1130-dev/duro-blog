param(
  [string]$InDir,
  [string]$OutFile,
  [int]$Cols = 3,
  [int]$Cell = 380
)
# 결과 확인용 비교 시트. 원본 비율 유지하여 각 칸에 맞춰 넣는다.
Add-Type -AssemblyName System.Drawing

$files = @(Get-ChildItem -LiteralPath $InDir -File | Where-Object { $_.Extension -match '^\.(jpg|jpeg|png)$' } | Sort-Object Name)
if($files.Count -eq 0){ "이미지 없음: $InDir"; return }

$gap=16; $lab=28
# 주의: [int]($i/$Cols) 는 은행가 반올림 때문에 행이 밀린다. 반드시 Floor 사용.
$rows=[int][Math]::Ceiling($files.Count/[double]$Cols)
$W=$gap+$Cols*($Cell+$gap); $H=$gap+$rows*($Cell+$lab+$gap)

$sheet=New-Object System.Drawing.Bitmap($W,$H,[System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
$sg=[System.Drawing.Graphics]::FromImage($sheet)
$sg.InterpolationMode=[System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$sg.Clear([System.Drawing.Color]::White)
$fL=New-Object System.Drawing.Font("Malgun Gothic",[single]16,[System.Drawing.FontStyle]::Bold,[System.Drawing.GraphicsUnit]::Pixel)
$bL=New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255,60,60,60))
$sf=New-Object System.Drawing.StringFormat
$sf.Alignment=[System.Drawing.StringAlignment]::Center

for($i=0;$i -lt $files.Count;$i++){
  $col=$i%$Cols; $row=[int][Math]::Floor($i/$Cols)
  $x=$gap+$col*($Cell+$gap); $y=$gap+$row*($Cell+$lab+$gap)
  $img=[System.Drawing.Bitmap]::FromFile($files[$i].FullName)
  $sc=[Math]::Min($Cell/$img.Width,$Cell/$img.Height)
  $dw=[int]($img.Width*$sc); $dh=[int]($img.Height*$sc)
  $dx=$x+[int](($Cell-$dw)/2); $dy=$y+[int](($Cell-$dh)/2)
  $sg.DrawImage($img,$dx,$dy,$dw,$dh); $img.Dispose()
  $sg.DrawRectangle((New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255,200,200,200),1)),$dx,$dy,$dw,$dh)
  $name=$files[$i].Name
  if($name.Length -gt 26){ $name=$name.Substring(0,26)+"..." }
  $sg.DrawString($name,$fL,$bL,(New-Object System.Drawing.RectangleF([single]$x,[single]($y+$Cell+4),[single]$Cell,[single]24)),$sf)
}
$sg.Dispose()
$sheet.Save($OutFile,[System.Drawing.Imaging.ImageFormat]::Png)
$sheet.Dispose()
"SHEET -> $OutFile  ($($files.Count)장)"

