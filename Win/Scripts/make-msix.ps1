<#
.SYNOPSIS
Creates a signed app package (MSIX) from the build folder. Build the app first, preferably with the relwithdebinfo preset.

.PARAMETER CertificateThumbprint
The certificate to sign with, from your personal certificate store. Its subject must match APP_PUBLISHER in
CMakeLists.txt. By default, the package is signed with the certificate from generate-certificate.ps1.

.PARAMETER TimestampServer
Used together with CertificateThumbprint. A timestamp keeps the signature valid after the certificate has expired.

.PARAMETER SwiftRuntime
The folder with the DLLs of the Swift runtime. By default, it is located through SWIFT_TOOLCHAIN_PATH.
#>
[CmdletBinding()]
param(
    [string]$BuildFolder,
    [string]$CertificateThumbprint,
    [string]$TimestampServer = "http://timestamp.digicert.com",
    [string]$SwiftRuntime
)

$ErrorActionPreference = "Stop"
# Windows PowerShell doesn't know $PSScriptRoot in the default value of a parameter yet.
if (-not $BuildFolder) {
    $BuildFolder = Join-Path $PSScriptRoot "..\build"
}
. "$PSScriptRoot\windows-sdk-tools.ps1"
. "$PSScriptRoot\packaging-tools.ps1"

# The runtime that belongs to <Swift>\Toolchains\<version>+<variant>\usr is in <Swift>\Runtimes\<version>\usr\bin.
function Find-SwiftRuntime {
    $toolchain = Split-Path -Parent ([System.IO.Path]::GetFullPath($env:SWIFT_TOOLCHAIN_PATH).TrimEnd("\"))
    $version = (Split-Path -Leaf $toolchain) -replace '\+.*$', ''
    $swiftFolder = Split-Path -Parent (Split-Path -Parent $toolchain)
    return Join-Path $swiftFolder "Runtimes\$version\usr\bin"
}

# Copy the DLLs from $Source that the binaries in $Destination import, directly or through other DLLs.
function Copy-ImportedDlls {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Source,

        [Parameter(Mandatory = $true)]
        [string]$Destination
    )

    $readobj = Join-Path $env:SWIFT_TOOLCHAIN_PATH "bin\llvm-readobj.exe"
    $binaries = @(Get-ChildItem -LiteralPath $Destination -File | Where-Object { $_.Extension -in ".exe", ".dll" })
    while ($binaries) {
        $arguments = @("--coff-imports") + $binaries.FullName
        $imports = Invoke-CheckedCommand $readobj @arguments |
            Select-String -Pattern '^\s+Name: (\S+\.dll)$' |
            ForEach-Object { $_.Matches[0].Groups[1].Value } |
            Sort-Object -Unique
        $binaries = @(foreach ($name in $imports) {
            $dll = Join-Path $Source $name
            if ((Test-Path -LiteralPath $dll) -and -not (Test-Path -LiteralPath (Join-Path $Destination $name))) {
                Copy-Item -LiteralPath $dll -Destination $Destination -PassThru
            }
        })
    }
}

if (-not $env:SWIFT_TOOLCHAIN_PATH) {
    throw "SWIFT_TOOLCHAIN_PATH is not set. It must point to the usr folder of the Swift toolchain."
}
if (-not $SwiftRuntime) {
    $SwiftRuntime = Find-SwiftRuntime
}
if (-not (Test-Path -LiteralPath (Join-Path $SwiftRuntime "swiftCore.dll"))) {
    throw "Swift runtime not found in $SwiftRuntime. Pass its location with -SwiftRuntime."
}

$BuildFolder = [System.IO.Path]::GetFullPath($BuildFolder)
$identity = (Get-AppPackageManifest -BuildFolder $BuildFolder).Package.Identity
$architecture = $identity.ProcessorArchitecture
$executable = Join-Path $BuildFolder "SampleApp.exe"
Assert-PeArchitecture -Path $executable -Architecture $architecture

# Check the certificate before doing the work.
if ($CertificateThumbprint) {
    $certificate = Get-Item -LiteralPath "Cert:\CurrentUser\My\$CertificateThumbprint"
    if ($certificate.Subject -ne $identity.Publisher) {
        throw "The certificate's subject '$($certificate.Subject)' doesn't match the publisher '$($identity.Publisher)'."
    }
} else {
    $certificate = Find-SigningCertificate -Publisher $identity.Publisher
    if (-not $certificate) {
        throw "No certificate for '$($identity.Publisher)' found. Create one with generate-certificate.ps1."
    }
}

$installerFolder = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot "..\.installer"))
$stagingFolder = Join-Path $installerFolder "staging-$architecture"
$packageFile = Join-Path $installerFolder "SampleApp-$architecture-$($identity.Version).msix"
$symbolsFile = [System.IO.Path]::ChangeExtension($packageFile, ".pdb")
foreach ($path in $stagingFolder, $packageFile, $symbolsFile) {
    if (Test-Path -LiteralPath $path) {
        Remove-Item -LiteralPath $path -Recurse -Force
    }
}
New-Item -ItemType Directory -Path $stagingFolder -Force | Out-Null

# Copy only known files, because the build folder also contains intermediate files and the UI tests.
$files = @("SampleApp.exe", "AppxManifest.xml", "resources.pri", "Microsoft.Graphics.Canvas.dll", "THIRD_PARTY_NOTICES.md")
$files += Get-Content -LiteralPath (Join-Path $BuildFolder ".windowsappsdk-files.txt")
foreach ($file in $files) {
    $destination = Join-Path $stagingFolder $file
    New-Item -ItemType Directory -Path (Split-Path -Parent $destination) -Force | Out-Null
    Copy-Item -LiteralPath (Join-Path $BuildFolder $file) -Destination $destination
}
Copy-Item -LiteralPath (Join-Path $PSScriptRoot "..\Resources\Assets") -Destination $stagingFolder -Recurse
Copy-ImportedDlls -Source $SwiftRuntime -Destination $stagingFolder
Assert-PeArchitecture -Path (Join-Path $stagingFolder "swiftCore.dll") -Architecture $architecture

# makeappx lists every file, so show its output only if it fails.
$output = & (Get-WindowsSdkTool -Name "makeappx.exe") pack /d $stagingFolder /p $packageFile
if ($LASTEXITCODE -ne 0) {
    throw "makeappx failed with exit code ${LASTEXITCODE}:`n$($output | Select-Object -Last 5 | Out-String)"
}

$signtool = Get-WindowsSdkTool -Name "signtool.exe"
$signArguments = @("sign", "/fd", "SHA256", "/sha1", $certificate.Thumbprint)
if ($CertificateThumbprint) {
    $signArguments += @("/tr", $TimestampServer, "/td", "SHA256")
}
Invoke-CheckedCommand $signtool @signArguments $packageFile
if ($CertificateThumbprint) {
    # The development certificate would fail this check, because no certificate authority vouches for it.
    Invoke-CheckedCommand $signtool verify /pa $packageFile
}
Write-Host "Created $packageFile"

# Keep the debug info that belongs to this build. The release preset doesn't create any, but the build folder may still
# contain that of an earlier build, so check whether the executable refers to it.
$readobj = Join-Path $env:SWIFT_TOOLCHAIN_PATH "bin\llvm-readobj.exe"
if (Invoke-CheckedCommand $readobj --coff-debug-directory $executable | Select-String -Pattern "PDBFileName: .+") {
    Copy-Item -LiteralPath (Join-Path $BuildFolder "SampleApp.pdb") -Destination $symbolsFile
    Write-Host "Saved the debug info to $symbolsFile"
}
