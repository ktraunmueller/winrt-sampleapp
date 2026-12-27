<#
.SYNOPSIS
Creates the development certificate that make-msix.ps1 signs the app package with.

.DESCRIPTION
The certificate and its private key stay in your personal certificate store. Only the public certificate is exported,
to .installer\SampleApp.cer. To install the package on a computer, first trust this certificate there: double-click
the .cer file, choose "Install Certificate", "Local Machine", and place it in the store "Trusted People".

Do this only for testing, and remove the certificate when you no longer need it. Windows then trusts every package
that is signed with it. To distribute your app, use a certificate from a certificate authority, or the Microsoft Store.
#>
[CmdletBinding()]
param(
    [string]$BuildFolder
)

$ErrorActionPreference = "Stop"
# Windows PowerShell doesn't know $PSScriptRoot in the default value of a parameter yet.
if (-not $BuildFolder) {
    $BuildFolder = Join-Path $PSScriptRoot "..\build"
}
. "$PSScriptRoot\packaging-tools.ps1"

$publisher = (Get-AppPackageManifest -BuildFolder $BuildFolder).Package.Identity.Publisher
$certificate = Find-SigningCertificate -Publisher $publisher
if ($certificate) {
    Write-Host "Using the existing certificate for '$publisher', valid until $($certificate.NotAfter.ToShortDateString())."
} else {
    $certificate = New-SelfSignedCertificate `
        -Type Custom `
        -Subject $publisher `
        -FriendlyName "SampleApp development certificate" `
        -KeyUsage DigitalSignature `
        -KeyExportPolicy NonExportable `
        -CertStoreLocation "Cert:\CurrentUser\My" `
        -TextExtension @("2.5.29.37={text}$codeSigningUsage", "2.5.29.19={text}")
    Write-Host "Created a certificate for '$publisher' in your personal certificate store."
}

$installerFolder = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot "..\.installer"))
New-Item -ItemType Directory -Path $installerFolder -Force | Out-Null
$certificateFile = Join-Path $installerFolder "SampleApp.cer"
Export-Certificate -Cert $certificate -FilePath $certificateFile | Out-Null
Write-Host "Thumbprint: $($certificate.Thumbprint)"
Write-Host "Exported the public certificate to $certificateFile"
