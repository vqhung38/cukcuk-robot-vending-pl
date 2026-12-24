---
name: lam-backend
description: Chuẩn làm API, cơ sở dữ liệu, xác thực và thanh toán.
---

# Backend (apps/api)
- Bám docs/api.md. Muốn đổi hợp đồng thì đề xuất qua bàn giao.
- Kiểm tra đầu vào; phân quyền ở máy chủ; mọi truy vấn lọc theo tenant.
- Đổi schema bằng migration. Webhook thanh toán: xác thực chữ ký, xử lý idempotent.
- Test cho logic nghiệp vụ, phân quyền và cách ly tenant. Thanh toán chỉ dùng chế độ test.
