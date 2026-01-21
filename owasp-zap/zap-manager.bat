@echo off
setlocal EnableDelayedExpansion

:: ============================================================================
:: OWASP ZAP Manager - Interactive Menu
:: ============================================================================

title OWASP ZAP Security Scanner Manager

if not exist "%~dp0zap.ps1" (
    echo ERROR: zap.ps1 not found in the current directory!
    pause
    exit /b 1
)

:MAIN_MENU
cls
echo.
echo  =============================================================================
echo.
echo      OWASP ZAP - Dynamic Application Security Testing (DAST)
echo.
echo  =============================================================================
echo.
echo   +---------------------------------------------------------------------------+
echo.
echo                             M A I N   M E N U
echo.
echo   +---------------------------------------------------------------------------+
echo.
echo      [1]  Install ZAP          - Download and install OWASP ZAP
echo      [2]  Start Daemon         - Launch ZAP in daemon mode
echo      [3]  Stop Daemon          - Shutdown ZAP daemon
echo      [4]  Check Status         - View installation and running status
echo.
echo   +---------------------------------------------------------------------------+
echo.
echo      [5]  Baseline Scan        - Quick security scan of a target URL
echo      [6]  Full Scan            - Comprehensive security scan
echo      [7]  View Reports         - Open reports directory
echo      [8]  Open ZAP GUI         - Launch ZAP with graphical interface
echo.
echo   +---------------------------------------------------------------------------+
echo.
echo      [9]  Update ZAP           - Download latest version
echo      [0]  Destroy Installation - Remove all files and data (DANGER!)
echo.
echo   +---------------------------------------------------------------------------+
echo.
echo      [H]  Help                 - Show detailed help information
echo      [Q]  Quit                 - Exit this manager
echo.
echo   +---------------------------------------------------------------------------+
echo.

set /p "choice=  Enter your choice [0-9, H, Q]: "

if "%choice%"=="1" goto INSTALL
if "%choice%"=="2" goto START
if "%choice%"=="3" goto STOP
if "%choice%"=="4" goto STATUS
if "%choice%"=="5" goto BASELINE_SCAN
if "%choice%"=="6" goto FULL_SCAN
if "%choice%"=="7" goto VIEW_REPORTS
if "%choice%"=="8" goto OPEN_GUI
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
echo                           INSTALLING OWASP ZAP
echo  =============================================================================
echo.
echo   This will download and install:
echo     - Eclipse Temurin JDK 21 (if not present)
echo     - OWASP ZAP v2.16.0
echo.
echo   Total download size: approximately 400 MB
echo.
set /p "confirm=  Continue with installation? [Y/N]: "
if /i not "%confirm%"=="Y" goto MAIN_MENU

echo.
powershell -ExecutionPolicy Bypass -File "%~dp0zap.ps1" install
echo.
pause >nul
goto MAIN_MENU

:START
cls
echo.
echo  =============================================================================
echo                         STARTING ZAP DAEMON
echo  =============================================================================
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0zap.ps1" start
echo.
pause >nul
goto MAIN_MENU

:STOP
cls
echo.
echo  =============================================================================
echo                         STOPPING ZAP DAEMON
echo  =============================================================================
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0zap.ps1" stop
echo.
pause >nul
goto MAIN_MENU

:STATUS
cls
echo.
echo  =============================================================================
echo                             ZAP STATUS
echo  =============================================================================
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0zap.ps1" status
echo.
pause >nul
goto MAIN_MENU

:BASELINE_SCAN
cls
echo.
echo  =============================================================================
echo                      BASELINE SECURITY SCAN
echo  =============================================================================
echo.
echo   Enter the target URL to scan (e.g., http://localhost:8080)
echo.
set /p "targetUrl=  Target URL: "
if "%targetUrl%"=="" (
    echo   URL cannot be empty!
    timeout /t 2 >nul
    goto BASELINE_SCAN
)
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0zap.ps1" scan-baseline -TargetUrl "%targetUrl%"
echo.
pause >nul
goto MAIN_MENU

:FULL_SCAN
cls
echo.
echo  =============================================================================
echo                      FULL SECURITY SCAN
echo  =============================================================================
echo.
echo   Enter the target URL to scan (e.g., http://localhost:8080)
echo.
set /p "targetUrl=  Target URL: "
if "%targetUrl%"=="" (
    echo   URL cannot be empty!
    timeout /t 2 >nul
    goto FULL_SCAN
)
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0zap.ps1" scan-full -TargetUrl "%targetUrl%"
echo.
pause >nul
goto MAIN_MENU

:VIEW_REPORTS
cls
echo.
echo  =============================================================================
echo                           VIEWING REPORTS
echo  =============================================================================
echo.
if exist "%~dp0reports" (
    explorer "%~dp0reports"
) else (
    echo   No reports directory found. Run a scan first.
    pause >nul
)
goto MAIN_MENU

:OPEN_GUI
cls
echo.
echo  =============================================================================
echo                           OPENING ZAP GUI
echo  =============================================================================
echo.
set "zapBat="
for /r "%~dp0zap-server" %%f in (zap.bat) do set "zapBat=%%f"
if defined zapBat (
    start "" "%zapBat%"
    echo   ZAP GUI launched!
) else (
    echo   ZAP not installed. Please install first.
)
timeout /t 3 >nul
goto MAIN_MENU

:UPDATE
cls
echo.
echo  =============================================================================
echo                           UPDATE OWASP ZAP
echo  =============================================================================
echo.
set /p "confirm=  Continue with update? [Y/N]: "
if /i not "%confirm%"=="Y" goto MAIN_MENU

powershell -ExecutionPolicy Bypass -File "%~dp0zap.ps1" update
echo.
pause >nul
goto MAIN_MENU

:DESTROY
cls
echo.
echo  *****************************************************************************
echo  *                  WARNING: DESTROY INSTALLATION                            *
echo  *****************************************************************************
echo.
echo   This will PERMANENTLY DELETE OWASP ZAP and all scan data!
echo.
set /p "confirm=  Are you sure? [Y/N]: "
if /i not "%confirm%"=="Y" goto MAIN_MENU

powershell -ExecutionPolicy Bypass -File "%~dp0zap.ps1" destroy
echo.
pause >nul
goto MAIN_MENU

:HELP
cls
echo.
echo  =============================================================================
echo                              OWASP ZAP HELP
echo  =============================================================================
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0zap.ps1" help
echo.
pause >nul
goto MAIN_MENU

:EXIT
cls
echo.
echo  =============================================================================
echo.
echo             Thank you for using OWASP ZAP Security Scanner!
echo.
echo                    Find Vulnerabilities Before Attackers Do.
echo.
echo  =============================================================================
echo.
timeout /t 2 >nul
exit /b 0
