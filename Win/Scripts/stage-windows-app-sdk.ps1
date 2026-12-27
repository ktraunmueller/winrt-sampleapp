<#
.SYNOPSIS
Stages an architecture-specific, self-contained Windows App SDK runtime.

.DESCRIPTION
Restores the Windows App SDK version pinned by swift-windowsappsdk, extracts and validates
the matching framework MSIX, copies its runtime payload, and generates the merged
registration-free manifest SampleApp.exe.manifest. The app then runs without a globally installed
Windows App Runtime. Only en-US MUI resources are staged; extend the filter when you localize your app.
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet("x64", "arm64")]
    [string]$Architecture,

    [Parameter(Mandatory = $true)]
    [string]$Destination,

    # Where the NuGet package is restored and unpacked.
    [Parameter(Mandatory = $true)]
    [string]$PackageCache,

    [Parameter(Mandatory = $true)]
    [string]$WinRTMonorepo,

    # Receives the relative paths of all staged files.
    [Parameter(Mandatory = $true)]
    [string]$InventoryPath,

    [string]$ApplicationManifest = (Join-Path $PSScriptRoot "..\Resources\SampleApp.exe.manifest")
)

$ErrorActionPreference = "Stop"
. "$PSScriptRoot\windows-sdk-tools.ps1"

# Build the registration-free WinRT manifest from the framework package metadata.
function ConvertTo-XmlAttributeValue {
    param([string]$Value)
    return [System.Security.SecurityElement]::Escape($Value)
}

function New-WindowsAppSdkRegistrationManifest {
    param(
        [Parameter(Mandatory = $true)]
        [xml]$AppxManifest,

        [Parameter(Mandatory = $true)]
        [string]$Path
    )

    $namespaceManager = [System.Xml.XmlNamespaceManager]::new($AppxManifest.NameTable)
    $namespaceManager.AddNamespace("m", "http://schemas.microsoft.com/appx/manifest/foundation/windows10")
    $builder = [System.Text.StringBuilder]::new()
    [void]$builder.AppendLine("<?xml version=`"1.0`" encoding=`"utf-8`" standalone=`"yes`"?>")
    [void]$builder.AppendLine("<assembly manifestVersion=`"1.0`"")
    [void]$builder.AppendLine("          xmlns:asmv3=`"urn:schemas-microsoft-com:asm.v3`"")
    [void]$builder.AppendLine("          xmlns:winrtv1=`"urn:schemas-microsoft-com:winrt.v1`"")
    [void]$builder.AppendLine("          xmlns=`"urn:schemas-microsoft-com:asm.v1`">")

    foreach ($server in $AppxManifest.SelectNodes("//m:InProcessServer", $namespaceManager)) {
        $dllPath = ConvertTo-XmlAttributeValue $server.SelectSingleNode("m:Path", $namespaceManager).InnerText
        [void]$builder.AppendLine("  <asmv3:file name=`"$dllPath`">")
        foreach ($activatableClass in $server.SelectNodes("m:ActivatableClass", $namespaceManager)) {
            $className = ConvertTo-XmlAttributeValue $activatableClass.GetAttribute("ActivatableClassId")
            [void]$builder.AppendLine("    <winrtv1:activatableClass name=`"$className`" threadingModel=`"both`" />")
        }
        [void]$builder.AppendLine("  </asmv3:file>")
    }

    foreach ($proxyStub in $AppxManifest.SelectNodes("//m:ProxyStub", $namespaceManager)) {
        $dllPath = $proxyStub.SelectSingleNode("m:Path", $namespaceManager).InnerText
        if ($dllPath -in @("PushNotificationsLongRunningTask.ProxyStub.dll", "Microsoft.Windows.Widgets.dll")) {
            continue
        }
        $escapedDllPath = ConvertTo-XmlAttributeValue $dllPath
        $classId = ConvertTo-XmlAttributeValue $proxyStub.GetAttribute("ClassId")
        [void]$builder.AppendLine("  <asmv3:file name=`"$escapedDllPath`">")
        [void]$builder.AppendLine("    <asmv3:comClass clsid=`"{$classId}`" />")
        foreach ($interface in $proxyStub.SelectNodes("m:Interface", $namespaceManager)) {
            $name = ConvertTo-XmlAttributeValue $interface.GetAttribute("Name")
            $interfaceId = ConvertTo-XmlAttributeValue $interface.GetAttribute("InterfaceId")
            [void]$builder.AppendLine("    <asmv3:comInterfaceProxyStub name=`"$name`" iid=`"{$interfaceId}`" />")
        }
        [void]$builder.AppendLine("  </asmv3:file>")
    }
    [void]$builder.AppendLine("</assembly>")
    [System.IO.File]::WriteAllText($Path, $builder.ToString(), [System.Text.UTF8Encoding]::new($false))
}

# Read the Windows App SDK package identity pinned by the Swift projections.
$destinationPath = [System.IO.Path]::GetFullPath($Destination)
New-Item -ItemType Directory -Path $destinationPath -Force | Out-Null

$projectionsPath = Join-Path $WinRTMonorepo "swift-windowsappsdk\projections.json"
if (-not (Test-Path -LiteralPath $projectionsPath)) {
    throw "swift-windowsappsdk projections not found: $projectionsPath"
}
$projections = Get-Content -LiteralPath $projectionsPath -Raw | ConvertFrom-Json
$packageId = $projections.package.id
$packageVersion = $projections.package.version
if (-not $packageId -or -not $packageVersion) {
    throw "The Windows App SDK package ID or version is missing from $projectionsPath."
}

# Restore the exact NuGet package into the local build cache when necessary.
$packageRoot = Join-Path $PackageCache "$packageId.$packageVersion"
if (-not (Test-Path -LiteralPath $packageRoot)) {
    $nuget = Get-Command nuget.exe -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source -First 1
    if (-not $nuget) {
        $nuget = Join-Path $env:TEMP "nuget.exe"
        if (-not (Test-Path -LiteralPath $nuget)) {
            Invoke-WebRequest -Uri "https://dist.nuget.org/win-x86-commandline/latest/nuget.exe" -OutFile $nuget
        }
    }
    New-Item -ItemType Directory -Path $PackageCache -Force | Out-Null
    Invoke-CheckedCommand $nuget install $packageId -Version $packageVersion -OutputDirectory $PackageCache -NonInteractive -DirectDownload
}
if (-not (Test-Path -LiteralPath $packageRoot)) {
    throw "NuGet restore did not produce the expected package directory: $packageRoot"
}

# Locate and unpack the architecture-specific framework MSIX.
$versionInfoPath = Join-Path $packageRoot "WindowsAppSDK-VersionInfo.json"
$versionInfo = Get-Content -LiteralPath $versionInfoPath -Raw | ConvertFrom-Json
$expectedFrameworkName = ($versionInfo.Runtime.Packages.Framework.PackageFamilyName -split '_')[0]
$expectedRuntimeVersion = $versionInfo.Runtime.Version.String
$msixDirectory = Join-Path $packageRoot "tools\MSIX\win10-$Architecture"
$frameworkMsix = Get-ChildItem -LiteralPath $msixDirectory -File |
    Where-Object { $_.Name -match '^Microsoft\.WindowsAppRuntime\.\d+\.\d+\.msix$' } |
    Select-Object -First 1
if (-not $frameworkMsix) {
    throw "The $Architecture Windows App SDK framework package was not found in $msixDirectory."
}

$workingDirectory = Join-Path $PackageCache "self-contained-$packageVersion-$Architecture"
if (Test-Path -LiteralPath $workingDirectory) {
    Remove-Item -LiteralPath $workingDirectory -Recurse -Force
}
New-Item -ItemType Directory -Path $workingDirectory | Out-Null
$makeappx = Get-WindowsSdkTool -Name "makeappx.exe"
Invoke-CheckedCommand $makeappx unpack /p $frameworkMsix.FullName /d $workingDirectory /o

$sdkAppxManifestPath = Join-Path $workingDirectory "AppxManifest.xml"
[xml]$sdkAppxManifest = Get-Content -LiteralPath $sdkAppxManifestPath
$sdkIdentity = $sdkAppxManifest.Package.Identity
if ($sdkIdentity.Name -ne $expectedFrameworkName) {
    throw "Framework package identity '$($sdkIdentity.Name)' does not match '$expectedFrameworkName'."
}
if ($sdkIdentity.Version -ne $expectedRuntimeVersion) {
    throw "Framework package version '$($sdkIdentity.Version)' does not match '$expectedRuntimeVersion'."
}
if ($sdkIdentity.ProcessorArchitecture -ne $Architecture) {
    throw "Framework package targets '$($sdkIdentity.ProcessorArchitecture)', not '$Architecture'."
}

# Copy the payload types supported by Microsoft's self-contained deployment target.
$payloadExtensions = @(".dll", ".winmd", ".pri", ".mui", ".png", ".xaml", ".xbf")
$stagedFiles = [System.Collections.Generic.List[string]]::new()
foreach ($file in Get-ChildItem -LiteralPath $workingDirectory -Recurse -File) {
    $relativePath = $file.FullName.Substring($workingDirectory.Length).TrimStart('\', '/')
    # Keep the English fallback for WinUI's native resources on every Windows locale.
    if ($file.Extension -eq ".mui" -and $file.Directory.Name -ne "en-US") {
        continue
    }
    $includeNamedFile = $file.Name -like "workloads*.json" -or
        $file.Name -eq "RestartAgent.exe" -or
        $file.Name -eq "map.html"
    if ($relativePath -eq "resources.pri" -or
        ($file.Extension -notin $payloadExtensions -and -not $includeNamedFile)) {
        continue
    }
    $destinationFile = Join-Path $destinationPath $relativePath
    New-Item -ItemType Directory -Path (Split-Path -Parent $destinationFile) -Force | Out-Null
    Copy-Item -LiteralPath $file.FullName -Destination $destinationFile -Force
    $stagedFiles.Add($relativePath)
}

# Verify the essential runtime files before generating the executable manifest.
foreach ($requiredFile in @("Microsoft.WindowsAppRuntime.dll", "Microsoft.UI.Xaml.dll", "Microsoft.UI.pri", "Microsoft.UI.Xaml.Controls.pri")) {
    if (-not (Test-Path -LiteralPath (Join-Path $destinationPath $requiredFile))) {
        throw "Required self-contained Windows App SDK payload is missing: $requiredFile"
    }
}
Assert-PeArchitecture -Path (Join-Path $destinationPath "Microsoft.WindowsAppRuntime.dll") -Architecture $Architecture

# Merge Windows App SDK registrations with the application's own manifest.
$registrationManifest = Join-Path $workingDirectory "WindowsAppSDK.manifest"
New-WindowsAppSdkRegistrationManifest -AppxManifest $sdkAppxManifest -Path $registrationManifest
$mergedManifest = Join-Path $destinationPath "SampleApp.exe.manifest"
$mt = Get-WindowsSdkTool -Name "mt.exe"
Invoke-CheckedCommand $mt -nologo -manifest $ApplicationManifest $registrationManifest "-out:$mergedManifest"
if (-not (Test-Path -LiteralPath $mergedManifest)) {
    throw "Failed to generate the merged application manifest: $mergedManifest"
}

# Record the staged files for the resource index and for packaging.
$stagedFiles.Add("SampleApp.exe.manifest")
Set-Content -LiteralPath $InventoryPath -Value ($stagedFiles | Sort-Object -Unique) -Encoding utf8
