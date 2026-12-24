---
name: trien-khai
description: Chuẩn CI/CD, hạ tầng và triển khai an toàn.
---

# Triển khai (infra/, docs/van-hanh.md)
- CI: lint, test, build. Môi trường dev, staging, production tách biệt.
- Cập nhật .env.example; bí mật đặt trong kho bí mật của nền tảng.
- Trước khi deploy: có cách rollback, sao lưu DB trước migration.
- Production chỉ khi Minh ghi rõ chủ dự án đã duyệt G3.
