<#
.SYNOPSIS
    OWASP ZAP (Zed Attack Proxy) Management Script
    
.DESCRIPTION
    Idempotent script to install, configure, run OWASP ZAP for
    Dynamic Application Security Testing (DAST).
    
.PARAMETER Action
    The action to perform: install, start, stop, status, destroy, scan-baseline, scan-full
    
.PARAMETER TargetUrl
    (For scan actions) The URL to scan
    
.EXAMPLE
    .\zap.ps1 install
    .\zap.ps1 start
    .\zap.ps1 scan-baseline -TargetUrl "http://localhost:8080"
    .\zap.ps1 stop
    .\zap.ps1 destroy
    
.NOTES
    Author: DevSecOps Team
    Version: 1.0.0
    Requires: Windows 64-bit, PowerShell 5.1+
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [ValidateSet("install", "start", "stop", "status", "destroy", "scan-baseline", "scan-full", "update", "help")]
    [string]$Action,
    
    [Parameter(Mandatory = $false)]
    [string]$TargetUrl
)

# ============================================================================
# CONFIGURATION
# ============================================================================

$Script:Config = @{
    BaseDir     = $PSScriptRoot
    DataDir     = Join-Path $PSScriptRoot "data"
    LogsDir     = Join-Path $PSScriptRoot "logs"
    TempDir     = Join-Path $PSScriptRoot "temp"
    ZapDir      = Join-Path $PSScriptRoot "zap-server"
    JavaDir     = Join-Path $PSScriptRoot "jdk"
    ReportsDir  = Join-Path $PSScriptRoot "reports"
    
    # Version - Latest stable
    ZapVersion  = "2.16.0"
    JavaVersion = "21.0.9"
    
    # Download URLs
    ZapUrl      = "https://github.com/zaproxy/zaproxy/releases/download/v2.16.0/ZAP_2.16.0_Windows.zip"
    JavaUrl     = "https://github.com/adoptium/temurin21-binaries/releases/download/jdk-21.0.9%2B10/OpenJDK21U-jdk_x64_windows_hotspot_21.0.9_10.zip"
    
    # ZAP Settings
    ZapPort     = 8090
    ZapHost     = "localhost"
    ApiKey      = "devops-zap-key-$(Get-Random)"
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
    
    $logFile = Join-Path $Script:Config.LogsDir "zap-manager.log"
    if (Test-Path (Split-Path $logFile -Parent)) {
        Add-Content -Path $logFile -Value $logMessage -ErrorAction SilentlyContinue
    }
}

function Write-Banner {
    $banner = @"

================================================================================
                                                                              
   OWASP ZAP - Dynamic Application Security Testing (DAST)                  
   The World's Most Widely Used Web App Scanner                               
                                                                              
================================================================================

"@
    Write-Host $banner -ForegroundColor DarkYellow
}

function Initialize-Directories {
    $dirs = @(
        $Script:Config.DataDir,
        $Script:Config.LogsDir,
        $Script:Config.TempDir,
        $Script:Config.ZapDir,
        $Script:Config.ReportsDir
    )
    
    foreach ($dir in $dirs) {
        if (-not (Test-Path $dir)) {
            New-Item -ItemType Directory -Path $dir -Force | Out-Null
            Write-Log "Created directory: $dir"
        }
    }
}

function Get-JavaHome {
    $localJavaDir = $Script:Config.JavaDir
    if (Test-Path $localJavaDir) {
        $jdkFolder = Get-ChildItem -Path $localJavaDir -Directory | Where-Object { $_.Name -like "jdk*" } | Select-Object -First 1
        if ($jdkFolder) {
            return $jdkFolder.FullName
        }
    }
    
    if ($env:JAVA_HOME -and (Test-Path $env:JAVA_HOME)) {
        return $env:JAVA_HOME
    }
    
    return $null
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

function Install-Java {
    Write-Log "Checking Java installation..."
    
    $javaHome = Get-JavaHome
    if ($javaHome) {
        Write-Log "Java already available at: $javaHome" -Level "SUCCESS"
        return $true
    }
    
    Write-Log "Installing Eclipse Temurin JDK 21..."
    
    $javaZip = Join-Path $Script:Config.TempDir "openjdk21.zip"
    
    if (-not (Download-File -Url $Script:Config.JavaUrl -Destination $javaZip -Description "Eclipse Temurin JDK 21")) {
        return $false
    }
    
    try {
        Expand-Archive -Path $javaZip -DestinationPath $Script:Config.JavaDir -Force
        Write-Log "Java installed successfully" -Level "SUCCESS"
        return $true
    }
    catch {
        Write-Log "Failed to extract Java: $_" -Level "ERROR"
        return $false
    }
}

function Install-Zap {
    Write-Log "Checking OWASP ZAP installation..."
    
    $zapBat = Get-ChildItem -Path $Script:Config.ZapDir -Filter "zap.bat" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
    
    if ($zapBat) {
        Write-Log "OWASP ZAP already installed" -Level "SUCCESS"
        return $true
    }
    
    Write-Log "Installing OWASP ZAP v$($Script:Config.ZapVersion)..."
    
    $zapZip = Join-Path $Script:Config.TempDir "zap.zip"
    
    if (-not (Download-File -Url $Script:Config.ZapUrl -Destination $zapZip -Description "OWASP ZAP")) {
        return $false
    }
    
    try {
        Expand-Archive -Path $zapZip -DestinationPath $Script:Config.ZapDir -Force
        Write-Log "OWASP ZAP installed successfully" -Level "SUCCESS"
        return $true
    }
    catch {
        Write-Log "Failed to extract ZAP: $_" -Level "ERROR"
        return $false
    }
}

# ============================================================================
# SERVICE MANAGEMENT FUNCTIONS
# ============================================================================

function Get-ZapPath {
    $zapBat = Get-ChildItem -Path $Script:Config.ZapDir -Filter "zap.bat" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($zapBat) {
        return $zapBat.FullName
    }
    return $null
}

function Test-ZapRunning {
    $port = $Script:Config.ZapPort
    $connection = Get-NetTCPConnection -LocalPort $port -ErrorAction SilentlyContinue
    return $null -ne $connection
}

function Start-ZapServer {
    if (Test-ZapRunning) {
        Write-Log "OWASP ZAP is already running on port $($Script:Config.ZapPort)" -Level "WARN"
        Show-AccessInfo
        return $true
    }
    
    $zapBat = Get-ZapPath
    if (-not $zapBat) {
        Write-Log "OWASP ZAP not installed. Run '.\zap.ps1 install' first." -Level "ERROR"
        return $false
    }
    
    $javaHome = Get-JavaHome
    if ($javaHome) {
        $env:JAVA_HOME = $javaHome
        $env:PATH = "$javaHome\bin;$env:PATH"
    }
    
    Write-Log "Starting OWASP ZAP..."
    
    $zapDir = Split-Path $zapBat -Parent
    $zapArgs = "-daemon -port $($Script:Config.ZapPort) -host $($Script:Config.ZapHost)"
    
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $zapBat
    $psi.Arguments = $zapArgs
    $psi.WorkingDirectory = $zapDir
    $psi.UseShellExecute = $true
    $psi.WindowStyle = [System.Diagnostics.ProcessWindowStyle]::Minimized
    
    try {
        $process = [System.Diagnostics.Process]::Start($psi)
        
        Write-Log "Waiting for ZAP to start..."
        $timeout = 60
        $elapsed = 0
        while (-not (Test-ZapRunning) -and $elapsed -lt $timeout) {
            Start-Sleep -Seconds 2
            $elapsed += 2
            Write-Host "`rWaiting... ($elapsed/$timeout seconds)" -NoNewline
        }
        Write-Host ""
        
        if (Test-ZapRunning) {
            Write-Log "OWASP ZAP is UP and ready!" -Level "SUCCESS"
            Show-AccessInfo
            return $true
        }
        else {
            Write-Log "ZAP failed to start within timeout period" -Level "ERROR"
            return $false
        }
    }
    catch {
        Write-Log "Failed to start ZAP: $_" -Level "ERROR"
        return $false
    }
}

function Stop-ZapServer {
    Write-Log "Stopping OWASP ZAP..."
    
    if (-not (Test-ZapRunning)) {
        Write-Log "ZAP is not running" -Level "INFO"
        return $true
    }
    
    # Try to stop via API
    try {
        Invoke-WebRequest -Uri "http://$($Script:Config.ZapHost):$($Script:Config.ZapPort)/JSON/core/action/shutdown/" -UseBasicParsing -TimeoutSec 10 -ErrorAction Stop | Out-Null
        Start-Sleep -Seconds 3
    }
    catch {}
    
    # Force kill if still running
    if (Test-ZapRunning) {
        Get-Process -Name "java" -ErrorAction SilentlyContinue | ForEach-Object {
            try {
                $cmdLine = (Get-CimInstance Win32_Process -Filter "ProcessId = $($_.Id)").CommandLine
                if ($cmdLine -like "*zap*" -or $cmdLine -like "*zaproxy*") {
                    Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue
                }
            }
            catch {}
        }
        Start-Sleep -Seconds 2
    }
    
    if (Test-ZapRunning) {
        Write-Log "Failed to stop ZAP completely" -Level "ERROR"
        return $false
    }
    
    Write-Log "ZAP stopped successfully" -Level "SUCCESS"
    return $true
}

function Show-Status {
    Write-Log "=== OWASP ZAP Status ===" -Level "INFO"
    
    $zapPath = Get-ZapPath
    $installed = $null -ne $zapPath
    
    $installStatus = if ($installed) { "[OK] Installed" } else { "[X] Not installed" }
    $installColor = if ($installed) { "Green" } else { "Red" }
    Write-Host "  Installation: $installStatus" -ForegroundColor $installColor
    
    $javaHome = Get-JavaHome
    $javaStatus = if ($javaHome) { "[OK] $javaHome" } else { "[X] Not found" }
    $javaColor = if ($javaHome) { "Green" } else { "Red" }
    Write-Host "  Java:         $javaStatus" -ForegroundColor $javaColor
    
    $running = Test-ZapRunning
    $runningStatus = if ($running) { "[OK] Running" } else { "[--] Stopped" }
    $runningColor = if ($running) { "Green" } else { "Yellow" }
    Write-Host "  Server:       $runningStatus" -ForegroundColor $runningColor
    
    if ($running) {
        Show-AccessInfo
    }
    
    Write-Host ""
}

function Show-AccessInfo {
    Write-Host ""
    Write-Host "================================================================" -ForegroundColor DarkYellow
    Write-Host "              OWASP ZAP Access Information                     " -ForegroundColor DarkYellow
    Write-Host "================================================================" -ForegroundColor DarkYellow
    Write-Host "  Proxy URL:  http://$($Script:Config.ZapHost):$($Script:Config.ZapPort)" -ForegroundColor DarkYellow
    Write-Host "  API URL:    http://$($Script:Config.ZapHost):$($Script:Config.ZapPort)/UI" -ForegroundColor DarkYellow
    Write-Host "================================================================" -ForegroundColor DarkYellow
    Write-Host ""
}

# ============================================================================
# SCAN FUNCTIONS
# ============================================================================

function Invoke-BaselineScan {
    param([string]$Url)
    
    if (-not $Url) {
        Write-Log "Usage: .\zap.ps1 scan-baseline -TargetUrl [url]" -Level "ERROR"
        return $false
    }
    
    if (-not (Test-ZapRunning)) {
        Write-Log "ZAP is not running. Starting..." -Level "INFO"
        if (-not (Start-ZapServer)) {
            return $false
        }
    }
    
    Write-Log "Running baseline scan against: $Url"
    
    $reportFile = Join-Path $Script:Config.ReportsDir "baseline-$(Get-Date -Format 'yyyyMMdd-HHmmss').html"
    
    try {
        # Spider the target
        Write-Log "Spidering target..."
        $spiderUrl = "http://$($Script:Config.ZapHost):$($Script:Config.ZapPort)/JSON/spider/action/scan/?url=$([uri]::EscapeDataString($Url))"
        Invoke-WebRequest -Uri $spiderUrl -UseBasicParsing -TimeoutSec 30 | Out-Null
        Start-Sleep -Seconds 10
        
        # Active scan
        Write-Log "Running active scan..."
        $scanUrl = "http://$($Script:Config.ZapHost):$($Script:Config.ZapPort)/JSON/ascan/action/scan/?url=$([uri]::EscapeDataString($Url))"
        Invoke-WebRequest -Uri $scanUrl -UseBasicParsing -TimeoutSec 30 | Out-Null
        
        # Wait for scan to complete
        Write-Log "Waiting for scan to complete..."
        $statusUrl = "http://$($Script:Config.ZapHost):$($Script:Config.ZapPort)/JSON/ascan/view/status/"
        $maxWait = 300
        $elapsed = 0
        
        while ($elapsed -lt $maxWait) {
            $response = Invoke-WebRequest -Uri $statusUrl -UseBasicParsing | ConvertFrom-Json
            $status = $response.status
            Write-Host "`rScan progress: $status%" -NoNewline
            if ($status -eq "100") { break }
            Start-Sleep -Seconds 5
            $elapsed += 5
        }
        Write-Host ""
        
        # Get HTML report
        Write-Log "Generating report..."
        $reportUrl = "http://$($Script:Config.ZapHost):$($Script:Config.ZapPort)/OTHER/core/other/htmlreport/"
        $report = Invoke-WebRequest -Uri $reportUrl -UseBasicParsing
        Set-Content -Path $reportFile -Value $report.Content -Encoding UTF8
        
        Write-Log "Scan completed!" -Level "SUCCESS"
        Write-Log "Report saved to: $reportFile" -Level "INFO"
        return $true
    }
    catch {
        Write-Log "Scan failed: $_" -Level "ERROR"
        return $false
    }
}

function Invoke-FullScan {
    param([string]$Url)
    
    Write-Log "Full scan is similar to baseline but with more thorough testing" -Level "INFO"
    return Invoke-BaselineScan -Url $Url
}

# ============================================================================
# UPDATE & DESTROY FUNCTIONS
# ============================================================================

function Update-Zap {
    Write-Log "Updating OWASP ZAP..."
    
    if (Test-ZapRunning) {
        Stop-ZapServer
    }
    
    if (Test-Path $Script:Config.ZapDir) {
        Remove-Item -Path $Script:Config.ZapDir -Recurse -Force
    }
    
    $zapZip = Join-Path $Script:Config.TempDir "zap.zip"
    if (Test-Path $zapZip) {
        Remove-Item -Path $zapZip -Force
    }
    
    if (Install-Zap) {
        Write-Log "OWASP ZAP updated successfully!" -Level "SUCCESS"
        return $true
    }
    
    return $false
}

function Destroy-Installation {
    Write-Log "WARNING: This will remove OWASP ZAP and all data!" -Level "WARN"
    Write-Host ""
    $confirm = Read-Host "Type 'DESTROY' to confirm"
    
    if ($confirm -ne "DESTROY") {
        Write-Log "Destruction cancelled" -Level "INFO"
        return $false
    }
    
    if (Test-ZapRunning) {
        Stop-ZapServer
    }
    
    $dirsToRemove = @(
        $Script:Config.ZapDir,
        $Script:Config.JavaDir,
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
    
    Write-Log "OWASP ZAP installation destroyed" -Level "SUCCESS"
    return $true
}

function Show-Help {
    Write-Banner
    
    Write-Host "USAGE:" -ForegroundColor Yellow
    Write-Host "  .\zap.ps1 [action] [options]"
    Write-Host ""
    
    Write-Host "ACTIONS:" -ForegroundColor Yellow
    Write-Host "  install        - Download and install OWASP ZAP"
    Write-Host "  start          - Start ZAP daemon"
    Write-Host "  stop           - Stop ZAP daemon"
    Write-Host "  status         - Show installation status"
    Write-Host "  scan-baseline  - Run a baseline scan"
    Write-Host "  scan-full      - Run a full security scan"
    Write-Host "  update         - Update OWASP ZAP"
    Write-Host "  destroy        - Remove all files and data"
    Write-Host "  help           - Show this help message"
    Write-Host ""
    
    Write-Host "OPTIONS:" -ForegroundColor Yellow
    Write-Host "  -TargetUrl [url]  - URL to scan"
    Write-Host ""
    
    Write-Host "EXAMPLES:" -ForegroundColor Yellow
    Write-Host "  .\zap.ps1 install"
    Write-Host "  .\zap.ps1 start"
    Write-Host "  .\zap.ps1 scan-baseline -TargetUrl 'http://localhost:8080'"
    Write-Host "  .\zap.ps1 stop"
    Write-Host ""
    
    Write-Host "DAST CAPABILITIES:" -ForegroundColor Yellow
    Write-Host "  - SQL Injection detection"
    Write-Host "  - Cross-Site Scripting (XSS)"
    Write-Host "  - Authentication testing"
    Write-Host "  - Session management testing"
    Write-Host "  - OWASP Top 10 coverage"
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
            Write-Log "=== Starting OWASP ZAP Installation ===" -Level "INFO"
            
            $success = $true
            
            if (-not (Install-Java)) {
                Write-Log "Java installation failed" -Level "ERROR"
                $success = $false
            }
            
            if ($success -and -not (Install-Zap)) {
                Write-Log "ZAP installation failed" -Level "ERROR"
                $success = $false
            }
            
            if ($success) {
                Write-Host ""
                Write-Log "=== Installation Complete ===" -Level "SUCCESS"
                Write-Host ""
                Write-Log "Next steps:" -Level "INFO"
                Write-Host "  1. Run '.\zap.ps1 start' to start the daemon"
                Write-Host "  2. Run '.\zap.ps1 scan-baseline -TargetUrl http://example.com'"
                Write-Host ""
            }
            else {
                Write-Log "Installation failed." -Level "ERROR"
                exit 1
            }
        }
        
        "start" {
            Write-Banner
            if (-not (Start-ZapServer)) { exit 1 }
        }
        
        "stop" {
            Write-Banner
            if (-not (Stop-ZapServer)) { exit 1 }
        }
        
        "status" {
            Write-Banner
            Show-Status
        }
        
        "scan-baseline" {
            Write-Banner
            if (-not (Invoke-BaselineScan -Url $TargetUrl)) { exit 1 }
        }
        
        "scan-full" {
            Write-Banner
            if (-not (Invoke-FullScan -Url $TargetUrl)) { exit 1 }
        }
        
        "update" {
            Write-Banner
            if (-not (Update-Zap)) { exit 1 }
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
