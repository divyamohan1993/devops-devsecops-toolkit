@echo off
setlocal EnableDelayedExpansion

:: ============================================================================
:: HashiCorp Vault Manager - Interactive Menu
:: ============================================================================

title HashiCorp Vault Secrets Manager

if not exist "%~dp0vault.ps1" (
    echo ERROR: vault.ps1 not found in the current directory!
    pause
    exit /b 1
)

:MAIN_MENU
cls
echo.
echo  =============================================================================
echo.
echo      HASHICORP VAULT - Secrets Management ^& Encryption
echo.
echo  =============================================================================
echo.
echo   +---------------------------------------------------------------------------+
echo.
echo                             M A I N   M E N U
echo.
echo   +---------------------------------------------------------------------------+
echo.
echo      [1]  Install Vault       - Download and install HashiCorp Vault
echo      [2]  Start Server        - Launch Vault server
echo      [3]  Stop Server         - Shutdown Vault server
echo      [4]  Check Status        - View installation and server status
echo.
echo   +---------------------------------------------------------------------------+
echo.
echo      [5]  Initialize Vault    - Create unseal keys (first time setup)
echo      [6]  Unseal Vault        - Unseal after restart
echo      [7]  Open Web UI         - Launch Vault UI in browser
echo      [8]  View Keys           - Display stored unseal keys
echo.
echo   +---------------------------------------------------------------------------+
echo.
echo      [9]  Update Vault        - Download latest version
echo      [0]  Destroy Installation- Remove all files and secrets (DANGER!)
echo.
echo   +---------------------------------------------------------------------------+
echo.
echo      [H]  Help                - Show detailed help information
echo      [Q]  Quit                - Exit this manager
echo.
echo   +---------------------------------------------------------------------------+
echo.

set /p "choice=  Enter your choice [0-9, H, Q]: "

if "%choice%"=="1" goto INSTALL
if "%choice%"=="2" goto START
if "%choice%"=="3" goto STOP
if "%choice%"=="4" goto STATUS
if "%choice%"=="5" goto INIT
if "%choice%"=="6" goto UNSEAL
if "%choice%"=="7" goto OPEN_UI
if "%choice%"=="8" goto VIEW_KEYS
if "%choice%"=="9" goto UPDATE
if "%choice%"=="0" goto DESTROY
if /i "%choice%"=="H" goto HELP
if /i "%choice%"=="Q" goto EXIT
if /i "%choice%"=="X" goto EXIT

echo.
echo   Invalid choice! Please try again.
timeout /t 2 >nul
goto MAIN_MENU

:INSTALL
cls
echo.
echo  =============================================================================
echo                        INSTALLING HASHICORP VAULT
echo  =============================================================================
echo.
echo   This will download and install HashiCorp Vault.
echo.
echo   Total download size: approximately 100 MB
echo.
set /p "confirm=  Continue with installation? [Y/N]: "
if /i not "%confirm%"=="Y" goto MAIN_MENU

echo.
powershell -ExecutionPolicy Bypass -File "%~dp0vault.ps1" install
echo.
pause >nul
goto MAIN_MENU

:START
cls
echo.
echo  =============================================================================
echo                         STARTING VAULT SERVER
echo  =============================================================================
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0vault.ps1" start
echo.
pause >nul
goto MAIN_MENU

:STOP
cls
echo.
echo  =============================================================================
echo                         STOPPING VAULT SERVER
echo  =============================================================================
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0vault.ps1" stop
echo.
pause >nul
goto MAIN_MENU

:STATUS
cls
echo.
echo  =============================================================================
echo                             VAULT STATUS
echo  =============================================================================
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0vault.ps1" status
echo.
pause >nul
goto MAIN_MENU

:INIT
cls
echo.
echo  =============================================================================
echo                         INITIALIZING VAULT
echo  =============================================================================
echo.
echo   This will create unseal keys and root token.
echo   IMPORTANT: Save these keys securely - they cannot be recovered!
echo.
set /p "confirm=  Continue with initialization? [Y/N]: "
if /i not "%confirm%"=="Y" goto MAIN_MENU

echo.
powershell -ExecutionPolicy Bypass -File "%~dp0vault.ps1" init
echo.
pause >nul
goto MAIN_MENU

:UNSEAL
cls
echo.
echo  =============================================================================
echo                          UNSEALING VAULT
echo  =============================================================================
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0vault.ps1" unseal
echo.
pause >nul
goto MAIN_MENU

:OPEN_UI
cls
echo.
echo  =============================================================================
echo                          OPENING VAULT UI
echo  =============================================================================
echo.
echo   Opening http://localhost:8200/ui in your default browser...
echo.
start "" "http://localhost:8200/ui"
echo   Browser launched!
echo.
timeout /t 3 >nul
goto MAIN_MENU

:VIEW_KEYS
cls
echo.
echo  =============================================================================
echo                          VAULT UNSEAL KEYS
echo  =============================================================================
echo.
if exist "%~dp0data\.vault-init-keys" (
    echo   WARNING: These are sensitive credentials - handle with care!
    echo.
    type "%~dp0data\.vault-init-keys"
) else (
    echo   Keys file not found. Vault may not be initialized.
    echo   Run [5] Initialize Vault first.
)
echo.
pause >nul
goto MAIN_MENU

:UPDATE
cls
echo.
echo  =============================================================================
echo                           UPDATE VAULT
echo  =============================================================================
echo.
echo   This will download the latest version.
echo   Your data will be preserved.
echo.
set /p "confirm=  Continue with update? [Y/N]: "
if /i not "%confirm%"=="Y" goto MAIN_MENU

powershell -ExecutionPolicy Bypass -File "%~dp0vault.ps1" update
echo.
pause >nul
goto MAIN_MENU

:DESTROY
cls
echo.
echo  *****************************************************************************
echo  *                                                                           *
echo  *                  WARNING: DESTROY VAULT INSTALLATION                      *
echo  *                                                                           *
echo  *****************************************************************************
echo.
echo   This will PERMANENTLY DELETE:
echo     - HashiCorp Vault installation
echo     - ALL stored secrets
echo     - Unseal keys and root token
echo     - All configuration
echo.
echo   THIS ACTION IS IRREVERSIBLE!
echo.
set /p "confirm=  Are you ABSOLUTELY sure? [Y/N]: "
if /i not "%confirm%"=="Y" goto MAIN_MENU

powershell -ExecutionPolicy Bypass -File "%~dp0vault.ps1" destroy
echo.
pause >nul
goto MAIN_MENU

:HELP
cls
echo.
echo  =============================================================================
echo                            VAULT HELP
echo  =============================================================================
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0vault.ps1" help
echo.
pause >nul
goto MAIN_MENU

:EXIT
cls
echo.
echo  =============================================================================
echo.
echo          Thank you for using HashiCorp Vault Manager!
echo.
echo                    Secure Your Secrets. Control Access.
echo.
echo  =============================================================================
echo.
timeout /t 2 >nul
exit /b 0
