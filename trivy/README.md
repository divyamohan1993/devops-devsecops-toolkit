# 🐳 Trivy Container & Filesystem Vulnerability Scanner

> **Comprehensive security scanning for containers and code**

Trivy is a comprehensive and versatile security scanner that can find vulnerabilities, misconfigurations, secrets, and SBOM in containers, Kubernetes, code repositories, and more.

## 🚀 Quick Start

```powershell
# Install Trivy
.\trivy.ps1 install

# Scan a container image
.\trivy.ps1 scan-image -Target "nginx:latest"

# Scan a filesystem/directory
.\trivy.ps1 scan-fs -Target "C:\code\myapp"
```

Or use the interactive menu: `trivy-manager.bat`

## 📖 Commands

| Command | Description |
|---------|-------------|
| `install` | Download and install Trivy |
| `scan-image` | Scan a container image |
| `scan-fs` | Scan a filesystem/directory |
| `status` | Show installation status |
| `update` | Update Trivy and vulnerability database |
| `destroy` | Remove all files and data |

## 📖 Options

| Option | Description |
|--------|-------------|
| `-Target` | Image name or filesystem path to scan |
| `-Format` | Output format: `table` (default), `json`, `sarif` |

## 📁 Directory Structure

```
trivy/
├── trivy.ps1            # Management script (tracked)
├── trivy-manager.bat    # Interactive menu (tracked)
├── .gitignore          # Git ignore rules (tracked)
│
├── trivy-bin/          # Trivy executable (ignored)
├── data/               # Cache and database (ignored)
├── reports/            # Scan reports (ignored)
├── logs/               # Log files (ignored)
└── temp/               # Downloaded archives (ignored)
```

## 🔍 Scan Capabilities

- **Container Images:** Docker, OCI
- **Filesystems:** Local directories, git repositories
- **Infrastructure as Code:** Terraform, CloudFormation, Kubernetes
- **SBOM:** Software Bill of Materials generation

## 📚 Resources

- [Trivy Documentation](https://aquasecurity.github.io/trivy/)
- [Vulnerability Database](https://github.com/aquasecurity/trivy-db)
