# Bài 6: Load Balancing và Subdomain Routing Toàn Diện

## 1. File cấu hình hoàn chỉnh (`nginx.conf`)
Xem chi tiết tại [`nginx.conf`](./nginx.conf).

## 2. Giải thích các cơ chế kỹ thuật đã áp dụng
1. **Virtual Host theo `server_name` (Subdomain Routing):**
   - Block `server` thứ nhất lắng nghe `server_name admin.my-ecommerce.com;` và chuyển toàn bộ traffic vào container React Admin nội bộ ở cổng `4000`.
   - Block `server` thứ hai lắng nghe `server_name my-ecommerce.com www.my-ecommerce.com;` phục vụ trang thương mại điện tử chính.
2. **Load Balancing với `upstream backend_cluster`:**
   - Khi không khai báo thuật toán cụ thể trong block `upstream`, Nginx mặc định sử dụng **Round Robin** (chia đều tuần tự từng request lần lượt tới `8080` -> `8081` -> `8082`).
3. **Cơ chế tự động chuyển hướng khi Server 8080 chết (Failover / Passive Health Check):**
   - Tham số `max_fails=3 fail_timeout=30s`: Nếu port `8080` gặp lỗi kết nối 3 lần liên tiếp, Nginx tự động đánh dấu instance này là **unavailable** trong 30 giây và chỉ điều phối traffic sang `8081` và `8082`.
   - Chỉ thị `proxy_next_upstream error timeout http_502 http_503 http_504;`: Ngay cả với request đầu tiên gặp đúng lúc `8080` vừa sập, Nginx sẽ âm thầm retry sang `8081` hoặc `8082` để người dùng không nhận phải trang lỗi.
