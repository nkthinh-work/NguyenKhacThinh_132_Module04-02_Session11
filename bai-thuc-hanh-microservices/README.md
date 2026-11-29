# Bài Tập Thực Hành: Cổng giao tiếp Nginx toàn diện cho Microservices

## 1. Cấu trúc thư mục
- [`gateway.conf`](./gateway.conf): Cấu hình Nginx Reverse Proxy định tuyến `/user/*` -> `8081`, `/product/*` -> `8082` và khai báo `custom_404.html`.
- [`custom_404.html`](./custom_404.html): Trang thông báo lỗi 404 tùy chỉnh.
- [`setup.sh`](./setup.sh): Script tự động hóa toàn bộ 5 bước triển khai trên Ubuntu 22.04.

## 2. Các bước thực hiện & Kiểm thử

### Bước 1: Khởi chạy 2 Backend giả lập bằng Docker
```bash
docker run -d -p 8081:80 --name user_api nginx
docker run -d -p 8082:80 --name product_api nginx
```

### Bước 2: Cấu hình UFW Firewall chặn truy cập trực tiếp từ bên ngoài
```bash
sudo ufw allow 22
sudo ufw allow 80
sudo ufw deny 8081
sudo ufw deny 8082
sudo ufw enable
sudo ufw status
```
*(Lưu ý thực tế: Khi dùng Docker, Docker tự thao tác `iptables` nên để an toàn tuyệt đối trên production có thể bind cổng container về localhost: `-p 127.0.0.1:8081:80`).*

### Bước 3 & 4: Cấu hình Nginx Gateway và tạo trang lỗi `custom_404.html`
- Copy nội dung [`gateway.conf`](./gateway.conf) vào `/etc/nginx/sites-available/gateway`.
- Copy [`custom_404.html`](./custom_404.html) vào `/usr/share/nginx/html/custom_404.html`.

### Bước 5: Kích hoạt và Kiểm tra
```bash
sudo ln -sf /etc/nginx/sites-available/gateway /etc/nginx/sites-enabled/
sudo nginx -t
sudo systemctl reload nginx
```

**Kết quả kiểm thử bằng `curl`:**
- `curl -I http://localhost/user/` -> Trả về `200 OK` (từ container `user_api` cổng `8081`).
- `curl -I http://localhost/product/` -> Trả về `200 OK` (từ container `product_api` cổng `8082`).
- `curl http://localhost/api-sai` -> Trả về HTTP `404 Not Found` kèm nội dung trang `custom_404.html` (`404 - API khong ton tai!`).
