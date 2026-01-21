# 📊 Grafana + Prometheus Monitoring Stack

> **Observe everything. Miss nothing.**

A complete observability stack with Prometheus for metrics collection and Grafana for visualization and alerting.

## 🚀 Quick Start

```powershell
# Install the monitoring stack
.\monitoring.ps1 install

# Start both servers
.\monitoring.ps1 start

# Access Grafana at http://localhost:3000 (admin/admin)
# Access Prometheus at http://localhost:9090
```

Or use the interactive menu: `monitoring-manager.bat`

## 📖 Commands

| Command | Description |
|---------|-------------|
| `install` | Download and install Grafana + Prometheus |
| `start` | Start the monitoring stack |
| `stop` | Stop the monitoring stack |
| `status` | Show installation and running status |
| `update` | Update to latest versions |
| `destroy` | Remove all files and data |
| `logs` | View management logs |

## 📁 Directory Structure

```
monitoring/
├── monitoring.ps1          # Management script (tracked)
├── monitoring-manager.bat  # Interactive menu (tracked)
├── .gitignore             # Git ignore rules (tracked)
│
├── grafana/               # Grafana installation (ignored)
├── prometheus/            # Prometheus installation (ignored)
├── data/                  # Metrics data storage (ignored)
├── logs/                  # Log files (ignored)
└── temp/                  # Downloaded archives (ignored)
```

## 🔗 Access

| Service | URL | Credentials |
|---------|-----|-------------|
| **Grafana** | http://localhost:3000 | admin / admin |
| **Prometheus** | http://localhost:9090 | - |

## ✨ Features

### Grafana
- Beautiful dashboards
- 150+ data source integrations
- Alerting with notifications
- Annotations and team collaboration

### Prometheus
- Multi-dimensional data model
- Powerful query language (PromQL)
- No reliance on distributed storage
- Service discovery

## 📚 Resources

- [Grafana Documentation](https://grafana.com/docs/)
- [Prometheus Documentation](https://prometheus.io/docs/)
- [PromQL Basics](https://prometheus.io/docs/prometheus/latest/querying/basics/)
