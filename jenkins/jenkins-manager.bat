@echo off
setlocal EnableDelayedExpansion

:: ============================================================================
:: Jenkins CI/CD Manager - Interactive Menu
:: ============================================================================

title Jenkins CI/CD Manager

if not exist "%~dp0jenkins.ps1" (
    echo ERROR: jenkins.ps1 not found in the current directory!
    pause
    exit /b 1
)

:MAIN_MENU
cls
echo.
echo  =============================================================================
echo.
echo      JENKINS - CI/CD Automation Server
echo.
echo  =============================================================================
echo.
echo   +---------------------------------------------------------------------------+
echo.
echo                             M A I N   M E N U
echo.
echo   +---------------------------------------------------------------------------+
echo.
echo      [1]  Install Jenkins      - Download and configure all components
echo      [2]  Start Server         - Launch Jenkins server
echo      [3]  Stop Server          - Shutdown Jenkins server
echo      [4]  Check Status         - View installation and server status
echo.
echo   +---------------------------------------------------------------------------+
echo.
echo      [5]  Show Initial Password - Display admin password for first login
echo      [6]  Open Web Dashboard    - Launch Jenkins in browser
echo      [7]  View Logs             - Display server logs
echo.
echo   +---------------------------------------------------------------------------+
echo.
echo      [8]  Update Jenkins       - Download and install latest version
echo      [9]  Destroy Installation - Remove all files and data (DANGER!)
echo.
echo   +---------------------------------------------------------------------------+
echo.
echo      [H]  Help                 - Show detailed help information
echo      [Q]  Quit                 - Exit this manager
echo.
echo   +---------------------------------------------------------------------------+
echo.

set /p "choice=  Enter your choice [1-9, H, Q]: "

if "%choice%"=="1" goto INSTALL
if "%choice%"=="2" goto START
if "%choice%"=="3" goto STOP
if "%choice%"=="4" goto STATUS
if "%choice%"=="5" goto PASSWORD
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

:INSTALL
cls
echo.
echo  =============================================================================
echo                           INSTALLING JENKINS
echo  =============================================================================
echo.
echo   This will download and install:
echo     - Eclipse Temurin JDK 21 (if not present)
echo     - Jenkins LTS WAR file
echo.
echo   Total download size: approximately 500 MB
echo.
set /p "confirm=  Continue with installation? [Y/N]: "
if /i not "%confirm%"=="Y" goto MAIN_MENU

echo.
powershell -ExecutionPolicy Bypass -File "%~dp0jenkins.ps1" install
echo.
echo  =============================================================================
echo   Installation completed. Press any key to return to menu.
echo  =============================================================================
pause >nul
goto MAIN_MENU

:START
cls
echo.
echo  =============================================================================
echo                         STARTING JENKINS SERVER
echo  =============================================================================
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0jenkins.ps1" start
echo.
pause >nul
goto MAIN_MENU

:STOP
cls
echo.
echo  =============================================================================
echo                         STOPPING JENKINS SERVER
echo  =============================================================================
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0jenkins.ps1" stop
echo.
pause >nul
goto MAIN_MENU

:STATUS
cls
echo.
echo  =============================================================================
echo                             JENKINS STATUS
echo  =============================================================================
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0jenkins.ps1" status
echo.
pause >nul
goto MAIN_MENU

:PASSWORD
cls
echo.
echo  =============================================================================
echo                      JENKINS INITIAL ADMIN PASSWORD
echo  =============================================================================
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0jenkins.ps1" password
echo.
pause >nul
goto MAIN_MENU

:OPEN_BROWSER
cls
echo.
echo  =============================================================================
echo                       OPENING JENKINS DASHBOARD
echo  =============================================================================
echo.
start "" "http://localhost:8080"
echo   Browser launched!
echo.
timeout /t 3 >nul
goto MAIN_MENU

:LOGS
cls
echo.
echo  =============================================================================
echo                             JENKINS LOGS
echo  =============================================================================
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0jenkins.ps1" logs
echo.
pause >nul
goto MAIN_MENU

:UPDATE
cls
echo.
echo  =============================================================================
echo                           UPDATE JENKINS
echo  =============================================================================
echo.
set /p "confirm=  Continue with update? [Y/N]: "
if /i not "%confirm%"=="Y" goto MAIN_MENU

echo.
powershell -ExecutionPolicy Bypass -File "%~dp0jenkins.ps1" update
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
echo   This will PERMANENTLY DELETE Jenkins and all jobs/pipelines!
echo.
set /p "confirm=  Are you sure? [Y/N]: "
if /i not "%confirm%"=="Y" goto MAIN_MENU

powershell -ExecutionPolicy Bypass -File "%~dp0jenkins.ps1" destroy
echo.
pause >nul
goto MAIN_MENU

:HELP
cls
echo.
echo  =============================================================================
echo                              JENKINS HELP
echo  =============================================================================
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0jenkins.ps1" help
echo.
pause >nul
goto MAIN_MENU

:EXIT
cls
echo.
echo  =============================================================================
echo.
echo             Thank you for using Jenkins CI/CD Manager!
echo.
echo                   Build Fast. Deploy Often. Stay Agile.
echo.
echo  =============================================================================
echo.
timeout /t 2 >nul
exit /b 0
