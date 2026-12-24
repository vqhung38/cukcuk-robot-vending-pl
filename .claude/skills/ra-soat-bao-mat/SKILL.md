---
name: ra-soat-bao-mat
description: Checklist rà soát bảo mật cho app SaaS.
---

# Bảo mật (docs/bao-mat.md)
Kiểm tra: phân quyền và IDOR, cách ly tenant, phiên đăng nhập, injection, XSS, CSRF, rate limit, webhook, bí mật trong repo, thư viện có lỗ hổng, log chứa dữ liệu cá nhân.
- Mỗi phát hiện: mức độ, file:dòng, tác động, cách sửa. Chỉ báo điều đã kiểm chứng trong code.
- Chỉ rà soát mã của dự án, không quét hệ thống bên ngoài.
