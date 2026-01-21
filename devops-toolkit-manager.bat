@echo off
setlocal EnableDelayedExpansion

:: ============================================================================
:: DevOps & DevSecOps Toolkit Manager - Main Menu
:: Enterprise-Grade Tools for Productivity and Security
:: Part of DMJ.one - Aatm Nirbhar Bharat
:: ============================================================================

title DevOps & DevSecOps Toolkit Manager

:MAIN_MENU
cls
echo.
echo  ===============================================================================
echo.
echo        DEVOPS ^& DEVSECOPS TOOLKIT - Enterprise Productivity Suite
echo             Part of DMJ.one - Aatm Nirbhar Bharat
echo.
echo  ===============================================================================
echo.
echo   +-----------------------------------------------------------------------------+
echo.
echo                            M A I N   M E N U
echo.
echo   +-----------------------------------------------------------------------------+
echo.
echo      [1]  SonarQube           - Static Code Analysis ^& Vulnerability Scanner
echo      [2]  Jenkins             - CI/CD Automation Server
echo      [3]  Trivy               - Container ^& Image Vulnerability Scanner
echo      [4]  OWASP ZAP           - Dynamic Application Security Testing (DAST)
echo      [5]  Grafana+Prometheus  - Metrics, Monitoring ^& Alerting
echo      [6]  HashiCorp Vault     - Secrets Management ^& Encryption
echo.
echo   +-----------------------------------------------------------------------------+
echo.
echo      [A]  Install All Tools   - Setup complete DevSecOps environment
echo      [S]  Status All          - Check status of all tools
echo      [D]  Destroy All         - Remove all tools and data (DANGER!)
echo.
echo   +-----------------------------------------------------------------------------+
echo.
echo      [H]  Help                - Show detailed help information
echo      [Q]  Quit                - Exit this manager
echo.
echo   +-----------------------------------------------------------------------------+
echo.

set /p "choice=  Enter your choice [1-6, A, S, D, H, Q]: "

if "%choice%"=="1" goto SONARQUBE
if "%choice%"=="2" goto JENKINS
if "%choice%"=="3" goto TRIVY
if "%choice%"=="4" goto ZAP
if "%choice%"=="5" goto GRAFANA
if "%choice%"=="6" goto VAULT
if /i "%choice%"=="A" goto INSTALL_ALL
if /i "%choice%"=="S" goto STATUS_ALL
if /i "%choice%"=="D" goto DESTROY_ALL
if /i "%choice%"=="H" goto HELP
if /i "%choice%"=="Q" goto EXIT
if /i "%choice%"=="X" goto EXIT

echo.
echo   Invalid choice! Please try again.
timeout /t 2 >nul
goto MAIN_MENU

:: ============================================================================
:: SONARQUBE
:: ============================================================================
:SONARQUBE
if exist "%~dp0sonarqube\sonarqube-manager.bat" (
    call "%~dp0sonarqube\sonarqube-manager.bat"
) else (
    echo.
    echo   ERROR: SonarQube tool not found!
    echo   Please ensure the sonarqube folder exists.
    pause
)
goto MAIN_MENU

:: ============================================================================
:: JENKINS
:: ============================================================================
:JENKINS
if exist "%~dp0jenkins\jenkins-manager.bat" (
    call "%~dp0jenkins\jenkins-manager.bat"
) else (
    echo.
    echo   ERROR: Jenkins tool not found!
    echo   Please ensure the jenkins folder exists.
    pause
)
goto MAIN_MENU

:: ============================================================================
:: TRIVY
:: ============================================================================
:TRIVY
if exist "%~dp0trivy\trivy-manager.bat" (
    call "%~dp0trivy\trivy-manager.bat"
) else (
    echo.
    echo   ERROR: Trivy tool not found!
    echo   Please ensure the trivy folder exists.
    pause
)
goto MAIN_MENU

:: ============================================================================
:: OWASP ZAP
:: ============================================================================
:ZAP
if exist "%~dp0owasp-zap\zap-manager.bat" (
    call "%~dp0owasp-zap\zap-manager.bat"
) else (
    echo.
    echo   ERROR: OWASP ZAP tool not found!
    echo   Please ensure the owasp-zap folder exists.
    pause
)
goto MAIN_MENU

:: ============================================================================
:: GRAFANA + PROMETHEUS
:: ============================================================================
:GRAFANA
if exist "%~dp0monitoring\monitoring-manager.bat" (
    call "%~dp0monitoring\monitoring-manager.bat"
) else (
    echo.
    echo   ERROR: Grafana/Prometheus tools not found!
    echo   Please ensure the monitoring folder exists.
    pause
)
goto MAIN_MENU

:: ============================================================================
:: VAULT
:: ============================================================================
:VAULT
if exist "%~dp0vault\vault-manager.bat" (
    call "%~dp0vault\vault-manager.bat"
) else (
    echo.
    echo   ERROR: HashiCorp Vault tool not found!
    echo   Please ensure the vault folder exists.
    pause
)
goto MAIN_MENU

:: ============================================================================
:: INSTALL ALL
:: ============================================================================
:INSTALL_ALL
cls
echo.
echo  ===============================================================================
echo                          INSTALLING ALL DEVOPS TOOLS
echo  ===============================================================================
echo.
echo   This will install all DevOps and DevSecOps tools:
echo.
echo     - SonarQube (Static Code Analysis)
echo     - Jenkins (CI/CD)
echo     - Trivy (Container Scanning)
echo     - OWASP ZAP (DAST)
echo     - Grafana + Prometheus (Monitoring)
echo     - HashiCorp Vault (Secrets)
echo.
echo   Total download size: approximately 2 GB
echo   Estimated time: 10-20 minutes (depending on internet speed)
echo.
set /p "confirm=  Continue with installation? [Y/N]: "
if /i not "%confirm%"=="Y" goto MAIN_MENU

echo.
echo   Installing SonarQube...
if exist "%~dp0sonarqube\sonarqube.ps1" (
    powershell -ExecutionPolicy Bypass -File "%~dp0sonarqube\sonarqube.ps1" install
)
echo.
echo   Installing Jenkins...
if exist "%~dp0jenkins\jenkins.ps1" (
    powershell -ExecutionPolicy Bypass -File "%~dp0jenkins\jenkins.ps1" install
)
echo.
echo   Installing Trivy...
if exist "%~dp0trivy\trivy.ps1" (
    powershell -ExecutionPolicy Bypass -File "%~dp0trivy\trivy.ps1" install
)
echo.
echo   Installing OWASP ZAP...
if exist "%~dp0owasp-zap\zap.ps1" (
    powershell -ExecutionPolicy Bypass -File "%~dp0owasp-zap\zap.ps1" install
)
echo.
echo   Installing Grafana + Prometheus...
if exist "%~dp0monitoring\monitoring.ps1" (
    powershell -ExecutionPolicy Bypass -File "%~dp0monitoring\monitoring.ps1" install
)
echo.
echo   Installing HashiCorp Vault...
if exist "%~dp0vault\vault.ps1" (
    powershell -ExecutionPolicy Bypass -File "%~dp0vault\vault.ps1" install
)
echo.
echo  ===============================================================================
echo   All installations completed! Press any key to return to menu.
echo  ===============================================================================
pause >nul
goto MAIN_MENU

:: ============================================================================
:: STATUS ALL
:: ============================================================================
:STATUS_ALL
cls
echo.
echo  ===============================================================================
echo                          STATUS OF ALL DEVOPS TOOLS
echo  ===============================================================================
echo.

echo   [SonarQube]
if exist "%~dp0sonarqube\sonarqube.ps1" (
    powershell -ExecutionPolicy Bypass -File "%~dp0sonarqube\sonarqube.ps1" status 2>nul
) else (
    echo     Not installed
)
echo.

echo   [Jenkins]
if exist "%~dp0jenkins\jenkins.ps1" (
    powershell -ExecutionPolicy Bypass -File "%~dp0jenkins\jenkins.ps1" status 2>nul
) else (
    echo     Not installed
)
echo.

echo   [Trivy]
if exist "%~dp0trivy\trivy.ps1" (
    powershell -ExecutionPolicy Bypass -File "%~dp0trivy\trivy.ps1" status 2>nul
) else (
    echo     Not installed
)
echo.

echo   [OWASP ZAP]
if exist "%~dp0owasp-zap\zap.ps1" (
    powershell -ExecutionPolicy Bypass -File "%~dp0owasp-zap\zap.ps1" status 2>nul
) else (
    echo     Not installed
)
echo.

echo   [Grafana + Prometheus]
if exist "%~dp0monitoring\monitoring.ps1" (
    powershell -ExecutionPolicy Bypass -File "%~dp0monitoring\monitoring.ps1" status 2>nul
) else (
    echo     Not installed
)
echo.

echo   [HashiCorp Vault]
if exist "%~dp0vault\vault.ps1" (
    powershell -ExecutionPolicy Bypass -File "%~dp0vault\vault.ps1" status 2>nul
) else (
    echo     Not installed
)
echo.

echo  ===============================================================================
echo   Press any key to return to menu.
echo  ===============================================================================
pause >nul
goto MAIN_MENU

:: ============================================================================
:: DESTROY ALL
:: ============================================================================
:DESTROY_ALL
cls
echo.
echo  *****************************************************************************
echo  *                                                                           *
echo  *                  WARNING: DESTROY ALL INSTALLATIONS                       *
echo  *                                                                           *
echo  *****************************************************************************
echo.
echo   This will PERMANENTLY DELETE all DevOps tools and their data:
echo.
echo     - SonarQube and all scan history
echo     - Jenkins and all jobs/pipelines
echo     - Trivy databases
echo     - OWASP ZAP reports
echo     - Grafana dashboards and Prometheus data
echo     - Vault secrets (CRITICAL!)
echo.
echo   THIS ACTION CANNOT BE UNDONE!
echo.
set /p "confirm=  Are you ABSOLUTELY sure? [Y/N]: "
if /i not "%confirm%"=="Y" goto MAIN_MENU

echo.
echo   Type 'DESTROY-ALL' to confirm:
set /p "finalConfirm=  "
if not "%finalConfirm%"=="DESTROY-ALL" (
    echo   Destruction cancelled.
    timeout /t 2 >nul
    goto MAIN_MENU
)

echo.
echo   Destroying all tools...
if exist "%~dp0sonarqube\sonarqube.ps1" (
    echo DESTROY | powershell -ExecutionPolicy Bypass -File "%~dp0sonarqube\sonarqube.ps1" destroy
)
if exist "%~dp0jenkins\jenkins.ps1" (
    echo DESTROY | powershell -ExecutionPolicy Bypass -File "%~dp0jenkins\jenkins.ps1" destroy
)
if exist "%~dp0trivy\trivy.ps1" (
    echo DESTROY | powershell -ExecutionPolicy Bypass -File "%~dp0trivy\trivy.ps1" destroy
)
if exist "%~dp0owasp-zap\zap.ps1" (
    echo DESTROY | powershell -ExecutionPolicy Bypass -File "%~dp0owasp-zap\zap.ps1" destroy
)
if exist "%~dp0monitoring\monitoring.ps1" (
    echo DESTROY | powershell -ExecutionPolicy Bypass -File "%~dp0monitoring\monitoring.ps1" destroy
)
if exist "%~dp0vault\vault.ps1" (
    echo DESTROY | powershell -ExecutionPolicy Bypass -File "%~dp0vault\vault.ps1" destroy
)
echo.
echo  ===============================================================================
echo   All tools destroyed. Press any key to return to menu.
echo  ===============================================================================
pause >nul
goto MAIN_MENU

:: ============================================================================
:: HELP
:: ============================================================================
:HELP
cls
echo.
echo  ===============================================================================
echo                       DEVOPS ^& DEVSECOPS TOOLKIT HELP
echo  ===============================================================================
echo.
echo   This toolkit provides enterprise-grade DevOps and DevSecOps tools that:
echo.
echo     - Run LOCALLY without affecting system resources
echo     - Can be easily removed with the destroy command
echo     - Store all data in self-contained folders
echo     - Require no system-wide installation
echo.
echo   INCLUDED TOOLS:
echo.
echo   [1] SonarQube - Static Application Security Testing (SAST)
echo       Analyzes source code for bugs, vulnerabilities, and code smells.
echo       Supports 30+ programming languages.
echo       URL: http://localhost:9000
echo.
echo   [2] Jenkins - CI/CD Automation
echo       Automates building, testing, and deploying applications.
echo       Extensible with 1800+ plugins.
echo       URL: http://localhost:8080
echo.
echo   [3] Trivy - Container Security
echo       Scans container images, filesystems, and git repos for vulnerabilities.
echo       Fast, accurate, and comprehensive.
echo.
echo   [4] OWASP ZAP - Dynamic Application Security Testing (DAST)
echo       Tests running applications for security vulnerabilities.
echo       Automated scanning and manual testing tools.
echo       URL: http://localhost:8090
echo.
echo   [5] Grafana + Prometheus - Observability
echo       Grafana: Visualization and dashboards
echo       Prometheus: Metrics collection and alerting
echo       Grafana URL: http://localhost:3000
echo       Prometheus URL: http://localhost:9090
echo.
echo   [6] HashiCorp Vault - Secrets Management
echo       Securely store and access secrets, tokens, and certificates.
echo       Dynamic secrets and encryption as a service.
echo       URL: http://localhost:8200
echo.
echo  ===============================================================================
echo   Press any key to return to menu.
echo  ===============================================================================
pause >nul
goto MAIN_MENU

:: ============================================================================
:: EXIT
:: ============================================================================
:EXIT
cls
echo.
echo  ===============================================================================
echo.
echo          Thank you for using the DevOps ^& DevSecOps Toolkit!
echo.
echo                    Build Better. Deploy Faster. Stay Secure.
echo.
echo  ===============================================================================
echo.
timeout /t 2 >nul
exit /b 0
