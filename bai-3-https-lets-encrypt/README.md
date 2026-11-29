# Bài 3: Bảo mật bằng HTTPS với Let's Encrypt

## 1. Chuỗi lệnh cài đặt `certbot` và `python3-certbot-nginx` trên Ubuntu
```bash
sudo apt update
sudo apt install -y certbot python3-certbot-nginx
```

## 2. Lệnh cấp phát SSL tự động và cấu hình Nginx cho `api.my-ecommerce.com`
```bash
sudo certbot --nginx -d api.my-ecommerce.com
```
*(Nếu muốn chạy không tương tác - non-interactive: `sudo certbot --nginx -d api.my-ecommerce.com --non-interactive --agree-tos -m admin@my-ecommerce.com --redirect`)*

## 3. Cấu hình Nginx HTTPS thủ công (Port 443)
Xem file [`api.my-ecommerce.com.conf`](./api.my-ecommerce.com.conf):

```nginx
server {
    listen 80;
    server_name api.my-ecommerce.com;
    return 301 https://$host$request_uri;
}

server {
    listen 443 ssl http2;
    server_name api.my-ecommerce.com;

    ssl_certificate /etc/letsencrypt/live/api.my-ecommerce.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/api.my-ecommerce.com/privkey.pem;

    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_prefer_server_ciphers on;

    location / {
        proxy_pass http://localhost:8080;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

## 4. Giải đáp câu hỏi bẫy: Tự động gia hạn (Auto-Renew) chứng chỉ 90 ngày trên Linux
Chứng chỉ Let's Encrypt có hiệu lực **90 ngày**. Có 2 cách thiết lập tự động gia hạn trên Ubuntu/Linux:

### Cách 1: Kiểm tra `systemd timer` mặc định của Certbot (Khuyên dùng trên Ubuntu 20.04/22.04+)
Khi cài `certbot` qua `apt`, hệ thống đã tạo sẵn `certbot.timer` chạy 2 lần/ngày:
```bash
# Kiểm tra trạng thái timer
sudo systemctl status certbot.timer

# Chạy thử nghiệm (dry-run) để đảm bảo quá trình renew + reload Nginx hoạt động tốt
sudo certbot renew --dry-run
```

### Cách 2: Thiết lập thủ công bằng Cronjob (`crontab -e`)
Mở crontab bằng lệnh `sudo crontab -e` và thêm dòng sau để chạy kiểm tra gia hạn vào 03:00 sáng mỗi ngày và tự động reload Nginx nếu gia hạn thành công:
```cron
0 3 * * * /usr/bin/certbot renew --quiet --deploy-hook "systemctl reload nginx"
```
