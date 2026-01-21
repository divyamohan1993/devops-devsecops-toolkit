@echo off
setlocal EnableDelayedExpansion

:: ============================================================================
:: Trivy Security Scanner Manager - Interactive Menu
:: ============================================================================

title Trivy Security Scanner Manager

if not exist "%~dp0trivy.ps1" (
    echo ERROR: trivy.ps1 not found in the current directory!
    pause
    exit /b 1
)

:MAIN_MENU
cls
echo.
echo  =============================================================================
echo.
echo      TRIVY - Container ^& Filesystem Vulnerability Scanner
echo.
echo  =============================================================================
echo.
echo   +---------------------------------------------------------------------------+
echo.
echo                             M A I N   M E N U
echo.
echo   +---------------------------------------------------------------------------+
echo.
echo      [1]  Install Trivy        - Download and install Trivy scanner
echo      [2]  Scan Container Image - Analyze Docker/OCI images for vulnerabilities
echo      [3]  Scan Filesystem      - Analyze directories for vulnerabilities
echo      [4]  Check Status         - View installation status
echo.
echo   +---------------------------------------------------------------------------+
echo.
echo      [5]  Update Trivy         - Update scanner and vulnerability database
echo      [6]  View Reports         - Open reports directory
echo      [7]  Destroy Installation - Remove all files and data (DANGER!)
echo.
echo   +---------------------------------------------------------------------------+
echo.
echo      [H]  Help                 - Show detailed help information
echo      [Q]  Quit                 - Exit this manager
echo.
echo   +---------------------------------------------------------------------------+
echo.

set /p "choice=  Enter your choice [1-7, H, Q]: "

if "%choice%"=="1" goto INSTALL
if "%choice%"=="2" goto SCAN_IMAGE
if "%choice%"=="3" goto SCAN_FS
if "%choice%"=="4" goto STATUS
if "%choice%"=="5" goto UPDATE
if "%choice%"=="6" goto VIEW_REPORTS
if "%choice%"=="7" goto DESTROY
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
echo                           INSTALLING TRIVY
echo  =============================================================================
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0trivy.ps1" install
echo.
pause >nul
goto MAIN_MENU

:SCAN_IMAGE
cls
echo.
echo  =============================================================================
echo                      SCAN CONTAINER IMAGE
echo  =============================================================================
echo.
echo   Enter the image name to scan (e.g., nginx:latest, python:3.11)
echo.
set /p "imageName=  Image Name: "
if "%imageName%"=="" (
    echo   Image name cannot be empty!
    timeout /t 2 >nul
    goto SCAN_IMAGE
)
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0trivy.ps1" scan-image -Target "%imageName%"
echo.
pause >nul
goto MAIN_MENU

:SCAN_FS
cls
echo.
echo  =============================================================================
echo                      SCAN FILESYSTEM
echo  =============================================================================
echo.
echo   Enter the path to scan (e.g., C:\code\myapp)
echo.
set /p "fsPath=  Path: "
if "%fsPath%"=="" (
    echo   Path cannot be empty!
    timeout /t 2 >nul
    goto SCAN_FS
)
if not exist "%fsPath%" (
    echo   Path does not exist!
    timeout /t 2 >nul
    goto SCAN_FS
)
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0trivy.ps1" scan-fs -Target "%fsPath%"
echo.
pause >nul
goto MAIN_MENU

:STATUS
cls
echo.
echo  =============================================================================
echo                             TRIVY STATUS
echo  =============================================================================
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0trivy.ps1" status
echo.
pause >nul
goto MAIN_MENU

:UPDATE
cls
echo.
echo  =============================================================================
echo                           UPDATE TRIVY
echo  =============================================================================
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0trivy.ps1" update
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

:DESTROY
cls
echo.
echo  *****************************************************************************
echo  *                  WARNING: DESTROY INSTALLATION                            *
echo  *****************************************************************************
echo.
echo   This will PERMANENTLY DELETE Trivy and all cached data!
echo.
set /p "confirm=  Are you sure? [Y/N]: "
if /i not "%confirm%"=="Y" goto MAIN_MENU

powershell -ExecutionPolicy Bypass -File "%~dp0trivy.ps1" destroy
echo.
pause >nul
goto MAIN_MENU

:HELP
cls
echo.
echo  =============================================================================
echo                              TRIVY HELP
echo  =============================================================================
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0trivy.ps1" help
echo.
pause >nul
goto MAIN_MENU

:EXIT
cls
echo.
echo  =============================================================================
echo.
echo             Thank you for using Trivy Security Scanner!
echo.
echo                    Scan Early. Scan Often. Stay Secure.
echo.
echo  =============================================================================
echo.
timeout /t 2 >nul
exit /b 0
