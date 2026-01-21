<#
.SYNOPSIS
    Grafana + Prometheus Monitoring Stack Management Script
    
.DESCRIPTION
    Idempotent script to install, configure, and run Grafana and Prometheus
    for metrics collection, visualization, and alerting.
    
.PARAMETER Action
    The action to perform: install, start, stop, status, destroy
    
.EXAMPLE
    .\monitoring.ps1 install
    .\monitoring.ps1 start
    .\monitoring.ps1 stop
    .\monitoring.ps1 destroy
    
.NOTES
    Author: DevOps Team
    Version: 1.0.0
    Requires: Windows 64-bit, PowerShell 5.1+
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [ValidateSet("install", "start", "stop", "status", "destroy", "update", "logs", "help")]
    [string]$Action
)

# ============================================================================
# CONFIGURATION
# ============================================================================

$Script:Config = @{
    BaseDir           = $PSScriptRoot
    DataDir           = Join-Path $PSScriptRoot "data"
    LogsDir           = Join-Path $PSScriptRoot "logs"
    TempDir           = Join-Path $PSScriptRoot "temp"
    GrafanaDir        = Join-Path $PSScriptRoot "grafana"
    PrometheusDir     = Join-Path $PSScriptRoot "prometheus"
    
    # Versions
    GrafanaVersion    = "11.4.0"
    PrometheusVersion = "2.55.1"
    
    # Download URLs
    GrafanaUrl        = "https://dl.grafana.com/oss/release/grafana-11.4.0.windows-amd64.zip"
    PrometheusUrl     = "https://github.com/prometheus/prometheus/releases/download/v2.55.1/prometheus-2.55.1.windows-amd64.zip"
    
    # Ports
    GrafanaPort       = 3000
    PrometheusPort    = 9090
    Host              = "localhost"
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
    
    $logFile = Join-Path $Script:Config.LogsDir "monitoring-manager.log"
    if (Test-Path (Split-Path $logFile -Parent)) {
        Add-Content -Path $logFile -Value $logMessage -ErrorAction SilentlyContinue
    }
}

function Write-Banner {
    $banner = @"

================================================================================
                                                                              
   GRAFANA + PROMETHEUS - Observability & Monitoring Stack                   
   Metrics, Visualization, and Alerting                                       
                                                                              
================================================================================

"@
    Write-Host $banner -ForegroundColor Magenta
}

function Initialize-Directories {
    $dirs = @(
        $Script:Config.DataDir,
        $Script:Config.LogsDir,
        $Script:Config.TempDir,
        $Script:Config.GrafanaDir,
        $Script:Config.PrometheusDir,
        (Join-Path $Script:Config.DataDir "grafana"),
        (Join-Path $Script:Config.DataDir "prometheus")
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

function Install-Grafana {
    Write-Log "Checking Grafana installation..."
    
    $grafanaExe = Get-ChildItem -Path $Script:Config.GrafanaDir -Filter "grafana-server.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
    
    if ($grafanaExe) {
        Write-Log "Grafana already installed" -Level "SUCCESS"
        return $true
    }
    
    Write-Log "Installing Grafana v$($Script:Config.GrafanaVersion)..."
    
    $grafanaZip = Join-Path $Script:Config.TempDir "grafana.zip"
    
    if (-not (Download-File -Url $Script:Config.GrafanaUrl -Destination $grafanaZip -Description "Grafana")) {
        return $false
    }
    
    try {
        Expand-Archive -Path $grafanaZip -DestinationPath $Script:Config.GrafanaDir -Force
        Write-Log "Grafana installed successfully" -Level "SUCCESS"
        return $true
    }
    catch {
        Write-Log "Failed to extract Grafana: $_" -Level "ERROR"
        return $false
    }
}

function Install-Prometheus {
    Write-Log "Checking Prometheus installation..."
    
    $prometheusExe = Get-ChildItem -Path $Script:Config.PrometheusDir -Filter "prometheus.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
    
    if ($prometheusExe) {
        Write-Log "Prometheus already installed" -Level "SUCCESS"
        return $true
    }
    
    Write-Log "Installing Prometheus v$($Script:Config.PrometheusVersion)..."
    
    $prometheusZip = Join-Path $Script:Config.TempDir "prometheus.zip"
    
    if (-not (Download-File -Url $Script:Config.PrometheusUrl -Destination $prometheusZip -Description "Prometheus")) {
        return $false
    }
    
    try {
        Expand-Archive -Path $prometheusZip -DestinationPath $Script:Config.PrometheusDir -Force
        
        # Create default configuration
        $prometheusConfig = Get-ChildItem -Path $Script:Config.PrometheusDir -Directory | Select-Object -First 1
        $configFile = Join-Path $prometheusConfig.FullName "prometheus.yml"
        
        if (-not (Test-Path $configFile)) {
            $defaultConfig = @"
global:
  scrape_interval: 15s
  evaluation_interval: 15s

alerting:
  alertmanagers:
    - static_configs:
        - targets: []

rule_files: []

scrape_configs:
  - job_name: 'prometheus'
    static_configs:
      - targets: ['localhost:$($Script:Config.PrometheusPort)']
  
  - job_name: 'node'
    static_configs:
      - targets: []
"@
            Set-Content -Path $configFile -Value $defaultConfig -Encoding UTF8
        }
        
        Write-Log "Prometheus installed successfully" -Level "SUCCESS"
        return $true
    }
    catch {
        Write-Log "Failed to extract Prometheus: $_" -Level "ERROR"
        return $false
    }
}

# ============================================================================
# SERVICE MANAGEMENT FUNCTIONS
# ============================================================================

function Get-GrafanaPath {
    $exe = Get-ChildItem -Path $Script:Config.GrafanaDir -Filter "grafana-server.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($exe) { return $exe.FullName }
    return $null
}

function Get-PrometheusPath {
    $exe = Get-ChildItem -Path $Script:Config.PrometheusDir -Filter "prometheus.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($exe) { return $exe.FullName }
    return $null
}

function Test-GrafanaRunning {
    $connection = Get-NetTCPConnection -LocalPort $Script:Config.GrafanaPort -ErrorAction SilentlyContinue
    return $null -ne $connection
}

function Test-PrometheusRunning {
    $connection = Get-NetTCPConnection -LocalPort $Script:Config.PrometheusPort -ErrorAction SilentlyContinue
    return $null -ne $connection
}

function Start-MonitoringStack {
    # Start Prometheus first
    if (-not (Test-PrometheusRunning)) {
        $prometheusExe = Get-PrometheusPath
        if ($prometheusExe) {
            $prometheusDir = Split-Path $prometheusExe -Parent
            $dataDir = Join-Path $Script:Config.DataDir "prometheus"
            
            Write-Log "Starting Prometheus..."
            
            $psi = New-Object System.Diagnostics.ProcessStartInfo
            $psi.FileName = $prometheusExe
            $psi.Arguments = "--config.file=prometheus.yml --storage.tsdb.path=`"$dataDir`" --web.listen-address=:$($Script:Config.PrometheusPort)"
            $psi.WorkingDirectory = $prometheusDir
            $psi.UseShellExecute = $true
            $psi.WindowStyle = [System.Diagnostics.ProcessWindowStyle]::Minimized
            
            try {
                [System.Diagnostics.Process]::Start($psi) | Out-Null
                Start-Sleep -Seconds 3
                
                if (Test-PrometheusRunning) {
                    Write-Log "Prometheus started" -Level "SUCCESS"
                }
                else {
                    Write-Log "Prometheus may not have started properly" -Level "WARN"
                }
            }
            catch {
                Write-Log "Failed to start Prometheus: $_" -Level "ERROR"
            }
        }
        else {
            Write-Log "Prometheus not installed" -Level "ERROR"
        }
    }
    else {
        Write-Log "Prometheus is already running" -Level "INFO"
    }
    
    # Start Grafana
    if (-not (Test-GrafanaRunning)) {
        $grafanaExe = Get-GrafanaPath
        if ($grafanaExe) {
            $grafanaDir = Split-Path $grafanaExe -Parent
            $dataDir = Join-Path $Script:Config.DataDir "grafana"
            
            Write-Log "Starting Grafana..."
            
            # Set homepath for Grafana
            $grafanaHome = Split-Path $grafanaDir -Parent
            
            $psi = New-Object System.Diagnostics.ProcessStartInfo
            $psi.FileName = $grafanaExe
            $psi.Arguments = "-homepath `"$grafanaHome`""
            $psi.WorkingDirectory = $grafanaDir
            $psi.UseShellExecute = $true
            $psi.WindowStyle = [System.Diagnostics.ProcessWindowStyle]::Minimized
            
            try {
                [System.Diagnostics.Process]::Start($psi) | Out-Null
                
                Write-Log "Waiting for Grafana to start..."
                $timeout = 30
                $elapsed = 0
                while (-not (Test-GrafanaRunning) -and $elapsed -lt $timeout) {
                    Start-Sleep -Seconds 2
                    $elapsed += 2
                }
                
                if (Test-GrafanaRunning) {
                    Write-Log "Grafana started" -Level "SUCCESS"
                }
                else {
                    Write-Log "Grafana may not have started properly" -Level "WARN"
                }
            }
            catch {
                Write-Log "Failed to start Grafana: $_" -Level "ERROR"
            }
        }
        else {
            Write-Log "Grafana not installed" -Level "ERROR"
        }
    }
    else {
        Write-Log "Grafana is already running" -Level "INFO"
    }
    
    if (Test-GrafanaRunning -and Test-PrometheusRunning) {
        Show-AccessInfo
        return $true
    }
    
    return $false
}

function Stop-MonitoringStack {
    Write-Log "Stopping monitoring stack..."
    
    # Stop Grafana
    Get-Process -Name "grafana-server" -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    
    # Stop Prometheus
    Get-Process -Name "prometheus" -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    
    Start-Sleep -Seconds 2
    
    if (-not (Test-GrafanaRunning) -and -not (Test-PrometheusRunning)) {
        Write-Log "Monitoring stack stopped" -Level "SUCCESS"
        return $true
    }
    
    Write-Log "Some services may still be running" -Level "WARN"
    return $true
}

function Show-Status {
    Write-Log "=== Monitoring Stack Status ===" -Level "INFO"
    
    # Prometheus
    $prometheusPath = Get-PrometheusPath
    $prometheusInstalled = $null -ne $prometheusPath
    $prometheusRunning = Test-PrometheusRunning
    
    $promInstallStatus = if ($prometheusInstalled) { "[OK] Installed" } else { "[X] Not installed" }
    $promInstallColor = if ($prometheusInstalled) { "Green" } else { "Red" }
    Write-Host "  Prometheus:   $promInstallStatus" -ForegroundColor $promInstallColor
    
    $promRunStatus = if ($prometheusRunning) { "[OK] Running on :$($Script:Config.PrometheusPort)" } else { "[--] Stopped" }
    $promRunColor = if ($prometheusRunning) { "Green" } else { "Yellow" }
    Write-Host "                $promRunStatus" -ForegroundColor $promRunColor
    
    # Grafana
    $grafanaPath = Get-GrafanaPath
    $grafanaInstalled = $null -ne $grafanaPath
    $grafanaRunning = Test-GrafanaRunning
    
    $grafInstallStatus = if ($grafanaInstalled) { "[OK] Installed" } else { "[X] Not installed" }
    $grafInstallColor = if ($grafanaInstalled) { "Green" } else { "Red" }
    Write-Host "  Grafana:      $grafInstallStatus" -ForegroundColor $grafInstallColor
    
    $grafRunStatus = if ($grafanaRunning) { "[OK] Running on :$($Script:Config.GrafanaPort)" } else { "[--] Stopped" }
    $grafRunColor = if ($grafanaRunning) { "Green" } else { "Yellow" }
    Write-Host "                $grafRunStatus" -ForegroundColor $grafRunColor
    
    if ($grafanaRunning -or $prometheusRunning) {
        Show-AccessInfo
    }
    
    Write-Host ""
}

function Show-AccessInfo {
    Write-Host ""
    Write-Host "================================================================" -ForegroundColor Magenta
    Write-Host "            Monitoring Stack Access Information                " -ForegroundColor Magenta
    Write-Host "================================================================" -ForegroundColor Magenta
    Write-Host "  Grafana:     http://$($Script:Config.Host):$($Script:Config.GrafanaPort)" -ForegroundColor Magenta
    Write-Host "               Default: admin / admin" -ForegroundColor Magenta
    Write-Host "  Prometheus:  http://$($Script:Config.Host):$($Script:Config.PrometheusPort)" -ForegroundColor Magenta
    Write-Host "================================================================" -ForegroundColor Magenta
    Write-Host ""
}

function Show-Logs {
    $logFile = Join-Path $Script:Config.LogsDir "monitoring-manager.log"
    
    if (Test-Path $logFile) {
        Write-Host "`n--- monitoring-manager.log (last 30 lines) ---" -ForegroundColor Yellow
        Get-Content $logFile -Tail 30
    }
    else {
        Write-Log "No log files found." -Level "WARN"
    }
}

# ============================================================================
# UPDATE & DESTROY FUNCTIONS
# ============================================================================

function Update-MonitoringStack {
    Write-Log "Updating monitoring stack..."
    
    Stop-MonitoringStack
    
    # Remove old installations
    if (Test-Path $Script:Config.GrafanaDir) {
        Remove-Item -Path $Script:Config.GrafanaDir -Recurse -Force
    }
    if (Test-Path $Script:Config.PrometheusDir) {
        Remove-Item -Path $Script:Config.PrometheusDir -Recurse -Force
    }
    
    # Remove temp files
    $grafanaZip = Join-Path $Script:Config.TempDir "grafana.zip"
    $prometheusZip = Join-Path $Script:Config.TempDir "prometheus.zip"
    if (Test-Path $grafanaZip) { Remove-Item $grafanaZip -Force }
    if (Test-Path $prometheusZip) { Remove-Item $prometheusZip -Force }
    
    # Reinstall
    $success = $true
    if (-not (Install-Grafana)) { $success = $false }
    if (-not (Install-Prometheus)) { $success = $false }
    
    if ($success) {
        Write-Log "Monitoring stack updated successfully!" -Level "SUCCESS"
    }
    
    return $success
}

function Destroy-Installation {
    Write-Log "WARNING: This will remove Grafana, Prometheus and all data!" -Level "WARN"
    Write-Host ""
    $confirm = Read-Host "Type 'DESTROY' to confirm"
    
    if ($confirm -ne "DESTROY") {
        Write-Log "Destruction cancelled" -Level "INFO"
        return $false
    }
    
    Stop-MonitoringStack
    
    $dirsToRemove = @(
        $Script:Config.GrafanaDir,
        $Script:Config.PrometheusDir,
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
    
    Write-Log "Monitoring stack destroyed" -Level "SUCCESS"
    return $true
}

function Show-Help {
    Write-Banner
    
    Write-Host "USAGE:" -ForegroundColor Yellow
    Write-Host "  .\monitoring.ps1 [action]"
    Write-Host ""
    
    Write-Host "ACTIONS:" -ForegroundColor Yellow
    Write-Host "  install   - Download and install Grafana + Prometheus"
    Write-Host "  start     - Start the monitoring stack"
    Write-Host "  stop      - Stop the monitoring stack"
    Write-Host "  status    - Show installation and running status"
    Write-Host "  update    - Update to latest versions"
    Write-Host "  destroy   - Remove all files and data"
    Write-Host "  logs      - View management logs"
    Write-Host "  help      - Show this help message"
    Write-Host ""
    
    Write-Host "DEFAULT PORTS:" -ForegroundColor Yellow
    Write-Host "  Grafana:    http://localhost:3000  (admin/admin)"
    Write-Host "  Prometheus: http://localhost:9090"
    Write-Host ""
    
    Write-Host "CAPABILITIES:" -ForegroundColor Yellow
    Write-Host "  - Real-time metrics visualization"
    Write-Host "  - Custom dashboards"
    Write-Host "  - Alerting and notifications"
    Write-Host "  - Multiple data source support"
    Write-Host "  - Query and explore metrics"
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
            Write-Log "=== Starting Monitoring Stack Installation ===" -Level "INFO"
            
            $success = $true
            
            if (-not (Install-Grafana)) {
                Write-Log "Grafana installation failed" -Level "ERROR"
                $success = $false
            }
            
            if (-not (Install-Prometheus)) {
                Write-Log "Prometheus installation failed" -Level "ERROR"
                $success = $false
            }
            
            if ($success) {
                Write-Host ""
                Write-Log "=== Installation Complete ===" -Level "SUCCESS"
                Write-Host ""
                Write-Log "Next steps:" -Level "INFO"
                Write-Host "  1. Run '.\monitoring.ps1 start' to start the stack"
                Write-Host "  2. Access Grafana at http://localhost:3000 (admin/admin)"
                Write-Host "  3. Access Prometheus at http://localhost:9090"
                Write-Host "  4. Add Prometheus as a data source in Grafana"
                Write-Host ""
            }
            else {
                Write-Log "Installation failed." -Level "ERROR"
                exit 1
            }
        }
        
        "start" {
            Write-Banner
            if (-not (Start-MonitoringStack)) { exit 1 }
        }
        
        "stop" {
            Write-Banner
            if (-not (Stop-MonitoringStack)) { exit 1 }
        }
        
        "status" {
            Write-Banner
            Show-Status
        }
        
        "update" {
            Write-Banner
            if (-not (Update-MonitoringStack)) { exit 1 }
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
