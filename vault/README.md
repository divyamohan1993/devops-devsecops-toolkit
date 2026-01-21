# 🔐 HashiCorp Vault - Secrets Management

> **Secure, store, and tightly control access to secrets**

HashiCorp Vault is a tool for securely accessing secrets, such as API keys, passwords, certificates, and encryption keys.

## 🚀 Quick Start

```powershell
# Install Vault
.\vault.ps1 install

# Start the server
.\vault.ps1 start

# Initialize Vault (first time only - SAVE THE KEYS!)
.\vault.ps1 init

# Unseal Vault (required after each restart)
.\vault.ps1 unseal

# Access UI at http://localhost:8200/ui
```

Or use the interactive menu: `vault-manager.bat`

## 📖 Commands

| Command | Description |
|---------|-------------|
| `install` | Download and install HashiCorp Vault |
| `start` | Start the Vault server |
| `stop` | Stop the Vault server |
| `status` | Show installation and running status |
| `init` | Initialize Vault (creates unseal keys) |
| `unseal` | Unseal the Vault |
| `update` | Update to latest version |
| `destroy` | Remove all files and SECRETS |
| `logs` | View management logs |

## 📁 Directory Structure

```
vault/
├── vault.ps1            # Management script (tracked)
├── vault-manager.bat    # Interactive menu (tracked)
├── .gitignore          # Git ignore rules (tracked)
│
├── vault-bin/          # Vault executable (ignored)
├── config/             # Vault configuration (ignored)
├── data/               # Vault data and secrets (ignored)
├── logs/               # Log files (ignored)
└── temp/               # Downloaded archives (ignored)
```

## 🔗 Access

- **API URL:** http://localhost:8200
- **Web UI:** http://localhost:8200/ui
- **Environment:** `VAULT_ADDR=http://127.0.0.1:8200`

## ⚠️ Important Security Notes

1. **Unseal Keys:** After initialization, save the unseal keys securely. If you lose them, you CANNOT recover your secrets!

2. **Root Token:** The root token has full access. Create limited tokens for daily use.

3. **Sealed State:** Vault starts in a sealed state after restart. You must unseal it before accessing secrets.

4. **Development Mode:** This setup uses file storage for development. For production, use a proper backend.

## ✨ Capabilities

- **Secrets Storage:** Securely store sensitive data
- **Dynamic Secrets:** Generate on-demand credentials
- **Encryption as a Service:** Encrypt data without storing it
- **Identity-Based Access:** Control who can access what
- **Audit Logging:** Track all access attempts

## 📚 Resources

- [Vault Documentation](https://developer.hashicorp.com/vault/docs)
- [Getting Started](https://developer.hashicorp.com/vault/tutorials/getting-started)
- [Secrets Engines](https://developer.hashicorp.com/vault/docs/secrets)
