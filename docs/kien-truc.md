# Kiến trúc MVP: MISA CukCuk Vending

Mã việc: V-002. Trạng thái: bản nháp 1, chờ chủ dự án duyệt. Ngày: 2026-12-24.
Nguồn: `docs/spec.md` bản nháp 6 (đã duyệt G1, QĐ-008), `team/quyet-dinh.md` QĐ-001 đến QĐ-009 (QĐ-009: làm trước với adapter + mock, tích hợp thật sau). Hợp đồng API chi tiết: `docs/api.md`.

Quy ước: **[Đề xuất]** là lựa chọn của kiến trúc sư, chủ dự án có thể đổi (mục 13). **[Cần tài liệu]** là điểm phụ thuộc tài liệu đối tác/máy chưa có.

## 1. Nguyên tắc thiết kế

1. **Ít thành phần nhất có thể:** một backend Node (API + worker cùng mã nguồn), một PostgreSQL làm cả cơ sở dữ liệu, hàng đợi việc và kênh phát sự kiện. Không Redis, không message broker, không Kubernetes ở MVP.
2. **Máy là nguồn sự thật cho những gì xảy ra tại máy** (tiền mặt nhận, pha thành công/lỗi, tiêu hao); **nền tảng là nguồn sự thật cho cấu hình, thanh toán không tiền mặt, hóa đơn, kế toán**.
3. **Một đường đồng bộ duy nhất cho trực tuyến và ngoại tuyến:** máy luôn ghi sự kiện vào hộp thư đi (outbox) trên máy rồi mới gửi; có mạng thì gửi ngay, mất mạng thì gửi sau. Không có hai luồng code khác nhau cho online/offline.
4. **Mọi thứ liên quan tiền và chứng từ đều idempotent** bằng khóa tự nhiên (mã sự kiện, mã đơn, mã giao dịch đối tác), có ràng buộc UNIQUE trong cơ sở dữ liệu, không chỉ kiểm tra ở code.
5. **Hệ thống ngoài (thanh toán, MISA, AMIS, Lomas, máy) đi qua cổng (port) + bộ chuyển đổi (adapter)** (QĐ-009). Mỗi cổng có 2 bản cài đặt: **Mock/Simulator** (MVP dùng để phát triển, kiểm thử, demo) và **Real** (làm sau khi có tài liệu). Chọn bản nào bằng cấu hình, không sửa code nghiệp vụ (mục 5.4).
6. **Thứ gì có thể đổi theo tài liệu máy/kế toán thì để ở cấu hình** (QĐ-008): danh mục lỗi và mức độ, chu kỳ heartbeat, K, thời gian chờ thanh toán, thời điểm lập hóa đơn, ngưỡng cảnh báo.

## 2. Tổng quan thành phần

```mermaid
flowchart LR
  subgraph May["Máy LE308G-V (Android 7.1, 32 inch)"]
    OD["CukCuk Order<br/>(Android native, Kotlin)"]
    LDB[("SQLite trên máy<br/>đơn, outbox, cache cấu hình")]
    ADP["Lớp tích hợp thiết bị<br/>MachinePort"]
    CTRL["Bộ điều khiển pha chế<br/>Máy làm đá<br/>Thanh toán MDB"]
    OD --- LDB
    OD --> ADP --> CTRL
  end

  subgraph Cloud["Nền tảng (Docker)"]
    PX["Reverse proxy TLS"]
    WEB["apps/web (Next.js)<br/>CukCuk Quản lý + CukCuk Vận hành (PWA)"]
    API["apps/api (Node, Fastify)<br/>REST + SSE + WebSocket thiết bị"]
    WK["Worker (cùng mã apps/api)<br/>pg-boss: hóa đơn, AMIS, Lomas, đối soát, quét heartbeat, hạn dùng"]
    PG[("PostgreSQL<br/>dữ liệu + RLS + hàng đợi + LISTEN/NOTIFY")]
    OBJ[("Lưu trữ đối tượng<br/>tệp đối soát, APK")]
    PX --> WEB
    PX --> API
    API --- PG
    WK --- PG
    API --- OBJ
  end

  QL["Trình duyệt máy tính<br/>Admin, Manager, Kế toán"] --> PX
  VH["Điện thoại<br/>Operator"] --> PX
  OD -- "HTTPS (sự kiện, đồng bộ)<br/>WebSocket (lệnh xuống)" --> PX

  JP["JetPay"] -- webhook --> PX
  MM["Momo"] -- webhook --> PX
  WK --> JP
  WK --> MM
  WK --> MHD["MISA Hóa đơn"]
  WK --> AMIS["AMIS Kế toán"]
  API --> LOM["Lomas/CRM (xác thực voucher)"]
  WK --> LOM
  WK --> MAIL["Dịch vụ email giao dịch"]
```

| Thành phần | Vai trò | Ghi chú |
|---|---|---|
| `apps/web` | Một ứng dụng Next.js chứa 2 khu vực: `/quan-ly` (máy tính) và `/van-hanh` (giao diện điện thoại, cài được như PWA) | Một lần triển khai, dùng chung thành phần UI, xác thực, client API. Vận hành chỉ cần dùng khi có mạng (làm offline là P1, VH-11) |
| `apps/api` | REST cho web, API thiết bị `/device/v1`, webhook thanh toán, SSE cho web, WebSocket cho máy | Fastify + Zod; sinh OpenAPI từ schema Zod |
| Worker | Tiến trình riêng chạy cùng image `apps/api` (`node dist/worker.js`) | pg-boss trên PostgreSQL: hàng đợi gửi lại, lịch hẹn giờ, chạy duy nhất một bản cho việc định kỳ |
| `apps/order-android` **[Đề xuất thêm thư mục]** | Ứng dụng CukCuk Order trên máy | CLAUDE.md hiện chỉ liệt kê `apps/web`, `apps/api`; cần điều phối viên cập nhật cấu trúc |
| `packages/contracts` **[Đề xuất]** | Schema Zod dùng chung web/api, sinh OpenAPI; từ OpenAPI sinh client Kotlin cho Order | Giữ hợp đồng `docs/api.md` và code khớp nhau |
| `tools/device-sim` **[Đề xuất]** | Bộ mô phỏng máy ở mức API (Node CLI) | Phục vụ backend, e2e, đo 3 giây, thử tải; xem mục 5.3 |
| PostgreSQL | Dữ liệu nghiệp vụ, RLS, hàng đợi pg-boss, LISTEN/NOTIFY phát sự kiện realtime giữa các tiến trình | Dịch vụ quản lý (managed) có PITR |

## 3. Công nghệ và lý do

| Lớp | Chọn | Lý do | Phương án đã cân nhắc |
|---|---|---|---|
| Ngôn ngữ web/backend | TypeScript | Mặc định của đội; dùng chung schema giữa web và api | — |
| Web | Next.js (App Router), giao diện responsive | Mặc định của đội; một app cho Quản lý và Vận hành giảm chi phí | Tách 2 app: tốn gấp đôi triển khai, chưa cần |
| Backend | Node.js LTS + Fastify + Zod | Nhẹ, hỗ trợ tốt SSE/WebSocket kết nối dài; Zod cho cả kiểm tra đầu vào lẫn OpenAPI | NestJS: nhiều khuôn mẫu hơn mức cần; API route của Next.js: không hợp kết nối dài và worker |
| ORM | Prisma | Mặc định của đội; migration rõ ràng | RLS dùng qua transaction đặt `set_config` (mục 9.2); truy vấn báo cáo nặng dùng SQL thuần qua `$queryRaw` |
| Cơ sở dữ liệu | PostgreSQL 16 | RLS, JSONB, partial unique index, LISTEN/NOTIFY, hàng đợi trong cùng CSDL | — |
| Hàng đợi/lịch | pg-boss | Chạy trên PostgreSQL sẵn có, có retry, backoff, hẹn giờ, singleton | Redis + BullMQ: thêm một dịch vụ phải vận hành, chưa cần ở quy mô MVP |
| Realtime web | **SSE** (Server-Sent Events) | Chỉ cần đẩy một chiều server→trình duyệt; tự kết nối lại; đi qua proxy HTTP thông thường; thao tác vẫn qua REST | WebSocket cho web: hai chiều không cần thiết |
| Realtime máy | **WebSocket** (OkHttp) cho lệnh xuống; HTTPS cho dữ liệu lên | Máy cần nhận kết quả thanh toán, thay đổi cấu hình, tồn trong < 1 giây; dữ liệu lên qua HTTPS dễ thử lại và idempotent | MQTT: thêm broker; FCM: máy có thể không có Google Play Services |
| Phát sự kiện giữa tiến trình | PostgreSQL LISTEN/NOTIFY | Không thêm hạ tầng; đủ cho vài phiên bản API | Redis pub/sub khi vượt quy mô (mục 11) |
| **CukCuk Order** | **Ứng dụng Android native: Kotlin, minSdk 25 (Android 7.1), Jetpack Compose, Room/SQLite, OkHttp, WorkManager** | Xem 3.1 | Xem 3.1 |
| Đóng gói | Docker, docker compose ở môi trường đầu | Đơn giản, chuyển nhà cung cấp dễ | Kubernetes: thừa cho MVP |

### 3.1 Vì sao CukCuk Order là ứng dụng Android native (QĐ-004)

Ràng buộc: Android 7.1 (API 25) gắn trên máy; phải nói chuyện với bộ điều khiển pha chế, máy làm đá, MDB qua kết nối riêng của máy; bán ngoại tuyến không giới hạn, chịu mất điện; chạy toàn màn hình kiểu ki-ốt, tự khởi động.

| Phương án | Đánh giá |
|---|---|
| Web app chạy trong trình duyệt/WebView | **Loại.** WebView trên máy công nghiệp Android 7.1 thường không có Google Play để cập nhật, có thể kẹt ở phiên bản Chromium đi kèm bản ROM (cũ nhiều năm): thiếu tính năng JS/CSS hiện đại, lỗ hổng bảo mật không vá. Không truy cập trực tiếp cổng serial/USB của bộ điều khiển; IndexedDB không đảm bảo bền khi mất điện như SQLite với `synchronous=FULL` |
| Capacitor/Cordova (vỏ native + WebView) | Giải quyết được truy cập thiết bị bằng plugin native, nhưng vẫn phụ thuộc WebView cũ cho toàn bộ giao diện; mọi phần khó (thiết bị, lưu bền, nền) vẫn phải viết native |
| React Native / Flutter | Khả thi (đều hỗ trợ API 25 tùy phiên bản; cần kiểm tra lại minSdk của bản chọn lúc bắt đầu). Thêm một lớp runtime; lớp thiết bị và lưu bền vẫn viết native. Hợp lý nếu đội không có người Android native |
| **Android native Kotlin** | **Chọn.** Không phụ thuộc WebView; gọi trực tiếp SDK/serial của nhà sản xuất máy; Room/SQLite giao dịch bền; dịch vụ nền đồng bộ; chế độ ki-ốt (Lock Task) và tự khởi động khi bật máy; một ngôn ngữ cho cả UI và lớp thiết bị |

Hệ quả cần lưu ý:
- Đội cần ít nhất một người làm Android/Kotlin. Nếu không có, phương án dự phòng là React Native với lớp thiết bị và lưu bền viết native (chủ dự án chốt, mục 13 câu D1).
- **Chứng chỉ TLS trên Android 7.1:** kho chứng chỉ gốc cũ có thể thiếu CA mới (ví dụ ISRG Root X1 chỉ có từ Android 7.1.1). Ứng dụng nhúng sẵn CA gốc của máy chủ trong `network_security_config`, hoặc máy chủ dùng chứng chỉ từ CA có mặt trong Android 7.0. Bắt buộc kiểm thử trên máy thật.
- **Cập nhật ứng dụng (OTA):** máy không có cửa hàng ứng dụng; cài im lặng cần quyền device owner hoặc ký bằng khóa hệ thống của nhà sản xuất **[Cần tài liệu từ Skyline]**. MVP: máy kiểm tra `GET /device/v1/app-release`, tải APK, cài theo cơ chế nhà sản xuất cho phép.

## 4. Mô hình dữ liệu

### 4.1 Quy tắc chung
- Mọi bảng nghiệp vụ có `tenant_id uuid not null`; RLS bật trên các bảng đó (mục 9.2). Ngoại lệ không có `tenant_id`: `machine_models`, `error_definitions` (danh mục của nền tảng), `payment_method_types`, `platform_admins`.
- Khóa chính `uuid` (v7, sắp theo thời gian). Mã đơn do máy sinh (UUIDv7) để tạo được khi ngoại tuyến.
- **Tiền:** `bigint` đơn vị đồng (VND, không có số lẻ). **Số lượng tồn:** `numeric(14,3)` theo đơn vị tính của mục. **Thời gian:** `timestamptz` (UTC); ngày nghiệp vụ tính theo múi giờ doanh nghiệp (`tenants.timezone`, mặc định `Asia/Ho_Chi_Minh`).
- Bảng sự kiện, sổ cái chỉ thêm, không sửa/xóa (append-only): `device_events`, `stock_movements`, `discards`, `cash_collections`, `error_severity_history`.

### 4.2 Sơ đồ quan hệ chính

```mermaid
erDiagram
  tenants ||--|| legal_entities : "1 pháp nhân (MVP)"
  tenants ||--o{ users : ""
  tenants ||--o{ sites : ""
  sites ||--o{ machines : ""
  machine_models ||--o{ machines : ""
  machines ||--o| devices : "1 màn hình Order hiệu lực"
  users ||--o{ operator_assignments : ""
  operator_assignments }o--|| machines : "hoặc site"
  machines ||--o{ slots : "vị trí chứa"
  materials ||--o{ slots : ""
  slots ||--o{ lots : "tối đa 1 lô active"
  slots ||--o{ stock_movements : "sổ cái tồn"
  products ||--o{ recipe_items : ""
  materials ||--o{ recipe_items : ""
  products ||--o{ option_groups : ""
  option_groups ||--o{ option_levels : ""
  machines ||--o{ menu_items : ""
  products ||--o{ menu_items : ""
  machines ||--o{ orders : ""
  orders ||--o{ order_lines : ""
  orders ||--o{ payments : ""
  orders ||--o| invoices : "tối đa 1 hóa đơn hiệu lực"
  orders ||--o{ other_income : ""
  machines ||--o{ other_income : ""
  orders ||--o| order_resolutions : ""
  machines ||--o{ device_events : ""
  machines ||--o{ machine_errors : ""
  error_definitions ||--o{ tenant_error_overrides : ""
  machines ||--o{ alerts : ""
  machines ||--o{ refill_tickets : ""
  refill_tickets ||--o{ refill_lines : ""
  machines ||--o{ maintenance_tasks : ""
  machines ||--o{ cash_collections : ""
  tenants ||--o{ integration_connections : ""
  tenants ||--o{ payment_connections : ""
  tenants ||--o{ sync_records : ""
```

### 4.3 Thực thể chính

**Doanh nghiệp, người dùng, phân quyền**
| Bảng | Trường chính | Ghi chú |
|---|---|---|
| `tenants` | id, name, status (active/locked), timezone, settings jsonb (heartbeat_period_s, heartbeat_k, payment_timeout_s, pickup_timeout_s, sync_alert_after_min, near_expiry_days_default) | Cấu hình mức doanh nghiệp |
| `legal_entities` | tenant_id, name, tax_code (nullable), address | MVP 1 bản ghi/doanh nghiệp; sẵn khóa ngoại cho nhiều pháp nhân (P1) |
| `users` | tenant_id, email (UNIQUE toàn hệ thống, chữ thường), password_hash (argon2id), full_name, role (admin/manager/accountant/operator), status (invited/active/disabled), auth_provider (`local`, sẵn chỗ cho `misa_id`) | MVP: 1 email thuộc 1 doanh nghiệp |
| `sessions` | user_id, token_hash, expires_at, last_seen_at, ip, user_agent | Phiên phía máy chủ, thu hồi được ngay |
| `invitations`, `password_resets` | token_hash, expires_at, used_at | Dùng một lần, có hạn |
| `operator_assignments` | user_id, site_id hoặc machine_id | Phạm vi Operator; gán theo điểm = mọi máy trong điểm |
| `platform_admins` | email, password_hash, mfa_secret | Ngoài RLS, đăng nhập riêng |

**Điểm bán, máy, thiết bị**
| Bảng | Trường chính | Ghi chú |
|---|---|---|
| `sites` | tenant_id, name, address, status | Không xóa khi còn máy hoạt động |
| `machine_models` | code (`LE308G-V`), name, slot_template jsonb, capabilities jsonb | Danh mục nền tảng; thêm loại máy sau MVP không đổi cấu trúc |
| `machines` | tenant_id, site_id, model_id, serial (UNIQUE toàn hệ thống), name, status (active/inactive), conn_state (online/offline/never), last_seen_at, sell_blocked (bool, suy ra), unsynced_count_reported | `sell_blocked` = có lỗi Nghiêm trọng đang mở |
| `machine_status` | machine_id (PK), sw_version, network_type, signal_dbm, water_temp, water_temp_min/max, water_level_ml, cups_empty, current_action, action_result, controller_comm jsonb, device_time, server_time, reported_at | Bản chụp mới nhất (ghi đè); lịch sử nằm ở `device_events` |
| `devices` | tenant_id, machine_id, credential_hash, status (active/revoked), app_version, activated_by, activated_at, last_token_at | Màn hình Order; tối đa 1 `active`/máy (partial unique index) |
| `device_activation_codes` | machine_id, code_hash, expires_at (15 phút), used_at, created_by | Mã kích hoạt OD-01 |
| `device_events` | tenant_id, machine_id, device_id, event_id (UNIQUE), seq, type, occurred_at (giờ máy), received_at (giờ nền tảng), payload jsonb, processed_at | Nhật ký nhận từ máy; chia partition theo tháng; idempotency theo `event_id` và `(device_id, seq)` |

**Lỗi và cảnh báo**
| Bảng | Trường chính | Ghi chú |
|---|---|---|
| `error_definitions` | model_id, code, group (9 nhóm QĐ-004 + `temperature_range` + `unknown`), description, default_severity (critical/warning/info) | Quản trị nền tảng quản lý (QĐ-008 cho phép chỉnh khi có tài liệu) |
| `tenant_error_overrides` | tenant_id, error_definition_id, severity | Admin doanh nghiệp chỉnh (QL-39) |
| `error_severity_history` | tenant_id, error_definition_id, old, new, changed_by, changed_at | Lịch sử bắt buộc |
| `machine_errors` | tenant_id, machine_id, code, error_definition_id (null nếu chưa định nghĩa), effective_severity, opened_at (giờ máy), received_at, closed_at | Lỗi đang mở/đã đóng; `sell_blocked` tính lại mỗi khi mở/đóng/đổi mức |
| `alerts` | tenant_id, machine_id, type, severity, dedupe_key, status (open/closed), payload jsonb, occurred_at (gốc), created_at (nền tảng nhận), closed_at, close_reason | Partial UNIQUE `(tenant_id, dedupe_key) WHERE status='open'` chống trùng (VH-03) |

**Danh mục, tồn kho, hạn dùng**
| Bảng | Trường chính | Ghi chú |
|---|---|---|
| `materials` | tenant_id, name (UNIQUE trong tenant), kind (coffee_bean/powder/water/cup/lid), unit, unit_cost, stock_method (computed/sensor/threshold_only), low_threshold (nullable → 20% sức chứa), track_expiry, near_expiry_days (mặc định 3), status (active/hidden) | QL-04 |
| `material_cost_history` | material_id, unit_cost, effective_from | Để giá vốn theo thời điểm |
| `slots` | tenant_id, machine_id, code (`bean`, `powder_1..5`, `cup`, `lid`, `water`), material_id, capacity, UNIQUE (machine_id, material_id) | QL-05; giả định 1 nguyên vật liệu 1 vị trí |
| `stock_balances` | slot_id (PK), quantity, status (ok/low/empty), last_movement_at, applied_device_seq | Số dư tính từ sổ cái, cập nhật trong cùng transaction |
| `stock_movements` | tenant_id, slot_id, movement_id (UNIQUE), type (initial/refill/consume/discard/count_adjust/sensor_reading/reset), quantity (± theo đơn vị), unit_cost, source (device/user), ref (order_id/ticket_id/discard_id), occurred_at, recorded_at, device_seq | Sổ cái tồn; idempotent theo `movement_id` |
| `lots` | tenant_id, slot_id, expiry_date, lot_code, status (active/discarded), created_by, created_at, discarded_at | Partial UNIQUE `(slot_id) WHERE status='active'` bảo đảm **1 hộp = 1 lô** (QĐ-003) |
| `discards` | tenant_id, slot_id, lot_id, material_id, quantity, system_quantity, reason (expired/replace/damaged_other), unit_cost, value, user_id, occurred_at, note | Hao hụt (VH-07, QL-20); chỉ thêm ghi chú |

**Thực đơn**
| Bảng | Trường chính | Ghi chú |
|---|---|---|
| `products` | tenant_id, name, price (gồm thuế), tax_rate, status (active/paused), image_url | Đồ uống |
| `recipe_items` | product_id, material_id, quantity | Gồm ly và nắp (mặc định 1 + 1) |
| `option_groups`, `option_levels` | group: product_id, kind (sugar/ice), name; level: name, is_default, sort, device_param jsonb | Không có giá cộng thêm; `device_param` là tham số gửi bộ điều khiển **[Cần tài liệu]** |
| `menu_items` | tenant_id, machine_id, product_id, status, sort | Thực đơn từng máy |
| `config_versions` | machine_id, version, updated_at | Tăng khi thực đơn/vị trí/lỗi/thanh toán của máy đổi; máy so phiên bản để tải lại |

**Đơn hàng, thanh toán, tiền**
| Bảng | Trường chính | Ghi chú |
|---|---|---|
| `orders` | id (máy sinh), tenant_id, machine_id, device_id, display_code, origin (online/offline), status, subtotal, discount, total, voucher_code, occurred_at (giờ máy), **recorded_at (giờ nền tảng nhận lần đầu)**, **business_date (recorded_at theo múi giờ doanh nghiệp)**, invoice_policy (chụp lúc ghi nhận), needs_attention_reason, cost_total | Doanh thu, hóa đơn, AMIS theo `recorded_at`/`business_date` (QĐ-006); tra cứu theo `occurred_at` |
| `order_lines` | order_id, line_no, product_id, product_name, quantity, unit_price, tax_rate, options jsonb, unit_cost_snapshot, brew_status | Giá và giá vốn chụp tại thời điểm bán |
| `payment_method_types` | code (`jetpay`, `momo`, `cash_mdb`, `fake`), kind (qr_transfer/wallet/cash), plugin, status | Danh mục mở rộng bằng dữ liệu (QL-13) |
| `payment_connections` | tenant_id, method_code, credentials_enc (AES-256-GCM), credentials_hint, webhook_secret_enc, status | Mỗi doanh nghiệp tài khoản đối tác riêng, tiền về doanh nghiệp, nền tảng không giữ tiền |
| `machine_payment_methods` | machine_id, method_code, enabled | |
| `payment_intents` | tenant_id, order_id, method_code, amount, provider_ref, qr_payload, expires_at, status (pending/succeeded/failed/expired/late) | 1 intent hiệu lực/đơn |
| `payments` | tenant_id, order_id, method_code, amount, provider_txn_id, bank_ref, status, paid_at, raw jsonb; UNIQUE (method_code, provider_txn_id) | Giao dịch tiền vào; tiền mặt dùng `provider_txn_id` = mã sự kiện máy |
| `webhook_inbox` | provider, connection_id, dedupe_key UNIQUE, signature_ok, headers, body, received_at, processed_at, result | Lưu thô mọi callback trước khi xử lý |
| `other_income` | tenant_id, machine_id, order_id (nullable), amount, reason (overpay/underpay_cancel), occurred_at, recorded_at, reviewed_by/at, note | "Mục khác" (QĐ-006) |
| `order_resolutions` | order_id (UNIQUE), result (refunded_outside/redelivered/no_refund), refund_amount, note, resolved_by, resolved_at | QL-15; không sửa được |
| `voucher_usages` | tenant_id, order_id UNIQUE, code, discount_type (amount/percent), discount_value, discount_amount, lomas_ref, status (applied/redeemed/released) | OD-07 |
| `cash_collections` | tenant_id, machine_id, user_id, from_at, to_at, expected_orders, expected_other, counted, diff, note, unsynced_warning | VH-06 |
| `reconciliation_imports`, `reconciliation_items` | method_code, period, file_key; item: provider_txn_id, amount, match_status (matched/amount_diff/missing_partner/missing_system), reviewed_by/at, note | QL-14 |

**Hóa đơn và đồng bộ ngoài**
| Bảng | Trường chính | Ghi chú |
|---|---|---|
| `integration_connections` | tenant_id, target (misa_einvoice/amis/lomas), config jsonb, credentials_enc, status (not_configured/ok/error), last_success_at | QL-19 |
| `invoices` | tenant_id, order_id, ref_id (gửi MISA làm khóa idempotency), status (not_issued/waiting/issued/error/needs_adjustment), invoice_no, invoice_date, lookup_url, amount, attempts, last_error | Partial UNIQUE `(order_id) WHERE status <> 'cancelled'` → tối đa 1 hóa đơn hiệu lực |
| `sync_records` | tenant_id, target, entity_type (order/other_income/voucher/customer), entity_id, desired_version, synced_version, status (pending/synced/error/waiting_connection), attempts, next_attempt_at, last_error, last_attempt_at, order_key (recorded_at); UNIQUE (tenant_id, target, entity_type, entity_id) | Một dòng/đối tượng/đích; đổi trạng thái chỉ tăng `desired_version` → không trùng, không ghi đè ngược |

**Việc vận hành**
| Bảng | Trường chính | Ghi chú |
|---|---|---|
| `refill_tickets` | tenant_id, machine_id, assignee_id, status (assigned/done/cancelled), created_by, done_at, direct (bool) | `direct=true` cho ghi nhận trực tiếp không có phiếu |
| `refill_lines` | ticket_id, slot_id, planned_qty, actual_qty, water_bottles, discard_id, lot_id | |
| `maintenance_tasks` | tenant_id, machine_id, type (cleaning/maintenance/incident), status (new/assigned/done), assignee_id, due_at, description, done_by, done_at, note, self_reported | QL-10, VH-05 |

### 4.4 Trạng thái đơn

```mermaid
stateDiagram-v2
  [*] --> pending_payment
  pending_payment --> paid: đủ tiền / đối tác xác nhận
  pending_payment --> failed_expired: hết giờ / hủy / bị từ chối
  paid --> preparing: máy bắt đầu
  preparing --> ready: pha xong
  ready --> picked_up: lấy đồ / hết 2 phút
  paid --> needs_attention: pha lỗi
  preparing --> needs_attention: lỗi giữa chừng / mất điện không rõ kết quả
  pending_payment --> needs_attention: tiền về muộn / sai số tiền
  failed_expired --> needs_attention: tiền về sau khi hết hạn
  needs_attention --> resolved: Manager xử lý (QL-15)
```

Ánh xạ tên hiển thị: Chờ thanh toán, Đã thanh toán, Đang chuẩn bị, Sẵn sàng nhận, Đã nhận, Thất bại/Hết hạn, Cần xử lý, Đã xử lý. Chuyển trạng thái chỉ đi tiến; máy chủ từ chối chuyển lùi (trừ hai cạnh vào `needs_attention`).

## 5. Lớp tích hợp thiết bị và bộ mô phỏng

### 5.1 Lớp adapter trên máy
Trong `apps/order-android`, phần nghiệp vụ chỉ gọi interface `MachinePort`; không biết giao thức cụ thể.

```kotlin
interface MachinePort {
  val events: Flow<MachineEvent>          // lỗi, hết lỗi, nhiệt độ, nước, cờ ly, tiền nhận, tiến trình pha
  suspend fun identity(): DeviceIdentity  // serial, model, sw_version
  suspend fun status(): TechStatus
  suspend fun brew(cmd: BrewCommand): BrewResult   // 1 cốc: công thức + tham số đường/đá
  suspend fun cashEnable(maxAmount: Long); suspend fun cashDisable()
}
```

| Adapter | Dùng khi | Ghi chú |
|---|---|---|
| `Le308gAdapter` (Real, làm sau) | Có tài liệu/SDK của Skyline | Giao thức thật (serial/USB/TCP nội bộ hoặc SDK của hãng) **[Cần tài liệu]**. Tách thành 3 driver con: pha chế, máy làm đá, MDB |
| `SimulatedMachineAdapter` (Mock, MVP) | Phát triển, kiểm thử, demo, chạy thử trên màn hình thật khi chưa có tài liệu | Chạy trong app; có bảng điều khiển ẩn (bản debug/staging) và nhận kịch bản tự động; khả năng ở mục 5.3 |
| `RemoteMachineAdapter` **[tùy chọn]** | Nếu thực tế màn hình kết nối máy qua mạng nội bộ (QĐ-002.1) | Cùng interface, transport TCP/HTTP nội bộ |

Chọn adapter bằng cấu hình `machine.adapter = simulator | le308g` (flavor build hoặc cấu hình máy tải từ nền tảng); code nghiệp vụ chỉ nhận `MachinePort` qua dependency injection.

Quy tắc ở lớp nghiệp vụ, không phụ thuộc adapter: ghi trạng thái xuống SQLite **trước** khi ra lệnh (bật nhận tiền, pha); mọi `MachineEvent` được ghi thành sự kiện outbox trong cùng transaction với thay đổi trạng thái đơn.

### 5.2 Ứng dụng Order: lưu bền và khôi phục
- SQLite (Room) chế độ WAL, `synchronous=FULL` cho các bảng `orders`, `order_lines`, `outbox`, `cash_credits`; mỗi thay đổi trạng thái là một transaction đã commit trước khi thao tác thiết bị.
- Mỗi tiền nhận từ MDB (từng tờ/xu) được ghi ngay thành `cash_credit` → không mất tiền đã ghi khi mất điện.
- Khi khởi động: đơn `pending_payment` có tiền mặt đã nhận → xử lý như hủy (ghi mục khác "thiếu/hủy"); đơn `paid`/`preparing` chưa có kết quả pha → `needs_attention` (OD-10, khớp spec).
- Bộ nhớ: "không giới hạn" bị chặn bởi dung lượng máy **[Cần tài liệu dung lượng]**; ước lượng thô 1 đơn kèm sự kiện vài KB. Máy báo `storage_free` trong heartbeat; dưới 20% thì cảnh báo; **không bao giờ xóa đơn chưa được nền tảng xác nhận**; đơn đã xác nhận giữ 30 ngày rồi dọn.
- Đồng hồ: lưu `device_time` và độ lệch so với giờ máy chủ ở mỗi heartbeat; đơn ngoại tuyến mang `occurred_at` giờ máy + `clock_offset_ms` gần nhất; lệch > 5 phút thì nền tảng gắn cờ "giờ máy lệch".

### 5.3 Bộ mô phỏng máy (QĐ-009)
Hai lớp mô phỏng dùng chung một danh sách kịch bản:
- **Trong app Order** (`SimulatedMachineAdapter`): giả lập phần cứng dưới `MachinePort`, chạy trọn luồng UI + lưu bền + đồng bộ trên màn hình thật hoặc trình giả lập Android.
- **Ở mức API** (`tools/device-sim`, bên dưới): giả lập cả màn hình Order, để backend/web/e2e làm việc không cần Android.

Khả năng bắt buộc:
| Nhóm | Kịch bản |
|---|---|
| Pha chế | Pha thành công từng cốc (có thời gian từng bước: xay, pha, rót); thất bại trước khi bắt đầu; lỗi giữa chừng có báo tiêu hao thực tế và không báo ("chưa rõ"); áp tham số đường/đá |
| Lỗi | Mã lỗi thuộc 9 nhóm QĐ-004 (Power, FlowMeter, WaterSupply, WaterPump, Grinder, TempSensor, NTC, Brewer, Communication), mỗi nhóm có mã mẫu ở các mức Nghiêm trọng/Cảnh báo/Thông tin; mã chưa định nghĩa; hết lỗi; nhiệt độ nước ngoài khoảng |
| Tồn, cảm biến | Đặt/giảm lượng nước (cảm biến, ml); cờ hết ly; tiêu hao theo công thức; đặt tồn ban đầu |
| Kết nối | Heartbeat theo chu kỳ; dừng heartbeat (mất điện/mất mạng); mất internet N phút/giờ rồi nối lại (đồng bộ dồn); ngắt giữa lô đồng bộ; gửi trùng lô; lệch đồng hồ máy; khởi động lại giữa lúc pha hoặc giữa lúc nhận tiền |
| Tiền mặt MDB | Đưa đủ, thừa, thiếu đến hết giờ, hủy sau khi đã bỏ tiền, nhiều tờ liên tiếp, máy báo không nhận tiền mặt |
| Quy mô | Nhiều máy song song (thử tải, đo 3 giây) |

Kịch bản dạng tệp YAML (ví dụ `offline-2h-cash-overpay.yaml`), dùng chung cho cả hai lớp, QA tự thêm được.

#### Bộ mô phỏng ở mức API (`tools/device-sim`)
CLI Node dùng chính hợp đồng `/device/v1`: kích hoạt bằng mã, gửi heartbeat, sự kiện lỗi/nhiệt độ/nước, tạo đơn tiền mặt và không tiền mặt, giả lập mất mạng N giờ rồi xả lô sự kiện, gửi trùng, ngắt giữa chừng, nhiều máy song song.
Mục đích: (1) backend và web làm việc không cần Android; (2) kiểm thử e2e các tiêu chí OD-10, QL-12, VH-03; (3) đo độ trễ cảnh báo 3 giây; (4) thử tải.
### 5.4 Cổng tích hợp: hợp đồng nội bộ chung (QĐ-009)

Mọi cổng (máy, thanh toán, hóa đơn, kế toán, CRM) theo cùng quy ước, để luồng nghiệp vụ chạy trọn với mock và khi có tài liệu chỉ viết thêm adapter Real.

**Chọn bản cài đặt bằng cấu hình** (biến môi trường, mặc định theo môi trường; ghi đè được theo kết nối từng doanh nghiệp qua `integration_connections.config.impl` / `payment_connections.config.impl` để thử Real cho 1 doanh nghiệp):
```
INTEGRATION_EINVOICE=mock      # mock | misa
INTEGRATION_ACCOUNTING=mock    # mock | amis
INTEGRATION_CRM=mock           # mock | lomas
PAYMENT_JETPAY=mock            # mock | real
PAYMENT_MOMO=mock              # mock | real
```
Production từ chối khởi động nếu có cổng `mock` mà chưa bật `ALLOW_MOCK_IN_PROD` (chống bán thật với mock).

**Kết quả chuẩn của mọi lời gọi ra ngoài:**
| Loại | Ý nghĩa | Hành vi nghiệp vụ |
|---|---|---|
| `ok` | Đối tác xác nhận | Cập nhật trạng thái, `synced_version` |
| `rejected` | Lỗi nghiệp vụ, thử lại vô ích (dữ liệu sai, voucher hết hạn, cấu hình sai) | `error` + lý do; chờ sửa và thử lại tay |
| `retryable` | Lỗi tạm, chắc chắn chưa xử lý (5xx, giới hạn tần suất, mạng) | Thử lại theo backoff |
| `unknown` | Timeout sau khi đã gửi, không biết đối tác xử lý chưa | Trước khi gửi lại gọi `findByRef`/`queryStatus`; cổng không có tra cứu thì gửi lại cùng khóa idempotency |

**Idempotency:** mọi lời gọi tạo dữ liệu mang khóa ổn định do nền tảng sinh: thanh toán `order_id + method`, hóa đơn `invoices.ref_id`, AMIS `order_id + version`, Lomas redeem `order_id`. Mock **phải** thực thi đúng quy tắc này (gửi lại cùng khóa → cùng kết quả, không tạo bản ghi mới) để kiểm thử "không trùng" có ý nghĩa.

**Retry:** chính sách chung pg-boss 1, 5, 15, 30, 60 phút rồi chờ xử lý tay; timeout mặc định 10 giây (xác thực voucher 5 giây vì Buyer đứng chờ).

**Hợp đồng từng cổng:**
| Cổng | Vào | Ra | Lỗi riêng |
|---|---|---|---|
| `PaymentProvider.createIntent` | order_id, amount, expires_in, connection | provider_ref, qr_payload, expires_at | `rejected` (cấu hình sai), `retryable` |
| `PaymentProvider.verifyWebhook` | headers, body thô, connection | `{provider_ref, provider_txn_id, amount, status: succeeded/failed, paid_at, bank_ref}` hoặc null (chữ ký sai) | — |
| `PaymentProvider.queryStatus` | provider_ref | pending / succeeded (amount, txn_id) / failed / expired | `retryable` |
| `EInvoicePort.issue` | ref_id, bên bán (tên, MST), dòng (tên, SL, đơn giá gồm thuế, thuế suất, giảm phân bổ), tổng thực thu, phương thức, invoice_date | invoice_no, series, issued_at, lookup_url | `rejected` (thiếu MST...) |
| `EInvoicePort.findByRef` | ref_id | invoice hoặc not_found | — |
| `AccountingPort.upsertSale` | external_id (order_id), version, các trường QL-17 | ok (đối tác bỏ qua version cũ hơn) | — |
| `AccountingPort.upsertOtherIncome` | external_id, amount, reason, máy, thời điểm | ok | — |
| `CrmPort.validateVoucher` | code, machine, order_total | valid (amount/percent, value, customer?) / invalid (not_found/expired/used/not_applicable) | timeout → Order báo "không áp được" |
| `CrmPort.redeemVoucher` / `releaseVoucher` | code, order_id | ok / already_redeemed (cùng order_id coi là ok) | — |
| `CrmPort.pushVoucherUsage` / `upsertCustomer` | order_id, version, dữ liệu QL-18 | ok | — |
| `MachinePort` | mục 5.1 | sự kiện mục 5.3 | theo danh mục lỗi |

**Mock thanh toán, hóa đơn, AMIS, Lomas — kịch bản bắt buộc:** thành công; thất bại (từ chối); timeout (`unknown`, đối tác thực ra đã xử lý hoặc chưa); lỗi tạm rồi thành công ở lần thử thứ N. Riêng thanh toán thêm: callback trễ (sau khi đơn hết hạn), callback trùng nhiều lần, callback sai số tiền, không có callback (phải nhờ `queryStatus`), chữ ký sai. Cách chọn kịch bản:
- Theo dữ liệu (dùng trong e2e): số tiền đơn có 2 chữ số cuối `01` → thất bại, `02` → callback trễ 4 phút, `03` → callback trùng 3 lần, `04` → sai số tiền, `05` → timeout, `06` → không callback; voucher `MOCK-EXPIRED`, `MOCK-USED`, `MOCK-TIMEOUT`, `MOCK-PCT10`, `MOCK-AMT5000`; pháp nhân có tên chứa `[mock-fail]` → hóa đơn bị từ chối.
- API điều khiển mock, chỉ bật ngoài production (`docs/api.md` mục 11): ép kết quả lần gọi kế tiếp, bắn callback thủ công có `delay_s`, `repeat`, `amount`.
- Mock thanh toán gọi đúng endpoint webhook thật `/webhooks/payments/{method}/{connection_id}` kèm chữ ký HMAC giả lập, để luồng webhook được kiểm thử như thật.
- Mock lưu những gì nhận được (hóa đơn "đã lập", bản ghi AMIS, voucher đã dùng) vào bảng `mock_store` để test khẳng định không trùng; trang kết nối hiển thị nhãn "MOCK" khi cổng đang là mock.

## 6. Luồng chính

### 6.1 Đặt và pha đồ uống (trực tuyến hay ngoại tuyến đều vậy)
1. Order tính "bán được" **ngay trên máy** từ cache: thực đơn, công thức, số dư tồn từng vị trí, hạn lô, lỗi Nghiêm trọng đang mở, phương thức thanh toán bật (spec 3.3). Tính lại khi có sự kiện tồn/lỗi/cấu hình và theo đồng hồ (mốc hết hạn) → đồ uống chuyển "tạm hết" tức thì (OD-02, < 3 giây).
2. Buyer chọn đồ uống, đường/đá → Order tạo đơn `pending_payment` (UUIDv7, `occurred_at`), ghi SQLite + sự kiện `order.created` vào outbox.
3. Thanh toán (6.2). Khi `paid`: với từng cốc, Order gửi `brew` cho bộ điều khiển; ghi `brew.started`, `brew.succeeded`/`brew.failed` (kèm tiêu hao thực tế nếu máy báo).
4. Pha thành công → trừ tồn trên máy theo công thức (sự kiện `stock.consumed` với `movement_id`); hết các cốc → `ready` → `picked_up`.
5. Lỗi → `needs_attention`, màn hình hiện mã đơn + cách liên hệ (OD-09).
6. Outbox gửi lên nền tảng; nền tảng xử lý, cập nhật tồn, tạo cảnh báo, xếp hóa đơn/AMIS/Lomas.

### 6.2 Thanh toán

**Kiến trúc plugin:** mỗi phương thức là một lớp cài `PaymentProvider` và đăng ký theo `code` trong `payment_method_types`:

```ts
interface PaymentProvider {
  code: string;                                    // 'jetpay' | 'momo' | 'cash_mdb' | 'fake'
  kind: 'qr_transfer' | 'wallet' | 'cash';
  createIntent(ctx, order, conn): Promise<{ providerRef: string; qrPayload?: string; deeplink?: string; expiresAt: Date }>;
  verifyWebhook(req, conn): Promise<VerifiedNotice | null>;   // kiểm chữ ký, trả null nếu sai
  queryStatus(providerRef, conn): Promise<ProviderStatus>;    // hỏi lại đối tác
  parseReconciliationFile(buf): Promise<ReconRow[]>;          // QL-14
}
```
Đơn, giao dịch, báo cáo, đối soát chỉ dùng `method_code` → thêm phương thức không đổi cấu trúc (QL-13; kiểm thử bằng plugin `fake`). Mỗi `code` có bản `mock` và `real` chọn bằng cấu hình (mục 5.4); MVP chạy `jetpay`, `momo` bằng mock.

**JetPay/Momo (cần internet):**
1. Order `POST /device/v1/orders/{id}/payment-intents` (Idempotency-Key = mã đơn + phương thức). API gọi `createIntent` bằng thông tin kết nối của doanh nghiệp, trả QR/mã, `expires_at` (mặc định 3 phút).
2. Đối tác gọi webhook `POST /webhooks/payments/{method}/{connection_id}`. API: lưu thô vào `webhook_inbox` (UNIQUE dedupe) → kiểm chữ ký → **gọi `queryStatus` hỏi lại đối tác** (không tin một mình webhook) → so số tiền → trong một transaction: thêm `payments` (UNIQUE `method_code, provider_txn_id`) và chuyển đơn `paid`. Trả 200 cả khi trùng.
3. Đẩy `payment.succeeded` qua WebSocket xuống máy; máy không nhận được thì tự hỏi `GET /device/v1/orders/{id}/payment` mỗi 2 giây.
4. **Chống tranh chấp hết giờ:** máy không tự đóng đơn không tiền mặt; khi hết giờ máy gọi `POST /device/v1/orders/{id}/cancel`; máy chủ chuyển `failed_expired` chỉ khi chưa `paid` (khóa dòng). Nếu đã `paid` thì trả về `paid` và máy pha. Máy mất mạng đúng lúc đó: màn hình "đang kiểm tra", sau 30 giây coi như hết hạn tại máy; nếu sau đó tiền về thì máy chủ chuyển đơn `needs_attention` + cảnh báo (OD-04).
5. Tiền về muộn hoặc sai số tiền → `needs_attention`, không pha, cảnh báo (OD-04/05).
6. Không có webhook trong cửa sổ chờ: worker gọi `queryStatus` định kỳ (dự phòng).

**Tiền mặt qua MDB (trực tuyến và ngoại tuyến như nhau, xử lý trên máy):**
1. Màn hình cảnh báo không trả tiền thừa, Buyer xác nhận (OD-06) → `cashEnable`.
2. Mỗi lần tiền vào → `cash_credit` ghi bền + sự kiện `cash.credited`.
3. Đủ → `paid`; dư → `paid` + `other_income(overpay)`; hết giờ/hủy khi đã có tiền → `failed_expired` + `other_income(underpay_cancel)`. Tất cả là sự kiện trong outbox; nền tảng tạo `payments` với `provider_txn_id` = mã sự kiện (idempotent).

**Nền tảng không giữ tiền:** tiền JetPay/Momo về tài khoản đối tác của doanh nghiệp; nền tảng chỉ lưu thông tin kết nối đã mã hóa và kết quả giao dịch. Hoàn tiền là thủ công ngoài hệ thống ở MVP (QL-15).

**Hỗ trợ quốc gia:** JetPay và Momo là đối tác do chủ dự án chỉ định cho thị trường Việt Nam (QĐ-002); chưa có tài liệu API trong repo, cần xác nhận khả năng: tạo QR động theo đơn, webhook có chữ ký, API hỏi trạng thái, tệp đối soát (mục 12).

### 6.3 Ngoại tuyến và đồng bộ (QĐ-005, QĐ-006)

```mermaid
sequenceDiagram
  participant M as Order (SQLite outbox)
  participant A as API /device/v1
  participant D as PostgreSQL
  participant W as Worker
  Note over M: Mất mạng: vẫn bán tiền mặt, ghi sự kiện seq 101..5000
  M->>A: POST /sync/events (lô seq 101..300, event_id)
  A->>D: INSERT device_events ON CONFLICT (event_id) DO NOTHING
  A->>D: Xử lý theo seq: upsert orders (recorded_at = now() nếu mới), payments, other_income, stock_movements
  A-->>M: ack_seq = 300, applied_stock_seq
  Note over M: Mất mạng giữa chừng: gửi lại từ 301 (hoặc lại 101..300, bị bỏ qua vì trùng)
  A->>W: NOTIFY / job: hóa đơn, AMIS, Lomas cho đơn mới ghi nhận
```

- Mỗi sự kiện có `event_id` (UUIDv7) và `seq` tăng dần theo màn hình. Máy gửi theo lô (≤ 200 sự kiện), theo thứ tự `seq`, chỉ xóa khỏi outbox khi đã nhận `ack_seq`.
- Máy chủ: chèn với `ON CONFLICT DO NOTHING` (không trùng), xử lý theo `seq` liền mạch; thiếu `seq` thì giữ các sự kiện sau chờ bù và báo `missing_from` (không mất, giữ thứ tự). Đơn upsert theo `orders.id` do máy sinh.
- **Thời điểm ghi nhận:** `orders.recorded_at` = lúc máy chủ nhận sự kiện đầu tiên của đơn; `business_date` tính từ `recorded_at`. Đơn trực tuyến cũng dùng cùng quy tắc (lệch vài giây), nên hóa đơn, AMIS, doanh số luôn theo ngày đồng bộ và không bao giờ sửa số của ngày đã qua (QĐ-006). `occurred_at` giữ nguyên để tra cứu.
- Hóa đơn/AMIS/Lomas chỉ được xếp hàng **sau** khi đơn đã ghi vào PostgreSQL (OD-10).
- Cảnh báo phát sinh lúc mất mạng đến cùng lô sự kiện, tạo cảnh báo với `occurred_at` gốc, `created_at` = lúc nhận.
- Kích thước lô và nén gzip giúp đồng bộ hàng nghìn đơn trên 3G.

**Tồn kho hội tụ giữa máy và nền tảng:** tồn là tổng sổ cái `stock_movements`, mỗi dòng có `movement_id` duy nhất. Tiêu hao do máy sinh; tiếp/xả/kiểm đếm do người dùng sinh trên nền tảng. Nền tảng gửi xuống máy bản chụp số dư kèm `applied_device_seq` (sự kiện tiêu hao cuối cùng của máy đã cộng vào); máy hiển thị = bản chụp − tiêu hao cục bộ có `seq` > `applied_device_seq`. Kết quả hai bên luôn hội tụ khi có mạng, không phụ thuộc thứ tự đến.
Hạn chế: tiếp liệu làm trên CukCuk Vận hành khi máy đang mất mạng thì máy chỉ biết khi có mạng lại; trong lúc đó đồ uống có thể vẫn "tạm hết" (câu D6 mục 13).

### 6.4 Cảnh báo realtime ≤ 3 giây (QĐ-007, QĐ-008)

```mermaid
sequenceDiagram
  participant M as Máy
  participant A as API
  participant D as PostgreSQL
  participant S as SSE hub (mọi phiên bản API)
  participant U as Quản lý / Vận hành đang mở
  M->>A: POST /device/v1/events (machine.error_raised) [T1 = received_at]
  A->>D: TX: device_events, machine_errors, tính mức (override ?? default ?? critical), alerts upsert theo dedupe_key, pg_notify('rt', {tenant, alert_id})
  D-->>S: NOTIFY
  S->>S: Lọc người nhận: tenant + vai trò + phạm vi Operator
  S-->>U: event: alert.opened [T2 hiển thị]
```

- Ngân sách: xử lý ghi ≤ 300 ms, NOTIFY → SSE ≤ 200 ms, mạng + vẽ ≤ 1 giây; còn dư cho mạng di động. Mục tiêu đo: p99 (T2 − T1) ≤ 3 giây bằng `tools/device-sim` + trình duyệt tự động.
- **Kênh đẩy:** web dùng SSE `GET /api/v1/stream` (cookie phiên); gửi `ping` mỗi 15 giây giữ kết nối; tự kết nối lại với `Last-Event-ID`, máy chủ phát lại sự kiện từ bảng `alerts`/`realtime_log` (giữ 1 giờ) để không sót khi mạng chập chờn.
- **Heartbeat và mất kết nối:** máy gửi `POST /device/v1/heartbeat` mỗi `heartbeat_period_s` (đề xuất 30 giây, cấu hình được). Worker quét mỗi 1 giây: máy `online` có `last_seen_at < now − K × chu kỳ` → chuyển `offline`, tạo cảnh báo "Mất kết nối" (tạo trong vòng ≤ 1 giây sau mốc, rồi đẩy như trên). Heartbeat trở lại → `online`, tự đóng cảnh báo. Thời gian phát hiện mất kết nối = K × chu kỳ (90 giây với giá trị đề xuất), không phải 3 giây; yêu cầu 3 giây tính từ mốc đó (VH-03).
- **Danh mục lỗi cấu hình được:** mức hiệu lực = `tenant_error_overrides` ?? `error_definitions.default_severity`; mã chưa định nghĩa → Nghiêm trọng + cảnh báo "mã lỗi chưa định nghĩa". Nhiệt độ ngoài khoảng là mã ảo `TEMP_OUT_OF_RANGE` dùng cùng cơ chế. Đổi mức → tính lại `sell_blocked` các máy có lỗi đang mở, tăng `config_versions`, đẩy `config.updated` xuống máy (QL-39). Máy cũng giữ bản danh mục để chặn bán khi ngoại tuyến.
- **Cảnh báo theo thời gian** (sắp hết hạn, hết hạn): khi lô được tạo, worker hẹn 2 việc pg-boss đúng mốc (đầu ngày cảnh báo, hết ngày hạn theo múi giờ doanh nghiệp) + quét dự phòng mỗi phút.
- **Cảnh báo tồn:** tính trong transaction xử lý `stock.consumed` / `sensor_reading` / tiếp liệu: vượt ngưỡng xuống → mở "sắp hết"/"hết"; vượt ngưỡng lên → đóng.
- **Chống trùng:** `dedupe_key` dạng `low:{slot_id}`, `err:{machine_id}:{code}`, `offline:{machine_id}`; "hết hạn" đóng "sắp hết hạn" cùng lô.
- **Phụ thuộc máy (Q3 spec):** 3 giây tính từ lúc nền tảng nhận. Order gửi sự kiện lỗi/tồn ngay khi lớp adapter nhận, không chờ heartbeat; nếu bộ điều khiển chỉ cho đọc trạng thái theo chu kỳ thì adapter hỏi (poll) mỗi 1 giây **[Cần tài liệu]**.
- Đẩy ngoài ứng dụng (Web Push/email) là P1 (VH-08); kiến trúc sẵn chỗ: thêm bộ gửi vào hàng đợi cảnh báo.

### 6.5 Tiếp liệu và xả lô (QĐ-003, VH-04, VH-07)
- Một endpoint nguyên tử `POST /api/v1/slots/{id}/restock`: trong một transaction — kiểm phạm vi Operator, nếu vị trí theo dõi hạn và còn tồn > 0 thì **bắt buộc** có khối `discard` với `confirmed_empty=true` (thiếu → `409 DISCARD_REQUIRED`); ghi `discards`, đóng lô cũ, `stock_movements` (discard, count_adjust nếu lượng xả ≠ tồn, refill), tạo lô mới (partial unique bảo đảm 1 lô active), đóng cảnh báo liên quan, tăng phiên bản tồn, đẩy xuống máy. Không tạo cảnh báo "hết" tạm giữa hai bước.
- Xả mà chưa tiếp: `POST /api/v1/slots/{id}/discard` → tồn 0, cảnh báo "hết".
- Ly, nắp: cộng dồn, không hạn, không xả. Nước: ghi lần thay bình; tồn chờ số cảm biến tiếp theo ("đang chờ số đo").
- Kiểm đếm: `POST /api/v1/slots/{id}/count` → `count_adjust` = số đếm − số dư hiện tại trên nền tảng, kèm lý do.
- Phiếu tiếp: các dòng phiếu gọi cùng logic trên; phiếu chỉ `done` khi mọi dòng hợp lệ.

### 6.6 Hóa đơn, AMIS, Lomas

**Cổng tích hợp (port) và adapter:**
| Port | Phương thức | Adapter MVP |
|---|---|---|
| `EInvoicePort` | `issue(invoiceRequest, refId)`, `findByRef(refId)`, `getStatus(invoiceNo)` | MVP: `MockEInvoiceAdapter`; sau: `MisaEInvoiceAdapter` |
| `AccountingPort` | `upsertSale(saleRecord{externalId, version, ...})`, `upsertOtherIncome(...)` | MVP: `MockAccountingAdapter`; sau: `AmisAccountingAdapter` |
| `CrmPort` | `validateVoucher(code, order)`, `redeemVoucher(code, orderId)`, `releaseVoucher(code, orderId)`, `upsertCustomer(...)`, `pushVoucherUsage(...)` | MVP: `MockCrmAdapter`; sau: `LomasAdapter` |

Hợp đồng vào/ra, loại lỗi, idempotency, kịch bản mock: mục 5.4.

**Hàng đợi gửi lại dùng chung (`sync_records` + pg-boss):**
- Mỗi khi đơn đổi trạng thái có ý nghĩa với đích (ghi nhận, `failed_expired`, `needs_attention`, `resolved`, hoàn tiền, có số hóa đơn), cùng transaction tăng `desired_version` của dòng `sync_records` tương ứng. Worker lấy dòng `synced_version < desired_version`, đọc **trạng thái mới nhất** của đối tượng, gửi kèm `externalId` (mã đơn) và `version`; thành công → `synced_version = version đã gửi`. Gửi trùng hay gửi muộn không ghi đè trạng thái mới (QL-17).
- Thứ tự: mỗi (tenant, đích) xử lý tuần tự theo `order_key = recorded_at` (pg-boss singleton theo khóa); dòng lỗi chặn các dòng sau của cùng đối tượng, không chặn đối tượng khác **[Đề xuất; nếu AMIS yêu cầu thứ tự tuyệt đối thì chặn cả hàng]**.
- Thử lại: 1, 5, 15, 30, 60 phút (tự động trong ~1 giờ, khớp giả định spec), sau đó `error` chờ thử lại tay; quá `sync_alert_after_min` → cảnh báo Admin/Manager. Chưa kết nối → `waiting_connection`; khi kết nối xong, đẩy toàn bộ theo thứ tự.
- Gọi thất bại không rõ kết quả (timeout): trước khi gửi lại, gọi `findByRef`/truy vấn theo `externalId` nếu đối tác hỗ trợ, để không tạo hóa đơn trùng.

**Hóa đơn điện tử (QL-16):**
- Chính sách (`immediate` / `after_delivery` mặc định / `end_of_day@HH:mm` / `manual`) chụp vào `orders.invoice_policy` lúc ghi nhận → đổi cấu hình chỉ áp đơn sau.
- Đủ điều kiện: đơn `paid` (hoặc `ready/picked_up` với `after_delivery`, hoặc `resolved: redelivered`); không lập cho `failed_expired`, `needs_attention` chưa giải quyết, `other_income`.
- Nội dung: pháp nhân, từng dòng (tên, SL, đơn giá gồm thuế, thuế suất), tổng = **số tiền thực thu sau voucher**, giảm voucher phân bổ theo tỷ lệ giá trị dòng, phần lẻ dồn vào dòng cuối **[Giả định Q2]**; `invoice_date` = `business_date` (ngày đồng bộ, QĐ-006).
- Đơn đã lập theo `immediate` rồi chuyển `needs_attention` → hóa đơn `needs_adjustment` + cảnh báo Kế toán.
- Thiếu mã số thuế/kết nối → `waiting`; bổ sung xong worker tự gửi.

**AMIS (QL-17):** gửi bản ghi đơn kèm trạng thái theo `recorded_at`; khoản `other_income` gửi dạng "thu khác" **[Giả định]**.

**Lomas (QL-18, OD-07):**
- Xác thực voucher là gọi đồng bộ từ máy → API → Lomas (timeout 5 giây; lỗi → "không áp được", Buyer mua giá gốc). API tính số tiền giảm (làm tròn VND), từ chối khi giảm ≥ tổng đơn.
- Đơn `paid` → `redeemVoucher` (khóa idempotency = mã đơn) qua hàng đợi; đơn hết hạn/hủy → `releaseVoucher`; đổi trạng thái sau đó → `pushVoucherUsage` cập nhật. Đơn không có voucher và không có thông tin khách → không tạo `sync_records` cho Lomas.

**Màn hình trạng thái đồng bộ:** đọc từ `integration_connections` + đếm `sync_records`/`invoices` theo trạng thái (QL-19).

**Đăng nhập chung hệ sinh thái MISA:** không tự quyết; phương án ở mục 13 câu D3.

## 7. Xác thực và phân quyền

### 7.1 Người dùng (Quản lý, Vận hành)
- Email + mật khẩu (argon2id), phiên phía máy chủ: cookie `HttpOnly; Secure; SameSite=Lax`, hết hạn sau 12 giờ không hoạt động (Vận hành: 30 ngày nhớ đăng nhập trên điện thoại **[Đề xuất]**). Web và API cùng tên miền gốc nên dùng cookie trực tiếp; yêu cầu thay đổi dữ liệu bắt buộc header `X-Requested-With` để chống CSRF.
- Đăng nhập sai: thông báo chung; giới hạn 5 lần/15 phút/email+IP. Đặt lại mật khẩu: token ngẫu nhiên 32 byte, lưu hash, dùng một lần, hạn 30 phút.
- Vô hiệu hóa người dùng/đổi vai trò: xóa mọi phiên → có hiệu lực ở thao tác tiếp theo (QL-02).
- Quản trị nền tảng: ứng dụng riêng (đường dẫn nội bộ), MFA bắt buộc, mọi thao tác ghi nhật ký.

### 7.2 Vai trò (chặn ở máy chủ)
| Quyền | Admin | Manager | Kế toán | Operator |
|---|---|---|---|---|
| Người dùng, kết nối, cấu hình thanh toán | Có | — | — | — |
| Điểm bán, máy | Có | Xem | — | Xem máy phụ trách |
| Danh mục NVL, vị trí chứa, thực đơn | Có | Có | — | — |
| Giám sát, tồn, cảnh báo | Có | Có | — | Máy phụ trách |
| Phiếu tiếp, tác vụ (giao) | Có | Có | — | — |
| Tiếp liệu, xả lô, kiểm đếm, vệ sinh, thu tiền mặt | — | — | — | Máy phụ trách |
| Doanh số | Có | Có | Có | — |
| Giá vốn, lãi gộp, giá trị hao hụt | Có | — | Có | — |
| Đối soát, mục khác | Có | Có | Có | — |
| Xử lý đơn "Cần xử lý" | Có | Có | — | — |
| Cấu hình hóa đơn | Có | — | Có | — |
| Trạng thái đồng bộ, thử lại | Có | Có | Có | — |
| Đổi mức độ lỗi | Có | Xem | — | Xem |
| Tạo mã kích hoạt Order | Có | Có | — | Máy phụ trách |

Ma trận chi tiết theo endpoint ở `docs/api.md`. Cài đặt: mỗi route khai báo `permission`; một middleware kiểm vai trò, một hàm `assertMachineScope` kiểm phạm vi Operator. Đối tượng ngoài phạm vi/tenant trả `404` (không lộ tồn tại, QL-12).

### 7.3 Thiết bị (máy)
1. Admin/Manager/Operator phụ trách tạo mã kích hoạt 8 ký tự cho máy (hạn 15 phút) trên web.
2. Order (lần đầu) đọc serial từ `MachinePort.identity()`, gửi `POST /device/v1/activate {code, serial, app_version}`. Máy chủ kiểm mã đúng máy và **serial khớp serial đã đăng ký**; máy đã có màn hình active → trả `409 DEVICE_ALREADY_ACTIVE`, người dùng xác nhận thay thế trên web (thu hồi thiết bị cũ) rồi kích hoạt lại (OD-01).
3. Trả `device_id` + `device_secret` (256 bit, chỉ trả một lần, máy chủ lưu hash). Máy lưu bằng Android Keystore.
4. Máy đổi secret lấy access token ngắn hạn (JWT 15 phút, chứa `tenant_id`, `machine_id`, `device_id`) qua `POST /device/v1/token`. Mọi API thiết bị dùng `Authorization: Bearer`. Thu hồi thiết bị → lần lấy token tiếp theo bị từ chối, WebSocket bị đóng.
5. `tenant_id` của mọi dữ liệu từ máy lấy từ token, không lấy từ payload (QL-12).
6. Chế độ quản trị trên Order (đổi mạng, kích hoạt lại): cử chỉ ẩn + mã PIN do web sinh theo máy; Buyer không vào được (OD-01).

## 8. Đa khách hàng

- Cột `tenant_id` trên mọi bảng nghiệp vụ; khóa ngoại kèm `tenant_id` ở các quan hệ quan trọng để chặn tham chiếu chéo.
- **Lớp truy cập dữ liệu:** mọi truy vấn chạy trong `withTenant(tenantId, fn)` → mở transaction Prisma, `SELECT set_config('app.tenant_id', $1, true)`, rồi chạy `fn`. Không có đường nào gọi Prisma ngoài wrapper (kiểm bằng lint rule tự viết + review).
- **RLS PostgreSQL (lớp phòng thủ thứ hai):** `ALTER TABLE ... ENABLE ROW LEVEL SECURITY; FORCE ROW LEVEL SECURITY; CREATE POLICY tenant_isolation USING (tenant_id = current_setting('app.tenant_id')::uuid)`. Ứng dụng kết nối bằng role `app_user` không phải chủ bảng, không có `BYPASSRLS`. Worker/việc liên tenant (quét heartbeat, hàng đợi) dùng role `app_worker` có policy riêng và vẫn đặt `app.tenant_id` khi xử lý từng việc. Migration dùng role chủ sở hữu.
- Webhook thanh toán: xác định tenant từ `connection_id` trong URL, rồi kiểm chữ ký bằng bí mật của chính kết nối đó.
- Kiểm thử tự động: với mỗi loại dữ liệu chính (máy, thực đơn, đơn, giao dịch, voucher, hóa đơn, sync, hao hụt, phiếu, tác vụ, dữ liệu từ máy), tạo 2 tenant và khẳng định tenant B nhận 404/danh sách rỗng; thêm test chạy SQL trực tiếp với `app.tenant_id` khác để kiểm RLS (QL-12).

## 9. Bảo mật

| Chủ đề | Biện pháp |
|---|---|
| Truyền tải | TLS 1.2+ mọi kết nối; HSTS; Android nhúng CA (mục 3.1) |
| Bí mật doanh nghiệp (JetPay, Momo, MISA, AMIS, Lomas) | Mã hóa AES-256-GCM theo trường; khóa chủ lấy từ trình quản lý bí mật/KMS của nhà cung cấp hạ tầng, không nằm trong repo; API chỉ trả `credentials_hint` (4 ký tự cuối) (QL-13, QL-19) |
| Bí mật hệ thống | Biến môi trường từ trình quản lý bí mật; repo chỉ có `.env.example` |
| Mật khẩu | argon2id; không ghi log |
| Webhook | URL riêng theo kết nối; kiểm chữ ký; hỏi lại trạng thái đối tác; lưu thô; idempotent; giới hạn kích thước |
| Thiết bị | Secret riêng từng máy, token ngắn hạn, thu hồi được; giới hạn tần suất theo thiết bị; payload sự kiện kiểm schema |
| Đầu vào | Zod kiểm mọi request; Prisma tham số hóa; SQL thuần chỉ dùng tham số |
| Tải lên tệp đối soát | Giới hạn 10 MB, chỉ CSV/XLSX, lưu đối tượng riêng tư, xử lý trong worker |
| Nhật ký | pino JSON, che trường nhạy cảm; lịch sử đổi mức lỗi, xử lý đơn, xả lô, thu tiền có người + thời điểm |
| Dữ liệu cá nhân | Người mua ẩn danh; chỉ có thông tin khách khi Lomas trả về (P1 thu tự nguyện) |
| Rà soát | Chạy skill `ra-soat-bao-mat` trước mỗi lần phát hành |

## 10. Sao lưu, giám sát, triển khai

**Sao lưu**
- PostgreSQL managed: bản sao lưu tự động hằng ngày + PITR giữ 14 ngày **[Đề xuất]**; mục tiêu RPO ≤ 5 phút, RTO ≤ 4 giờ **[Đề xuất, chủ dự án chốt]**.
- Bản sao lưu logic (pg_dump) hằng tuần sang lưu trữ đối tượng ở vùng/nhà cung cấp khác, giữ 90 ngày.
- Diễn tập khôi phục mỗi tháng vào môi trường staging; ghi kết quả.
- Lưu trữ đối tượng bật versioning.
- Trên máy: đơn chưa đồng bộ là bản duy nhất → không xóa trước khi có `ack`; đó cũng là lý do dùng `synchronous=FULL`.
- Thời hạn lưu dữ liệu hóa đơn/kế toán theo quy định do kế toán xác nhận (Q9 spec).

**Giám sát**
- Chỉ số: độ trễ cảnh báo (T2 − T1), số `sync_records` lỗi/chờ, số webhook chữ ký sai, số máy offline, độ sâu hàng đợi pg-boss, lỗi 5xx.
- Báo lỗi ứng dụng: dịch vụ theo dõi lỗi (ví dụ Sentry) cho web, api, Android — **cần chọn**.
- Kiểm tra sống (uptime) ngoài cho `/healthz`.

**Triển khai**
- Môi trường: `dev` (docker compose máy cá nhân, adapter giả), `staging` (adapter thật với tài khoản thử của đối tác), `production`.
- Production MVP: 1 máy chủ ảo chạy docker compose (proxy TLS, web, api, worker) + PostgreSQL managed + lưu trữ đối tượng. API đủ không trạng thái để chạy 2 bản sau proxy khi cần (SSE/WS fan-out qua LISTEN/NOTIFY).
- CI: lint, typecheck, test (gồm test RLS và kịch bản device-sim), build image; triển khai do skill `trien-khai` quy định, chỉ khi được giao.
- Android: build APK ký phát hành trong CI; phát hành theo kênh (thử nghiệm 1 máy → toàn bộ) qua `app-release`.
- **Nơi đặt hạ tầng:** chưa chốt (câu D2 mục 13).

**Email:** chỉ dùng cho mời người dùng và đặt lại mật khẩu ở MVP (đẩy cảnh báo qua email là P1). Dùng dịch vụ email giao dịch qua SMTP/API, nhà cung cấp **cần chọn** (câu D4).

## 11. Chi phí vận hành ước tính

Chưa có số máy (Q7 spec), chưa chọn nhà cung cấp hạ tầng, nên **chưa ghi số tiền**. Bảng dưới là hạng mục và yếu tố quyết định chi phí.

| Hạng mục | Quy mô đề xuất ban đầu | Chi phí | Yếu tố quyết định |
|---|---|---|---|
| Máy chủ ảo chạy web + api + worker | 1 máy 2 vCPU / 4 GB | cần ước tính | Nhà cung cấp (D2) |
| PostgreSQL managed có PITR | Gói nhỏ nhất có PITR, 20–50 GB | cần ước tính | Lượng sự kiện máy, thời gian giữ |
| Lưu trữ đối tượng + sao lưu ngoài | < 50 GB | cần ước tính | |
| Email giao dịch | vài trăm email/tháng | cần ước tính | D4 |
| Theo dõi lỗi, uptime | gói nhỏ | cần ước tính | |
| Tên miền, chứng chỉ TLS | — | cần ước tính | |
| Dữ liệu di động 3G/4G trên máy | do Skyline/khách trả | cần ước tính | Chu kỳ heartbeat, số đơn |
| Phí giao dịch JetPay/Momo | doanh nghiệp trả theo hợp đồng riêng | ngoài nền tảng | Q6 spec |

Ước lượng khối lượng để định cỡ (công thức, không phải giá): heartbeat 30 giây → 2.880 lần/máy/ngày; chỉ ghi đè `machine_status`, lưu lịch sử heartbeat đã lấy mẫu 5 phút/lần → 288 dòng/máy/ngày. Sự kiện đơn ~10 dòng/đơn. Với vài chục máy, một máy chủ nhỏ và CSDL gói nhỏ là đủ; khi vượt vài nghìn máy mới cần tách SSE/WS và thêm Redis.

## 12. Tích hợp thật — việc còn lại

Theo QĐ-009, mục này **không chặn MVP**: MVP hoàn tất toàn bộ luồng với mock/simulator (mục 5.3, 5.4). Mỗi tích hợp thật là một việc riêng: xin tài liệu → viết adapter Real cài cổng có sẵn → chạy bộ kiểm thử hợp đồng của cổng (cùng bộ đang chạy với mock) trên sandbox đối tác → bật bằng cấu hình cho 1 doanh nghiệp thử → bật chung. Nếu tài liệu thật khác giả định (ví dụ đối tác không có idempotency hay API tra cứu), hấp thụ ở adapter trước; chỉ khi không thể mới đổi hợp đồng cổng và báo điều phối viên.

| Tích hợp | Việc kỹ thuật còn lại khi có tài liệu |
|---|---|
| Máy LE308G-V | `Le308gAdapter` (3 driver: pha chế, máy làm đá, MDB); nạp mã lỗi thật vào `error_definitions`; ánh xạ tham số đường/đá; OTA/ki-ốt; thử trên máy mẫu |
| JetPay | Plugin `jetpay` real: tạo QR, kiểm chữ ký webhook, hỏi trạng thái, đọc tệp đối soát; form thông tin kết nối theo trường thật |
| Momo | Như JetPay |
| MISA Hóa đơn | `MisaEInvoiceAdapter`; ánh xạ mẫu số/ký hiệu, thuế suất, giảm giá |
| AMIS Kế toán | `AmisAccountingAdapter`; ánh xạ danh mục, "thu khác" |
| Lomas/CRM | `LomasAdapter`; xác thực/redeem/release voucher, khách hàng |

Thông tin cần xin từ từng bên:

| Bên | Cần cung cấp |
|---|---|
| **Skyline VMAC (máy LE308G-V)** | Tài liệu/SDK giao tiếp bộ điều khiển pha chế, máy làm đá, MDB (cổng serial/USB/TCP, giao thức, khung lệnh); danh sách mã lỗi + mô tả + mức độ đề xuất; máy báo sự kiện theo ngắt hay phải hỏi định kỳ (tần suất tối thiểu); cách gửi công thức/tham số đường-đá cho bộ điều khiển; tiêu hao thực tế máy có báo không (khi pha lỗi giữa chừng); cảm biến nước (đơn vị, độ chính xác), cờ hết ly; MDB: mệnh giá chấp nhận, sự kiện tiền vào, chặn nhận tiền; dung lượng lưu trữ, RAM, phiên bản WebView/ROM, đồng bộ giờ NTP; khả năng cài APK im lặng/device owner/ki-ốt, khóa ký hệ thống; có pin/UPS không; máy mẫu hoặc bộ giả lập của hãng |
| **JetPay** | Tài liệu API tạo yêu cầu thanh toán/QR động theo đơn; webhook (định dạng, chữ ký, thử lại, IP nguồn); API hỏi trạng thái; định dạng tệp/ API báo cáo đối soát; môi trường thử (sandbox); mô hình hợp đồng (mỗi doanh nghiệp một merchant?) và danh sách thông tin kết nối cần nhập |
| **Momo** | Như JetPay: loại sản phẩm phù hợp (QR động tại điểm bán), IPN + chữ ký, API hỏi trạng thái, báo cáo đối soát, sandbox, thông tin merchant từng doanh nghiệp |
| **MISA Hóa đơn** | API lập hóa đơn từng đơn (bán lẻ, người mua không tên); khóa idempotency/mã tham chiếu bên ngoài và API tra theo mã đó; mẫu số, ký hiệu; cách ghi giảm giá/chiết khấu và nhiều thuế suất; ngày hóa đơn có được đặt theo ngày đồng bộ; tra cứu/đường dẫn hóa đơn; xác thực (token theo doanh nghiệp?); giới hạn tần suất; sandbox |
| **AMIS Kế toán** | API nhận chứng từ bán hàng/đơn bán kèm trạng thái; upsert theo mã ngoài và quy tắc ghi đè theo phiên bản; cách gửi "thu khác"; ánh xạ danh mục (khách lẻ, hàng hóa, phương thức thanh toán); xác thực; giới hạn tần suất; sandbox |
| **Lomas/CRM** | API xác thực voucher (đầu vào: mã, máy, giá trị đơn; đầu ra: loại giảm, giá trị, điều kiện, thông tin khách nếu có); giữ chỗ/đánh dấu đã dùng/hoàn lại có idempotency; API upsert khách hàng và ghi nhận voucher đã dùng; xác thực; độ trễ cam kết (Buyer đứng chờ); sandbox |
| **Kế toán của chủ dự án** | Q2 spec: phân bổ voucher, làm tròn thuế, ngày hóa đơn = ngày đồng bộ, "thu khác" ở AMIS, định nghĩa "giao thành công" |

## 13. Quyết định cần chủ dự án chốt

| # | Câu hỏi | Phương án đề xuất | Hệ quả nếu đổi |
|---|---|---|---|
| D1 | Công nghệ CukCuk Order | **Android native Kotlin** (mục 3.1). Dự phòng: React Native nếu không tuyển được người Android | Native cần người Kotlin; RN thêm runtime nhưng vẫn cần native cho lớp thiết bị |
| D2 | Đặt hạ tầng ở đâu (yêu cầu lưu trữ dữ liệu tại Việt Nam, dùng hạ tầng sẵn có của MISA?) | Nếu MISA có hạ tầng/chính sách sẵn thì dùng; nếu không, chọn nhà cung cấp đám mây có trung tâm dữ liệu tại Việt Nam, có PostgreSQL managed với PITR. Chi phí: cần ước tính sau khi chọn | Ảnh hưởng chi phí, độ trễ, tuân thủ |
| D3 | Đăng nhập chung với hệ sinh thái MISA | MVP dùng tài khoản riêng (spec QL-37 là P2); thiết kế sẵn `auth_provider` để thêm OIDC/MISA ID sau mà không đổi dữ liệu. Phương án khác: dùng MISA ID ngay nếu MISA có OIDC sẵn và tài liệu (giảm làm phần đăng ký/mật khẩu nhưng phụ thuộc đội MISA) | Đổi sớm thì QL-01 phải viết lại theo luồng MISA ID |
| D4 | Nhà cung cấp email giao dịch | Dùng dịch vụ email sẵn có của MISA nếu có; nếu không chọn một dịch vụ email giao dịch có SMTP | — |
| D5 | Chu kỳ heartbeat mặc định | 30 giây, K = 3 (mất kết nối phát hiện sau ~90 giây); cấu hình được theo doanh nghiệp | 10 giây → phát hiện ~30 giây, tốn dữ liệu di động gấp 3 |
| D6 | Tiếp liệu khi máy đang mất internet | MVP: chấp nhận máy cập nhật tồn khi có mạng lại (Operator thấy cảnh báo "máy offline, tồn trên máy chưa cập nhật"). P1: chế độ vận hành trên màn hình Order (PIN) để ghi tiếp liệu tại chỗ | Làm ngay sẽ thêm luồng hai chiều tiếp liệu trên máy, tăng phạm vi P0 |
| D7 | "Giao thành công" cho hóa đơn mặc định | = máy báo pha xong (`ready`), không chờ Buyer lấy | Chờ "Đã nhận" làm hóa đơn trễ thêm tối đa 2 phút |
| D8 | Thứ tự gửi AMIS khi một bản ghi lỗi | Chỉ chặn các bản ghi sau của cùng đơn; đơn khác vẫn gửi | Chặn cả hàng: đúng thứ tự tuyệt đối nhưng 1 lỗi làm tắc toàn bộ |
| D9 | Thời gian giữ dữ liệu kỹ thuật của máy | Sự kiện thô 90 ngày, số liệu tổng hợp giữ lâu dài; đơn, giao dịch, hóa đơn giữ theo quy định kế toán | Giữ lâu hơn tăng chi phí CSDL |
| D10 | RPO/RTO | RPO ≤ 5 phút, RTO ≤ 4 giờ | Thấp hơn cần bản sao CSDL dự phòng nóng, tăng chi phí |
| D11 | Thêm thư mục `apps/order-android`, `packages/contracts`, `tools/device-sim` vào cấu trúc repo | Đồng ý (cập nhật CLAUDE.md qua điều phối viên) | — |

Ba câu Q1–Q3 của spec (mã lỗi, kế toán, máy báo sự kiện) đã được thiết kế xử lý bằng cấu hình (QĐ-008); vẫn cần tài liệu ở mục 12.

## 14. Rủi ro

| Rủi ro | Mức | Giảm thiểu |
|---|---|---|
| Giả định trong mock lệch hành vi thật của máy/đối tác → phải sửa luồng khi tích hợp | Cao | Hợp đồng cổng chuẩn hóa kết quả (mục 5.4) để lệch được hấp thụ ở adapter; mock mô phỏng cả trường hợp xấu (timeout, trùng, trễ); xin tài liệu máy và thanh toán trước |
| Vô tình chạy production với mock | Trung bình | Chặn khởi động khi chưa bật `ALLOW_MOCK_IN_PROD`; nhãn "MOCK" trên giao diện |
| **Chưa có tài liệu giao tiếp máy LE308G-V** (bộ điều khiển, MDB, mã lỗi, cách báo sự kiện). Không chặn MVP (QĐ-009) nhưng chặn bán thật | Cao nhất | Lớp `MachinePort` + bộ mô phỏng để làm song song; xin tài liệu và máy mẫu sớm nhất (mục 12); kế hoạch có mốc "tích hợp máy thật" riêng |
| Ràng buộc Android 7.1: CA TLS cũ, không có cửa hàng ứng dụng, cài im lặng cần quyền hãng | Cao | Nhúng CA; xác nhận cơ chế OTA với Skyline; thử trên máy thật ngay tuần đầu |
| Mục tiêu 3 giây phụ thuộc máy báo sự kiện ngay và mạng di động | Trung bình | Đo từ lúc nền tảng nhận (đúng định nghĩa QĐ-007); adapter poll 1 giây nếu cần; theo dõi p99 |
| Chưa có tài liệu JetPay, Momo, MISA Hóa đơn, AMIS, Lomas; có thể thiếu idempotency phía đối tác | Cao | Port/adapter + fake; hàng đợi có phiên bản; tra theo mã ngoài trước khi gửi lại; xác nhận trong mục 12 |
| Đồng hồ máy lệch khi ngoại tuyến lâu | Trung bình | Lưu độ lệch, gắn cờ; ghi nhận theo giờ nền tảng (không ảnh hưởng doanh thu/hóa đơn) |
| Bộ nhớ máy đầy khi ngoại tuyến rất lâu | Thấp | Đơn vài KB; báo dung lượng; cảnh báo 20% |
| Tồn tính toán lệch thực tế (pha lỗi không báo tiêu hao) | Trung bình | Kiểm đếm VH-04; ghi "chưa rõ" |
| Đội thiếu kỹ năng Android native | Trung bình | D1 dự phòng React Native |
| Hóa đơn trùng do timeout với MISA | Trung bình | `ref_id` idempotency, tra trước khi gửi lại, UNIQUE 1 hóa đơn hiệu lực/đơn |

## 15. Bảng truy vết story P0

| Story | Thành phần | Endpoint / sự kiện chính (`docs/api.md`) |
|---|---|---|
| QL-01 | web `/quan-ly`, api auth, email | `POST /api/v1/auth/signup`, `/auth/login`, `/auth/logout`, `/auth/password-reset/request`, `/auth/password-reset/confirm`, `GET /api/v1/me` |
| QL-02 | api users, operator_assignments, middleware quyền | `GET/POST /api/v1/users`, `POST /api/v1/invitations/accept`, `PATCH /api/v1/users/{id}`, `PUT /api/v1/users/{id}/assignments` |
| QL-03 | api sites, machines | `GET/POST/PATCH/DELETE /api/v1/sites`, `GET/POST/PATCH /api/v1/machines`, `POST /api/v1/machines/{id}/deactivate` |
| QL-04 | api materials | `GET/POST/PATCH /api/v1/materials`, `POST /api/v1/materials/{id}/hide` |
| QL-05 | api slots, stock ledger | `GET/PUT /api/v1/machines/{id}/slots` |
| QL-06 | api products, menu, config_versions | `GET/POST/PATCH /api/v1/products`, `PUT /api/v1/products/{id}/recipe`, `PUT /api/v1/products/{id}/options`, `PUT /api/v1/machines/{id}/menu`; máy: `GET /device/v1/config` |
| QL-07 | stock ledger, stock_balances | `GET /api/v1/machines/{id}/stock`; sự kiện `stock.updated` |
| QL-08 | heartbeat, machine_status, machine_errors, SSE | `GET /api/v1/machines`, `GET /api/v1/machines/{id}`, `GET /api/v1/dashboard/overview`; máy: `POST /device/v1/heartbeat`, `POST /device/v1/sync/events`; SSE `machine.status_changed` |
| QL-09 | refill_tickets | `GET/POST /api/v1/refill-tickets`, `POST /api/v1/refill-tickets/{id}/cancel` |
| QL-10 | maintenance_tasks | `GET/POST /api/v1/maintenance-tasks` |
| QL-11 | báo cáo SQL theo business_date | `GET /api/v1/reports/sales` |
| QL-12 | withTenant + RLS, token thiết bị | Mọi endpoint; test cách ly tự động (mục 8) |
| QL-13 | plugin thanh toán, payment_connections | `GET /api/v1/payment-methods`, `PUT /api/v1/payment-connections/{method}`, `PUT /api/v1/machines/{id}/payment-methods` |
| QL-14 | reconciliation, cash_collections | `GET /api/v1/reconciliation/summary`, `POST /api/v1/reconciliation/imports`, `GET /api/v1/reconciliation/imports/{id}/items`, `POST /api/v1/reconciliation/items/{id}/review` |
| QL-15 | orders, order_resolutions, other_income | `GET /api/v1/orders?status=needs_attention`, `POST /api/v1/orders/{id}/resolution`, `GET /api/v1/other-income`, `POST /api/v1/other-income/{id}/review` |
| QL-16 | EInvoicePort, invoices, worker | `GET/PUT /api/v1/settings/invoice`, `GET /api/v1/invoices`, `POST /api/v1/invoices/{order_id}/retry`, `POST /api/v1/invoices/issue` (thủ công) |
| QL-17 | AccountingPort, sync_records | Worker; `GET /api/v1/sync/records?target=amis` |
| QL-18 | CrmPort, sync_records | Worker; `GET /api/v1/sync/records?target=lomas` |
| QL-19 | integration_connections, sync_records | `GET /api/v1/integrations`, `PUT/DELETE /api/v1/integrations/{target}`, `GET /api/v1/sync/records`, `POST /api/v1/sync/records/retry` |
| QL-20 | lots, discards, báo cáo | `GET /api/v1/expiry`, `GET /api/v1/reports/waste` |
| QL-39 | error_definitions, overrides, history | `GET /api/v1/error-definitions`, `PATCH /api/v1/error-definitions/{id}/severity`, `GET /api/v1/error-definitions/{id}/history`; xuống máy `config.updated` |
| OD-01 | kích hoạt thiết bị | `POST /api/v1/machines/{id}/activation-codes`, `POST /api/v1/machines/{id}/devices/revoke`; máy: `POST /device/v1/activate`, `POST /device/v1/token` |
| OD-02 | Order: tính bán được tại máy; cache config/stock | `GET /device/v1/config`, `GET /device/v1/stock`; WS `config.updated`, `stock.updated` |
| OD-03 | option_groups; MachinePort.brew | `GET /device/v1/config` (options); sự kiện `order.created` (options từng dòng) |
| OD-04 | PaymentProvider `jetpay`, webhook | `POST /device/v1/orders/{id}/payment-intents`, `GET /device/v1/orders/{id}/payment`, `POST /device/v1/orders/{id}/cancel`, `POST /webhooks/payments/{method}/{connection_id}` (method = jetpay); WS `payment.succeeded` |
| OD-05 | PaymentProvider `momo`, webhook | Như OD-04 với `momo` |
| OD-06 | MachinePort cash, outbox | Sự kiện `cash.credited`, `order.paid`, `other_income.recorded`, `order.failed` qua `POST /device/v1/sync/events` |
| OD-07 | CrmPort | `POST /device/v1/vouchers/validate`; worker redeem/release |
| OD-08 | Order + MachinePort tiến trình pha | Sự kiện `brew.started`, `brew.succeeded`, `order.status_changed` (cục bộ, đồng bộ lên) |
| OD-09 | Order, alerts | Sự kiện `brew.failed`, `order.needs_attention`; SSE `alert.opened` |
| OD-10 | SQLite outbox, sync idempotent | `POST /device/v1/sync/events` (event_id, seq, ack_seq); `recorded_at`/`business_date` |
| VH-01 | web `/van-hanh` | `POST /api/v1/auth/login`, `GET /api/v1/me/work` |
| VH-02 | machine_status, SSE | `GET /api/v1/machines` (phạm vi), `GET /api/v1/machines/{id}`, `GET /api/v1/machines/{id}/stock`; SSE `machine.status_changed` |
| VH-03 | alerts, SSE, quét heartbeat, hẹn giờ hạn | `GET /api/v1/stream` (SSE), `GET /api/v1/alerts`, `POST /api/v1/alerts/{id}/ack` |
| VH-04 | restock, count, refill_tickets | `POST /api/v1/refill-tickets/{id}/complete`, `POST /api/v1/slots/{id}/restock`, `POST /api/v1/slots/{id}/count`, `POST /api/v1/machines/{id}/water-replacements` |
| VH-05 | maintenance_tasks | `POST /api/v1/maintenance-tasks/{id}/complete`, `POST /api/v1/maintenance-tasks` (tự ghi nhận / báo sự cố) |
| VH-06 | cash_collections | `GET /api/v1/machines/{id}/cash/expected`, `POST /api/v1/machines/{id}/cash-collections`, `POST /api/v1/cash-collections/{id}/notes` |
| VH-07 | restock nguyên tử, lots, discards | `POST /api/v1/slots/{id}/restock` (kèm `discard`), `POST /api/v1/slots/{id}/discard`, `POST /api/v1/discards/{id}/notes` |

Tổng: 21 story QL + 10 OD + 7 VH = 38 story P0, khớp spec mục 4.4.
