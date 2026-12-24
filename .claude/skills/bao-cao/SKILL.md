---
name: bao-cao
description: Lập báo cáo kết quả định kỳ của đội.
argument-hint: "[chi-in]"
---

Đối số: $ARGUMENTS

Đọc team/bang-viec.md, team/quyet-dinh.md, team/nhat-ky.md, báo cáo gần nhất trong team/bao-cao/ và `git log` (nếu có). Chỉ nêu điều có bằng chứng; kỳ không có thay đổi thì nói đúng như vậy.

Mẫu (dưới 2500 ký tự):
**Báo cáo <ngày giờ>**
1. Tóm tắt (2 câu)
2. Đã xong (mã việc, bằng chứng)
3. Đang làm
4. Bị chặn / rủi ro
5. Cần bạn quyết định
6. Kế hoạch kỳ tới

Nếu đối số là `chi-in`: chỉ in báo cáo, không ghi file, không thêm lời dẫn. Ngược lại: lưu vào team/bao-cao/<YYYY-MM-DD-HHMM>.md rồi hiển thị.
