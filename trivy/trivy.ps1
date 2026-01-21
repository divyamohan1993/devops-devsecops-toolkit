<#
.SYNOPSIS
    Trivy Container Security Scanner Management Script
    
.DESCRIPTION
    Idempotent script to install, configure, and run Trivy for container
    image and filesystem vulnerability scanning.
    
.PARAMETER Action
    The action to perform: install, status, destroy, scan-image, scan-fs
    
.PARAMETER Target
    (For scan actions) The target to scan (image name or path)
    
.EXAMPLE
    .\trivy.ps1 install
    .\trivy.ps1 scan-image -Target "nginx:latest"
    .\trivy.ps1 scan-fs -Target "C:\code\myapp"
    .\trivy.ps1 destroy
    
.NOTES
    Author: DevSecOps Team
    Version: 1.0.0
    Requires: Windows 64-bit, PowerShell 5.1+
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [ValidateSet("install", "status", "destroy", "scan-image", "scan-fs", "update", "help")]
    [string]$Action,
    
    [Parameter(Mandatory = $false)]
    [string]$Target,
    
    [Parameter(Mandatory = $false)]
    [ValidateSet("table", "json", "sarif")]
    [string]$Format = "table"
)

# ============================================================================
# CONFIGURATION
# ============================================================================

$Script:Config = @{
    BaseDir      = $PSScriptRoot
    DataDir      = Join-Path $PSScriptRoot "data"
    LogsDir      = Join-Path $PSScriptRoot "logs"
    TempDir      = Join-Path $PSScriptRoot "temp"
    TrivyDir     = Join-Path $PSScriptRoot "trivy-bin"
    CacheDir     = Join-Path $PSScriptRoot "data\cache"
    ReportsDir   = Join-Path $PSScriptRoot "reports"
    
    # Version - Latest stable
    TrivyVersion = "0.58.2"
    
    # Download URL
    TrivyUrl     = "https://github.com/aquasecurity/trivy/releases/download/v0.58.2/trivy_0.58.2_windows-64bit.zip"
}

# ============================================================================
# UTILITY FUNCTIONS
# ============================================================================

function Write-Log {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Message,
        [ValidateSet("INFO", "WARN", "ERROR", "SUCCESS")]
        [string]$Level = "INFO"
    )
    
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $colors = @{
        "INFO"    = "Cyan"
        "WARN"    = "Yellow"
        "ERROR"   = "Red"
        "SUCCESS" = "Green"
    }
    
    $logMessage = "[$timestamp] [$Level] $Message"
    Write-Host $logMessage -ForegroundColor $colors[$Level]
    
    $logFile = Join-Path $Script:Config.LogsDir "trivy-manager.log"
    if (Test-Path (Split-Path $logFile -Parent)) {
        Add-Content -Path $logFile -Value $logMessage -ErrorAction SilentlyContinue
    }
}

function Write-Banner {
    $banner = @"

================================================================================
                                                                              
   TRIVY - Container & Filesystem Vulnerability Scanner                      
   Comprehensive Security Scanning                                            
                                                                              
================================================================================

"@
    Write-Host $banner -ForegroundColor DarkCyan
}

function Initialize-Directories {
    $dirs = @(
        $Script:Config.DataDir,
        $Script:Config.LogsDir,
        $Script:Config.TempDir,
        $Script:Config.TrivyDir,
        $Script:Config.CacheDir,
        $Script:Config.ReportsDir
    )
    
    foreach ($dir in $dirs) {
        if (-not (Test-Path $dir)) {
            New-Item -ItemType Directory -Path $dir -Force | Out-Null
            Write-Log "Created directory: $dir"
        }
    }
}

function Download-File {
    param(
        [string]$Url,
        [string]$Destination,
        [string]$Description
    )
    
    if (Test-Path $Destination) {
        Write-Log "File already exists: $Destination" -Level "INFO"
        return $true
    }
    
    Write-Log "Downloading $Description..."
    Write-Log "URL: $Url"
    
    try {
        $ProgressPreference = 'SilentlyContinue'
        $tempFile = "$Destination.tmp"
        
        try {
            Start-BitsTransfer -Source $Url -Destination $tempFile -Description $Description -ErrorAction Stop
        }
        catch {
            Invoke-WebRequest -Uri $Url -OutFile $tempFile -UseBasicParsing
        }
        
        Move-Item -Path $tempFile -Destination $Destination -Force
        Write-Log "Downloaded successfully: $Destination" -Level "SUCCESS"
        return $true
    }
    catch {
        Write-Log "Failed to download: $_" -Level "ERROR"
        if (Test-Path $tempFile) { Remove-Item $tempFile -Force }
        return $false
    }
}

# ============================================================================
# INSTALLATION FUNCTIONS
# ============================================================================

function Install-Trivy {
    Write-Log "Checking Trivy installation..."
    
    $trivyExe = Join-Path $Script:Config.TrivyDir "trivy.exe"
    
    if (Test-Path $trivyExe) {
        Write-Log "Trivy already installed" -Level "SUCCESS"
        return $true
    }
    
    Write-Log "Installing Trivy v$($Script:Config.TrivyVersion)..."
    
    $trivyZip = Join-Path $Script:Config.TempDir "trivy.zip"
    
    if (-not (Download-File -Url $Script:Config.TrivyUrl -Destination $trivyZip -Description "Trivy")) {
        return $false
    }
    
    try {
        Expand-Archive -Path $trivyZip -DestinationPath $Script:Config.TrivyDir -Force
        Write-Log "Trivy installed successfully" -Level "SUCCESS"
        return $true
    }
    catch {
        Write-Log "Failed to extract Trivy: $_" -Level "ERROR"
        return $false
    }
}

# ============================================================================
# SCAN FUNCTIONS
# ============================================================================

function Get-TrivyPath {
    $trivyExe = Join-Path $Script:Config.TrivyDir "trivy.exe"
    if (Test-Path $trivyExe) {
        return $trivyExe
    }
    return $null
}

function Invoke-ImageScan {
    param([string]$ImageName)
    
    if (-not $ImageName) {
        Write-Log "Usage: .\trivy.ps1 scan-image -Target [image:tag]" -Level "ERROR"
        return $false
    }
    
    $trivyExe = Get-TrivyPath
    if (-not $trivyExe) {
        Write-Log "Trivy not installed. Run '.\trivy.ps1 install' first." -Level "ERROR"
        return $false
    }
    
    Write-Log "Scanning image: $ImageName"
    
    $cacheDir = $Script:Config.CacheDir
    $reportFile = Join-Path $Script:Config.ReportsDir "image-scan-$(Get-Date -Format 'yyyyMMdd-HHmmss').txt"
    
    $scanArgs = @(
        "image",
        "--cache-dir", $cacheDir,
        "--format", $Format
    )
    
    if ($Format -eq "table") {
        $scanArgs += $ImageName
    }
    else {
        $scanArgs += @("--output", $reportFile, $ImageName)
    }
    
    try {
        & $trivyExe $scanArgs
        
        if ($LASTEXITCODE -eq 0) {
            Write-Log "Scan completed successfully!" -Level "SUCCESS"
            if ($Format -ne "table") {
                Write-Log "Report saved to: $reportFile" -Level "INFO"
            }
            return $true
        }
        else {
            Write-Log "Scan completed with vulnerabilities found" -Level "WARN"
            return $true
        }
    }
    catch {
        Write-Log "Scan failed: $_" -Level "ERROR"
        return $false
    }
}

function Invoke-FileSystemScan {
    param([string]$Path)
    
    if (-not $Path) {
        Write-Log "Usage: .\trivy.ps1 scan-fs -Target [path]" -Level "ERROR"
        return $false
    }
    
    if (-not (Test-Path $Path)) {
        Write-Log "Path does not exist: $Path" -Level "ERROR"
        return $false
    }
    
    $trivyExe = Get-TrivyPath
    if (-not $trivyExe) {
        Write-Log "Trivy not installed. Run '.\trivy.ps1 install' first." -Level "ERROR"
        return $false
    }
    
    Write-Log "Scanning filesystem: $Path"
    
    $cacheDir = $Script:Config.CacheDir
    $reportFile = Join-Path $Script:Config.ReportsDir "fs-scan-$(Get-Date -Format 'yyyyMMdd-HHmmss').txt"
    
    $scanArgs = @(
        "fs",
        "--cache-dir", $cacheDir,
        "--format", $Format
    )
    
    if ($Format -eq "table") {
        $scanArgs += $Path
    }
    else {
        $scanArgs += @("--output", $reportFile, $Path)
    }
    
    try {
        & $trivyExe $scanArgs
        
        if ($LASTEXITCODE -eq 0) {
            Write-Log "Scan completed successfully!" -Level "SUCCESS"
            if ($Format -ne "table") {
                Write-Log "Report saved to: $reportFile" -Level "INFO"
            }
            return $true
        }
        else {
            Write-Log "Scan completed with vulnerabilities found" -Level "WARN"
            return $true
        }
    }
    catch {
        Write-Log "Scan failed: $_" -Level "ERROR"
        return $false
    }
}

# ============================================================================
# STATUS & MANAGEMENT FUNCTIONS
# ============================================================================

function Show-Status {
    Write-Log "=== Trivy Status ===" -Level "INFO"
    
    $trivyExe = Get-TrivyPath
    $installed = $null -ne $trivyExe
    
    $installStatus = if ($installed) { "[OK] Installed" } else { "[X] Not installed" }
    $installColor = if ($installed) { "Green" } else { "Red" }
    Write-Host "  Installation: $installStatus" -ForegroundColor $installColor
    
    if ($installed) {
        try {
            $versionOutput = & $trivyExe --version 2>&1
            Write-Host "  Version:      $versionOutput" -ForegroundColor Cyan
        }
        catch {}
        
        $cacheSize = 0
        if (Test-Path $Script:Config.CacheDir) {
            $cacheSize = (Get-ChildItem $Script:Config.CacheDir -Recurse -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum / 1MB
        }
        Write-Host "  Cache Size:   $([math]::Round($cacheSize, 2)) MB" -ForegroundColor Cyan
        
        $reportCount = 0
        if (Test-Path $Script:Config.ReportsDir) {
            $reportCount = (Get-ChildItem $Script:Config.ReportsDir -File -ErrorAction SilentlyContinue).Count
        }
        Write-Host "  Reports:      $reportCount saved" -ForegroundColor Cyan
    }
    
    Write-Host ""
}

function Update-Trivy {
    Write-Log "Updating Trivy..."
    
    $trivyDir = $Script:Config.TrivyDir
    if (Test-Path $trivyDir) {
        Remove-Item -Path $trivyDir -Recurse -Force
    }
    
    $trivyZip = Join-Path $Script:Config.TempDir "trivy.zip"
    if (Test-Path $trivyZip) {
        Remove-Item -Path $trivyZip -Force
    }
    
    if (Install-Trivy) {
        # Update database
        $trivyExe = Get-TrivyPath
        if ($trivyExe) {
            Write-Log "Updating vulnerability database..."
            & $trivyExe image --download-db-only --cache-dir $Script:Config.CacheDir
        }
        Write-Log "Trivy updated successfully!" -Level "SUCCESS"
        return $true
    }
    
    return $false
}

function Destroy-Installation {
    Write-Log "WARNING: This will remove Trivy and all cached data!" -Level "WARN"
    Write-Host ""
    $confirm = Read-Host "Type 'DESTROY' to confirm"
    
    if ($confirm -ne "DESTROY") {
        Write-Log "Destruction cancelled" -Level "INFO"
        return $false
    }
    
    $dirsToRemove = @(
        $Script:Config.TrivyDir,
        $Script:Config.DataDir,
        $Script:Config.LogsDir,
        $Script:Config.TempDir,
        $Script:Config.ReportsDir
    )
    
    foreach ($dir in $dirsToRemove) {
        if (Test-Path $dir) {
            try {
                Remove-Item -Path $dir -Recurse -Force
                Write-Log "Removed: $dir" -Level "SUCCESS"
            }
            catch {
                Write-Log "Failed to remove: $dir - $_" -Level "ERROR"
            }
        }
    }
    
    Write-Log "Trivy installation destroyed" -Level "SUCCESS"
    return $true
}

function Show-Help {
    Write-Banner
    
    Write-Host "USAGE:" -ForegroundColor Yellow
    Write-Host "  .\trivy.ps1 [action] [options]"
    Write-Host ""
    
    Write-Host "ACTIONS:" -ForegroundColor Yellow
    Write-Host "  install     - Download and install Trivy"
    Write-Host "  scan-image  - Scan a container image"
    Write-Host "  scan-fs     - Scan a filesystem/directory"
    Write-Host "  status      - Show installation status"
    Write-Host "  update      - Update Trivy and vulnerability database"
    Write-Host "  destroy     - Remove all Trivy files and data"
    Write-Host "  help        - Show this help message"
    Write-Host ""
    
    Write-Host "OPTIONS:" -ForegroundColor Yellow
    Write-Host "  -Target [value]  - Image name or filesystem path to scan"
    Write-Host "  -Format [value]  - Output format: table (default), json, sarif"
    Write-Host ""
    
    Write-Host "EXAMPLES:" -ForegroundColor Yellow
    Write-Host "  .\trivy.ps1 install"
    Write-Host "  .\trivy.ps1 scan-image -Target 'nginx:latest'"
    Write-Host "  .\trivy.ps1 scan-image -Target 'python:3.11' -Format json"
    Write-Host "  .\trivy.ps1 scan-fs -Target 'C:\code\myapp'"
    Write-Host "  .\trivy.ps1 update"
    Write-Host ""
    
    Write-Host "SCAN CAPABILITIES:" -ForegroundColor Yellow
    Write-Host "  - Container images (Docker, OCI)"
    Write-Host "  - Filesystems and git repositories"
    Write-Host "  - Infrastructure as Code (Terraform, CloudFormation)"
    Write-Host "  - Kubernetes manifests"
    Write-Host "  - Software Bill of Materials (SBOM)"
    Write-Host ""
}

# ============================================================================
# MAIN ENTRY POINT
# ============================================================================

function Main {
    Initialize-Directories
    
    switch ($Action.ToLower()) {
        "install" {
            Write-Banner
            Write-Log "=== Starting Trivy Installation ===" -Level "INFO"
            
            if (Install-Trivy) {
                Write-Host ""
                Write-Log "=== Installation Complete ===" -Level "SUCCESS"
                Write-Host ""
                Write-Log "Next steps:" -Level "INFO"
                Write-Host "  1. Scan an image: .\trivy.ps1 scan-image -Target 'nginx:latest'"
                Write-Host "  2. Scan a folder: .\trivy.ps1 scan-fs -Target 'C:\code\myapp'"
                Write-Host ""
            }
            else {
                Write-Log "Installation failed." -Level "ERROR"
                exit 1
            }
        }
        
        "scan-image" {
            Write-Banner
            if (-not (Invoke-ImageScan -ImageName $Target)) { exit 1 }
        }
        
        "scan-fs" {
            Write-Banner
            if (-not (Invoke-FileSystemScan -Path $Target)) { exit 1 }
        }
        
        "status" {
            Write-Banner
            Show-Status
        }
        
        "update" {
            Write-Banner
            if (-not (Update-Trivy)) { exit 1 }
        }
        
        "destroy" {
            Write-Banner
            if (-not (Destroy-Installation)) { exit 1 }
        }
        
        "help" {
            Show-Help
        }
        
        default {
            Show-Help
        }
    }
}

Main
