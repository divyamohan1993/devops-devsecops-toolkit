# Contributing to DevOps & DevSecOps Toolkit

Thank you for your interest in contributing! This toolkit aims to provide a simple, self-contained, and powerful set of DevOps tools for Windows environments.

## 🤝 How to Contribute

1. **Fork the repository**
2. **Create a new branch** for your feature or fix
3. **Commit your changes** with clear messages
4. **Push to your fork** and submit a **Pull Request**

## 📝 Coding Guidelines

- **PowerShell Scripts**:
  - Use `PascalCase` for function names.
  - Implement `Write-Log` for all output.
  - Ensure scripts are **idempotent** (can be run multiple times safely).
  - Use `Join-Path` for all file paths to ensure compatibility.
  - Keep tools self-contained (install to local folders, not system-wide).

- **Batch Files**:
  - Keep the UI consistent with the existing ASCII art style.
  - Ensure `EnableDelayedExpansion` is used where necessary.

## 🧪 Testing

Before submitting a PR, please test:
1. **Installation**: Does the tool download and install cleanly?
2. **Start/Stop**: Do the services start and stop correctly?
3. **Persistence**: Does data survive a restart?
4. **Cleanup**: Does the `destroy` command remove everything cleanly?

## 🚫 Security

- **NEVER commit secrets**, tokens, or private keys.
- Ensure all `.gitignore` files are correctly configured to exclude `data/`, `config/`, and `logs/`.
