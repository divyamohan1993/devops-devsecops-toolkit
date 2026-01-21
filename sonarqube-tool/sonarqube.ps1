<#
.SYNOPSIS
    SonarQube DevSecOps Management Script
    
.DESCRIPTION
    Idempotent script to install, configure, run, update, and destroy SonarQube
    for code vulnerability scanning as part of DevSecOps initiative.
    
.PARAMETER Action
    The action to perform: install, start, stop, status, update, destroy, scan
    
.PARAMETER ProjectKey
    (For scan action) The unique key for the project being scanned
    
.PARAMETER ProjectPath
    (For scan action) The path to the source code to scan
    
.EXAMPLE
    .\sonarqube.ps1 install
    .\sonarqube.ps1 start
    .\sonarqube.ps1 stop
    .\sonarqube.ps1 status
    .\sonarqube.ps1 update
    .\sonarqube.ps1 destroy
    .\sonarqube.ps1 scan -ProjectKey "my-project" -ProjectPath "C:\code\myproject"
    
.NOTES
    Author: DevSecOps Team
    Version: 1.0.0
    Requires: Windows 64-bit, PowerShell 5.1+
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [ValidateSet("install", "start", "stop", "status", "update", "destroy", "scan", "logs", "help")]
    [string]$Action,
    
    [Parameter(Mandatory = $false)]
    [string]$ProjectKey,
    
    [Parameter(Mandatory = $false)]
    [string]$ProjectPath,
    
    [Parameter(Mandatory = $false)]
    [string]$Token
)

# ============================================================================
# CONFIGURATION
# ============================================================================

$Script:Config = @{
    # Paths - All installations are LOCAL to this folder
    BaseDir              = $PSScriptRoot
    DataDir              = Join-Path $PSScriptRoot "data"
    LogsDir              = Join-Path $PSScriptRoot "logs"
    TempDir              = Join-Path $PSScriptRoot "temp"
    SonarQubeDir         = Join-Path $PSScriptRoot "sonarqube-server"
    SonarScannerDir      = Join-Path $PSScriptRoot "sonar-scanner"
    JavaDir              = Join-Path $PSScriptRoot "jdk"
    
    # Versions - LATEST as of January 2026
    SonarQubeVersion     = "26.1.0.118079"
    SonarScannerVersion  = "6.2.1.4610"
    JavaVersion          = "21.0.9"
    TemurinVersion       = "21.0.9+10"
    
    # Download URLs - All files download to local folder
    SonarQubeUrl         = "https://binaries.sonarsource.com/Distribution/sonarqube/sonarqube-26.1.0.118079.zip"
    SonarScannerUrl      = "https://binaries.sonarsource.com/Distribution/sonar-scanner-cli/sonar-scanner-cli-6.2.1.4610-windows-x64.zip"
    JavaUrl              = "https://github.com/adoptium/temurin21-binaries/releases/download/jdk-21.0.9%2B10/OpenJDK21U-jdk_x64_windows_hotspot_21.0.9_10.zip"
    
    # SonarQube Settings
    SonarQubePort        = 9000
    SonarQubeHost        = "localhost"
    DefaultAdminUser     = "admin"
    DefaultAdminPassword = "admin"
    
    # Process
    PidFile              = Join-Path $PSScriptRoot "data\.sonarqube.pid"
    ConfigFile           = Join-Path $PSScriptRoot "config.json"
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
    
    # Also write to log file
    $logFile = Join-Path $Script:Config.LogsDir "sonarqube-manager.log"
    if (Test-Path (Split-Path $logFile -Parent)) {
        Add-Content -Path $logFile -Value $logMessage -ErrorAction SilentlyContinue
    }
}

function Write-Banner {
    $banner = @"

================================================================================
                                                                              
   SONARQUBE DEVSECOPS MANAGEMENT SCRIPT                                      
   Code Vulnerability Scanner                                                 
                                                                              
================================================================================

"@
    Write-Host $banner -ForegroundColor Magenta
}

function Initialize-Directories {
    $dirs = @(
        $Script:Config.DataDir,
        $Script:Config.LogsDir,
        $Script:Config.TempDir
    )
    
    foreach ($dir in $dirs) {
        if (-not (Test-Path $dir)) {
            New-Item -ItemType Directory -Path $dir -Force | Out-Null
            Write-Log "Created directory: $dir"
        }
    }
}

function Test-AdminPrivileges {
    $currentPrincipal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    return $currentPrincipal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Get-JavaHome {
    # Check if we have a local JDK installation
    $localJavaDir = $Script:Config.JavaDir
    if (Test-Path $localJavaDir) {
        $jdkFolder = Get-ChildItem -Path $localJavaDir -Directory | Where-Object { $_.Name -like "jdk*" } | Select-Object -First 1
        if ($jdkFolder) {
            return $jdkFolder.FullName
        }
    }
    
    # Check system JAVA_HOME
    if ($env:JAVA_HOME -and (Test-Path $env:JAVA_HOME)) {
        return $env:JAVA_HOME
    }
    
    return $null
}

function Test-JavaVersion {
    $javaHome = Get-JavaHome
    if (-not $javaHome) {
        return $false
    }
    
    $javaExe = Join-Path $javaHome "bin\java.exe"
    if (-not (Test-Path $javaExe)) {
        return $false
    }
    
    try {
        $versionOutput = & $javaExe -version 2>&1
        $versionString = $versionOutput | Select-String -Pattern "version" | Select-Object -First 1
        if ($versionString -match '"(\d+)') {
            $majorVersion = [int]$matches[1]
            return $majorVersion -ge 21
        }
    }
    catch {
        return $false
    }
    
    return $false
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
        
        # Use BITS for better download experience if available
        $tempFile = "$Destination.tmp"
        
        try {
            Start-BitsTransfer -Source $Url -Destination $tempFile -Description $Description -ErrorAction Stop
        }
        catch {
            # Fallback to Invoke-WebRequest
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

function Expand-ArchiveWithProgress {
    param(
        [string]$ArchivePath,
        [string]$DestinationPath,
        [string]$Description
    )
    
    Write-Log "Extracting $Description..."
    
    try {
        if (-not (Test-Path $DestinationPath)) {
            New-Item -ItemType Directory -Path $DestinationPath -Force | Out-Null
        }
        
        Expand-Archive -Path $ArchivePath -DestinationPath $DestinationPath -Force
        Write-Log "Extracted successfully to: $DestinationPath" -Level "SUCCESS"
        return $true
    }
    catch {
        Write-Log "Failed to extract: $_" -Level "ERROR"
        return $false
    }
}

# ============================================================================
# INSTALLATION FUNCTIONS
# ============================================================================

function Install-Java {
    Write-Log "Checking Java installation..."
    
    if (Test-JavaVersion) {
        $javaHome = Get-JavaHome
        Write-Log "Java 21+ already available at: $javaHome" -Level "SUCCESS"
        return $true
    }
    
    Write-Log "Installing Eclipse Temurin JDK 21..."
    
    $javaZip = Join-Path $Script:Config.TempDir "openjdk21.zip"
    
    if (-not (Download-File -Url $Script:Config.JavaUrl -Destination $javaZip -Description "Eclipse Temurin JDK 21")) {
        return $false
    }
    
    if (-not (Expand-ArchiveWithProgress -ArchivePath $javaZip -DestinationPath $Script:Config.JavaDir -Description "JDK")) {
        return $false
    }
    
    # Set environment variable for current session
    $javaHome = Get-JavaHome
    if ($javaHome) {
        $env:JAVA_HOME = $javaHome
        $env:PATH = "$javaHome\bin;$env:PATH"
        Write-Log "JAVA_HOME set to: $javaHome" -Level "SUCCESS"
    }
    
    return $true
}

function Install-SonarQube {
    Write-Log "Checking SonarQube installation..."
    
    $sonarQubeExecutable = Join-Path $Script:Config.SonarQubeDir "sonarqube-$($Script:Config.SonarQubeVersion)\bin\windows-x86-64\StartSonar.bat"
    
    if (Test-Path $sonarQubeExecutable) {
        Write-Log "SonarQube already installed" -Level "SUCCESS"
        return $true
    }
    
    Write-Log "Installing SonarQube Community Edition v$($Script:Config.SonarQubeVersion)..."
    
    $sonarQubeZip = Join-Path $Script:Config.TempDir "sonarqube.zip"
    
    if (-not (Download-File -Url $Script:Config.SonarQubeUrl -Destination $sonarQubeZip -Description "SonarQube")) {
        return $false
    }
    
    if (-not (Expand-ArchiveWithProgress -ArchivePath $sonarQubeZip -DestinationPath $Script:Config.SonarQubeDir -Description "SonarQube")) {
        return $false
    }
    
    # Configure SonarQube
    Configure-SonarQube
    
    return $true
}

function Install-SonarScanner {
    Write-Log "Checking SonarScanner installation..."
    
    $scannerDir = Get-ChildItem -Path $Script:Config.SonarScannerDir -Directory -ErrorAction SilentlyContinue | 
    Where-Object { $_.Name -like "sonar-scanner*" } | 
    Select-Object -First 1
    
    if ($scannerDir) {
        $scannerExe = Join-Path $scannerDir.FullName "bin\sonar-scanner.bat"
        if (Test-Path $scannerExe) {
            Write-Log "SonarScanner already installed" -Level "SUCCESS"
            return $true
        }
    }
    
    Write-Log "Installing SonarScanner CLI v$($Script:Config.SonarScannerVersion)..."
    
    $scannerZip = Join-Path $Script:Config.TempDir "sonar-scanner.zip"
    
    if (-not (Download-File -Url $Script:Config.SonarScannerUrl -Destination $scannerZip -Description "SonarScanner")) {
        return $false
    }
    
    if (-not (Expand-ArchiveWithProgress -ArchivePath $scannerZip -DestinationPath $Script:Config.SonarScannerDir -Description "SonarScanner")) {
        return $false
    }
    
    return $true
}

function Configure-SonarQube {
    Write-Log "Configuring SonarQube..."
    
    $sonarQubeHome = Join-Path $Script:Config.SonarQubeDir "sonarqube-$($Script:Config.SonarQubeVersion)"
    $propsFile = Join-Path $sonarQubeHome "conf\sonar.properties"
    
    if (-not (Test-Path $propsFile)) {
        Write-Log "Configuration file not found: $propsFile" -Level "ERROR"
        return $false
    }
    
    # Read current config
    $content = Get-Content $propsFile -Raw
    
    # Set custom data directory (outside SonarQube folder for persistence)
    $dataPath = ($Script:Config.DataDir -replace '\\', '/') + "/sonarqube"
    
    # Prepare configuration additions
    $customConfig = @"

# ============================================================================
# CUSTOM CONFIGURATION - Added by DevSecOps Management Script
# ============================================================================

# Web Server
sonar.web.host=0.0.0.0
sonar.web.port=$($Script:Config.SonarQubePort)

# Paths (use forward slashes)
sonar.path.data=$dataPath/data
sonar.path.temp=$dataPath/temp
sonar.path.logs=$dataPath/logs

# Embedded Elasticsearch
sonar.search.javaOpts=-Xmx512m -Xms512m -XX:MaxDirectMemorySize=256m

# Web JVM Options
sonar.web.javaOpts=-Xmx512m -Xms128m -XX:+HeapDumpOnOutOfMemoryError

# Compute Engine
sonar.ce.javaOpts=-Xmx512m -Xms128m -XX:+HeapDumpOnOutOfMemoryError

# Logging
sonar.log.level=INFO

"@
    
    # Check if custom config already exists
    if ($content -notmatch "CUSTOM CONFIGURATION - Added by DevSecOps") {
        Add-Content -Path $propsFile -Value $customConfig
        Write-Log "SonarQube configured successfully" -Level "SUCCESS"
    }
    else {
        Write-Log "SonarQube already configured" -Level "INFO"
    }
    
    # Create data directories
    $dataDirs = @(
        (Join-Path $Script:Config.DataDir "sonarqube\data"),
        (Join-Path $Script:Config.DataDir "sonarqube\temp"),
        (Join-Path $Script:Config.DataDir "sonarqube\logs")
    )
    
    foreach ($dir in $dataDirs) {
        if (-not (Test-Path $dir)) {
            New-Item -ItemType Directory -Path $dir -Force | Out-Null
        }
    }
    
    return $true
}

# ============================================================================
# SERVICE MANAGEMENT FUNCTIONS
# ============================================================================

function Get-SonarQubeProcess {
    $processes = Get-Process -Name "java" -ErrorAction SilentlyContinue | 
    Where-Object { $_.CommandLine -like "*sonarqube*" -or $_.Path -like "*sonarqube*" }
    
    if (-not $processes) {
        # Alternative check using wrapper process
        $processes = Get-Process -Name "wrapper*" -ErrorAction SilentlyContinue
    }
    
    return $processes
}

function Test-SonarQubeRunning {
    # Check if port is in use
    $port = $Script:Config.SonarQubePort
    $connection = Get-NetTCPConnection -LocalPort $port -ErrorAction SilentlyContinue
    
    if ($connection) {
        return $true
    }
    
    # Also check via HTTP
    try {
        $response = Invoke-WebRequest -Uri "http://$($Script:Config.SonarQubeHost):$port/api/system/status" -UseBasicParsing -TimeoutSec 5 -ErrorAction Stop
        return $true
    }
    catch {
        return $false
    }
}

function Wait-ForSonarQube {
    param(
        [int]$TimeoutSeconds = 180,
        [int]$CheckIntervalSeconds = 5
    )
    
    Write-Log "Waiting for SonarQube to start (timeout: ${TimeoutSeconds}s)..."
    
    $elapsed = 0
    $spinChars = @('|', '/', '-', '\')
    $spinIndex = 0
    
    while ($elapsed -lt $TimeoutSeconds) {
        try {
            $response = Invoke-WebRequest -Uri "http://$($Script:Config.SonarQubeHost):$($Script:Config.SonarQubePort)/api/system/status" -UseBasicParsing -TimeoutSec 5 -ErrorAction Stop
            $status = ($response.Content | ConvertFrom-Json).status
            
            if ($status -eq "UP") {
                Write-Host ""
                Write-Log "SonarQube is UP and ready!" -Level "SUCCESS"
                return $true
            }
            elseif ($status -eq "STARTING") {
                Write-Host "`r$($spinChars[$spinIndex]) SonarQube is starting... ($elapsed/$TimeoutSeconds seconds)" -NoNewline
            }
        }
        catch {
            Write-Host "`r$($spinChars[$spinIndex]) Waiting for SonarQube... ($elapsed/$TimeoutSeconds seconds)" -NoNewline
        }
        
        $spinIndex = ($spinIndex + 1) % 4
        Start-Sleep -Seconds $CheckIntervalSeconds
        $elapsed += $CheckIntervalSeconds
    }
    
    Write-Host ""
    Write-Log "Timeout waiting for SonarQube to start" -Level "ERROR"
    return $false
}

function Start-SonarQubeServer {
    if (Test-SonarQubeRunning) {
        Write-Log "SonarQube is already running on port $($Script:Config.SonarQubePort)" -Level "WARN"
        Show-AccessInfo
        return $true
    }
    
    # Verify installation
    $startScript = Join-Path $Script:Config.SonarQubeDir "sonarqube-$($Script:Config.SonarQubeVersion)\bin\windows-x86-64\StartSonar.bat"
    
    if (-not (Test-Path $startScript)) {
        Write-Log "SonarQube not installed. Run '.\sonarqube.ps1 install' first." -Level "ERROR"
        return $false
    }
    
    # Set Java environment
    $javaHome = Get-JavaHome
    if ($javaHome) {
        $env:JAVA_HOME = $javaHome
        $env:PATH = "$javaHome\bin;$env:PATH"
        Write-Log "Using Java from: $javaHome"
    }
    else {
        Write-Log "Java 21 not found. Run '.\sonarqube.ps1 install' first." -Level "ERROR"
        return $false
    }
    
    Write-Log "Starting SonarQube server..."
    
    # Start SonarQube in a new window
    $sonarQubeHome = Join-Path $Script:Config.SonarQubeDir "sonarqube-$($Script:Config.SonarQubeVersion)"
    
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = "cmd.exe"
    $psi.Arguments = "/c `"$startScript`""
    $psi.WorkingDirectory = $sonarQubeHome
    $psi.UseShellExecute = $true
    $psi.WindowStyle = [System.Diagnostics.ProcessWindowStyle]::Minimized
    
    $env:SONAR_JAVA_PATH = Join-Path $javaHome "bin\java.exe"
    
    try {
        $process = [System.Diagnostics.Process]::Start($psi)
        
        # Wait for SonarQube to be ready
        if (Wait-ForSonarQube) {
            Show-AccessInfo
            return $true
        }
        else {
            Write-Log "SonarQube failed to start within timeout period" -Level "ERROR"
            Write-Log "Check logs at: $(Join-Path $Script:Config.DataDir 'sonarqube\logs')" -Level "INFO"
            return $false
        }
    }
    catch {
        Write-Log "Failed to start SonarQube: $_" -Level "ERROR"
        return $false
    }
}

function Stop-SonarQubeServer {
    Write-Log "Stopping SonarQube server..."
    
    if (-not (Test-SonarQubeRunning)) {
        Write-Log "SonarQube is not running" -Level "INFO"
        return $true
    }
    
    # Try graceful shutdown first
    $stopScript = Join-Path $Script:Config.SonarQubeDir "sonarqube-$($Script:Config.SonarQubeVersion)\bin\windows-x86-64\SonarService.bat"
    
    if (Test-Path $stopScript) {
        try {
            & cmd.exe /c "$stopScript stop" 2>&1 | Out-Null
            Start-Sleep -Seconds 5
        }
        catch {
            Write-Log "Graceful shutdown failed, forcing..." -Level "WARN"
        }
    }
    
    # Force kill if still running
    if (Test-SonarQubeRunning) {
        # Kill Java processes related to SonarQube
        Get-Process -Name "java" -ErrorAction SilentlyContinue | ForEach-Object {
            try {
                $cmdLine = (Get-CimInstance Win32_Process -Filter "ProcessId = $($_.Id)").CommandLine
                if ($cmdLine -like "*sonarqube*" -or $cmdLine -like "*org.sonar*") {
                    Write-Log "Terminating process: $($_.Id)"
                    Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue
                }
            }
            catch {}
        }
        
        # Also try to kill wrapper processes
        Get-Process -Name "wrapper*" -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
        
        Start-Sleep -Seconds 3
    }
    
    if (Test-SonarQubeRunning) {
        Write-Log "Failed to stop SonarQube completely" -Level "ERROR"
        return $false
    }
    
    Write-Log "SonarQube stopped successfully" -Level "SUCCESS"
    return $true
}

function Show-Status {
    Write-Log "=== SonarQube Status ===" -Level "INFO"
    
    # Check installation
    $installed = Test-Path (Join-Path $Script:Config.SonarQubeDir "sonarqube-$($Script:Config.SonarQubeVersion)")
    $installStatus = if ($installed) { "[OK] Installed" } else { "[X] Not installed" }
    $installColor = if ($installed) { "Green" } else { "Red" }
    Write-Host "  Installation: $installStatus" -ForegroundColor $installColor
    
    # Check Java
    $javaHome = Get-JavaHome
    $javaOk = Test-JavaVersion
    $javaStatus = if ($javaOk) { "[OK] $javaHome" } else { "[X] Not found" }
    $javaColor = if ($javaOk) { "Green" } else { "Red" }
    Write-Host "  Java 21:      $javaStatus" -ForegroundColor $javaColor
    
    # Check Scanner
    $scannerInstalled = Test-Path $Script:Config.SonarScannerDir
    $scannerStatus = if ($scannerInstalled) { "[OK] Installed" } else { "[X] Not installed" }
    $scannerColor = if ($scannerInstalled) { "Green" } else { "Red" }
    Write-Host "  Scanner:      $scannerStatus" -ForegroundColor $scannerColor
    
    # Check running status
    $running = Test-SonarQubeRunning
    $runningStatus = if ($running) { "[OK] Running" } else { "[--] Stopped" }
    $runningColor = if ($running) { "Green" } else { "Yellow" }
    Write-Host "  Server:       $runningStatus" -ForegroundColor $runningColor
    
    if ($running) {
        Show-AccessInfo
        
        # Get system health
        try {
            $response = Invoke-WebRequest -Uri "http://$($Script:Config.SonarQubeHost):$($Script:Config.SonarQubePort)/api/system/health" -UseBasicParsing -TimeoutSec 5 -ErrorAction Stop
            $health = ($response.Content | ConvertFrom-Json).health
            $healthColor = if ($health -eq "GREEN") { "Green" } else { "Yellow" }
            Write-Host "  Health:       $health" -ForegroundColor $healthColor
        }
        catch {
            Write-Host "  Health:       Unable to retrieve" -ForegroundColor Yellow
        }
    }
    
    Write-Host ""
}

function Show-AccessInfo {
    Write-Host ""
    Write-Host "================================================================" -ForegroundColor Cyan
    Write-Host "                SonarQube Access Information                    " -ForegroundColor Cyan
    Write-Host "================================================================" -ForegroundColor Cyan
    Write-Host "  URL:      http://$($Script:Config.SonarQubeHost):$($Script:Config.SonarQubePort)" -ForegroundColor Cyan
    Write-Host "  Username: admin" -ForegroundColor Cyan
    Write-Host "  Password: admin (change on first login!)" -ForegroundColor Cyan
    Write-Host "================================================================" -ForegroundColor Cyan
    Write-Host ""
}

function Show-Logs {
    $logsPath = Join-Path $Script:Config.DataDir "sonarqube\logs"
    $webLog = Join-Path $logsPath "web.log"
    $ceLog = Join-Path $logsPath "ce.log"
    $esLog = Join-Path $logsPath "es.log"
    $sonarLog = Join-Path $logsPath "sonar.log"
    
    Write-Log "=== SonarQube Logs ===" -Level "INFO"
    
    if (Test-Path $sonarLog) {
        Write-Host "`n--- sonar.log (last 30 lines) ---" -ForegroundColor Yellow
        Get-Content $sonarLog -Tail 30
    }
    elseif (Test-Path $webLog) {
        Write-Host "`n--- web.log (last 30 lines) ---" -ForegroundColor Yellow
        Get-Content $webLog -Tail 30
    }
    else {
        Write-Log "No log files found. SonarQube may not have been started yet." -Level "WARN"
    }
}

# ============================================================================
# UPDATE FUNCTION
# ============================================================================

function Update-SonarQube {
    Write-Log "Checking for SonarQube updates..."
    
    # Stop if running
    if (Test-SonarQubeRunning) {
        Write-Log "Stopping SonarQube for update..."
        Stop-SonarQubeServer
    }
    
    # Backup current configuration
    $sonarQubeHome = Join-Path $Script:Config.SonarQubeDir "sonarqube-$($Script:Config.SonarQubeVersion)"
    $propsFile = Join-Path $sonarQubeHome "conf\sonar.properties"
    $backupFile = Join-Path $Script:Config.DataDir "sonar.properties.backup"
    
    if (Test-Path $propsFile) {
        Copy-Item -Path $propsFile -Destination $backupFile -Force
        Write-Log "Configuration backed up to: $backupFile"
    }
    
    # Remove old installation (keep data)
    if (Test-Path $Script:Config.SonarQubeDir) {
        Remove-Item -Path $Script:Config.SonarQubeDir -Recurse -Force
        Write-Log "Removed old SonarQube installation"
    }
    
    # Remove old temp files
    $sonarQubeZip = Join-Path $Script:Config.TempDir "sonarqube.zip"
    if (Test-Path $sonarQubeZip) {
        Remove-Item -Path $sonarQubeZip -Force
    }
    
    # Reinstall
    if (Install-SonarQube) {
        Write-Log "SonarQube updated successfully!" -Level "SUCCESS"
        
        # Restore custom configuration
        if (Test-Path $backupFile) {
            Write-Log "Note: Review backed up configuration at: $backupFile" -Level "INFO"
        }
        
        return $true
    }
    
    return $false
}

# ============================================================================
# DESTROY FUNCTION
# ============================================================================

function Destroy-Installation {
    Write-Log "WARNING: This will remove SonarQube and all associated data!" -Level "WARN"
    Write-Host ""
    $confirm = Read-Host "Type 'DESTROY' to confirm"
    
    if ($confirm -ne "DESTROY") {
        Write-Log "Destruction cancelled" -Level "INFO"
        return $false
    }
    
    # Stop if running
    if (Test-SonarQubeRunning) {
        Stop-SonarQubeServer
    }
    
    # Remove directories
    $dirsToRemove = @(
        $Script:Config.SonarQubeDir,
        $Script:Config.SonarScannerDir,
        $Script:Config.JavaDir,
        $Script:Config.DataDir,
        $Script:Config.LogsDir,
        $Script:Config.TempDir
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
    
    # Remove config file
    if (Test-Path $Script:Config.ConfigFile) {
        Remove-Item -Path $Script:Config.ConfigFile -Force
    }
    
    Write-Log "SonarQube installation destroyed" -Level "SUCCESS"
    Write-Log "The management script and documentation files remain." -Level "INFO"
    
    return $true
}

# ============================================================================
# SCAN FUNCTION
# ============================================================================

function Invoke-Scan {
    param(
        [string]$ProjectKey,
        [string]$ProjectPath,
        [string]$Token
    )
    
    if (-not $ProjectKey -or -not $ProjectPath) {
        Write-Log "Usage: .\sonarqube.ps1 scan -ProjectKey [key] -ProjectPath [path] -Token [token]" -Level "ERROR"
        return $false
    }
    
    if (-not (Test-Path $ProjectPath)) {
        Write-Log "Project path does not exist: $ProjectPath" -Level "ERROR"
        return $false
    }
    
    if (-not (Test-SonarQubeRunning)) {
        Write-Log "SonarQube is not running. Start it first with '.\sonarqube.ps1 start'" -Level "ERROR"
        return $false
    }
    
    # Find scanner executable
    $scannerDir = Get-ChildItem -Path $Script:Config.SonarScannerDir -Directory -ErrorAction SilentlyContinue | 
    Where-Object { $_.Name -like "sonar-scanner*" } | 
    Select-Object -First 1
    
    if (-not $scannerDir) {
        Write-Log "SonarScanner not found. Run '.\sonarqube.ps1 install' first." -Level "ERROR"
        return $false
    }
    
    $scannerExe = Join-Path $scannerDir.FullName "bin\sonar-scanner.bat"
    
    # Set Java environment
    $javaHome = Get-JavaHome
    if ($javaHome) {
        $env:JAVA_HOME = $javaHome
        $env:PATH = "$javaHome\bin;$env:PATH"
    }
    
    Write-Log "Starting code scan for project: $ProjectKey"
    Write-Log "Source path: $ProjectPath"
    
    # Dynamically build source list to avoid scanning hidden/system folders (like .agent) that cause crashes
    # Exclude items starting with '.' and common non-source folders
    $sourceItems = Get-ChildItem -Path $ProjectPath | 
    Where-Object { $_.Name -notmatch "^\." -and $_.Name -ne "venv" -and $_.Name -ne "node_modules" } |
    Select-Object -ExpandProperty Name
    
    $sonarSources = $sourceItems -join ","
    if (-not $sonarSources) { $sonarSources = "." }
    
    # Create local working directory to avoid AV interference in source folders
    $workDir = Join-Path $Script:Config.DataDir "scannerwork\$ProjectKey"
    if (-not (Test-Path $workDir)) { New-Item -ItemType Directory -Path $workDir -Force | Out-Null }

    # Run scanner
    $scanArgs = @(
        "-Dsonar.projectKey=$ProjectKey",
        "-Dsonar.sources=$sonarSources",
        "-Dsonar.working.directory=$workDir",
        "-Dsonar.host.url=http://$($Script:Config.SonarQubeHost):$($Script:Config.SonarQubePort)",
        "-Dsonar.java.binaries=.",
        "-Dsonar.exclusions=**/.agent/**,**/.git/**,**/node_modules/**,**/venv/**,**/.venv/**,**/__pycache__/**,**/dist/**,**/build/**"
    )
    
    if ($Token) {
        $scanArgs += "-Dsonar.token=$Token"
    }
    else {
        # Fallback to admin/admin (likely to fail on newer versions, but keep for legacy)
        Write-Log "No token provided. Attempting to use default admin/admin (deprecated)..." -Level "WARN"
        $scanArgs += "-Dsonar.login=admin"
        $scanArgs += "-Dsonar.password=admin"
    }
    
    Push-Location $ProjectPath
    try {
        & $scannerExe $scanArgs
        $exitCode = $LASTEXITCODE
        
        if ($exitCode -eq 0) {
            Write-Log "Scan completed successfully!" -Level "SUCCESS"
            Write-Log "View results at: http://$($Script:Config.SonarQubeHost):$($Script:Config.SonarQubePort)/dashboard?id=$ProjectKey" -Level "INFO"
            return $true
        }
        else {
            Write-Log "Scan failed with exit code: $exitCode" -Level "ERROR"
            return $false
        }
    }
    finally {
        Pop-Location
    }
}

# ============================================================================
# HELP FUNCTION
# ============================================================================

function Show-Help {
    Write-Banner
    
    Write-Host "USAGE:" -ForegroundColor Yellow
    Write-Host "  .\sonarqube.ps1 [action] [options]"
    Write-Host ""
    
    Write-Host "ACTIONS:" -ForegroundColor Yellow
    Write-Host "  install   - Download and install SonarQube, Java 21, and SonarScanner"
    Write-Host "  start     - Start the SonarQube server"
    Write-Host "  stop      - Stop the SonarQube server"
    Write-Host "  status    - Show installation and running status"
    Write-Host "  update    - Update SonarQube to the latest version"
    Write-Host "  destroy   - Remove all SonarQube files and data"
    Write-Host "  scan      - Run a code scan on a project"
    Write-Host "  logs      - View SonarQube server logs"
    Write-Host "  help      - Show this help message"
    Write-Host ""
    
    Write-Host "SCAN OPTIONS:" -ForegroundColor Yellow
    Write-Host "  -ProjectKey  [key]   - Unique identifier for the project"
    Write-Host "  -ProjectPath [path]  - Path to the source code directory"
    Write-Host ""
    
    Write-Host "EXAMPLES:" -ForegroundColor Yellow
    Write-Host "  .\sonarqube.ps1 install"
    Write-Host "  .\sonarqube.ps1 start"
    Write-Host "  .\sonarqube.ps1 scan -ProjectKey 'my-app' -ProjectPath 'C:\code\myapp'"
    Write-Host "  .\sonarqube.ps1 stop"
    Write-Host "  .\sonarqube.ps1 destroy"
    Write-Host ""
    
    Write-Host "REQUIREMENTS:" -ForegroundColor Yellow
    Write-Host "  - Windows 64-bit"
    Write-Host "  - PowerShell 5.1+"
    Write-Host "  - 4GB+ RAM recommended"
    Write-Host "  - Internet connection (for initial download)"
    Write-Host ""
    
    Write-Host "FILES CREATED (gitignored):" -ForegroundColor Yellow
    Write-Host "  ./data/          - SonarQube data and database"
    Write-Host "  ./logs/          - Management script logs"
    Write-Host "  ./temp/          - Downloaded archives"
    Write-Host "  ./sonarqube-server/ - SonarQube installation"
    Write-Host "  ./sonar-scanner/ - SonarScanner CLI"
    Write-Host "  ./jdk/           - Eclipse Temurin JDK 21"
    Write-Host ""
}

# ============================================================================
# MAIN ENTRY POINT
# ============================================================================

function Main {
    # Initialize
    Initialize-Directories
    
    switch ($Action.ToLower()) {
        "install" {
            Write-Banner
            Write-Log "=== Starting SonarQube Installation ===" -Level "INFO"
            
            $success = $true
            
            # Install Java
            if (-not (Install-Java)) {
                Write-Log "Java installation failed" -Level "ERROR"
                $success = $false
            }
            
            # Install SonarQube
            if ($success -and -not (Install-SonarQube)) {
                Write-Log "SonarQube installation failed" -Level "ERROR"
                $success = $false
            }
            
            # Install Scanner
            if ($success -and -not (Install-SonarScanner)) {
                Write-Log "SonarScanner installation failed" -Level "ERROR"
                $success = $false
            }
            
            if ($success) {
                Write-Host ""
                Write-Log "=== Installation Complete ===" -Level "SUCCESS"
                Write-Host ""
                Write-Log "Next steps:" -Level "INFO"
                Write-Host "  1. Run '.\sonarqube.ps1 start' to start the server"
                Write-Host "  2. Access SonarQube at http://localhost:9000"
                Write-Host "  3. Login with admin/admin and change the password"
                Write-Host "  4. Generate a token for scanning projects"
                Write-Host ""
            }
            else {
                Write-Log "Installation failed. Check the logs for details." -Level "ERROR"
                exit 1
            }
        }
        
        "start" {
            Write-Banner
            if (-not (Start-SonarQubeServer)) {
                exit 1
            }
        }
        
        "stop" {
            Write-Banner
            if (-not (Stop-SonarQubeServer)) {
                exit 1
            }
        }
        
        "status" {
            Write-Banner
            Show-Status
        }
        
        "update" {
            Write-Banner
            if (-not (Update-SonarQube)) {
                exit 1
            }
        }
        
        "destroy" {
            Write-Banner
            if (-not (Destroy-Installation)) {
                exit 1
            }
        }
        
        "scan" {
            Write-Banner
            if (-not (Invoke-Scan -ProjectKey $ProjectKey -ProjectPath $ProjectPath -Token $Token)) {
                exit 1
            }
        }
        
        "logs" {
            Show-Logs
        }
        
        "help" {
            Show-Help
        }
        
        default {
            Show-Help
        }
    }
}

# Run main
Main
