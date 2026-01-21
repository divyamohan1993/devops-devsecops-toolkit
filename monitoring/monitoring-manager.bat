@echo off
setlocal EnableDelayedExpansion

:: ============================================================================
:: Monitoring Stack Manager (Grafana + Prometheus) - Interactive Menu
:: ============================================================================

title Monitoring Stack Manager

if not exist "%~dp0monitoring.ps1" (
    echo ERROR: monitoring.ps1 not found in the current directory!
    pause
    exit /b 1
)

:MAIN_MENU
cls
echo.
echo  =============================================================================
echo.
echo      GRAFANA + PROMETHEUS - Observability ^& Monitoring Stack
echo.
echo  =============================================================================
echo.
echo   +---------------------------------------------------------------------------+
echo.
echo                             M A I N   M E N U
echo.
echo   +---------------------------------------------------------------------------+
echo.
echo      [1]  Install Stack       - Download Grafana and Prometheus
echo      [2]  Start Stack         - Launch both servers
echo      [3]  Stop Stack          - Shutdown both servers
echo      [4]  Check Status        - View installation and running status
echo.
echo   +---------------------------------------------------------------------------+
echo.
echo      [5]  Open Grafana        - Launch Grafana in browser (port 3000)
echo      [6]  Open Prometheus     - Launch Prometheus in browser (port 9090)
echo      [7]  View Logs           - Display management logs
echo.
echo   +---------------------------------------------------------------------------+
echo.
echo      [8]  Update Stack        - Download latest versions
echo      [9]  Destroy Installation- Remove all files and data (DANGER!)
echo.
echo   +---------------------------------------------------------------------------+
echo.
echo      [H]  Help                - Show detailed help information
echo      [Q]  Quit                - Exit this manager
echo.
echo   +---------------------------------------------------------------------------+
echo.

set /p "choice=  Enter your choice [1-9, H, Q]: "

if "%choice%"=="1" goto INSTALL
if "%choice%"=="2" goto START
if "%choice%"=="3" goto STOP
if "%choice%"=="4" goto STATUS
if "%choice%"=="5" goto OPEN_GRAFANA
if "%choice%"=="6" goto OPEN_PROMETHEUS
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
echo                    INSTALLING MONITORING STACK
echo  =============================================================================
echo.
echo   This will download and install:
echo     - Grafana (Visualization)
echo     - Prometheus (Metrics Collection)
echo.
echo   Total download size: approximately 300 MB
echo.
set /p "confirm=  Continue with installation? [Y/N]: "
if /i not "%confirm%"=="Y" goto MAIN_MENU

echo.
powershell -ExecutionPolicy Bypass -File "%~dp0monitoring.ps1" install
echo.
pause >nul
goto MAIN_MENU

:START
cls
echo.
echo  =============================================================================
echo                       STARTING MONITORING STACK
echo  =============================================================================
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0monitoring.ps1" start
echo.
pause >nul
goto MAIN_MENU

:STOP
cls
echo.
echo  =============================================================================
echo                       STOPPING MONITORING STACK
echo  =============================================================================
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0monitoring.ps1" stop
echo.
pause >nul
goto MAIN_MENU

:STATUS
cls
echo.
echo  =============================================================================
echo                       MONITORING STACK STATUS
echo  =============================================================================
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0monitoring.ps1" status
echo.
pause >nul
goto MAIN_MENU

:OPEN_GRAFANA
cls
echo.
echo  =============================================================================
echo                          OPENING GRAFANA
echo  =============================================================================
echo.
echo   Opening http://localhost:3000 in your default browser...
echo.
echo   Default credentials:
echo     Username: admin
echo     Password: admin
echo.
start "" "http://localhost:3000"
timeout /t 3 >nul
goto MAIN_MENU

:OPEN_PROMETHEUS
cls
echo.
echo  =============================================================================
echo                         OPENING PROMETHEUS
echo  =============================================================================
echo.
echo   Opening http://localhost:9090 in your default browser...
echo.
start "" "http://localhost:9090"
timeout /t 3 >nul
goto MAIN_MENU

:LOGS
cls
echo.
echo  =============================================================================
echo                         MONITORING LOGS
echo  =============================================================================
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0monitoring.ps1" logs
echo.
pause >nul
goto MAIN_MENU

:UPDATE
cls
echo.
echo  =============================================================================
echo                      UPDATE MONITORING STACK
echo  =============================================================================
echo.
echo   This will stop services and download the latest versions.
echo   Your data will be preserved.
echo.
set /p "confirm=  Continue with update? [Y/N]: "
if /i not "%confirm%"=="Y" goto MAIN_MENU

powershell -ExecutionPolicy Bypass -File "%~dp0monitoring.ps1" update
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
echo   This will PERMANENTLY DELETE Grafana, Prometheus and all metrics data!
echo.
set /p "confirm=  Are you sure? [Y/N]: "
if /i not "%confirm%"=="Y" goto MAIN_MENU

powershell -ExecutionPolicy Bypass -File "%~dp0monitoring.ps1" destroy
echo.
pause >nul
goto MAIN_MENU

:HELP
cls
echo.
echo  =============================================================================
echo                         MONITORING STACK HELP
echo  =============================================================================
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0monitoring.ps1" help
echo.
pause >nul
goto MAIN_MENU

:EXIT
cls
echo.
echo  =============================================================================
echo.
echo          Thank you for using the Monitoring Stack Manager!
echo.
echo                    Observe Everything. Miss Nothing.
echo.
echo  =============================================================================
echo.
timeout /t 2 >nul
exit /b 0
