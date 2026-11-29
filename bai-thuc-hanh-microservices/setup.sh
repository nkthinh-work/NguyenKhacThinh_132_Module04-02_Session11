#!/bin/bash
set -e

echo "=== Buoc 1: Khoi chay 2 Backend gia lap bang Docker ==="
docker rm -f user_api product_api 2>/dev/null || true
docker run -d -p 127.0.0.1:8081:80 --name user_api nginx
docker run -d -p 127.0.0.1:8082:80 --name product_api nginx

echo "=== Buoc 2: Cau hinh UFW Firewall ==="
sudo ufw allow 22/tcp
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
sudo ufw deny 8081/tcp
sudo ufw deny 8082/tcp
sudo ufw --force enable

echo "=== Buoc 3 & 4: Cai dat Nginx, copy cau hinh va trang 404 ==="
sudo apt update && sudo apt install -y nginx
sudo cp custom_404.html /usr/share/nginx/html/custom_404.html
sudo cp gateway.conf /etc/nginx/sites-available/gateway

echo "=== Buoc 5: Kich hoat Virtual Host va Reload Nginx ==="
sudo rm -f /etc/nginx/sites-enabled/default
sudo ln -sf /etc/nginx/sites-available/gateway /etc/nginx/sites-enabled/gateway
sudo nginx -t
sudo systemctl reload nginx

echo "Hoan tat trien khai Nginx API Gateway!"
