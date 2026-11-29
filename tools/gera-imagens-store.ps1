# gera-imagens-store.ps1 - imagens que a Microsoft Store pede na ficha do produto
#
#   powershell -ExecutionPolicy Bypass -File .\tools\gera-imagens-store.ps1
#
# A Store aceita PNG e pede tamanhos exatos para alguns campos:
#   1:1 App tile icon  300x300   (exibido na Store)
#   1:1 Store display  150x150   (tile pequeno)
#   1:1 Store display  71x71     (tile minusculo)
#   9:16 Poster art    1440x2160 (recomendado; usado como logo principal)
#   1:1 Box art        2160x2160 (recomendado)
#   16:9 Super hero    1920x1080 (topo da ficha)
#
# Todas saem do assets\icon-master.png sobre o fundo #171717 do produto.
param(
    [string]$Master = '',
    [string]$OutDir = ''
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$root = Split-Path -Parent $PSScriptRoot
if (-not $Master) { $Master = Join-Path $root 'assets\icon-master.png' }
if (-not $OutDir) { $OutDir = Join-Path $root 'out\store' }
if (-not (Test-Path $Master)) { throw "icone mestre ausente: $Master" }
New-Item -ItemType Directory -Force $OutDir | Out-Null

$bg = [System.Drawing.ColorTranslator]::FromHtml('#171717')
#atencao: o nome da variavel nao pode ser 'master' (case-insensitive colide com o parametro $Master)
$img = [System.Drawing.Image]::FromFile($Master)

function Salvar([string]$nome, [int]$w, [int]$h, [double]$fracLargura, [double]$fracAltura, [double]$crop = 0.80, [double]$offsetY = 0.0) {
    $b = New-Object System.Drawing.Bitmap $w, $h
    $g = [System.Drawing.Graphics]::FromImage($b)
    $g.Clear($bg)
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
    # o mestre tem o wordmark cortado na base: usa so a parte de cima (monograma)
    $srcH = [int]($img.Height * $crop)
    $lw = [int]($w * $fracLargura)
    $lh = [int]($lw * $srcH / $img.Width)
    if ($lh -gt [int]($h * $fracAltura)) { $lh = [int]($h * $fracAltura); $lw = [int]($lh * $img.Width / $srcH) }
    $x = [int](($w - $lw) / 2)
    $y = [int](($h - $lh) / 2 + ($h * $offsetY))
    $destino = New-Object Drawing.Rectangle $x, $y, $lw, $lh
    $origem = New-Object Drawing.Rectangle 0, 0, $img.Width, $srcH
    $g.DrawImage($img, $destino, $origem, [Drawing.GraphicsUnit]::Pixel)
    $g.Dispose()
    $caminho = Join-Path $OutDir $nome
    $b.Save($caminho, [System.Drawing.Imaging.ImageFormat]::Png)
    $b.Dispose()
    "{0,-28} {1}x{2}  {3:N0} bytes" -f $nome, $w, $h, (Get-Item $caminho).Length
}

# 1:1 do tile da Store (300x300): o monograma ocupa a area toda
Salvar 'store-icon-300x300.png'    300  300 1.00 1.00 0.80
# Store display images: tiles pequeno e minusculo
Salvar 'store-icon-150x150.png'    150  150 1.00 1.00 0.80
Salvar 'store-icon-71x71.png'      71   71 1.00 1.00 0.80
# 9:16 poster: icone centralizado, com respiro
Salvar 'store-poster-1440x2160.png' 1440 2160 0.72 0.42 0.80
# 1:1 box art
Salvar 'store-boxart-2160x2160.png' 2160 2160 0.62 0.62 0.80
# 16:9 hero art (topo da ficha) - sem titulo, como a Store exige
Salvar 'store-hero-1920x1080.png'   1920 1080 0.32 0.72 0.80

$img.Dispose()
Write-Host "saida: $OutDir"
