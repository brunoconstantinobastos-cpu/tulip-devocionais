# Gera os ícones PNG do app (tulipa clara sobre fundo rosado) em app/icones/.
# Uso: powershell -ExecutionPolicy Bypass -File ferramentas\gerar-icones.ps1
Add-Type -AssemblyName System.Drawing
$dest = Join-Path $PSScriptRoot "..\app\icones"
New-Item -ItemType Directory -Force $dest | Out-Null

function New-Icone([int]$size, [string]$file) {
  $bmp = New-Object Drawing.Bitmap $size, $size
  $g = [Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = [Drawing.Drawing2D.SmoothingMode]::AntiAlias
  $g.ScaleTransform($size / 512, $size / 512)

  # Fundo inteiro (compatível com ícone "maskable": o sistema recorta a forma)
  $g.Clear([Drawing.ColorTranslator]::FromHtml("#A4485F"))
  $creme = New-Object Drawing.SolidBrush ([Drawing.ColorTranslator]::FromHtml("#FCFAF6"))
  $verde = New-Object Drawing.SolidBrush ([Drawing.ColorTranslator]::FromHtml("#F3E3E7"))

  # Caule
  $pen = New-Object Drawing.Pen ([Drawing.ColorTranslator]::FromHtml("#F3E3E7")), 16
  $pen.StartCap = [Drawing.Drawing2D.LineCap]::Round; $pen.EndCap = [Drawing.Drawing2D.LineCap]::Round
  $g.DrawLine($pen, 256, 300, 256, 404)

  # Folhas
  $f1 = New-Object Drawing.Drawing2D.GraphicsPath
  $f1.AddBezier(256, 398, 258, 350, 292, 322, 342, 316)
  $f1.AddBezier(342, 316, 322, 356, 292, 384, 256, 398)
  $g.FillPath($verde, $f1)
  $f2 = New-Object Drawing.Drawing2D.GraphicsPath
  $f2.AddBezier(256, 372, 252, 340, 226, 320, 186, 316)
  $f2.AddBezier(186, 316, 202, 346, 226, 366, 256, 372)
  $g.FillPath($verde, $f2)

  # Flor: taça com três pontas
  $p = New-Object Drawing.Drawing2D.GraphicsPath
  $p.AddLine(178, 164, 218, 204)
  $p.AddLine(218, 204, 256, 150)
  $p.AddLine(256, 150, 294, 204)
  $p.AddLine(294, 204, 334, 164)
  $p.AddBezier(334, 164, 344, 258, 304, 308, 256, 308)
  $p.AddBezier(256, 308, 208, 308, 168, 258, 178, 164)
  $p.CloseFigure()
  $g.FillPath($creme, $p)

  $bmp.Save((Join-Path $dest $file), [Drawing.Imaging.ImageFormat]::Png)
  $g.Dispose(); $bmp.Dispose()
  "criado $file"
}

New-Icone 1024 "logo-1024.png"   # para Atalhos do iPhone e materiais de divulgação
New-Icone 512 "icone-512.png"
New-Icone 192 "icone-192.png"
New-Icone 180 "icone-180.png"
New-Icone 32  "favicon-32.png"
