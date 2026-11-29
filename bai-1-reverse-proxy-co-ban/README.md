# Bài 1: Cấu hình Nginx Reverse Proxy Cơ Bản

## 1. File cấu hình Nginx (`/etc/nginx/sites-available/default`)
Xem chi tiết tại file [`default.conf`](./default.conf).

```nginx
server {
    listen 80;
    server_name domain.com www.domain.com;

    location / {
        proxy_pass http://localhost:3000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host $host;
        proxy_cache_bypass $http_upgrade;
    }
}
```

## 2. Ý nghĩa của chỉ thị `proxy_pass`
- `proxy_pass` là chỉ thị cốt lõi biến Nginx thành một **Reverse Proxy** (Proxy ngược).
- Khi client gửi HTTP request tới cổng 80 của Nginx, Nginx sẽ nhận request đó, chuyển tiếp (forward) sang địa chỉ backend được khai báo ở `proxy_pass` (ở đây là `http://localhost:3000`), sau đó nhận response từ ứng dụng React và trả ngược lại cho client.
- Người dùng cuối chỉ giao tiếp với Nginx qua cổng 80 mặc định mà không cần biết hay truy cập trực tiếp vào cổng nội bộ `3000`.

## 3. Giải đáp câu hỏi bẫy
> **Câu hỏi:** Nếu ứng dụng React ở port `3000` bị sập (crash/stop), Nginx sẽ trả về lỗi HTTP Code nào?

- **Trả lời:** Nginx sẽ trả về mã lỗi **`502 Bad Gateway`**.
- **Giải thích:** Nginx đóng vai trò là gateway/proxy trung gian vẫn đang hoạt động bình thường (nên không phải 500 hay 503), nhưng khi nó cố gắng kết nối tới upstream server (`localhost:3000`) thì kết nối bị từ chối (`Connection refused`). Do không nhận được phản hồi hợp lệ từ máy chủ nguồn phía sau, Nginx trả về `502 Bad Gateway`.
