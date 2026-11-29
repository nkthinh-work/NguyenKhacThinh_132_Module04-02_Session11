# Bài 5: Phân tích Kiến trúc — API Gateway (Spring Cloud) vs Reverse Proxy (Nginx)

## 1. Phản biện quan điểm "Bỏ Nginx, mở cổng 80 thẳng cho Spring Cloud Gateway"

Quan điểm bỏ Nginx để tiết kiệm tài nguyên là **sai lầm nghiêm trọng về mặt kiến trúc hệ thống (System Architecture)** khi triển khai lên môi trường thực tế (Production). Dù cả hai đều có khả năng định tuyến (routing), nhưng **Nginx** và **Spring Cloud Gateway** sinh ra để giải quyết hai tầng bài toán hoàn toàn khác nhau:

- **Nginx** là **Edge Reverse Proxy / Web Server** viết bằng ngôn ngữ **C**, kiến trúc hướng sự kiện bất đồng bộ (Event-driven, Non-blocking I/O), hoạt động sát nhân hệ điều hành (OS Kernel).
- **Spring Cloud Gateway** là **Application-level API Gateway** chạy trên **JVM (Java)**, gắn chặt với hệ sinh thái Spring Boot và logic nghiệp vụ.

Nếu đẩy Spring Cloud Gateway ra hứng trực tiếp traffic Internet ở cổng 80/443, JVM sẽ phải gánh toàn bộ việc bắt tay SSL, phục vụ file tĩnh và hứng chịu các đợt tấn công mạng cơ bản — gây cạn kiệt RAM/CPU cực nhanh.

---

## 2. So sánh chuyên sâu thế mạnh của từng thành phần

| Tiêu chí | Nginx (Reverse Proxy tại Edge Network) | Spring Cloud Gateway (API Gateway tầng Ứng dụng) |
| :--- | :--- | :--- |
| **Vị trí kiến trúc** | Nằm ở rìa mạng (Edge / DMZ), là "lá chắn" đầu tiên tiếp xúc trực tiếp với Internet. | Nằm phía sau Nginx, làm cổng giao tiếp trung tâm cho cụm Microservices nội bộ. |
| **Xử lý tĩnh (Static Assets)** | **Cực mạnh:** Đọc và trả file HTML, CSS, JS, hình ảnh trực tiếp từ disk/cache thông qua `sendfile` ở tầng OS với chi phí CPU/RAM gần như bằng 0. | **Kém hiệu quả:** Phải đi qua tầng mạng của JVM/Netty, tốn bộ nhớ Heap và luồng xử lý không cần thiết. |
| **SSL/TLS Termination** | **Tối ưu phần cứng:** Giải mã HTTPS cực nhanh bằng thư viện C (OpenSSL), giảm tải hoàn toàn gánh nặng mã hóa cho các service phía sau. | Giải mã SSL trên Java tốn nhiều tài nguyên CPU và cấu hình gia hạn chứng chỉ phức tạp hơn. |
| **Bảo mật & Chống DDoS** | Chặn đứng các kết nối rác, Slowloris, giới hạn băng thông, Rate Limit theo IP (`limit_req_zone`), chặn IP độc hại ngay từ tầng mạng trước khi chạm tới ứng dụng. | Nếu bị tấn công DDoS tầng mạng trực tiếp, JVM dễ bị tràn bộ nhớ (OOM) hoặc treo Garbage Collector (GC Pause). |
| **Tích hợp Service Discovery** | Không tự động cập nhật danh sách instance động tốt như hệ sinh thái Spring (bản open-source phải reload file config). | **Tích hợp gốc (Native):** Tự động đồng bộ với **Eureka / Consul / Kubernetes**, định tuyến động theo tên service (`lb://ORDER-SERVICE`). |
| **Xác thực & Filter nghiệp vụ** | Chỉ kiểm tra được các quy tắc HTTP thô (header, IP, path). | **Chuyên sâu nghiệp vụ:** Xác thực **JWT / OAuth2**, phân quyền RBAC, lấy thông tin User từ token để chèn header nội bộ (`X-User-Id`), Circuit Breaker (Resilience4j), biến đổi Request/Response JSON. |

---

## 3. Sơ đồ luồng dữ liệu chuẩn (Data Flow Architecture)

```text
                        [ Internet / Client (Browser, Mobile App) ]
                                            │
                                  HTTPS (Port 80 / 443)
                                            ▼
┌───────────────────────────────────────────────────────────────────────────────────────┐
│                          NGINX (Edge Reverse Proxy / DMZ)                             │
│  • SSL/TLS Termination (Let's Encrypt)                                                │
│  • Chống DDoS cơ bản, Rate Limit tầng IP, nén Gzip                                    │
└───────────────────┬───────────────────────────────────────────────┬───────────────────┘
                    │                                               │
         Request tĩnh / Frontend                         Request API (/api/**)
         (/, /assets/*, *.js, *.css)                     (Chuyển tiếp HTTP nội bộ)
                    │                                               │
                    ▼                                               ▼
┌───────────────────────────────────────┐   ┌───────────────────────────────────────────┐
│      Frontend App / Static Files      │   │       SPRING CLOUD GATEWAY (Port 8080)    │
│      (React / Next.js / HTML/CSS)     │   │  • Verify JWT & OAuth2 Token              │
└───────────────────────────────────────┘   │  • Tích hợp Eureka Service Discovery      │
                                            │  • Rate Limit theo User / Circuit Breaker │
                                            └───────┬───────────────┬───────────────┬───┘
                                                    │               │               │
                                       lb://USER-SERVICE  lb://PRODUCT-SERVICE  lb://ORDER-SERVICE
                                                    ▼               ▼               ▼
                                             [User Service] [Product Service] [Order Service]
```

## 4. Kết luận kiến trúc
**Không nên bỏ Nginx.** Mô hình chuẩn trong công nghiệp là **Defense-in-Depth (Phòng thủ nhiều lớp)**: để **Nginx** đứng ở tuyến đầu làm nhiệm vụ "chặn đạn", xử lý SSL, Gzip và chia luồng Frontend/Backend; còn **Spring Cloud Gateway** tập trung xử lý định tuyến thông minh, bảo mật JWT và kết nối nội bộ giữa các Microservices.
