# Security Policy

## Supported Versions

The latest version of the toolkit is always the currently supported version.

| Version | Supported          |
| ------- | ------------------ |
| 1.0.x   | :white_check_mark: |
| < 1.0   | :x:                |

## Reporting a Vulnerability

We take security seriously. Since this is a security toolkit, we appreciate your help in making it more secure.

1. **Do not open a public issue** for sensitive security vulnerabilities.
2. Please verify that the vulnerability is within this toolkit's **configuration or scripts**, and not an upstream vulnerability in the tools themselves (e.g., Jenkins, SonarQube). Upstream vulnerabilities should be reported to the respective vendors.
3. If you find a flaw in our scripts (e.g., insecure permission handling, credential leakage in logs), please contact the repository owner directly or open a GitHub draft security advisory.

## Security Best Practices for Users

- **Change Default Credentials**: All tools come with default credentials (often `admin`/`admin`). Change these immediately after installation.
- **Secure Your Keys**: HashiCorp Vault initialization keys are critical. Store them offline and securely.
- **Network Exposure**: These tools are configured for `localhost` access by default. Be careful when exposing ports to a wider network.
