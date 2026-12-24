# Đội agent xây app SaaS (Claude Code)

## Đội ngũ
| Tên | Agent | Vai trò | Skill riêng | Model |
|---|---|---|---|---|
| Minh | dieu-phoi-minh | Điều phối, báo cáo | quy trình (trong file agent) | theo phiên |
| Lan | san-pham-lan | Product Manager | viet-dac-ta | sonnet |
| Khoa | kien-truc-khoa | Kiến trúc sư | thiet-ke-he-thong | opus |
| Vy | giao-dien-vy | UI/UX | thiet-ke-ui | sonnet |
| Đức | backend-duc | Backend | lam-backend | sonnet |
| Trang | frontend-trang | Frontend | lam-frontend | sonnet |
| Nam | kiem-thu-nam | Kiểm thử | kiem-thu | sonnet |
| Sơn | bao-mat-son | Bảo mật | ra-soat-bao-mat | opus |
| Hải | devops-hai | Triển khai | trien-khai | sonnet |

Skill chung cho 8 agent chuyên môn: `quy-uoc-chung`, `ban-giao`.

## Workflow
```
Bạn -> Minh -> Lan (đặc tả) -> [G1 duyệt] -> Khoa (kiến trúc, API) -> Vy (UI) -> [G2 duyệt]
     -> Đức + Trang (song song) -> Nam + Sơn (lỗi: trả về sửa, tối đa 3 vòng)
     -> Hải (staging) -> [G3 duyệt] -> production -> báo cáo
```

## Cài đặt
1. Cài Claude Code và đăng nhập. Mở PowerShell tại `D:\Hung's Office`, chạy `git init`.
2. Trong thư mục đó chạy `claude`, chấp nhận tin cậy thư mục. Phiên chính tự chạy vai Minh (`.claude/settings.json`).
3. Gõ `/agents` và `/skills` để kiểm tra đã nạp đủ.

## Ra lệnh
- Terminal: `claude`
- Cửa sổ chat: ứng dụng Claude desktop, tab Code, mở đúng thư mục dự án.
- Điện thoại / web: trong phiên gõ `/remote-control` rồi mở claude.ai/code (máy phải đang bật).

| Lệnh | Tác dụng |
|---|---|
| `/du-an-moi <ý tưởng>` | bắt đầu dự án |
| `/giao-viec <yêu cầu>` | giao việc |
| `/duyet G1 ok` | duyệt cổng |
| `/trang-thai` | xem tiến độ |
| `/bao-cao` | báo cáo ngay |
| `/lich-bao-cao hằng ngày 17:27` | đặt lịch báo cáo |

Chat bằng câu thường cũng được.

## Báo cáo định kỳ (Windows)
Sửa `team/lich-bao-cao.conf` (hoặc dùng `/lich-bao-cao`), rồi chạy trong PowerShell tại thư mục dự án:
```
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/cai-lich.ps1 -Xem   # xem trước
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/cai-lich.ps1        # cài
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/cai-lich.ps1 -Go    # gỡ
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/bao-cao.ps1   # chạy thử một lần
```
`-ExecutionPolicy Bypass` chỉ áp dụng cho lần chạy đó, không đổi cài đặt của Windows.

Báo cáo lưu ở `team/bao-cao/`. Muốn gửi về Telegram/Slack, tự tạo file `~/.config/saas-team/bi-mat.env` (ngoài thư mục dự án):
```
TELEGRAM_BOT_TOKEN=...
TELEGRAM_CHAT_ID=...
SLACK_WEBHOOK_URL=...
```
Lưu ý:
- Máy phải bật và bạn đang đăng nhập Windows. Lượt bị lỡ sẽ chạy khi máy sẵn sàng lại.
- Lỗi được ghi ở `team/bao-cao/lich.log`.
- Chỉ cần báo cáo khi đang mở phiên: `/loop 4h /bao-cao`.
- Mỗi lần báo cáo và mỗi agent đều tính vào hạn mức sử dụng của bạn.

## Tùy chỉnh
Đổi tên, model trong `.claude/agents/`; đổi công nghệ mặc định trong `.claude/skills/thiet-ke-he-thong/SKILL.md`.
