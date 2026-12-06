#!/bin/bash
set -e

echo "========================================="
echo "  Elite Fabrics - Deployment Script"
echo "========================================="

# --- Config ---
APP_DIR="/opt/elite"
DOMAIN="elite.as-hub.com"
REPO="https://github.com/infoas652/elite.git"

# --- Install dependencies ---
echo ""
echo "[1/7] Installing system dependencies..."
apt-get update -qq
apt-get install -y -qq curl git nginx certbot python3-certbot-nginx

# Install Node.js 20 if not present
if ! command -v node &> /dev/null || [[ $(node -v | cut -d. -f1 | tr -d 'v') -lt 18 ]]; then
    echo "Installing Node.js 20..."
    curl -fsSL https://deb.nodesource.com/setup_20.x | bash -
    apt-get install -y -qq nodejs
fi

# Install MySQL if not present
if ! command -v mysql &> /dev/null; then
    echo "Installing MySQL..."
    apt-get install -y -qq mysql-server
    systemctl enable mysql
    systemctl start mysql
fi

echo "Node.js: $(node -v)"
echo "npm: $(npm -v)"
echo "MySQL: $(mysql --version)"

# --- Clone/update repo ---
echo ""
echo "[2/7] Getting code from GitHub..."
if [ -d "$APP_DIR" ]; then
    cd "$APP_DIR"
    git pull origin main
else
    git clone "$REPO" "$APP_DIR"
    cd "$APP_DIR"
fi

# --- Setup MySQL database ---
echo ""
echo "[3/7] Setting up database..."
mysql -u root <<EOF
CREATE DATABASE IF NOT EXISTS elite_fabrics CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
EOF
mysql -u root elite_fabrics < "$APP_DIR/database/schema.sql" 2>/dev/null || true
echo "Database ready."

# --- Setup backend ---
echo ""
echo "[4/7] Setting up backend..."
cd "$APP_DIR/elite_backend"

# Generate JWT secret
JWT_SECRET=$(openssl rand -hex 32)

# Create .env if not exists
if [ ! -f .env ]; then
    cat > .env <<ENVFILE
DB_HOST=127.0.0.1
DB_PORT=3306
DB_USER=root
DB_PASSWORD=
DB_NAME=elite_fabrics
JWT_SECRET=$JWT_SECRET
PORT=4000
UPLOAD_DIR=./uploads
FIREBASE_SERVICE_ACCOUNT=./firebase-service-account.json
ENVFILE
    echo ".env created with auto-generated JWT secret."
else
    echo ".env already exists, keeping it."
fi

# Install npm packages
npm install --production

# Create uploads directory
mkdir -p uploads

# --- Setup PM2 ---
echo ""
echo "[5/7] Setting up PM2 process manager..."
npm install -g pm2 2>/dev/null || true
pm2 delete elite 2>/dev/null || true
pm2 start server.js --name elite
pm2 save
pm2 startup systemd -u root --hp /root 2>/dev/null || true
echo "Backend running on port 4000."

# --- Setup Nginx reverse proxy ---
echo ""
echo "[6/7] Configuring Nginx..."

# Detect nginx config directory
if [ -d /etc/nginx/sites-available ]; then
    NGINX_CONF="/etc/nginx/sites-available/elite"
    NGINX_LINK="/etc/nginx/sites-enabled/elite"
else
    NGINX_CONF="/etc/nginx/conf.d/elite.conf"
    NGINX_LINK=""
fi

cat > "$NGINX_CONF" <<NGINX
server {
    listen 80;
    server_name $DOMAIN;

    client_max_body_size 10M;

    location / {
        proxy_pass http://127.0.0.1:4000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_cache_bypass \$http_upgrade;
    }
}
NGINX

[ -n "$NGINX_LINK" ] && ln -sf "$NGINX_CONF" "$NGINX_LINK"
nginx -t && systemctl reload nginx
echo "Nginx configured for $DOMAIN"

# --- SSL Certificate ---
echo ""
echo "[7/7] Setting up SSL certificate..."
certbot --nginx -d "$DOMAIN" --non-interactive --agree-tos --register-unsafely-without-email || {
    echo "SSL setup failed - will retry after DNS propagates."
    echo "Run later: certbot --nginx -d $DOMAIN"
}

echo ""
echo "========================================="
echo "  Deployment Complete!"
echo "========================================="
echo ""
echo "  Backend: http://$DOMAIN"
echo "  Admin:   http://$DOMAIN/admin"
echo "  API:     http://$DOMAIN/api"
echo ""
echo "  Next steps:"
echo "  1. Open http://$DOMAIN/admin"
echo "  2. Create your admin account"
echo "  3. Add fabrics and start using!"
echo ""
echo "  For Firebase notifications:"
echo "  - Place firebase-service-account.json in $APP_DIR/elite_backend/"
echo "  - Then: pm2 restart elite"
echo ""
echo "  Useful commands:"
echo "  - pm2 logs elite    (view logs)"
echo "  - pm2 restart elite (restart)"
echo "  - pm2 status        (check status)"
echo "========================================="
