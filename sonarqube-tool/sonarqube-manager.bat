@echo off
setlocal EnableDelayedExpansion

:: ============================================================================
:: SonarQube DevSecOps Manager - Interactive Menu
:: ============================================================================

title SonarQube DevSecOps Manager

:: Check if running from the correct directory
if not exist "%~dp0sonarqube.ps1" (
    echo ERROR: sonarqube.ps1 not found in the current directory!
    echo Please run this batch file from the SonarQube installation folder.
    pause
    exit /b 1
)

:MAIN_MENU
cls
echo.
echo  =============================================================================
echo.
echo      SONARQUBE - DevSecOps Code Vulnerability Scanner
echo.
echo  =============================================================================
echo.
echo   +---------------------------------------------------------------------------+
echo.
echo                             M A I N   M E N U
echo.
echo   +---------------------------------------------------------------------------+
echo.
echo      [1]  Install SonarQube      - Download and configure all components
echo      [2]  Start Server           - Launch SonarQube server
echo      [3]  Stop Server            - Shutdown SonarQube server
echo      [4]  Check Status           - View installation and server status
echo.
echo   +---------------------------------------------------------------------------+
echo.
echo      [5]  Scan Project           - Analyze code for vulnerabilities
echo      [6]  Open Web Dashboard     - Launch SonarQube in browser
echo      [7]  View Logs              - Display server logs
echo.
echo   +---------------------------------------------------------------------------+
echo.
echo      [8]  Update SonarQube       - Download and install latest version
echo      [9]  Destroy Installation   - Remove all files and data (DANGER!)
echo.
echo   +---------------------------------------------------------------------------+
echo.
echo      [H]  Help                   - Show detailed help information
echo      [Q]  Quit                   - Exit this manager
echo.
echo   +---------------------------------------------------------------------------+
echo.

set /p "choice=  Enter your choice [1-9, H, Q]: "

if "%choice%"=="1" goto INSTALL
if "%choice%"=="2" goto START
if "%choice%"=="3" goto STOP
if "%choice%"=="4" goto STATUS
if "%choice%"=="5" goto SCAN_MENU
if "%choice%"=="6" goto OPEN_BROWSER
if "%choice%"=="7" goto LOGS
if "%choice%"=="8" goto UPDATE
if "%choice%"=="9" goto DESTROY
if /i "%choice%"=="H" goto HELP
if /i "%choice%"=="Q" goto EXIT
if /i "%choice%"=="X" goto EXIT

echo.
echo   Invalid choice! Please try again.
timeout /t 2 >nul
goto MAIN_MENU

:: ============================================================================
:: INSTALL
:: ============================================================================
:INSTALL
cls
echo.
echo  =============================================================================
echo                           INSTALLING SONARQUBE
echo  =============================================================================
echo.
echo   This will download and install:
echo     - Eclipse Temurin JDK 17 (if not present)
echo     - SonarQube Community Edition
echo     - SonarScanner CLI
echo.
echo   Total download size: approximately 400 MB
echo   Estimated time: 2-5 minutes (depending on internet speed)
echo.
set /p "confirm=  Continue with installation? [Y/N]: "
if /i not "%confirm%"=="Y" goto MAIN_MENU

echo.
echo   Starting installation...
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0sonarqube.ps1" install
echo.
echo  =============================================================================
echo   Installation process completed. Press any key to return to menu.
echo  =============================================================================
pause >nul
goto MAIN_MENU

:: ============================================================================
:: START
:: ============================================================================
:START
cls
echo.
echo  =============================================================================
echo                         STARTING SONARQUBE SERVER
echo  =============================================================================
echo.
echo   Starting SonarQube server...
echo   This may take 1-3 minutes on first start.
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0sonarqube.ps1" start
echo.
echo  =============================================================================
echo   Press any key to return to menu.
echo  =============================================================================
pause >nul
goto MAIN_MENU

:: ============================================================================
:: STOP
:: ============================================================================
:STOP
cls
echo.
echo  =============================================================================
echo                         STOPPING SONARQUBE SERVER
echo  =============================================================================
echo.
echo   Stopping SonarQube server...
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0sonarqube.ps1" stop
echo.
echo  =============================================================================
echo   Press any key to return to menu.
echo  =============================================================================
pause >nul
goto MAIN_MENU

:: ============================================================================
:: STATUS
:: ============================================================================
:STATUS
cls
echo.
echo  =============================================================================
echo                             SONARQUBE STATUS
echo  =============================================================================
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0sonarqube.ps1" status
echo.
echo  =============================================================================
echo   Press any key to return to menu.
echo  =============================================================================
pause >nul
goto MAIN_MENU

:: ============================================================================
:: SCAN MENU
:: ============================================================================
:SCAN_MENU
cls
echo.
echo  =============================================================================
echo                     SCAN PROJECT FOR VULNERABILITIES
echo  =============================================================================
echo.
echo   Enter the project details to scan:
echo.
echo   Project Key: A unique identifier for your project (e.g., my-app)
echo   Project Path: Full path to the source code folder
echo.

set /p "projectKey=  Project Key: "
if "%projectKey%"=="" (
    echo   Project key cannot be empty!
    timeout /t 2 >nul
    goto SCAN_MENU
)

set /p "projectPath=  Project Path: "
if "%projectPath%"=="" (
    echo   Project path cannot be empty!
    timeout /t 2 >nul
    goto SCAN_MENU
)

if not exist "%projectPath%" (
    echo.
    echo   ERROR: The specified path does not exist!
    echo   Path: %projectPath%
    echo.
    pause
    goto SCAN_MENU
)

set "projectToken="
set /p "projectToken=  Project Token (Level blank for default): "

echo.
echo  =============================================================================
echo   Scanning project: %projectKey%
echo   Source path: %projectPath%
echo  =============================================================================
echo.
if "%projectToken%"=="" (
    powershell -ExecutionPolicy Bypass -File "%~dp0sonarqube.ps1" scan -ProjectKey "%projectKey%" -ProjectPath "%projectPath%"
) else (
    powershell -ExecutionPolicy Bypass -File "%~dp0sonarqube.ps1" scan -ProjectKey "%projectKey%" -ProjectPath "%projectPath%" -Token "%projectToken%"
)
echo.
echo  =============================================================================
echo   Scan completed. Press any key to return to menu.
echo  =============================================================================
pause >nul
goto MAIN_MENU

:: ============================================================================
:: OPEN BROWSER
:: ============================================================================
:OPEN_BROWSER
cls
echo.
echo  =============================================================================
echo                       OPENING SONARQUBE DASHBOARD
echo  =============================================================================
echo.
echo   Opening http://localhost:9000 in your default browser...
echo.
echo   Default credentials:
echo     Username: admin
echo     Password: admin (change on first login!)
echo.
start "" "http://localhost:9000"
echo   Browser launched!
echo.
timeout /t 3 >nul
goto MAIN_MENU

:: ============================================================================
:: LOGS
:: ============================================================================
:LOGS
cls
echo.
echo  =============================================================================
echo                             SONARQUBE LOGS
echo  =============================================================================
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0sonarqube.ps1" logs
echo.
echo  =============================================================================
echo   Press any key to return to menu.
echo  =============================================================================
pause >nul
goto MAIN_MENU

:: ============================================================================
:: UPDATE
:: ============================================================================
:UPDATE
cls
echo.
echo  =============================================================================
echo                           UPDATE SONARQUBE
echo  =============================================================================
echo.
echo   This will:
echo     1. Stop the current server (if running)
echo     2. Backup your configuration
echo     3. Download the latest version
echo     4. Preserve your scan history and data
echo.
echo   Note: The server will be unavailable during update.
echo.
set /p "confirm=  Continue with update? [Y/N]: "
if /i not "%confirm%"=="Y" goto MAIN_MENU

echo.
echo   Starting update...
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0sonarqube.ps1" update
echo.
echo  =============================================================================
echo   Update process completed. Press any key to return to menu.
echo  =============================================================================
pause >nul
goto MAIN_MENU

:: ============================================================================
:: DESTROY
:: ============================================================================
:DESTROY
cls
echo.
echo  *****************************************************************************
echo  *                                                                           *
echo  *                  WARNING: DESTROY INSTALLATION                            *
echo  *                                                                           *
echo  *****************************************************************************
echo.
echo   This will PERMANENTLY DELETE:
echo     - SonarQube server installation
echo     - SonarScanner CLI
echo     - Java Development Kit (local copy)
echo     - All scan history and data
echo     - All logs and temporary files
echo.
echo   THIS ACTION CANNOT BE UNDONE!
echo.
set /p "confirm=  Are you sure you want to destroy the installation? [Y/N]: "
if /i not "%confirm%"=="Y" goto MAIN_MENU

echo.
echo   Final confirmation required...
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0sonarqube.ps1" destroy
echo.
echo  =============================================================================
echo   Press any key to return to menu.
echo  =============================================================================
pause >nul
goto MAIN_MENU

:: ============================================================================
:: HELP
:: ============================================================================
:HELP
cls
echo.
echo  =============================================================================
echo                              SONARQUBE HELP
echo  =============================================================================
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0sonarqube.ps1" help
echo.
echo.
echo  =============================================================================
echo                          ADDITIONAL INFORMATION
echo  =============================================================================
echo.
echo   Getting Started:
echo     1. Run [1] Install to download all components
echo     2. Run [2] Start Server to launch SonarQube
echo     3. Run [6] Open Dashboard to access the web interface
echo     4. Login with admin/admin and change your password
echo     5. Generate a security token for scanning
echo     6. Run [5] Scan Project to analyze your code
echo.
echo   Security Scanning:
echo     - Detects OWASP Top 10 vulnerabilities
echo     - Identifies SQL Injection, XSS, and more
echo     - Supports 30+ programming languages
echo     - Provides detailed remediation guidance
echo.
echo   Support:
echo     - Documentation: https://docs.sonarsource.com/sonarqube/
echo     - Security Rules: https://rules.sonarsource.com/
echo.
echo  =============================================================================
echo   Press any key to return to menu.
echo  =============================================================================
pause >nul
goto MAIN_MENU

:: ============================================================================
:: EXIT
:: ============================================================================
:EXIT
cls
echo.
echo  =============================================================================
echo.
echo             Thank you for using SonarQube DevSecOps Manager!
echo.
echo                   Secure your code. Protect your users.
echo.
echo  =============================================================================
echo.
timeout /t 2 >nul
exit /b 0
