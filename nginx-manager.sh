#!/bin/bash

# =========================================================
# ADVANCED NGINX SSL INSTANCE MANAGER
# =========================================================
#
# FEATURES
# ---------------------------------------------------------
# ✔ List available instances
# ✔ List enabled instances
# ✔ Create HTTPS static sites
# ✔ Create HTTPS reverse proxy sites
# ✔ Enable instances
# ✔ Disable instances
# ✔ Delete/remove instances
# ✔ Uses:
#       certbot certonly --standalone
# ✔ Automatic SSL config generation
# ✔ HTTP -> HTTPS redirect
# ✔ Safe nginx validation
#
# TESTED ON
# ---------------------------------------------------------
# Ubuntu / Debian
#
# REQUIRED PACKAGES
# ---------------------------------------------------------
# nginx
# certbot
#
# INSTALL
# ---------------------------------------------------------
# sudo apt update
# sudo apt install nginx certbot -y
#
# =========================================================

NGINX_AVAILABLE="/etc/nginx/sites-available"
NGINX_ENABLED="/etc/nginx/sites-enabled"

LETSENCRYPT_PATH="/etc/letsencrypt/live"

# =========================================================
# ROOT CHECK
# =========================================================
check_root() {

    if [[ $EUID -ne 0 ]]; then
        echo "Run using sudo or root"
        exit 1
    fi
}

# =========================================================
# DEPENDENCY CHECK
# =========================================================
check_dependencies() {

    for cmd in nginx certbot; do

        if ! command -v $cmd >/dev/null 2>&1; then
            echo "$cmd is not installed"
            exit 1
        fi
    done
}

# =========================================================
# VALIDATE + RELOAD NGINX
# =========================================================
reload_nginx() {

    echo ""
    echo "Validating nginx configuration..."

    nginx -t

    if [[ $? -ne 0 ]]; then
        echo ""
        echo "Nginx validation failed"
        exit 1
    fi

    echo ""
    echo "Reloading nginx..."

    systemctl reload nginx

    echo ""
    echo "Nginx reloaded successfully"
}

# =========================================================
# LIST AVAILABLE INSTANCES
# =========================================================
list_available() {

    echo ""
    echo "================================================"
    echo "AVAILABLE INSTANCES"
    echo "================================================"
    echo ""

    ls -1 "$NGINX_AVAILABLE"

    echo ""
}

# =========================================================
# LIST ENABLED INSTANCES
# =========================================================
list_enabled() {

    echo ""
    echo "================================================"
    echo "ENABLED INSTANCES"
    echo "================================================"
    echo ""

    ls -1 "$NGINX_ENABLED"

    echo ""
}

# =========================================================
# GENERATE SSL USING CERTBOT STANDALONE
# =========================================================
generate_ssl() {

    DOMAIN=$1
    EMAIL=$2

    echo ""
    echo "================================================"
    echo "GENERATING SSL CERTIFICATE"
    echo "================================================"
    echo ""

    echo "Stopping nginx temporarily..."

    systemctl stop nginx

    certbot certonly \
        --standalone \
        -d "$DOMAIN" \
        --non-interactive \
        --agree-tos \
        -m "$EMAIL"

    CERT_RESULT=$?

    echo ""
    echo "Starting nginx again..."

    systemctl start nginx

    if [[ $CERT_RESULT -ne 0 ]]; then
        echo ""
        echo "Certificate generation failed"
        exit 1
    fi

    echo ""
    echo "Certificate generated successfully"
}

# =========================================================
# ENABLE INSTANCE
# =========================================================
enable_instance() {

    read -p "Enter instance name to enable: " DOMAIN

    if [[ ! -f "$NGINX_AVAILABLE/$DOMAIN" ]]; then
        echo "Instance does not exist"
        exit 1
    fi

    if [[ -L "$NGINX_ENABLED/$DOMAIN" ]]; then
        echo "Instance already enabled"
        exit 0
    fi

    ln -s \
        "$NGINX_AVAILABLE/$DOMAIN" \
        "$NGINX_ENABLED/$DOMAIN"

    reload_nginx

    echo ""
    echo "Instance enabled"
}

# =========================================================
# DISABLE INSTANCE
# =========================================================
disable_instance() {

    read -p "Enter instance name to disable: " DOMAIN

    if [[ ! -L "$NGINX_ENABLED/$DOMAIN" ]]; then
        echo "Instance is not enabled"
        exit 1
    fi

    rm -f "$NGINX_ENABLED/$DOMAIN"

    reload_nginx

    echo ""
    echo "Instance disabled"
}

# =========================================================
# CREATE STATIC HTTPS INSTANCE
# =========================================================
create_static_ssl() {

    read -p "Enter domain/server name: " DOMAIN
    read -p "Enter document root: " ROOT_DIR
    read -p "Enter email for Let's Encrypt: " EMAIL

    CONFIG_FILE="$NGINX_AVAILABLE/$DOMAIN"

    if [[ -f "$CONFIG_FILE" ]]; then
        echo "Instance already exists"
        exit 1
    fi

    mkdir -p "$ROOT_DIR"

    echo "<h1>$DOMAIN is working</h1>" \
        > "$ROOT_DIR/index.html"

    # -----------------------------------------------------
    # Generate SSL First
    # -----------------------------------------------------

    generate_ssl "$DOMAIN" "$EMAIL"

    # -----------------------------------------------------
    # Create nginx config
    # -----------------------------------------------------

    cat > "$CONFIG_FILE" <<EOF

# =====================================================
# HTTP REDIRECT
# =====================================================

server {

    listen 80;
    server_name $DOMAIN;

    return 301 https://\$host\$request_uri;
}

# =====================================================
# HTTPS SERVER
# =====================================================

server {

    listen 443 ssl http2;
    server_name $DOMAIN;

    root $ROOT_DIR;
    index index.html index.htm;

    access_log /var/log/nginx/${DOMAIN}_access.log;
    error_log  /var/log/nginx/${DOMAIN}_error.log;

    ssl_certificate \
        $LETSENCRYPT_PATH/$DOMAIN/fullchain.pem;

    ssl_certificate_key \
        $LETSENCRYPT_PATH/$DOMAIN/privkey.pem;

    ssl_protocols TLSv1.2 TLSv1.3;

    ssl_prefer_server_ciphers on;

    location / {

        try_files \$uri \$uri/ =404;
    }
}
EOF

    ln -s "$CONFIG_FILE" "$NGINX_ENABLED/$DOMAIN"

    reload_nginx

    echo ""
    echo "HTTPS static instance created successfully"
}

# =========================================================
# CREATE HTTPS REVERSE PROXY
# =========================================================
create_proxy_ssl() {

    read -p "Enter domain/server name: " DOMAIN
    read -p "Enter upstream host/IP: " UPSTREAM_HOST
    read -p "Enter upstream port: " UPSTREAM_PORT
    read -p "Enter email for Let's Encrypt: " EMAIL

    CONFIG_FILE="$NGINX_AVAILABLE/$DOMAIN"

    if [[ -f "$CONFIG_FILE" ]]; then
        echo "Instance already exists"
        exit 1
    fi

    # -----------------------------------------------------
    # Generate SSL First
    # -----------------------------------------------------

    generate_ssl "$DOMAIN" "$EMAIL"

    # -----------------------------------------------------
    # Create nginx config
    # -----------------------------------------------------

    cat > "$CONFIG_FILE" <<EOF

# =====================================================
# HTTP REDIRECT
# =====================================================

server {

    listen 80;
    server_name $DOMAIN;

    return 301 https://\$host\$request_uri;
}

# =====================================================
# HTTPS REVERSE PROXY
# =====================================================

server {

    listen 443 ssl http2;
    server_name $DOMAIN;

    access_log /var/log/nginx/${DOMAIN}_access.log;
    error_log  /var/log/nginx/${DOMAIN}_error.log;

    ssl_certificate \
        $LETSENCRYPT_PATH/$DOMAIN/fullchain.pem;

    ssl_certificate_key \
        $LETSENCRYPT_PATH/$DOMAIN/privkey.pem;

    ssl_protocols TLSv1.2 TLSv1.3;

    ssl_prefer_server_ciphers on;

    location / {

        proxy_pass \
            http://${UPSTREAM_HOST}:${UPSTREAM_PORT};

        proxy_http_version 1.1;

        proxy_set_header Host \$host;
        proxy_set_header X-Forwarded-Host \$host;
        proxy_set_header X-Forwarded-Server \$host;

        proxy_set_header X-Forwarded-For \
            \$proxy_add_x_forwarded_for;

        proxy_set_header X-Real-IP \$remote_addr;

        proxy_set_header X-Forwarded-Proto \$scheme;

        proxy_set_header Upgrade \$http_upgrade;

        proxy_set_header Connection "upgrade";

        proxy_connect_timeout 300;
        proxy_send_timeout 300;
        proxy_read_timeout 300;
    }
}
EOF

    ln -s "$CONFIG_FILE" "$NGINX_ENABLED/$DOMAIN"

    reload_nginx

    echo ""
    echo "HTTPS reverse proxy created successfully"
}

# =========================================================
# DELETE INSTANCE
# =========================================================
delete_instance() {

    read -p "Enter instance name to delete: " DOMAIN

    CONFIG_FILE="$NGINX_AVAILABLE/$DOMAIN"

    if [[ ! -f "$CONFIG_FILE" ]]; then
        echo "Instance not found"
        exit 1
    fi

    echo ""
    read -p "Delete SSL certificate also? (y/n): " REMOVE_SSL

    rm -f "$NGINX_ENABLED/$DOMAIN"
    rm -f "$CONFIG_FILE"

    if [[ "$REMOVE_SSL" == "y" ]]; then

        certbot delete \
            --cert-name "$DOMAIN" \
            --non-interactive
    fi

    reload_nginx

    echo ""
    echo "Instance deleted successfully"
}

# =========================================================
# SHOW CERTIFICATES
# =========================================================
show_certificates() {

    echo ""
    echo "================================================"
    echo "LETS ENCRYPT CERTIFICATES"
    echo "================================================"
    echo ""

    certbot certificates
}

# =========================================================
# HELP
# =========================================================
show_help() {

cat <<EOF

=========================================================
ADVANCED NGINX SSL INSTANCE MANAGER - HELP
=========================================================

DESCRIPTION
---------------------------------------------------------
This script manages nginx virtual hosts with SSL using
Let's Encrypt certificates generated via:

    certbot certonly --standalone

SUPPORTED OPERATIONS
---------------------------------------------------------

1. List available instances
   Shows all configs inside:

       /etc/nginx/sites-available

2. List enabled instances
   Shows active configs inside:

       /etc/nginx/sites-enabled

3. Create HTTPS static instance
   Creates:
       - HTTP -> HTTPS redirect
       - SSL enabled server
       - Static website root

4. Create HTTPS reverse proxy
   Creates:
       - HTTP -> HTTPS redirect
       - SSL enabled reverse proxy
       - proxy_pass configuration

5. Enable instance
   Creates symbolic link from:
       sites-available -> sites-enabled

6. Disable instance
   Removes symbolic link from:
       sites-enabled

7. Delete/remove instance
   Removes:
       - nginx configs
       - enabled symlink
       - optional SSL certificates

8. Show certificates
   Displays installed Let's Encrypt certificates

SSL CERTIFICATE METHOD
---------------------------------------------------------

Certificates are generated using:

    certbot certonly --standalone

This requires:
    - Port 80 reachable publicly
    - Domain DNS already pointing to server

IMPORTANT:
---------------------------------------------------------

During certificate generation:
    nginx service is stopped temporarily

Flow:
    stop nginx
        ↓
    certbot standalone validation
        ↓
    start nginx

DIRECTORY STRUCTURE
---------------------------------------------------------

Configs:
    /etc/nginx/sites-available

Enabled configs:
    /etc/nginx/sites-enabled

Certificates:
    /etc/letsencrypt/live/<domain>

EXAMPLE STATIC SITE
---------------------------------------------------------

example.com
    ↓
Serves files from:
    /var/www/example

EXAMPLE REVERSE PROXY
---------------------------------------------------------

api.example.com
    ↓
NGINX SSL
    ↓
proxy_pass
    ↓
127.0.0.1:3000

DNS REQUIREMENT
---------------------------------------------------------

Your domain must point to server public IP:

    example.com -> 1.2.3.4

CERTIFICATE RENEWAL
---------------------------------------------------------

Manual renewal:

    certbot renew

Recommended cron:

    0 3 * * * certbot renew --quiet

TEST NGINX CONFIG
---------------------------------------------------------

    nginx -t

RELOAD NGINX
---------------------------------------------------------

    systemctl reload nginx

LOG FILES
---------------------------------------------------------

Access logs:
    /var/log/nginx/<domain>_access.log

Error logs:
    /var/log/nginx/<domain>_error.log

=========================================================

EOF
}

# =========================================================
# MAIN MENU
# =========================================================
main_menu() {

    while true; do

        echo ""
        echo "================================================"
        echo " ADVANCED NGINX SSL INSTANCE MANAGER"
        echo "================================================"
        echo ""
        echo "1.  List available instances"
        echo "2.  List enabled instances"
        echo "3.  Create HTTPS static instance"
        echo "4.  Create HTTPS reverse proxy"
        echo "5.  Enable instance"
        echo "6.  Disable instance"
        echo "7.  Delete/remove instance"
        echo "8.  Show SSL certificates"
        echo "9.  Help"
        echo "10. Exit"
        echo ""

        read -p "Select option: " OPTION

        case $OPTION in

            1)
                list_available
                ;;

            2)
                list_enabled
                ;;

            3)
                create_static_ssl
                ;;

            4)
                create_proxy_ssl
                ;;

            5)
                enable_instance
                ;;

            6)
                disable_instance
                ;;

            7)
                delete_instance
                ;;

            8)
                show_certificates
                ;;

            9)
                show_help
                ;;

            10)
                exit 0
                ;;

            *)
                echo "Invalid option"
                ;;
        esac
    done
}

# =========================================================
# START
# =========================================================
check_root
check_dependencies
main_menu