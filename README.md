# README — Advanced NGINX SSL Instance Manager

## Overview

The **Advanced NGINX SSL Instance Manager** is a Bash-based utility for managing NGINX virtual hosts with HTTPS support using:

```bash
certbot certonly --standalone
```

It provides an interactive menu to:

- Create HTTPS static websites
- Create HTTPS reverse proxy instances
- Enable/disable nginx instances
- Delete nginx instances
- Manage Let's Encrypt certificates
- List enabled and available sites

The script is designed for:

- Ubuntu
- Debian
- VPS servers
- Cloud VMs
- Homelabs
- Dev/Test environments
- Lightweight production deployments

---

# Features

## Instance Management

- List available nginx instances
- List enabled nginx instances
- Enable nginx instances
- Disable nginx instances
- Delete nginx instances

---

## HTTPS / SSL Features

- Automatic Let's Encrypt certificate generation
- Uses standalone Certbot mode
- HTTP → HTTPS redirect
- TLS 1.2 / TLS 1.3 enabled
- Automatic SSL nginx configuration

---

## Supported Instance Types

### 1. Static HTTPS Website

Example:

```text
example.com
```

Serves files from:

```text
/var/www/example
```

---

### 2. HTTPS Reverse Proxy

Example:

```text
api.example.com
    ↓
NGINX SSL
    ↓
proxy_pass
    ↓
127.0.0.1:3000
```

Useful for:

- Node.js apps
- Python apps
- Docker containers
- Kubernetes ingress edge
- Internal APIs
- WebSocket applications

---

# Requirements

## Supported OS

- Ubuntu 20+
- Ubuntu 22+
- Debian 11+
- Debian 12+

---

## Required Packages

Install dependencies:

```bash
sudo apt update
sudo apt install nginx certbot -y
```

---

# Installation

## 1. Download Script

```bash
nano nginx-manager.sh
```

Paste the script contents.

---

## 2. Make Executable

```bash
chmod +x nginx-manager.sh
```

---

## 3. Run Script

```bash
sudo ./nginx-manager.sh
```

---

# Main Menu

```text
1.  List available instances
2.  List enabled instances
3.  Create HTTPS static instance
4.  Create HTTPS reverse proxy
5.  Enable instance
6.  Disable instance
7.  Delete/remove instance
8.  Show SSL certificates
9.  Help
10. Exit
```

---

# Directory Structure

## NGINX Configs

### Available Sites

```text
/etc/nginx/sites-available
```

Stores all nginx configs.

---

### Enabled Sites

```text
/etc/nginx/sites-enabled
```

Contains symbolic links to active configs.

---

## SSL Certificates

```text
/etc/letsencrypt/live/<domain>
```

Contains:

- fullchain.pem
- privkey.pem

---

# SSL Certificate Generation

The script uses:

```bash
certbot certonly --standalone
```

## Important Behavior

During certificate generation:

1. nginx is stopped
2. certbot validates domain ownership
3. certificate is generated
4. nginx is started again

Flow:

```text
stop nginx
    ↓
certbot standalone validation
    ↓
generate certificate
    ↓
start nginx
```

---

# DNS Requirements

Before creating SSL certificates:

Your domain MUST point to the server public IP.

Example:

```text
example.com -> 1.2.3.4
```

Verify DNS:

```bash
dig example.com
```

or

```bash
nslookup example.com
```

---

# Creating a Static HTTPS Website

## Example Input

```text
Domain:
    example.com

Document Root:
    /var/www/example

Email:
    admin@example.com
```

## Result

Creates:

```text
https://example.com
```

With:

- SSL enabled
- HTTP redirect
- Static file hosting

---

# Creating a Reverse Proxy

## Example Input

```text
Domain:
    api.example.com

Upstream Host:
    127.0.0.1

Upstream Port:
    3000
```

## Result

```text
https://api.example.com
    ↓
proxy_pass
    ↓
http://127.0.0.1:3000
```

---

# Enabling an Instance

Creates symlink:

```text
sites-available -> sites-enabled
```

Equivalent manual command:

```bash
ln -s \
/etc/nginx/sites-available/example.com \
/etc/nginx/sites-enabled/example.com
```

---

# Disabling an Instance

Removes symlink only.

Equivalent manual command:

```bash
rm -f /etc/nginx/sites-enabled/example.com
```

---

# Deleting an Instance

Deletes:

- nginx config
- enabled symlink
- optional SSL certificate

Certificate deletion uses:

```bash
certbot delete --cert-name <domain>
```

---

# Certificate Management

## Show Installed Certificates

Menu option:

```text
8. Show SSL certificates
```

Equivalent:

```bash
certbot certificates
```

---

# Certificate Renewal

## Manual Renewal

```bash
sudo certbot renew
```

---

## Recommended Cron

```bash
0 3 * * * certbot renew --quiet
```

---

# Logs

## Access Logs

```text
/var/log/nginx/<domain>_access.log
```

---

## Error Logs

```text
/var/log/nginx/<domain>_error.log
```

---

# NGINX Validation

The script automatically validates nginx config before reload.

Equivalent command:

```bash
nginx -t
```

---

# Reloading NGINX

Equivalent command:

```bash
systemctl reload nginx
```

---

# Example Architecture

## Static Website

```text
Browser
   ↓
NGINX HTTPS
   ↓
/var/www/example
```

---

## Reverse Proxy

```text
Browser
   ↓
NGINX HTTPS
   ↓
proxy_pass
   ↓
Application Server
```

---

# Troubleshooting

## 1. Certificate Generation Failed

### Causes

- DNS not pointing correctly
- Port 80 blocked
- Another service using port 80

### Verify

```bash
ss -tulpn | grep :80
```

---

## 2. nginx Validation Failed

Check config:

```bash
nginx -t
```

---

## 3. Site Not Reachable

Verify:

```bash
systemctl status nginx
```

---

## 4. SSL Not Working

Check certificate:

```bash
certbot certificates
```

---

# Security Recommendations

Recommended additions:

- fail2ban
- ufw firewall
- rate limiting
- security headers
- Cloudflare proxy
- automatic backups

---

# Recommended Future Enhancements

Potential improvements:

- HTTP/3 support
- Wildcard SSL
- Cloudflare DNS validation
- Docker auto-discovery
- YAML/JSON driven configs
- Load balancing
- Canary deployments
- Blue/Green deployments
- Multi-upstream proxying
- WebSocket templates
- TUI interface using dialog
- Monitoring integration
- Backup/restore
- GeoIP blocking
- WAF integration

---

# License

MIT License

Use freely for personal or commercial purposes.

---

# Author Notes

This utility is intended to simplify day-to-day nginx SSL virtual host management while remaining transparent and fully editable as a plain Bash script.
