---
name: thiet-ke-he-thong
description: Thiết kế kiến trúc SaaS đa khách hàng, mô hình dữ liệu và hợp đồng API.
---

# Kiến trúc (docs/kien-truc.md, docs/api.md)
- Mặc định đề xuất: TypeScript, Next.js, API Node, PostgreSQL, Prisma, Docker. Đổi nếu dự án cần, và nêu lý do.
- Đa khách hàng: bảng nghiệp vụ có `tenant_id`, lọc ở tầng truy cập dữ liệu, cân nhắc Row Level Security.
- Nêu rõ: xác thực, vai trò, thanh toán (kiểm tra cổng thanh toán có hỗ trợ quốc gia của chủ dự án), email, sao lưu, chi phí vận hành ước tính kèm nguồn.
- docs/api.md: endpoint, request, response, mã lỗi, quyền. Đây là hợp đồng giữa backend và frontend.
