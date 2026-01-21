# 🇮🇳 DevOps & DevSecOps Toolkit

> **Part of file.dmj.one under Aatm Nirbhar Bharat**
> **Enterprise-Grade Tools for Maximum Productivity and Security**

A comprehensive, self-contained collection of DevOps and DevSecOps tools that can be installed, managed, and removed without affecting your system. Each tool runs locally within its own folder structure.

---

## ✨ Included Tools

| Tool | Purpose | Port | Status |
|------|---------|------|--------|
| **🔍 SonarQube** | Static Application Security Testing (SAST) | 9000 | Production Ready |
| **🔧 Jenkins** | CI/CD Automation Server | 8080 | Production Ready |
| **🐳 Trivy** | Container & Filesystem Vulnerability Scanner | CLI | Production Ready |
| **🎯 OWASP ZAP** | Dynamic Application Security Testing (DAST) | 8090 | Production Ready |
| **📊 Grafana** | Metrics Visualization & Dashboards | 3000 | Production Ready |
| **📈 Prometheus** | Metrics Collection & Alerting | 9090 | Production Ready |
| **🔐 Vault** | Secrets Management & Encryption | 8200 | Production Ready |

---

## 🚀 Quick Start

### Prerequisites

- **Windows 64-bit** (Windows 10/11 or Windows Server 2016+)
- **PowerShell 5.1+** (included with Windows 10+)
- **8GB+ RAM** (for running multiple tools)
- **20GB+ Disk Space**
- **Internet Connection** (for initial downloads)

### One-Click Launch

Simply double-click `devops-toolkit-manager.bat` to launch the main menu:

```
╔═══════════════════════════════════════════════════════════════════════════════╗
║                    DEVOPS & DEVSECOPS TOOLKIT                                 ║
╠═══════════════════════════════════════════════════════════════════════════════╣
║   [1]  SonarQube           - Static Code Analysis & Vulnerability Scanner     ║
║   [2]  Jenkins             - CI/CD Automation Server                          ║
║   [3]  Trivy               - Container & Image Vulnerability Scanner          ║
║   [4]  OWASP ZAP           - Dynamic Application Security Testing (DAST)      ║
║   [5]  Grafana+Prometheus  - Metrics, Monitoring & Alerting                   ║
║   [6]  HashiCorp Vault     - Secrets Management & Encryption                  ║
║   [A]  Install All Tools   - Setup complete DevSecOps environment             ║
║   [S]  Status All          - Check status of all tools                        ║
║   [D]  Destroy All         - Remove all tools and data                        ║
╚═══════════════════════════════════════════════════════════════════════════════╝
```

---

## 📦 Directory Structure

```
devops-toolkit/
├── 📄 devops-toolkit-manager.bat   # Main orchestrator menu
├── 📄 README.md                     # This documentation
├── 📄 .gitignore                    # Root git ignore
│
├── 📁 sonarqube-tool/               # SonarQube (SAST)
│   ├── sonarqube.ps1
│   ├── sonarqube-manager.bat
│   ├── .gitignore
│   └── [data/, jdk/, etc. - gitignored]
│
├── 📁 jenkins/                      # Jenkins (CI/CD)
│   ├── jenkins.ps1
│   ├── jenkins-manager.bat
│   ├── .gitignore
│   └── [data/, jdk/, etc. - gitignored]
│
├── 📁 trivy/                        # Trivy (Container Scanner)
│   ├── trivy.ps1
│   ├── trivy-manager.bat
│   ├── .gitignore
│   └── [data/, reports/, etc. - gitignored]
│
├── 📁 owasp-zap/                    # OWASP ZAP (DAST)
│   ├── zap.ps1
│   ├── zap-manager.bat
│   ├── .gitignore
│   └── [data/, reports/, etc. - gitignored]
│
├── 📁 monitoring/                   # Grafana + Prometheus
│   ├── monitoring.ps1
│   ├── monitoring-manager.bat
│   ├── .gitignore
│   └── [grafana/, prometheus/, etc. - gitignored]
│
└── 📁 vault/                        # HashiCorp Vault
    ├── vault.ps1
    ├── vault-manager.bat
    ├── .gitignore
    └── [data/, config/, etc. - gitignored]
```

---

## 🛠️ Tool Details

### 🔍 SonarQube - Static Code Analysis

**What it does:** Scans source code for bugs, vulnerabilities, and code smells across 30+ languages.

**Key Features:**
- OWASP Top 10 vulnerability detection
- Code quality metrics
- Technical debt tracking
- Multi-language support

**Usage:**
```powershell
cd sonarqube-tool
.\sonarqube.ps1 install
.\sonarqube.ps1 start
.\sonarqube.ps1 scan -ProjectKey "my-app" -ProjectPath "C:\code\myapp"
```

**Access:** http://localhost:9000 (admin/admin)

---

### 🔧 Jenkins - CI/CD Automation

**What it does:** Automates building, testing, and deploying applications.

**Key Features:**
- Pipeline as code (Jenkinsfile)
- 1800+ plugins available
- Distributed builds
- Extensive integrations

**Usage:**
```powershell
cd jenkins
.\jenkins.ps1 install
.\jenkins.ps1 start
.\jenkins.ps1 password  # Get initial admin password
```

**Access:** http://localhost:8080

---

### 🐳 Trivy - Container Security

**What it does:** Scans container images and filesystems for vulnerabilities.

**Key Features:**
- Container image scanning
- Filesystem/repo scanning
- Infrastructure as Code scanning
- SBOM generation

**Usage:**
```powershell
cd trivy
.\trivy.ps1 install
.\trivy.ps1 scan-image -Target "nginx:latest"
.\trivy.ps1 scan-fs -Target "C:\code\myapp"
```

---

### 🎯 OWASP ZAP - Dynamic Testing

**What it does:** Tests running web applications for security vulnerabilities.

**Key Features:**
- Automated security scanning
- API testing
- Authentication testing
- OWASP Top 10 coverage

**Usage:**
```powershell
cd owasp-zap
.\zap.ps1 install
.\zap.ps1 start
.\zap.ps1 scan-baseline -TargetUrl "http://localhost:8080"
```

**Access:** http://localhost:8090/UI

---

### 📊 Grafana + Prometheus - Monitoring

**What it does:** Collects metrics and visualizes them in beautiful dashboards.

**Key Features:**
- Real-time metrics visualization
- Custom dashboards
- Alerting
- Multiple data sources

**Usage:**
```powershell
cd monitoring
.\monitoring.ps1 install
.\monitoring.ps1 start
```

**Access:**
- Grafana: http://localhost:3000 (admin/admin)
- Prometheus: http://localhost:9090

---

### 🔐 HashiCorp Vault - Secrets Management

**What it does:** Securely stores and manages secrets, tokens, and certificates.

**Key Features:**
- Secure secrets storage
- Dynamic secrets
- Encryption as a service
- Access control policies

**Usage:**
```powershell
cd vault
.\vault.ps1 install
.\vault.ps1 start
.\vault.ps1 init    # First time only
.\vault.ps1 unseal
```

**Access:** http://localhost:8200/ui

---

## 🔄 Common Workflows

### DevSecOps Pipeline Setup

1. **Install all tools:**
   ```powershell
   .\devops-toolkit-manager.bat
   # Press [A] to install all
   ```

2. **Configure Jenkins pipeline with security gates:**
   - SonarQube for code analysis
   - Trivy for container scanning
   - OWASP ZAP for DAST

3. **Set up monitoring:**
   - Configure Prometheus to scrape Jenkins/SonarQube metrics
   - Create Grafana dashboards for visibility

4. **Manage secrets with Vault:**
   - Store API keys, passwords, and certificates
   - Integrate with Jenkins for secure credential management

---

## 🧹 Easy Cleanup

Each tool can be completely removed without affecting your system:

```powershell
# Remove individual tool
cd jenkins
.\jenkins.ps1 destroy

# Remove all tools
.\devops-toolkit-manager.bat
# Press [D] to destroy all
```

---

## 📋 Key Benefits

| Feature | Benefit |
|---------|---------|
| **Self-Contained** | No system-wide installations |
| **Easy Removal** | `destroy` command removes everything |
| **Data Persistence** | Data survives updates |
| **Portable** | Can be moved/copied to other machines |
| **Git-Friendly** | Only scripts are tracked, data is ignored |
| **Enterprise-Ready** | Production-grade tools |

---

## 🔐 Security Considerations

1. **Change default passwords** on all tools immediately after installation
2. **Use tokens** instead of passwords where possible
3. **Backup Vault keys** securely - they cannot be recovered
4. **Configure firewalls** if exposing tools to network
5. **Review reports** from security scanning tools regularly

---

## 📚 Documentation Links

| Tool | Documentation |
|------|---------------|
| SonarQube | https://docs.sonarsource.com/sonarqube/ |
| Jenkins | https://www.jenkins.io/doc/ |
| Trivy | https://aquasecurity.github.io/trivy/ |
| OWASP ZAP | https://www.zaproxy.org/docs/ |
| Grafana | https://grafana.com/docs/ |
| Prometheus | https://prometheus.io/docs/ |
| Vault | https://developer.hashicorp.com/vault/docs |

---

## 📝 Version Information

| Tool | Version |
|------|---------|
| SonarQube | 26.1.0 |
| Jenkins LTS | 2.492 |
| Trivy | 0.58.2 |
| OWASP ZAP | 2.16.0 |
| Grafana | 11.4.0 |
| Prometheus | 2.55.1 |
| Vault | 1.18.3 |
| JDK (Temurin) | 21.0.9 |

---

<p align="center">
  <strong>Built for Enterprise DevSecOps Excellence</strong><br>
  <em>Build Better. Deploy Faster. Stay Secure.</em>
</p>
