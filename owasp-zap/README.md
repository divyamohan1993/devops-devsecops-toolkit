# 🎯 OWASP ZAP - Dynamic Application Security Testing

> **The world's most widely used web app security scanner**

OWASP ZAP (Zed Attack Proxy) is a free, open-source penetration testing tool for finding vulnerabilities in web applications.

## 🚀 Quick Start

```powershell
# Install OWASP ZAP
.\zap.ps1 install

# Start ZAP daemon
.\zap.ps1 start

# Run a baseline scan
.\zap.ps1 scan-baseline -TargetUrl "http://localhost:8080"
```

Or use the interactive menu: `zap-manager.bat`

## 📖 Commands

| Command | Description |
|---------|-------------|
| `install` | Download and install OWASP ZAP + Java |
| `start` | Start ZAP in daemon mode |
| `stop` | Stop ZAP daemon |
| `status` | Show installation and running status |
| `scan-baseline` | Quick security scan of a target URL |
| `scan-full` | Comprehensive security scan |
| `update` | Update to latest version |
| `destroy` | Remove all files and data |

## 📖 Options

| Option | Description |
|--------|-------------|
| `-TargetUrl` | URL of the web application to scan |

## 📁 Directory Structure

```
owasp-zap/
├── zap.ps1              # Management script (tracked)
├── zap-manager.bat      # Interactive menu (tracked)
├── .gitignore          # Git ignore rules (tracked)
│
├── zap-server/         # ZAP installation (ignored)
├── jdk/                # Eclipse Temurin JDK (ignored)
├── data/               # ZAP data (ignored)
├── reports/            # Scan reports (ignored)
├── logs/               # Log files (ignored)
└── temp/               # Downloaded archives (ignored)
```

## 🔗 Access

- **Proxy URL:** http://localhost:8090
- **API/UI:** http://localhost:8090/UI

## 🔍 DAST Capabilities

- SQL Injection detection
- Cross-Site Scripting (XSS)
- Authentication testing
- Session management testing
- OWASP Top 10 coverage

## 📚 Resources

- [OWASP ZAP Documentation](https://www.zaproxy.org/docs/)
- [ZAP API](https://www.zaproxy.org/docs/api/)
- [OWASP Testing Guide](https://owasp.org/www-project-web-security-testing-guide/)
