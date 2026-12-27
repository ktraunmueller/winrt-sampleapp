<#
.SYNOPSIS
Generates App.ico and the app package's icons from Resources\Icon512.png.

.DESCRIPTION
Run this after replacing Icon512.png with your own artwork, and commit the results.
See https://learn.microsoft.com/en-us/windows/apps/design/iconography/app-icon-construction
#>
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing

$assetsFolder = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot "..\Resources\Assets"))

function New-ResizedIcon {
    param([System.Drawing.Bitmap]$Source, [int]$Size, [string]$Name)

    $bitmap = [System.Drawing.Bitmap]::new($Size, $Size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
    try {
        $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
        $graphics.DrawImage($Source, 0, 0, $Size, $Size)
        $bitmap.Save((Join-Path $assetsFolder $Name), [System.Drawing.Imaging.ImageFormat]::Png)
    } finally {
        $graphics.Dispose()
        $bitmap.Dispose()
    }
}

# An .ico file is a table of contents followed by the images, which may be PNG files.
function New-IcoFile {
    param([int[]]$Sizes, [string]$Name)

    $images = @(foreach ($size in $Sizes) {
        , [System.IO.File]::ReadAllBytes((Join-Path $assetsFolder "AppList.targetsize-$size.png"))
    })
    $writer = [System.IO.BinaryWriter]::new([System.IO.File]::Create((Join-Path $assetsFolder $Name)))
    try {
        $writer.Write([uint16]0)
        $writer.Write([uint16]1)
        $writer.Write([uint16]$Sizes.Count)
        $offset = 6 + 16 * $Sizes.Count
        for ($i = 0; $i -lt $Sizes.Count; $i++) {
            $dimension = [byte]($Sizes[$i] % 256)  # 0 stands for 256
            $writer.Write($dimension)
            $writer.Write($dimension)
            $writer.Write([uint16]0)
            $writer.Write([uint16]1)
            $writer.Write([uint16]32)
            $writer.Write([uint32]$images[$i].Length)
            $writer.Write([uint32]$offset)
            $offset += $images[$i].Length
        }
        foreach ($image in $images) {
            $writer.Write([byte[]]$image)
        }
    } finally {
        $writer.Dispose()
    }
}

$source = [System.Drawing.Bitmap]::FromFile((Join-Path $PSScriptRoot "..\Resources\Icon512.png"))
try {
    New-ResizedIcon $source 44 "AppList.png"
    New-ResizedIcon $source 88 "AppList.scale-200.png"
    New-ResizedIcon $source 150 "Logo.png"
    New-ResizedIcon $source 50 "StoreLogo.png"
    New-ResizedIcon $source 100 "StoreLogo.scale-200.png"
    foreach ($size in 16, 24, 32, 48, 256) {
        New-ResizedIcon $source $size "AppList.targetsize-$size.png"
        # Without the unplated variants, the taskbar draws the icon on a colored plate.
        New-ResizedIcon $source $size "AppList.targetsize-${size}_altform-unplated.png"
        New-ResizedIcon $source $size "AppList.targetsize-${size}_altform-lightunplated.png"
    }
} finally {
    $source.Dispose()
}
New-IcoFile -Sizes 16, 24, 32, 48, 256 -Name "App.ico"
