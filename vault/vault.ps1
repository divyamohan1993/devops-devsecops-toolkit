<#
.SYNOPSIS
    HashiCorp Vault Secrets Management Script
    
.DESCRIPTION
    Idempotent script to install, configure, and run HashiCorp Vault for
    secrets management, encryption as a service, and identity-based access.
    
.PARAMETER Action
    The action to perform: install, start, stop, status, destroy, init, unseal
    
.EXAMPLE
    .\vault.ps1 install
    .\vault.ps1 start
    .\vault.ps1 init
    .\vault.ps1 unseal
    .\vault.ps1 stop
    .\vault.ps1 destroy
    
.NOTES
    Author: DevSecOps Team
    Version: 1.0.0
    Requires: Windows 64-bit, PowerShell 5.1+
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [ValidateSet("install", "start", "stop", "status", "destroy", "init", "unseal", "update", "logs", "help")]
    [string]$Action
)

# ============================================================================
# CONFIGURATION
# ============================================================================

$Script:Config = @{
    BaseDir      = $PSScriptRoot
    DataDir      = Join-Path $PSScriptRoot "data"
    LogsDir      = Join-Path $PSScriptRoot "logs"
    TempDir      = Join-Path $PSScriptRoot "temp"
    VaultDir     = Join-Path $PSScriptRoot "vault-bin"
    ConfigDir    = Join-Path $PSScriptRoot "config"
    
    # Version
    VaultVersion = "1.18.3"
    
    # Download URL
    VaultUrl     = "https://releases.hashicorp.com/vault/1.18.3/vault_1.18.3_windows_amd64.zip"
    
    # Vault Settings
    VaultPort    = 8200
    VaultHost    = "127.0.0.1"
    
    # Files
    InitKeysFile = Join-Path $PSScriptRoot "data\.vault-init-keys"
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
    
    $logFile = Join-Path $Script:Config.LogsDir "vault-manager.log"
    if (Test-Path (Split-Path $logFile -Parent)) {
        Add-Content -Path $logFile -Value $logMessage -ErrorAction SilentlyContinue
    }
}

function Write-Banner {
    $banner = @"

================================================================================
                                                                              
   HASHICORP VAULT - Secrets Management & Encryption                         
   Secure, Store, and Tightly Control Access                                  
                                                                              
================================================================================

"@
    Write-Host $banner -ForegroundColor DarkGreen
}

function Initialize-Directories {
    $dirs = @(
        $Script:Config.DataDir,
        $Script:Config.LogsDir,
        $Script:Config.TempDir,
        $Script:Config.VaultDir,
        $Script:Config.ConfigDir,
        (Join-Path $Script:Config.DataDir "vault")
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

function Install-Vault {
    Write-Log "Checking Vault installation..."
    
    $vaultExe = Join-Path $Script:Config.VaultDir "vault.exe"
    
    if (Test-Path $vaultExe) {
        Write-Log "Vault already installed" -Level "SUCCESS"
        return $true
    }
    
    Write-Log "Installing Vault v$($Script:Config.VaultVersion)..."
    
    $vaultZip = Join-Path $Script:Config.TempDir "vault.zip"
    
    if (-not (Download-File -Url $Script:Config.VaultUrl -Destination $vaultZip -Description "HashiCorp Vault")) {
        return $false
    }
    
    try {
        Expand-Archive -Path $vaultZip -DestinationPath $Script:Config.VaultDir -Force
        
        # Create configuration file
        $configFile = Join-Path $Script:Config.ConfigDir "vault.hcl"
        $dataPath = (Join-Path $Script:Config.DataDir "vault") -replace '\\', '/'
        
        $vaultConfig = @"
storage "file" {
  path = "$dataPath"
}

listener "tcp" {
  address     = "$($Script:Config.VaultHost):$($Script:Config.VaultPort)"
  tls_disable = 1
}

api_addr = "http://$($Script:Config.VaultHost):$($Script:Config.VaultPort)"
ui = true
"@
        Set-Content -Path $configFile -Value $vaultConfig -Encoding UTF8
        
        Write-Log "Vault installed successfully" -Level "SUCCESS"
        return $true
    }
    catch {
        Write-Log "Failed to extract Vault: $_" -Level "ERROR"
        return $false
    }
}

# ============================================================================
# SERVICE MANAGEMENT FUNCTIONS
# ============================================================================

function Get-VaultPath {
    $vaultExe = Join-Path $Script:Config.VaultDir "vault.exe"
    if (Test-Path $vaultExe) {
        return $vaultExe
    }
    return $null
}

function Test-VaultRunning {
    $connection = Get-NetTCPConnection -LocalPort $Script:Config.VaultPort -ErrorAction SilentlyContinue
    return $null -ne $connection
}

function Start-VaultServer {
    if (Test-VaultRunning) {
        Write-Log "Vault is already running on port $($Script:Config.VaultPort)" -Level "WARN"
        Show-AccessInfo
        return $true
    }
    
    $vaultExe = Get-VaultPath
    if (-not $vaultExe) {
        Write-Log "Vault not installed. Run '.\vault.ps1 install' first." -Level "ERROR"
        return $false
    }
    
    $configFile = Join-Path $Script:Config.ConfigDir "vault.hcl"
    if (-not (Test-Path $configFile)) {
        Write-Log "Vault configuration not found" -Level "ERROR"
        return $false
    }
    
    Write-Log "Starting Vault server..."
    
    $env:VAULT_ADDR = "http://$($Script:Config.VaultHost):$($Script:Config.VaultPort)"
    
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $vaultExe
    $psi.Arguments = "server -config=`"$configFile`""
    $psi.WorkingDirectory = $Script:Config.VaultDir
    $psi.UseShellExecute = $true
    $psi.WindowStyle = [System.Diagnostics.ProcessWindowStyle]::Minimized
    
    try {
        [System.Diagnostics.Process]::Start($psi) | Out-Null
        
        Write-Log "Waiting for Vault to start..."
        $timeout = 30
        $elapsed = 0
        while (-not (Test-VaultRunning) -and $elapsed -lt $timeout) {
            Start-Sleep -Seconds 2
            $elapsed += 2
        }
        
        if (Test-VaultRunning) {
            Write-Log "Vault is UP and ready!" -Level "SUCCESS"
            Show-AccessInfo
            
            if (-not (Test-Path $Script:Config.InitKeysFile)) {
                Write-Log "Vault is not initialized. Run '.\vault.ps1 init' to initialize." -Level "WARN"
            }
            else {
                Write-Log "Vault may be sealed. Run '.\vault.ps1 unseal' to unseal." -Level "INFO"
            }
            
            return $true
        }
        else {
            Write-Log "Vault failed to start within timeout period" -Level "ERROR"
            return $false
        }
    }
    catch {
        Write-Log "Failed to start Vault: $_" -Level "ERROR"
        return $false
    }
}

function Stop-VaultServer {
    Write-Log "Stopping Vault server..."
    
    if (-not (Test-VaultRunning)) {
        Write-Log "Vault is not running" -Level "INFO"
        return $true
    }
    
    Get-Process -Name "vault" -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    
    Start-Sleep -Seconds 2
    
    if (Test-VaultRunning) {
        Write-Log "Failed to stop Vault completely" -Level "ERROR"
        return $false
    }
    
    Write-Log "Vault stopped successfully" -Level "SUCCESS"
    return $true
}

function Initialize-Vault {
    if (-not (Test-VaultRunning)) {
        Write-Log "Vault is not running. Start it first with '.\vault.ps1 start'" -Level "ERROR"
        return $false
    }
    
    if (Test-Path $Script:Config.InitKeysFile) {
        Write-Log "Vault is already initialized. Keys are stored in: $($Script:Config.InitKeysFile)" -Level "WARN"
        return $true
    }
    
    $vaultExe = Get-VaultPath
    $env:VAULT_ADDR = "http://$($Script:Config.VaultHost):$($Script:Config.VaultPort)"
    
    Write-Log "Initializing Vault..."
    
    try {
        $initOutput = & $vaultExe operator init -key-shares=1 -key-threshold=1 -format=json 2>&1
        $initData = $initOutput | ConvertFrom-Json
        
        # Save keys securely
        $keysContent = @"
# VAULT INITIALIZATION KEYS - KEEP SECURE!
# Generated: $(Get-Date -Format "yyyy-MM-dd HH:mm:ss")
# WARNING: If you lose these keys, you will not be able to unseal Vault!

Unseal Key: $($initData.unseal_keys_b64[0])
Root Token: $($initData.root_token)
"@
        Set-Content -Path $Script:Config.InitKeysFile -Value $keysContent -Encoding UTF8
        
        Write-Host ""
        Write-Host "================================================================" -ForegroundColor Green
        Write-Host "             VAULT INITIALIZED SUCCESSFULLY                    " -ForegroundColor Green
        Write-Host "================================================================" -ForegroundColor Green
        Write-Host "  Unseal Key: $($initData.unseal_keys_b64[0])" -ForegroundColor Yellow
        Write-Host "  Root Token: $($initData.root_token)" -ForegroundColor Yellow
        Write-Host "================================================================" -ForegroundColor Green
        Write-Host "  Keys saved to: $($Script:Config.InitKeysFile)" -ForegroundColor Cyan
        Write-Host "  KEEP THESE KEYS SECURE!" -ForegroundColor Red
        Write-Host "================================================================" -ForegroundColor Green
        Write-Host ""
        
        Write-Log "Vault initialized. Now run '.\vault.ps1 unseal' to unseal." -Level "SUCCESS"
        return $true
    }
    catch {
        Write-Log "Failed to initialize Vault: $_" -Level "ERROR"
        return $false
    }
}

function Unseal-Vault {
    if (-not (Test-VaultRunning)) {
        Write-Log "Vault is not running. Start it first with '.\vault.ps1 start'" -Level "ERROR"
        return $false
    }
    
    if (-not (Test-Path $Script:Config.InitKeysFile)) {
        Write-Log "Vault is not initialized. Run '.\vault.ps1 init' first." -Level "ERROR"
        return $false
    }
    
    $vaultExe = Get-VaultPath
    $env:VAULT_ADDR = "http://$($Script:Config.VaultHost):$($Script:Config.VaultPort)"
    
    # Read unseal key from file
    $keysContent = Get-Content $Script:Config.InitKeysFile -Raw
    if ($keysContent -match "Unseal Key:\s*(\S+)") {
        $unsealKey = $matches[1]
    }
    else {
        Write-Log "Could not find unseal key in keys file" -Level "ERROR"
        return $false
    }
    
    Write-Log "Unsealing Vault..."
    
    try {
        $unsealOutput = & $vaultExe operator unseal $unsealKey 2>&1
        
        if ($unsealOutput -match "Sealed\s+false") {
            Write-Log "Vault unsealed successfully!" -Level "SUCCESS"
            
            # Also show root token for convenience
            if ($keysContent -match "Root Token:\s*(\S+)") {
                $rootToken = $matches[1]
                Write-Host ""
                Write-Host "  Root Token: $rootToken" -ForegroundColor Yellow
                Write-Host "  Set VAULT_TOKEN=$rootToken to authenticate" -ForegroundColor Cyan
                Write-Host ""
            }
            
            return $true
        }
        else {
            Write-Log "Vault unseal output: $unsealOutput" -Level "INFO"
            return $true
        }
    }
    catch {
        Write-Log "Failed to unseal Vault: $_" -Level "ERROR"
        return $false
    }
}

function Show-Status {
    Write-Log "=== Vault Status ===" -Level "INFO"
    
    $vaultPath = Get-VaultPath
    $installed = $null -ne $vaultPath
    
    $installStatus = if ($installed) { "[OK] Installed" } else { "[X] Not installed" }
    $installColor = if ($installed) { "Green" } else { "Red" }
    Write-Host "  Installation: $installStatus" -ForegroundColor $installColor
    
    if ($installed) {
        try {
            $version = & $vaultPath version 2>&1
            Write-Host "  Version:      $version" -ForegroundColor Cyan
        }
        catch {}
    }
    
    $running = Test-VaultRunning
    $runningStatus = if ($running) { "[OK] Running" } else { "[--] Stopped" }
    $runningColor = if ($running) { "Green" } else { "Yellow" }
    Write-Host "  Server:       $runningStatus" -ForegroundColor $runningColor
    
    $initialized = Test-Path $Script:Config.InitKeysFile
    $initStatus = if ($initialized) { "[OK] Initialized" } else { "[--] Not initialized" }
    $initColor = if ($initialized) { "Green" } else { "Yellow" }
    Write-Host "  Initialized:  $initStatus" -ForegroundColor $initColor
    
    if ($running) {
        # Check seal status
        $vaultExe = Get-VaultPath
        $env:VAULT_ADDR = "http://$($Script:Config.VaultHost):$($Script:Config.VaultPort)"
        try {
            $statusOutput = & $vaultExe status -format=json 2>&1 | ConvertFrom-Json
            $sealStatus = if ($statusOutput.sealed) { "[!] Sealed" } else { "[OK] Unsealed" }
            $sealColor = if ($statusOutput.sealed) { "Yellow" } else { "Green" }
            Write-Host "  Seal Status:  $sealStatus" -ForegroundColor $sealColor
        }
        catch {
            Write-Host "  Seal Status:  Unable to determine" -ForegroundColor Yellow
        }
        
        Show-AccessInfo
    }
    
    Write-Host ""
}

function Show-AccessInfo {
    Write-Host ""
    Write-Host "================================================================" -ForegroundColor DarkGreen
    Write-Host "               Vault Access Information                        " -ForegroundColor DarkGreen
    Write-Host "================================================================" -ForegroundColor DarkGreen
    Write-Host "  URL:       http://$($Script:Config.VaultHost):$($Script:Config.VaultPort)" -ForegroundColor DarkGreen
    Write-Host "  UI:        http://$($Script:Config.VaultHost):$($Script:Config.VaultPort)/ui" -ForegroundColor DarkGreen
    Write-Host "  VAULT_ADDR: http://$($Script:Config.VaultHost):$($Script:Config.VaultPort)" -ForegroundColor DarkGreen
    Write-Host "================================================================" -ForegroundColor DarkGreen
    Write-Host ""
}

function Show-Logs {
    $logFile = Join-Path $Script:Config.LogsDir "vault-manager.log"
    
    if (Test-Path $logFile) {
        Write-Host "`n--- vault-manager.log (last 30 lines) ---" -ForegroundColor Yellow
        Get-Content $logFile -Tail 30
    }
    else {
        Write-Log "No log files found." -Level "WARN"
    }
}

# ============================================================================
# UPDATE & DESTROY FUNCTIONS
# ============================================================================

function Update-Vault {
    Write-Log "Updating Vault..."
    
    if (Test-VaultRunning) {
        Stop-VaultServer
    }
    
    if (Test-Path $Script:Config.VaultDir) {
        Remove-Item -Path $Script:Config.VaultDir -Recurse -Force
    }
    
    $vaultZip = Join-Path $Script:Config.TempDir "vault.zip"
    if (Test-Path $vaultZip) {
        Remove-Item -Path $vaultZip -Force
    }
    
    if (Install-Vault) {
        Write-Log "Vault updated successfully!" -Level "SUCCESS"
        Write-Log "Note: Data is preserved. Restart and unseal Vault." -Level "INFO"
        return $true
    }
    
    return $false
}

function Destroy-Installation {
    Write-Log "WARNING: This will remove Vault and ALL SECRETS!" -Level "WARN"
    Write-Log "This is irreversible. All secrets will be lost." -Level "WARN"
    Write-Host ""
    $confirm = Read-Host "Type 'DESTROY' to confirm"
    
    if ($confirm -ne "DESTROY") {
        Write-Log "Destruction cancelled" -Level "INFO"
        return $false
    }
    
    if (Test-VaultRunning) {
        Stop-VaultServer
    }
    
    $dirsToRemove = @(
        $Script:Config.VaultDir,
        $Script:Config.DataDir,
        $Script:Config.LogsDir,
        $Script:Config.TempDir,
        $Script:Config.ConfigDir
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
    
    Write-Log "Vault installation destroyed" -Level "SUCCESS"
    return $true
}

function Show-Help {
    Write-Banner
    
    Write-Host "USAGE:" -ForegroundColor Yellow
    Write-Host "  .\vault.ps1 [action]"
    Write-Host ""
    
    Write-Host "ACTIONS:" -ForegroundColor Yellow
    Write-Host "  install   - Download and install HashiCorp Vault"
    Write-Host "  start     - Start the Vault server"
    Write-Host "  stop      - Stop the Vault server"
    Write-Host "  status    - Show installation and running status"
    Write-Host "  init      - Initialize Vault (creates unseal keys)"
    Write-Host "  unseal    - Unseal the Vault"
    Write-Host "  update    - Update Vault to latest version"
    Write-Host "  destroy   - Remove all files and secrets"
    Write-Host "  logs      - View management logs"
    Write-Host "  help      - Show this help message"
    Write-Host ""
    
    Write-Host "WORKFLOW:" -ForegroundColor Yellow
    Write-Host "  1. Install:  .\vault.ps1 install"
    Write-Host "  2. Start:    .\vault.ps1 start"
    Write-Host "  3. Init:     .\vault.ps1 init  (first time only)"
    Write-Host "  4. Unseal:   .\vault.ps1 unseal"
    Write-Host "  5. Access:   http://localhost:8200/ui"
    Write-Host ""
    
    Write-Host "CAPABILITIES:" -ForegroundColor Yellow
    Write-Host "  - Secure secrets storage"
    Write-Host "  - Dynamic secrets generation"
    Write-Host "  - Encryption as a service"
    Write-Host "  - Identity-based access control"
    Write-Host "  - Audit logging"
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
            Write-Log "=== Starting Vault Installation ===" -Level "INFO"
            
            if (Install-Vault) {
                Write-Host ""
                Write-Log "=== Installation Complete ===" -Level "SUCCESS"
                Write-Host ""
                Write-Log "Next steps:" -Level "INFO"
                Write-Host "  1. Run '.\vault.ps1 start' to start the server"
                Write-Host "  2. Run '.\vault.ps1 init' to initialize Vault"
                Write-Host "  3. Run '.\vault.ps1 unseal' to unseal Vault"
                Write-Host "  4. Access UI at http://localhost:8200/ui"
                Write-Host ""
            }
            else {
                Write-Log "Installation failed." -Level "ERROR"
                exit 1
            }
        }
        
        "start" {
            Write-Banner
            if (-not (Start-VaultServer)) { exit 1 }
        }
        
        "stop" {
            Write-Banner
            if (-not (Stop-VaultServer)) { exit 1 }
        }
        
        "status" {
            Write-Banner
            Show-Status
        }
        
        "init" {
            Write-Banner
            if (-not (Initialize-Vault)) { exit 1 }
        }
        
        "unseal" {
            Write-Banner
            if (-not (Unseal-Vault)) { exit 1 }
        }
        
        "update" {
            Write-Banner
            if (-not (Update-Vault)) { exit 1 }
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
