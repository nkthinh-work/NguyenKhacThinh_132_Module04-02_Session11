# Bài 2: Định tuyến Request đến API Gateway (Path-based Routing)

## 1. Cấu hình Nginx (`/etc/nginx/sites-available/ecommerce`)
Xem chi tiết tại file [`ecommerce.conf`](./ecommerce.conf).

```nginx
server {
    listen 80;
    server_name my-ecommerce.com www.my-ecommerce.com;

    # 1. Request bắt đầu bằng /api/ -> trỏ tới Backend API Gateway (8080)
    location /api/ {
        proxy_pass http://localhost:8080;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }

    # 2. Các request còn lại (/, /about, /products) -> trỏ tới Frontend (3000)
    location / {
        proxy_pass http://localhost:3000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

*(Lưu ý: Trong cơ chế khớp `location` của Nginx, prefix `/api/` dài và cụ thể hơn `/` nên luôn được ưu tiên khớp trước cho mọi URL bắt đầu bằng `/api/`).*

## 2. Giải đáp câu hỏi bẫy
> **Câu hỏi:** Tại sao phải truyền Header `X-Forwarded-For`? Nếu không truyền, Backend sẽ thấy IP của ai?

- **Nếu không truyền `X-Forwarded-For`:** Backend ở cổng `8080` sẽ chỉ nhìn thấy địa chỉ IP của chính Nginx Reverse Proxy — tức là **`127.0.0.1`** (hoặc IP nội bộ của container/máy chủ Nginx), hoàn toàn mất thông tin IP thật của người dùng.
- **Tại sao phải truyền `X-Forwarded-For` (`$proxy_add_x_forwarded_for`):**
  1. **Ghi log & Audit chính xác:** Hệ thống cần lưu vết IP thật của khách hàng thực hiện giao dịch, đặt hàng hoặc đăng nhập.
  2. **Bảo mật & Chống gian lận:** Các cơ chế Rate Limiting theo IP, chặn spam/DDoS ở tầng ứng dụng hoặc phát hiện đăng nhập bất thường sẽ bị vô hiệu (hoặc chặn nhầm toàn bộ user nếu tất cả đều mang IP `127.0.0.1`).
  3. **Hỗ trợ chuỗi nhiều Proxy/CDN:** `$proxy_add_x_forwarded_for` giữ lại danh sách IP gốc của client và nối thêm IP của từng proxy trung gian đi qua (`client_ip, proxy1_ip, ...`).
