<#
.SYNOPSIS
Copies everything SampleApp.exe needs at runtime into the build folder.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet("x64", "arm64")]
    [string]$Architecture,

    [Parameter(Mandatory = $true)]
    [string]$BuildFolder,

    [Parameter(Mandatory = $true)]
    [string]$WinRTMonorepo,

    [Parameter(Mandatory = $true)]
    [string]$Win2DLibrary
)

$ErrorActionPreference = "Stop"
. "$PSScriptRoot\windows-sdk-tools.ps1"

$resourcesFolder = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot "..\Resources"))

# The Windows App SDK runtime and the merged SampleApp.exe.manifest.
$inventoryPath = Join-Path $BuildFolder ".windowsappsdk-files.txt"
& "$PSScriptRoot\stage-windows-app-sdk.ps1" `
    -Architecture $Architecture `
    -Destination $BuildFolder `
    -PackageCache (Join-Path $BuildFolder ".packages") `
    -WinRTMonorepo $WinRTMonorepo `
    -InventoryPath $inventoryPath

# Win2D. Its classes are registered in Resources/SampleApp.exe.manifest.
Assert-PeArchitecture -Path $Win2DLibrary -Architecture $Architecture
Copy-Item -LiteralPath $Win2DLibrary -Destination $BuildFolder -Force

# The licenses of the bindings and libraries, which must accompany the app.
Copy-Item -LiteralPath (Join-Path $PSScriptRoot "..\..\THIRD_PARTY_NOTICES.md") -Destination $BuildFolder -Force

# WinUI resolves its ms-appx:/// resources through resources.pri, also when the app isn't packaged.
$sdkPriFiles = Get-Content -LiteralPath $inventoryPath |
    Where-Object { [System.IO.Path]::GetExtension($_) -eq ".pri" } |
    ForEach-Object { Join-Path $BuildFolder $_ }
New-AppResourceIndex `
    -ResourcesPath $resourcesFolder `
    -AppxManifestPath (Join-Path $BuildFolder "AppxManifest.xml") `
    -DependencyPriFiles $sdkPriFiles `
    -WorkingDirectory (Join-Path $BuildFolder ".pri-input") `
    -OutputPath (Join-Path $BuildFolder "resources.pri")

# The window icon, which is loaded from this file at runtime.
$assetsFolder = Join-Path $BuildFolder "Assets"
New-Item -ItemType Directory -Path $assetsFolder -Force | Out-Null
Copy-Item -LiteralPath (Join-Path $resourcesFolder "Assets\App.ico") -Destination $assetsFolder -Force
