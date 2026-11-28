param(
  [string]$Source = (Join-Path $PSScriptRoot '../docs/branding/kinalert/kinalert-app-icon.png')
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$brandRoot = Split-Path -Parent $PSScriptRoot
$brandWeb = Join-Path $brandRoot 'apps/kinalert/web'
$brandAssets = Join-Path $brandRoot 'apps/kinalert/assets/brand'
$brandIcons = Join-Path $brandWeb 'icons'
New-Item -ItemType Directory -Path $brandAssets, $brandIcons -Force | Out-Null
$brandSource = [System.Drawing.Image]::FromFile((Resolve-Path -LiteralPath $Source).Path)
try {
  if ($brandSource.Width -ne $brandSource.Height) { throw 'App icon source must be square' }
  $brandOutputs = @(
    @{Name='Icon-192.png'; Size=192; Scale=1.0},
    @{Name='Icon-512.png'; Size=512; Scale=1.0},
    @{Name='Icon-maskable-192.png'; Size=192; Scale=0.84},
    @{Name='Icon-maskable-512.png'; Size=512; Scale=0.84},
    @{Name='Apple-touch-icon-180.png'; Size=180; Scale=1.0}
  )
  foreach ($brandOutput in $brandOutputs + @(@{Name='../favicon.png'; Size=32; Scale=1.0})) {
    $brandSize = $brandOutput.Size
    $brandBitmap = [System.Drawing.Bitmap]::new($brandSize, $brandSize, [System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
    $brandGraphics = [System.Drawing.Graphics]::FromImage($brandBitmap)
    try {
      $brandGraphics.Clear([System.Drawing.Color]::FromArgb(239, 21, 37))
      $brandGraphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
      $brandGraphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
      $brandEdge = [int][Math]::Round($brandSize * $brandOutput.Scale)
      $brandOffset = [int][Math]::Floor(($brandSize - $brandEdge) / 2)
      $brandRect = [System.Drawing.Rectangle]::new($brandOffset, $brandOffset, $brandEdge, $brandEdge)
      $brandGraphics.DrawImage($brandSource, $brandRect, 0, 0, $brandSource.Width, $brandSource.Height, [System.Drawing.GraphicsUnit]::Pixel)
      $brandBitmap.Save((Join-Path $brandIcons $brandOutput.Name), [System.Drawing.Imaging.ImageFormat]::Png)
      Write-Output ($brandOutput.Name + ': ' + $brandSize + 'x' + $brandSize)
    } finally {
      $brandGraphics.Dispose()
      $brandBitmap.Dispose()
    }
  }
  Copy-Item -LiteralPath (Join-Path $brandIcons 'Icon-512.png') -Destination (Join-Path $brandAssets 'app-icon.png') -Force
  $brandEncoded = [Convert]::ToBase64String([System.IO.File]::ReadAllBytes((Join-Path $brandIcons 'Icon-512.png')))
  # Keep the existing SVG asset path compatible while displaying the same raster logo.
  $brandSvg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512"><title>KindAlert</title><image width="512" height="512" href="data:image/png;base64,' + $brandEncoded + '"/></svg>'
  Set-Content -LiteralPath (Join-Path $brandIcons 'kinalert.svg') -Value $brandSvg -NoNewline -Encoding utf8
} finally {
  $brandSource.Dispose()
}
