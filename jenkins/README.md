# 🔧 Jenkins CI/CD Automation Server

> **Automate building, testing, and deploying applications**

Jenkins is the leading open-source automation server that enables developers to build, test, and deploy their software.

## 🚀 Quick Start

```powershell
# Install Jenkins
.\jenkins.ps1 install

# Start the server
.\jenkins.ps1 start

# Get initial admin password
.\jenkins.ps1 password

# Access at http://localhost:8080
```

Or use the interactive menu: `jenkins-manager.bat`

## 📖 Commands

| Command | Description |
|---------|-------------|
| `install` | Download and install Jenkins + Java |
| `start` | Start the Jenkins server |
| `stop` | Stop the Jenkins server |
| `status` | Show installation and running status |
| `password` | Display initial admin password |
| `update` | Update to latest version |
| `destroy` | Remove all files and data |

## 📁 Directory Structure

```
jenkins/
├── jenkins.ps1           # Management script (tracked)
├── jenkins-manager.bat   # Interactive menu (tracked)
├── .gitignore           # Git ignore rules (tracked)
│
├── jenkins-server/      # Jenkins WAR file (ignored)
├── jdk/                 # Eclipse Temurin JDK (ignored)
├── data/                # Jenkins home directory (ignored)
├── logs/                # Log files (ignored)
└── temp/                # Downloaded archives (ignored)
```

## 🔗 Access

- **URL:** http://localhost:8080
- **Initial Password:** Run `.\jenkins.ps1 password`

## 📚 Resources

- [Jenkins Documentation](https://www.jenkins.io/doc/)
- [Pipeline Syntax](https://www.jenkins.io/doc/book/pipeline/syntax/)
- [Plugin Index](https://plugins.jenkins.io/)
