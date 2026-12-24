# Gera as imagens do assistente do setup a partir do ícone do DartRAD (windows\runner\resources\app_icon.ico).
#   installer\imagens\assistente_grande_100.bmp  164x314  (coluna da esquerda: boas-vindas e fim)
#   installer\imagens\assistente_grande_200.bmp  328x628
#   installer\imagens\assistente_pequena_100.bmp  55x55   (canto superior direito das outras páginas)
#   installer\imagens\assistente_pequena_200.bmp 110x110
# O DartRAD.iss lista as duas escalas; o Inno escolhe a que serve ao DPI do ecrã.
# O texto é o nome visível «DartRAD IDE» (m3-lancamento-11, 17/12). Correr de novo quando o ícone ou o nome mudar:  powershell -File installer\gerar_imagens_assistente.ps1
Add-Type -AssemblyName System.Drawing
$raiz = Split-Path -Parent $PSScriptRoot
$icone = Join-Path $raiz 'windows\runner\resources\app_icon.ico'
$saida = Join-Path $PSScriptRoot 'imagens'
New-Item -ItemType Directory -Force $saida | Out-Null
# A maior moldura do .ico (a de 256 px vem em PNG, que o Icon.ToBitmap não lê).
$b = [IO.File]::ReadAllBytes($icone)
$melhor = $null; $maior = -1
for ($i = 0; $i -lt [BitConverter]::ToUInt16($b, 4); $i++) {
    $e = 6 + 16 * $i
    $lado = if ($b[$e] -eq 0) { 256 } else { $b[$e] }
    if ($lado -gt $maior) { $maior = $lado; $melhor = $e }
}
$tam = [BitConverter]::ToInt32($b, $melhor + 8); $ini = [BitConverter]::ToInt32($b, $melhor + 12)
$png = $b[$ini] -eq 0x89
$logo = if ($png) {
    [System.Drawing.Bitmap]::new([IO.MemoryStream]::new($b, $ini, $tam))
} else {
    ([System.Drawing.Icon]::new($icone, $maior, $maior)).ToBitmap()
}

function Gravar([System.Drawing.Bitmap]$bmp, [string]$nome) {
    $bmp.Save((Join-Path $saida $nome), [System.Drawing.Imaging.ImageFormat]::Bmp)
    $bmp.Dispose()
}

function Grande([int]$escala) {
    $w = 164 * $escala; $h = 314 * $escala
    $bmp = New-Object System.Drawing.Bitmap $w, $h, ([System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.InterpolationMode = 'HighQualityBicubic'; $g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'AntiAliasGridFit'
    $fundo = New-Object System.Drawing.Drawing2D.LinearGradientBrush (New-Object System.Drawing.Point 0, 0), (New-Object System.Drawing.Point 0, $h), ([System.Drawing.Color]::FromArgb(13, 71, 161)), ([System.Drawing.Color]::FromArgb(6, 32, 80))
    $g.FillRectangle($fundo, 0, 0, $w, $h)
    $lado = 112 * $escala
    $g.DrawImage($logo, [int](($w - $lado) / 2), 56 * $escala, $lado, $lado)
    $fonte = New-Object System.Drawing.Font 'Segoe UI Semibold', (15 * $escala), ([System.Drawing.FontStyle]::Regular), ([System.Drawing.GraphicsUnit]::Pixel)
    $fonte2 = New-Object System.Drawing.Font 'Segoe UI', (11 * $escala), ([System.Drawing.FontStyle]::Regular), ([System.Drawing.GraphicsUnit]::Pixel)
    $centro = New-Object System.Drawing.StringFormat; $centro.Alignment = 'Center'
    $g.DrawString('DartRAD IDE', $fonte, [System.Drawing.Brushes]::White, (New-Object System.Drawing.RectangleF 0, (184 * $escala), $w, (24 * $escala)), $centro)
    $g.DrawString('VBC SoftSuite', $fonte2, (New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(187, 222, 251))), (New-Object System.Drawing.RectangleF 0, (208 * $escala), $w, (18 * $escala)), $centro)
    $g.Dispose()
    Gravar $bmp "assistente_grande_$($escala * 100).bmp"
}

function Pequena([int]$escala) {
    $l = 55 * $escala
    $bmp = New-Object System.Drawing.Bitmap $l, $l, ([System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.InterpolationMode = 'HighQualityBicubic'
    $g.Clear([System.Drawing.Color]::White)
    $m = 3 * $escala
    $g.DrawImage($logo, $m, $m, $l - 2 * $m, $l - 2 * $m)
    $g.Dispose()
    Gravar $bmp "assistente_pequena_$($escala * 100).bmp"
}

Grande 1; Grande 2; Pequena 1; Pequena 2
$logo.Dispose()
Get-ChildItem $saida -Filter 'assistente_*.bmp' | ForEach-Object { '{0}  {1:N0} bytes' -f $_.Name, $_.Length }
