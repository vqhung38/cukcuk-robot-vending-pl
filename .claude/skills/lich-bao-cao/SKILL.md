---
name: lich-bao-cao
description: Đặt, đổi, xem hoặc tắt lịch gửi báo cáo định kỳ.
argument-hint: "hằng ngày 17:27 | thứ 6 16:30 | mỗi 4 giờ | tắt"
disable-model-invocation: true
---

Yêu cầu: $ARGUMENTS

1. Sửa team/lich-bao-cao.conf theo yêu cầu (TAN_SUAT=gio|ngay|tuan).
2. Chạy `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/cai-lich.ps1 -Xem` và cho chủ dự án xem lịch.
3. Chủ dự án đồng ý thì chạy `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/cai-lich.ps1`. Tắt lịch: thêm `-Go`.
