# Bài 4: Tối ưu hóa và Reload cấu hình không gián đoạn

## 1. Cấu hình tối ưu Upload & Nén Gzip
Xem chi tiết tại [`nginx-optimized.conf`](./nginx-optimized.conf).

- **Khắc phục lỗi `413 Request Entity Too Large`:** Mặc định Nginx chỉ cho phép request body tối đa `1MB`. Ta nâng giới hạn lên `10MB` bằng chỉ thị:
  ```nginx
  client_max_body_size 10M;
  ```
- **Tăng tốc độ tải trang bằng Gzip:**
  ```nginx
  gzip on;
  gzip_vary on;
  gzip_proxied any;
  gzip_comp_level 6;
  gzip_min_length 1024;
  gzip_types text/plain text/css text/xml text/javascript application/json application/javascript application/xml image/svg+xml;
  ```

## 2. Giải đáp câu hỏi bẫy: `systemctl restart nginx` vs `systemctl reload nginx`

### Bước 0: Lệnh BẮT BUỘC phải gõ trước tiên
Trước khi áp dụng bất kỳ thay đổi nào trên production, luôn chạy lệnh kiểm tra cú pháp file cấu hình:
```bash
sudo nginx -t
```
Chỉ khi terminal báo `syntax is ok` và `test is successful` mới được phép nạp lại cấu hình.

### So sánh `restart` và `reload` trên Production
Trên môi trường production, **BẮT BUỘC dùng `sudo systemctl reload nginx`**, tuyệt đối tránh dùng `restart` nếu không thực sự cần thiết:

| Tiêu chí | `systemctl reload nginx` (Zero-Downtime) | `systemctl restart nginx` (Có Downtime) |
| :--- | :--- | :--- |
| **Cơ chế hoạt động** | Master process kiểm tra config mới, khởi tạo các **Worker process mới** nhận kết nối mới. Các Worker cũ tiếp tục xử lý nốt request đang dang dở rồi mới tự tắt (Graceful shutdown). | Dừng toàn bộ tiến trình Nginx (Master + Worker) ngay lập tức, ngắt mọi socket đang mở rồi mới khởi động lại từ đầu. |
| **Trải nghiệm khách hàng** | **Không gián đoạn (Zero-downtime):** Khách đang thanh toán, tải file hoặc gọi API không bị rớt kết nối. | **Gián đoạn dịch vụ:** Khách đang thao tác sẽ gặp lỗi `Connection reset` hoặc `ERR_CONNECTION_REFUSED` trong vài giây. |
| **An toàn khi lỗi config** | Nếu file config bị lỗi cú pháp, Nginx từ chối nạp mới và **giữ nguyên bản cũ đang chạy**, hệ thống vẫn sống. | Nginx tắt xong không bật lại được -> **Sập toàn bộ website/hệ thống**. |
