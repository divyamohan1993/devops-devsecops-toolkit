<#
.SYNOPSIS
    Jenkins CI/CD Management Script
    
.DESCRIPTION
    Idempotent script to install, configure, run, update, and destroy Jenkins
    for CI/CD automation as part of DevOps initiative.
    
.PARAMETER Action
    The action to perform: install, start, stop, status, update, destroy
    
.EXAMPLE
    .\jenkins.ps1 install
    .\jenkins.ps1 start
    .\jenkins.ps1 stop
    .\jenkins.ps1 status
    .\jenkins.ps1 update
    .\jenkins.ps1 destroy
    
.NOTES
    Author: DevOps Team
    Version: 1.0.0
    Requires: Windows 64-bit, PowerShell 5.1+
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [ValidateSet("install", "start", "stop", "status", "update", "destroy", "logs", "help", "password")]
    [string]$Action
)

# ============================================================================
# CONFIGURATION
# ============================================================================

$Script:Config = @{
    # Paths - All installations are LOCAL to this folder
    BaseDir        = $PSScriptRoot
    DataDir        = Join-Path $PSScriptRoot "data"
    LogsDir        = Join-Path $PSScriptRoot "logs"
    TempDir        = Join-Path $PSScriptRoot "temp"
    JenkinsDir     = Join-Path $PSScriptRoot "jenkins-server"
    JavaDir        = Join-Path $PSScriptRoot "jdk"
    
    # Versions - Latest stable
    JenkinsVersion = "2.492"
    JavaVersion    = "21.0.9"
    TemurinVersion = "21.0.9+10"
    
    # Download URLs
    JenkinsUrl     = "https://get.jenkins.io/war-stable/2.492/jenkins.war"
    JavaUrl        = "https://github.com/adoptium/temurin21-binaries/releases/download/jdk-21.0.9%2B10/OpenJDK21U-jdk_x64_windows_hotspot_21.0.9_10.zip"
    
    # Jenkins Settings
    JenkinsPort    = 8080
    JenkinsHost    = "localhost"
    
    # Process
    PidFile        = Join-Path $PSScriptRoot "data\.jenkins.pid"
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
    
    $logFile = Join-Path $Script:Config.LogsDir "jenkins-manager.log"
    if (Test-Path (Split-Path $logFile -Parent)) {
        Add-Content -Path $logFile -Value $logMessage -ErrorAction SilentlyContinue
    }
}

function Write-Banner {
    $banner = @"

================================================================================
                                                                              
   JENKINS CI/CD AUTOMATION SERVER                                           
   Build, Test, Deploy                                                        
                                                                              
================================================================================

"@
    Write-Host $banner -ForegroundColor Blue
}

function Initialize-Directories {
    $dirs = @(
        $Script:Config.DataDir,
        $Script:Config.LogsDir,
        $Script:Config.TempDir,
        $Script:Config.JenkinsDir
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

function Test-JavaVersion {
    $javaHome = Get-JavaHome
    if (-not $javaHome) { return $false }
    
    $javaExe = Join-Path $javaHome "bin\java.exe"
    if (-not (Test-Path $javaExe)) { return $false }
    
    try {
        $versionOutput = & $javaExe -version 2>&1
        $versionString = $versionOutput | Select-String -Pattern "version" | Select-Object -First 1
        if ($versionString -match '"(\d+)') {
            $majorVersion = [int]$matches[1]
            return $majorVersion -ge 17
        }
    }
    catch { return $false }
    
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
        Write-Log "Java 17+ already available at: $javaHome" -Level "SUCCESS"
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
    
    $javaHome = Get-JavaHome
    if ($javaHome) {
        $env:JAVA_HOME = $javaHome
        $env:PATH = "$javaHome\bin;$env:PATH"
        Write-Log "JAVA_HOME set to: $javaHome" -Level "SUCCESS"
    }
    
    return $true
}

function Install-Jenkins {
    Write-Log "Checking Jenkins installation..."
    
    $jenkinsWar = Join-Path $Script:Config.JenkinsDir "jenkins.war"
    
    if (Test-Path $jenkinsWar) {
        Write-Log "Jenkins already installed" -Level "SUCCESS"
        return $true
    }
    
    Write-Log "Installing Jenkins v$($Script:Config.JenkinsVersion)..."
    
    if (-not (Download-File -Url $Script:Config.JenkinsUrl -Destination $jenkinsWar -Description "Jenkins WAR")) {
        return $false
    }
    
    Write-Log "Jenkins installed successfully" -Level "SUCCESS"
    return $true
}

# ============================================================================
# SERVICE MANAGEMENT FUNCTIONS
# ============================================================================

function Test-JenkinsRunning {
    $port = $Script:Config.JenkinsPort
    $connection = Get-NetTCPConnection -LocalPort $port -ErrorAction SilentlyContinue
    
    if ($connection) { return $true }
    
    try {
        $response = Invoke-WebRequest -Uri "http://$($Script:Config.JenkinsHost):$port/login" -UseBasicParsing -TimeoutSec 5 -ErrorAction Stop
        return $true
    }
    catch { return $false }
}

function Wait-ForJenkins {
    param(
        [int]$TimeoutSeconds = 120,
        [int]$CheckIntervalSeconds = 5
    )
    
    Write-Log "Waiting for Jenkins to start (timeout: ${TimeoutSeconds}s)..."
    
    $elapsed = 0
    $spinChars = @('|', '/', '-', '\')
    $spinIndex = 0
    
    while ($elapsed -lt $TimeoutSeconds) {
        try {
            $response = Invoke-WebRequest -Uri "http://$($Script:Config.JenkinsHost):$($Script:Config.JenkinsPort)/login" -UseBasicParsing -TimeoutSec 5 -ErrorAction Stop
            Write-Host ""
            Write-Log "Jenkins is UP and ready!" -Level "SUCCESS"
            return $true
        }
        catch {
            Write-Host "`r$($spinChars[$spinIndex]) Waiting for Jenkins... ($elapsed/$TimeoutSeconds seconds)" -NoNewline
        }
        
        $spinIndex = ($spinIndex + 1) % 4
        Start-Sleep -Seconds $CheckIntervalSeconds
        $elapsed += $CheckIntervalSeconds
    }
    
    Write-Host ""
    Write-Log "Timeout waiting for Jenkins to start" -Level "ERROR"
    return $false
}

function Start-JenkinsServer {
    if (Test-JenkinsRunning) {
        Write-Log "Jenkins is already running on port $($Script:Config.JenkinsPort)" -Level "WARN"
        Show-AccessInfo
        return $true
    }
    
    $jenkinsWar = Join-Path $Script:Config.JenkinsDir "jenkins.war"
    
    if (-not (Test-Path $jenkinsWar)) {
        Write-Log "Jenkins not installed. Run '.\jenkins.ps1 install' first." -Level "ERROR"
        return $false
    }
    
    $javaHome = Get-JavaHome
    if (-not $javaHome) {
        Write-Log "Java not found. Run '.\jenkins.ps1 install' first." -Level "ERROR"
        return $false
    }
    
    $env:JAVA_HOME = $javaHome
    $env:PATH = "$javaHome\bin;$env:PATH"
    $env:JENKINS_HOME = $Script:Config.DataDir
    
    Write-Log "Starting Jenkins server..."
    
    $javaExe = Join-Path $javaHome "bin\java.exe"
    $jenkinsArgs = "-jar `"$jenkinsWar`" --httpPort=$($Script:Config.JenkinsPort)"
    
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $javaExe
    $psi.Arguments = $jenkinsArgs
    $psi.WorkingDirectory = $Script:Config.JenkinsDir
    $psi.UseShellExecute = $true
    $psi.WindowStyle = [System.Diagnostics.ProcessWindowStyle]::Minimized
    $psi.EnvironmentVariables["JENKINS_HOME"] = $Script:Config.DataDir
    
    try {
        $process = [System.Diagnostics.Process]::Start($psi)
        
        if (Wait-ForJenkins) {
            Show-AccessInfo
            return $true
        }
        else {
            Write-Log "Jenkins failed to start within timeout period" -Level "ERROR"
            return $false
        }
    }
    catch {
        Write-Log "Failed to start Jenkins: $_" -Level "ERROR"
        return $false
    }
}

function Stop-JenkinsServer {
    Write-Log "Stopping Jenkins server..."
    
    if (-not (Test-JenkinsRunning)) {
        Write-Log "Jenkins is not running" -Level "INFO"
        return $true
    }
    
    # Kill Java processes related to Jenkins
    Get-Process -Name "java" -ErrorAction SilentlyContinue | ForEach-Object {
        try {
            $cmdLine = (Get-CimInstance Win32_Process -Filter "ProcessId = $($_.Id)").CommandLine
            if ($cmdLine -like "*jenkins*") {
                Write-Log "Terminating process: $($_.Id)"
                Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue
            }
        }
        catch {}
    }
    
    Start-Sleep -Seconds 3
    
    if (Test-JenkinsRunning) {
        Write-Log "Failed to stop Jenkins completely" -Level "ERROR"
        return $false
    }
    
    Write-Log "Jenkins stopped successfully" -Level "SUCCESS"
    return $true
}

function Show-Status {
    Write-Log "=== Jenkins Status ===" -Level "INFO"
    
    $installed = Test-Path (Join-Path $Script:Config.JenkinsDir "jenkins.war")
    $installStatus = if ($installed) { "[OK] Installed" } else { "[X] Not installed" }
    $installColor = if ($installed) { "Green" } else { "Red" }
    Write-Host "  Installation: $installStatus" -ForegroundColor $installColor
    
    $javaHome = Get-JavaHome
    $javaOk = Test-JavaVersion
    $javaStatus = if ($javaOk) { "[OK] $javaHome" } else { "[X] Not found" }
    $javaColor = if ($javaOk) { "Green" } else { "Red" }
    Write-Host "  Java 17+:     $javaStatus" -ForegroundColor $javaColor
    
    $running = Test-JenkinsRunning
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
    Write-Host "================================================================" -ForegroundColor Blue
    Write-Host "                Jenkins Access Information                      " -ForegroundColor Blue
    Write-Host "================================================================" -ForegroundColor Blue
    Write-Host "  URL:      http://$($Script:Config.JenkinsHost):$($Script:Config.JenkinsPort)" -ForegroundColor Blue
    Write-Host "  Initial Password: Run '.\jenkins.ps1 password' to retrieve" -ForegroundColor Blue
    Write-Host "================================================================" -ForegroundColor Blue
    Write-Host ""
}

function Show-InitialPassword {
    $passwordFile = Join-Path $Script:Config.DataDir "secrets\initialAdminPassword"
    
    if (Test-Path $passwordFile) {
        $password = Get-Content $passwordFile -Raw
        Write-Host ""
        Write-Host "================================================================" -ForegroundColor Green
        Write-Host "         Jenkins Initial Admin Password                        " -ForegroundColor Green
        Write-Host "================================================================" -ForegroundColor Green
        Write-Host "  Password: $password" -ForegroundColor Yellow
        Write-Host "================================================================" -ForegroundColor Green
        Write-Host ""
    }
    else {
        Write-Log "Initial password file not found. Start Jenkins first." -Level "WARN"
    }
}

function Show-Logs {
    $logFile = Join-Path $Script:Config.LogsDir "jenkins-manager.log"
    
    if (Test-Path $logFile) {
        Write-Host "`n--- jenkins-manager.log (last 30 lines) ---" -ForegroundColor Yellow
        Get-Content $logFile -Tail 30
    }
    else {
        Write-Log "No log files found." -Level "WARN"
    }
}

function Update-Jenkins {
    Write-Log "Checking for Jenkins updates..."
    
    if (Test-JenkinsRunning) {
        Write-Log "Stopping Jenkins for update..."
        Stop-JenkinsServer
    }
    
    $jenkinsWar = Join-Path $Script:Config.JenkinsDir "jenkins.war"
    $backupWar = Join-Path $Script:Config.TempDir "jenkins.war.backup"
    
    if (Test-Path $jenkinsWar) {
        Copy-Item -Path $jenkinsWar -Destination $backupWar -Force
        Remove-Item -Path $jenkinsWar -Force
        Write-Log "Backed up current Jenkins WAR"
    }
    
    if (Install-Jenkins) {
        Write-Log "Jenkins updated successfully!" -Level "SUCCESS"
        return $true
    }
    else {
        if (Test-Path $backupWar) {
            Move-Item -Path $backupWar -Destination $jenkinsWar -Force
            Write-Log "Restored backup due to update failure" -Level "WARN"
        }
        return $false
    }
}

function Destroy-Installation {
    Write-Log "WARNING: This will remove Jenkins and all associated data!" -Level "WARN"
    Write-Host ""
    $confirm = Read-Host "Type 'DESTROY' to confirm"
    
    if ($confirm -ne "DESTROY") {
        Write-Log "Destruction cancelled" -Level "INFO"
        return $false
    }
    
    if (Test-JenkinsRunning) {
        Stop-JenkinsServer
    }
    
    $dirsToRemove = @(
        $Script:Config.JenkinsDir,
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
    
    Write-Log "Jenkins installation destroyed" -Level "SUCCESS"
    return $true
}

function Show-Help {
    Write-Banner
    
    Write-Host "USAGE:" -ForegroundColor Yellow
    Write-Host "  .\jenkins.ps1 [action]"
    Write-Host ""
    
    Write-Host "ACTIONS:" -ForegroundColor Yellow
    Write-Host "  install   - Download and install Jenkins and Java"
    Write-Host "  start     - Start the Jenkins server"
    Write-Host "  stop      - Stop the Jenkins server"
    Write-Host "  status    - Show installation and running status"
    Write-Host "  password  - Show initial admin password"
    Write-Host "  update    - Update Jenkins to the latest version"
    Write-Host "  destroy   - Remove all Jenkins files and data"
    Write-Host "  logs      - View Jenkins logs"
    Write-Host "  help      - Show this help message"
    Write-Host ""
    
    Write-Host "FILES CREATED (gitignored):" -ForegroundColor Yellow
    Write-Host "  ./data/          - Jenkins home directory (jobs, plugins, etc.)"
    Write-Host "  ./logs/          - Management script logs"
    Write-Host "  ./temp/          - Downloaded archives"
    Write-Host "  ./jenkins-server/- Jenkins WAR file"
    Write-Host "  ./jdk/           - Eclipse Temurin JDK"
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
            Write-Log "=== Starting Jenkins Installation ===" -Level "INFO"
            
            $success = $true
            
            if (-not (Install-Java)) {
                Write-Log "Java installation failed" -Level "ERROR"
                $success = $false
            }
            
            if ($success -and -not (Install-Jenkins)) {
                Write-Log "Jenkins installation failed" -Level "ERROR"
                $success = $false
            }
            
            if ($success) {
                Write-Host ""
                Write-Log "=== Installation Complete ===" -Level "SUCCESS"
                Write-Host ""
                Write-Log "Next steps:" -Level "INFO"
                Write-Host "  1. Run '.\jenkins.ps1 start' to start the server"
                Write-Host "  2. Run '.\jenkins.ps1 password' to get the initial admin password"
                Write-Host "  3. Access Jenkins at http://localhost:8080"
                Write-Host "  4. Complete the setup wizard"
                Write-Host ""
            }
            else {
                Write-Log "Installation failed." -Level "ERROR"
                exit 1
            }
        }
        
        "start" {
            Write-Banner
            if (-not (Start-JenkinsServer)) { exit 1 }
        }
        
        "stop" {
            Write-Banner
            if (-not (Stop-JenkinsServer)) { exit 1 }
        }
        
        "status" {
            Write-Banner
            Show-Status
        }
        
        "password" {
            Write-Banner
            Show-InitialPassword
        }
        
        "update" {
            Write-Banner
            if (-not (Update-Jenkins)) { exit 1 }
        }
        
        "destroy" {
            Write-Banner
            if (-not (Destroy-Installation)) { exit 1 }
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

Main
