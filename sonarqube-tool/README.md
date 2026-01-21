# 🔍 SonarQube - Static Application Security Testing

> **Enterprise-grade code vulnerability scanning**

SonarQube is the leading platform for continuous code quality and security analysis, supporting 30+ programming languages.

## 🚀 Quick Start

```powershell
# Install SonarQube
.\sonarqube.ps1 install

# Start the server
.\sonarqube.ps1 start

# Scan a project
.\sonarqube.ps1 scan -ProjectKey "my-project" -ProjectPath "C:\code\myapp"

# Access at http://localhost:9000
```

Or use the interactive menu: `sonarqube-manager.bat`

## 📖 Commands

| Command | Description |
|---------|-------------|
| `install` | Download and install SonarQube + Java + Scanner |
| `start` | Start the SonarQube server |
| `stop` | Stop the SonarQube server |
| `status` | Show installation and running status |
| `scan` | Run a code scan on a project |
| `update` | Update to latest version |
| `destroy` | Remove all files and data |
| `logs` | View server logs |

## 📖 Scan Options

| Option | Description |
|--------|-------------|
| `-ProjectKey` | Unique identifier for the project |
| `-ProjectPath` | Path to the source code directory |
| `-Token` | Authentication token for scanning |

## 📁 Directory Structure

```
sonarqube-tool/
├── sonarqube.ps1           # Management script (tracked)
├── sonarqube-manager.bat   # Interactive menu (tracked)
├── .gitignore             # Git ignore rules (tracked)
│
├── sonarqube-server/      # SonarQube installation (ignored)
├── sonar-scanner/         # SonarScanner CLI (ignored)
├── jdk/                   # Eclipse Temurin JDK (ignored)
├── data/                  # Persistent data & database (ignored)
├── logs/                  # Log files (ignored)
└── temp/                  # Downloaded archives (ignored)
```

## 🔗 Access

- **URL:** http://localhost:9000
- **Default Credentials:** admin / admin (change immediately!)

## 🔍 Security Scan Capabilities

- **SQL Injection** - Detect potential SQL injection points
- **XSS** - Cross-site scripting vulnerabilities
- **Path Traversal** - Directory traversal attacks
- **Sensitive Data Exposure** - Hardcoded credentials, API keys
- **OWASP Top 10** - Comprehensive coverage

## 🌐 Supported Languages

JavaScript, TypeScript, Java, C#, Python, Go, Ruby, PHP, C, C++, Swift, Kotlin, and 20+ more.

## 📚 Resources

- [SonarQube Documentation](https://docs.sonarsource.com/sonarqube/)
- [Security Rules](https://rules.sonarsource.com/)
- [SonarScanner Documentation](https://docs.sonarsource.com/sonarqube/latest/analyzing-source-code/scanners/sonarscanner/)
