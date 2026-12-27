<#
.SYNOPSIS
Functions shared by make-msix.ps1 and generate-certificate.ps1.
#>

# The identifier of the extended key usage "Code Signing".
$codeSigningUsage = "1.3.6.1.5.5.7.3.3"

# Read the package manifest that CMake has generated.
function Get-AppPackageManifest {
    param(
        [Parameter(Mandatory = $true)]
        [string]$BuildFolder
    )

    $path = Join-Path $BuildFolder "AppxManifest.xml"
    if (-not (Test-Path -LiteralPath $path)) {
        throw "Package manifest not found: $path. Configure and build the app first."
    }
    $manifest = [System.Xml.XmlDocument]::new()
    $manifest.Load([System.IO.Path]::GetFullPath($path))
    return $manifest
}

# Find the user's certificate for signing packages of a publisher. Windows requires the names to be identical.
function Find-SigningCertificate {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Publisher
    )

    Get-ChildItem -Path "Cert:\CurrentUser\My" |
        Where-Object {
            $_.Subject -eq $Publisher -and $_.HasPrivateKey -and $_.NotAfter -gt (Get-Date) -and
                $_.EnhancedKeyUsageList.ObjectId -contains $codeSigningUsage
        } |
        Sort-Object NotAfter -Descending |
        Select-Object -First 1
}
