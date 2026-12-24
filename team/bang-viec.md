# Bảng việc

## Dự án: MISA CukCuk Vending
**Mục tiêu:** Nền tảng SaaS cho doanh nghiệp triển khai và quản lý nhiều điểm bán hàng tự động (máy pha đồ uống). Khách hàng đầu tiên: Skyline VMAC, máy LE308G-V.
**Phạm vi:** MVP theo docs/spec.md (đã duyệt G1, bản nháp 6), 3 ứng dụng: CukCuk Quản lý, CukCuk Order, CukCuk Vận hành.

| Mã | Việc | Người làm | Trạng thái | Kết quả / ghi chú |
|---|---|---|---|---|
| V-001 | Đặc tả sản phẩm MVP (docs/spec.md) | san-pham-lan | Xong | G1 đã duyệt (QĐ-008): 68 story, 38 P0 |
| V-002 | Kiến trúc, dữ liệu, hợp đồng API (docs/kien-truc.md, docs/api.md) | kien-truc-khoa | Xong (chờ G2) | Kotlin native cho Order; Next.js + Fastify + PostgreSQL; 11 quyết định D1–D11 chờ G2 |
| V-003 | Luồng người dùng, đặc tả giao diện 3 ứng dụng (docs/ui.md) | giao-dien-vy | Xong (chờ G2) | 62 màn hình (Order 16, Vận hành 14, Quản lý 32); 14 đề xuất sửa API A1–A14 |
