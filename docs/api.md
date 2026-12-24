# Hợp đồng API MVP: MISA CukCuk Vending

Mã việc: V-002. Trạng thái: bản nháp 1. Ngày: 2026-12-24.
Kiến trúc và lý do: `docs/kien-truc.md`. Đây là hợp đồng giữa `apps/api` và 3 client (Quản lý, Vận hành trong `apps/web`; Order trên máy) cùng API cho thiết bị và webhook. Backend và frontend làm song song theo tài liệu này; thay đổi hợp đồng phải cập nhật file này trước.
Tích hợp ngoài chạy bằng mock trong MVP (QĐ-009); hợp đồng API không đổi khi chuyển sang tích hợp thật.

## 1. Quy ước chung

| Mục | Quy ước |
|---|---|
| Tiền tố | Người dùng: `/api/v1`. Thiết bị: `/device/v1`. Webhook đối tác: `/webhooks`. Điều khiển mock (không có ở production): `/mock/v1` |
| Định dạng | JSON UTF-8; tên trường `snake_case`; `Content-Type: application/json` |
| Tiền | Số nguyên VND (`integer`), ví dụ `25000` |
| Số lượng tồn | Số thập phân dạng chuỗi tối đa 3 chữ số lẻ, ví dụ `"1250.500"`, kèm `unit` |
| Thời gian | ISO 8601 UTC, ví dụ `2026-12-24T03:15:00.123Z`. Ngày nghiệp vụ `YYYY-MM-DD` theo múi giờ doanh nghiệp |
| Mã | UUID dạng chuỗi. `orders.id` do máy sinh (UUIDv7) |
| Xác thực người dùng | Cookie phiên `cc_session` (HttpOnly, Secure, SameSite=Lax). Mọi request thay đổi dữ liệu (POST/PUT/PATCH/DELETE) phải có header `X-Requested-With: cukcuk` |
| Xác thực thiết bị | `Authorization: Bearer <access_token>` (JWT 15 phút từ `/device/v1/token`) |
| Phân trang | Cursor: `?limit=50&cursor=<opaque>` (limit tối đa 200). Trả `{ "items": [...], "next_cursor": "..." \| null }` |
| Lọc khoảng ngày | `?from=YYYY-MM-DD&to=YYYY-MM-DD` (bao gồm cả hai đầu, theo múi giờ doanh nghiệp) |
| Idempotency | Header `Idempotency-Key: <chuỗi ≤ 100 ký tự>` bắt buộc ở các endpoint ghi chú **[IK]**. Cùng khóa + cùng nội dung trong 24 giờ → trả lại đúng phản hồi lần đầu; cùng khóa khác nội dung → `409 IDEMPOTENCY_CONFLICT`. Đồng bộ thiết bị dùng khóa tự nhiên `event_id` (vĩnh viễn) |
| Đối tượng không thuộc doanh nghiệp/phạm vi | Trả `404 NOT_FOUND` (không lộ sự tồn tại, QL-12) |
| Mã theo dõi | Mọi phản hồi có header `X-Request-Id` |
| OpenAPI | Sinh tự động từ schema Zod tại `GET /api/v1/openapi.json` (môi trường dev/staging) |

### 1.1 Định dạng lỗi
```json
{
  "error": {
    "code": "VALIDATION_FAILED",
    "message": "Dữ liệu không hợp lệ",
    "details": [ { "field": "unit_cost", "issue": "must_be_gte_0" } ],
    "request_id": "01JF..."
  }
}
```
`message` là tiếng Việt hiển thị được cho người dùng; client dựa vào `code` để xử lý.

### 1.2 Mã lỗi chung
| HTTP | code | Khi nào |
|---|---|---|
| 400 | `VALIDATION_FAILED` | Sai schema, giá trị âm, thiếu trường (`details` nêu trường) |
| 401 | `UNAUTHENTICATED` | Chưa đăng nhập, phiên hết hạn, token thiết bị hết hạn |
| 401 | `INVALID_CREDENTIALS` | Sai email/mật khẩu (thông báo chung) |
| 403 | `FORBIDDEN` | Đúng doanh nghiệp nhưng vai trò không có quyền |
| 403 | `ACCOUNT_DISABLED` | Người dùng bị vô hiệu hóa / doanh nghiệp bị khóa |
| 403 | `DEVICE_REVOKED` | Thiết bị đã bị thu hồi |
| 404 | `NOT_FOUND` | Không tồn tại hoặc ngoài phạm vi |
| 409 | `CONFLICT` | Trùng (email, serial, tên), trạng thái không cho phép |
| 409 | `INVALID_STATE` | Chuyển trạng thái không hợp lệ (sửa phiếu hoàn tất, xử lý lại đơn đã xử lý...) |
| 409 | `IDEMPOTENCY_CONFLICT` | Cùng `Idempotency-Key`, khác nội dung |
| 413 | `PAYLOAD_TOO_LARGE` | Lô sync hoặc tệp quá lớn |
| 422 | `BUSINESS_RULE` | Vi phạm quy tắc nghiệp vụ chung (mã cụ thể hơn ở từng endpoint) |
| 429 | `RATE_LIMITED` | Quá tần suất; có header `Retry-After` |
| 502 | `UPSTREAM_ERROR` | Đối tác lỗi (chỉ ở các endpoint gọi đồng bộ ra ngoài: payment-intent, voucher) |
| 504 | `UPSTREAM_TIMEOUT` | Đối tác quá thời gian |
| 500 | `INTERNAL` | Lỗi không mong đợi |

Mã lỗi nghiệp vụ riêng liệt kê tại từng endpoint và tổng hợp ở mục 10.

### 1.3 Ký hiệu quyền
`A` Admin, `M` Manager, `K` Kế toán, `O` Operator (chỉ máy/điểm được gán), `D` thiết bị (token máy), `P` công khai (không xác thực), `W` webhook (chữ ký đối tác).

## 2. Xác thực và người dùng

### POST /api/v1/auth/signup — P (QL-01)
Request:
```json
{ "tenant_name": "Skyline VMAC", "legal_name": "Công ty ...", "tax_code": "0101234567", "full_name": "Nguyễn A", "email": "a@x.vn", "password": "********" }
```
`tax_code` tùy chọn. Mật khẩu ≥ 10 ký tự. Response `201`: `{ "user": User, "tenant": Tenant }` + đặt cookie phiên.
Lỗi: `409 EMAIL_TAKEN`, `400 VALIDATION_FAILED`, `429 RATE_LIMITED`.

### POST /api/v1/auth/login — P (QL-01, VH-01)
Request `{ "email", "password", "remember": false }`. Response `200` `{ "user": User }` + cookie. Lỗi: `401 INVALID_CREDENTIALS` (thông báo chung, không lộ email tồn tại), `403 ACCOUNT_DISABLED`, `429 RATE_LIMITED` (5 lần sai/15 phút).

### POST /api/v1/auth/logout — A M K O
`204`. Xóa phiên.

### POST /api/v1/auth/password-reset/request — P
`{ "email" }` → luôn `202` (không lộ email). Gửi email liên kết hạn 30 phút, dùng một lần.

### POST /api/v1/auth/password-reset/confirm — P
`{ "token", "new_password" }` → `204`. Lỗi `400 TOKEN_INVALID_OR_EXPIRED`. Xóa mọi phiên cũ.

### GET /api/v1/me — A M K O
```json
{ "user": { "id": "…", "email": "a@x.vn", "full_name": "Nguyễn A", "role": "admin" },
  "tenant": { "id": "…", "name": "Skyline VMAC", "timezone": "Asia/Ho_Chi_Minh" },
  "permissions": ["users.manage", "finance.view_cost", "..."] }
```
`permissions` để UI ẩn/hiện; máy chủ vẫn kiểm tra lại.

### GET /api/v1/me/work — O (VH-01)
```json
{ "machines": [MachineSummary], "refill_tickets": [RefillTicket], "maintenance_tasks": [MaintenanceTask], "open_alert_count": 3 }
```
Chỉ máy/việc trong phạm vi, phiếu và tác vụ trạng thái `assigned`/`new`.

### Người dùng (QL-02)
| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| GET | `/api/v1/users` | A | Danh sách: `id, email, full_name, role, status, assignments` |
| POST | `/api/v1/users` | A | Mời: `{ "email", "full_name", "role": "manager\|accountant\|operator\|admin" }` → `201 User(status=invited)`; gửi email mời. Lỗi `409 EMAIL_TAKEN` |
| POST | `/api/v1/invitations/accept` | P | `{ "token", "password" }` → `200 { user }` + cookie. Lỗi `400 TOKEN_INVALID_OR_EXPIRED` |
| PATCH | `/api/v1/users/{id}` | A | `{ "role"?, "status"?: "active\|disabled", "full_name"? }`. Xóa phiên của người đó khi đổi role/status. Lỗi `422 LAST_ADMIN` |
| PUT | `/api/v1/users/{id}/assignments` | A | Chỉ Operator: `{ "site_ids": [], "machine_ids": [] }` (thay toàn bộ). Lỗi `422 NOT_OPERATOR` |

## 3. Điểm bán, máy, kích hoạt Order

### Điểm bán (QL-03)
| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| GET | `/api/v1/sites` | A M; O (điểm có máy được gán) | `[{ id, name, address, status, machine_count }]` |
| POST | `/api/v1/sites` | A | `{ name, address }` → `201` |
| PATCH | `/api/v1/sites/{id}` | A | `{ name?, address? }` |
| DELETE | `/api/v1/sites/{id}` | A | `204`. Lỗi `422 SITE_HAS_ACTIVE_MACHINES` |

### Máy (QL-03, QL-08, VH-02)
| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| GET | `/api/v1/machines` | A M; O (phạm vi) | Lọc `site_id`, `state` (`online\|offline\|error\|inactive`), `sell_blocked`. Trả `MachineSummary[]` |
| POST | `/api/v1/machines` | A | `{ site_id, serial, name, model_code: "LE308G-V" }` → `201`. Tạo sẵn vị trí chứa rỗng theo mẫu máy. Lỗi `409 SERIAL_TAKEN` (kể cả ở doanh nghiệp khác), `422 UNKNOWN_MODEL` |
| PATCH | `/api/v1/machines/{id}` | A | `{ name?, site_id? }` |
| POST | `/api/v1/machines/{id}/deactivate` | A | Ngừng hoạt động: không cảnh báo, không nhận đơn mới, thu hồi thiết bị. `200 Machine` |
| POST | `/api/v1/machines/{id}/activate` | A | Hoạt động lại |
| GET | `/api/v1/machines/{id}` | A M; O | `MachineDetail` |
| GET | `/api/v1/dashboard/overview` | A M | `?site_id=` → `{ counts: { online, offline, error, inactive }, sell_blocked, open_alerts, by_site: [{ site_id, name, counts, sell_blocked, open_alerts }] }` |

`MachineSummary`:
```json
{ "id": "…", "serial": "LE308GV-000123", "name": "Sảnh A", "site": { "id": "…", "name": "Tòa X" },
  "model_code": "LE308G-V", "status": "active", "conn_state": "online", "display_state": "error",
  "sell_blocked": true, "last_seen_at": "…", "open_alert_count": 2, "unsynced_offline_orders": 0, "maintenance_open": false }
```
`display_state` ∈ `online | offline | error | inactive` (Trực tuyến, Mất kết nối, Lỗi, Ngừng hoạt động).

`MachineDetail` = `MachineSummary` +
```json
{ "identity": { "sw_version": "1.0.3", "app_version": "0.4.0", "network_type": "4g", "signal_dbm": -85, "heartbeat_period_s": 30 },
  "tech": { "water_temp": 92.5, "water_temp_min": 85, "water_temp_max": 96, "water_level_ml": 41000, "cups_empty": false,
            "current_action": "idle", "action_result": "ok", "controller_comm": { "brewer": "ok", "ice": "ok", "mdb": "ok" },
            "reported_at": "…", "stale": false },
  "open_errors": [ { "code": "E12", "group": "grinder", "description": "…", "severity": "critical", "opened_at": "…", "received_at": "…" } ],
  "clock_skew_ms": 1200, "storage_free_pct": 72 }
```
`stale = true` khi máy mất kết nối (dữ liệu cũ tới `last_seen_at`, VH-02).

### Kích hoạt CukCuk Order (OD-01)
| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| POST | `/api/v1/machines/{id}/activation-codes` | A M; O (máy phụ trách) | → `201 { "code": "7KQ4-M2XD", "expires_at": "…", "replace_existing": false }`. Body `{ "replace_existing": true }` để cho phép thay màn hình đang active. Lỗi `422 MACHINE_INACTIVE` |
| POST | `/api/v1/machines/{id}/devices/revoke` | A M | Thu hồi màn hình hiện tại → `204`; đóng WebSocket của thiết bị |
| POST | `/api/v1/machines/{id}/admin-pin` | A M; O | Sinh PIN 6 số dùng một lần (hạn 10 phút) để vào chế độ quản trị trên Order → `201 { pin, expires_at }` |

## 4. Danh mục, vị trí chứa, thực đơn, danh mục lỗi

### Nguyên vật liệu (QL-04)
| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| GET | `/api/v1/materials` | A M (O: chỉ tên/đơn vị) | `Material[]`; lọc `status` |
| POST | `/api/v1/materials` | A M | Tạo `Material` |
| PATCH | `/api/v1/materials/{id}` | A M | Sửa; đổi `unit_cost` ghi lịch sử giá vốn từ thời điểm đổi |
| POST | `/api/v1/materials/{id}/hide` | A M | Ngừng dùng. Lỗi `422 MATERIAL_IN_ACTIVE_RECIPE` |

`Material`:
```json
{ "id": "…", "name": "Cà phê hạt Robusta", "kind": "coffee_bean", "unit": "g", "unit_cost": 350,
  "stock_method": "computed", "low_threshold": "200.000", "low_threshold_effective": "200.000", "low_threshold_is_default": false,
  "track_expiry": true, "near_expiry_days": 3, "status": "active" }
```
`kind` ∈ `coffee_bean | powder | water | cup | lid`; `stock_method` ∈ `computed | sensor | threshold_only` (mặc định `computed`, `water` → `sensor`). `low_threshold = null` → dùng 20% sức chứa vị trí, `low_threshold_effective` là giá trị đang dùng. Lỗi: `409 NAME_TAKEN`, `400 VALIDATION_FAILED`.

### Vị trí chứa và tồn (QL-05, QL-07)
**GET /api/v1/machines/{id}/slots** — A M; O → `Slot[]`
**PUT /api/v1/machines/{id}/slots** — A M; cấu hình toàn bộ vị trí:
```json
{ "slots": [
  { "code": "bean", "material_id": "…", "capacity": "1500.000", "initial_quantity": "1500.000", "expiry_date": "2027-03-01", "lot_code": "L01" },
  { "code": "cup", "material_id": "…", "capacity": "150", "initial_quantity": "150" },
  { "code": "water", "material_id": "…", "capacity": "57000" } ] }
```
`code` ∈ `bean, powder_1..powder_5, cup, lid, water`. Đổi nguyên vật liệu của vị trí → đặt lại tồn theo `initial_quantity`, bắt buộc `expiry_date` nếu `track_expiry`. Lỗi: `422 DUPLICATE_MATERIAL_IN_MACHINE`, `422 EXCEEDS_CAPACITY`, `422 EXPIRY_REQUIRED`.

**GET /api/v1/machines/{id}/stock** — A M; O (QL-07, VH-02):
```json
{ "items": [ {
  "slot_id": "…", "code": "powder_1", "material": { "id": "…", "name": "Bột sữa", "unit": "g" },
  "stock_method": "computed", "quantity": "820.000", "capacity": "1000.000", "low_threshold": "200.000",
  "lot": { "id": "…", "expiry_date": "2026-12-26", "lot_code": "B12" },
  "statuses": ["near_expiry"], "pending_sensor": false, "updated_at": "…" } ] }
```
`statuses` ⊆ `ok, low, empty, near_expiry, expired, missing_expiry`. `quantity = null` + `pending_sensor = true` với nước khi đang chờ số đo sau thay bình.

### Đồ uống và thực đơn máy (QL-06)
| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| GET | `/api/v1/products` | A M | `Product[]` |
| POST | `/api/v1/products` | A M | `{ name, price, tax_rate, image_url? }` |
| PATCH | `/api/v1/products/{id}` | A M | `{ name?, price?, tax_rate?, status?: "active\|paused" }` |
| PUT | `/api/v1/products/{id}/recipe` | A M | `{ "items": [ { "material_id", "quantity": "18.000" } ] }` — phải có ≥ 1 nguyên vật liệu không phải ly/nắp, có ly và nắp, quantity > 0. Lỗi `422 RECIPE_INVALID` |
| PUT | `/api/v1/products/{id}/options` | A M | `{ "groups": [ { "kind": "sugar", "name": "Đường", "levels": [ { "name": "Ít", "is_default": false, "device_param": {} } ] } ] }`. Lỗi `422 OPTION_GROUP_NO_DEFAULT` |
| GET | `/api/v1/machines/{id}/menu` | A M | `[{ product, status, sort, orderable, blocked_reasons: ["missing_slot", "out_of_stock", "expired"] }]` |
| PUT | `/api/v1/machines/{id}/menu` | A M | `{ "items": [ { "product_id", "status": "active\|paused", "sort" } ] }`. Mỗi lần đổi tăng phiên bản cấu hình máy và đẩy `config.updated` |

`Product`: `{ id, name, price, tax_rate, status, recipe: [{ material_id, material_name, quantity, unit }], option_groups: [...], cost_estimate }` (`cost_estimate` chỉ trả cho A K).

### Danh mục định nghĩa lỗi (QL-39)
| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| GET | `/api/v1/error-definitions` | A M O | `[{ id, model_code, code, group, description, default_severity, severity, overridden, stops_sale }]` |
| PATCH | `/api/v1/error-definitions/{id}/severity` | A | `{ "severity": "critical\|warning\|info" }` → `200`. Áp dụng cho lỗi phát sinh sau và tính lại ngừng bán cho lỗi đang mở; ghi lịch sử. Thêm/xóa/đổi nhóm không có endpoint (chỉ quản trị nền tảng) |
| GET | `/api/v1/error-definitions/{id}/history` | A M | `[{ old, new, changed_by, changed_at }]` |

`group` ∈ `power, flow_meter, water_supply, water_pump, grinder, temperature_sensor, ntc, brewer, communication, temperature_range, unknown`.

## 5. Vận hành: tiếp liệu, xả lô, vệ sinh, tiền mặt

### Phiếu tiếp (QL-09, VH-04)
| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| GET | `/api/v1/refill-tickets` | A M; O (của mình) | Lọc `machine_id, status, assignee_id` |
| POST | `/api/v1/refill-tickets` | A M | `{ machine_id, assignee_id, lines: [ { slot_id, planned_qty } ] }`. Lỗi `422 ASSIGNEE_NOT_IN_SCOPE`, `422 EXCEEDS_CAPACITY` (`details` nêu slot) |
| GET | `/api/v1/refill-tickets/{id}` | A M; O | Chi tiết: người thực hiện, dự kiến/thực tế, thời điểm hoàn tất |
| POST | `/api/v1/refill-tickets/{id}/cancel` | A M | Lỗi `409 INVALID_STATE` nếu đã hoàn tất |
| POST | `/api/v1/refill-tickets/{id}/complete` | O **[IK]** | `{ "lines": [ RestockInput & { "slot_id" } ] }` — mỗi dòng xử lý như `/slots/{id}/restock`; tất cả trong một transaction. Lỗi giống restock + `409 INVALID_STATE` |

### POST /api/v1/slots/{id}/restock — O **[IK]** (VH-04, VH-07)
Tiếp liệu nguyên tử, gồm bước xả bắt buộc khi cần.
```json
{
  "discard": { "quantity": "120.000", "reason": "expired", "confirmed_empty": true, "note": "" },
  "refill":  { "quantity": "1000.000", "expiry_date": "2027-02-28", "lot_code": "B13" },
  "ticket_id": null
}
```
Quy tắc:
- Vị trí theo dõi hạn, tồn > 0 → bắt buộc `discard` với `confirmed_empty = true`, nếu không: `409 DISCARD_REQUIRED` (tồn và hạn không đổi).
- Vị trí rỗng → bỏ `discard`.
- Ly/nắp → chỉ `refill.quantity`, không cần hạn, cộng dồn.
- Nước → dùng `/machines/{id}/water-replacements`, gọi endpoint này cho nước trả `422 USE_WATER_REPLACEMENT`.
- `discard.quantity` khác tồn hệ thống → ghi hao hụt theo số thực xả + điều chỉnh kiểm đếm phần chênh.
Response `200`:
```json
{ "slot": Slot, "discard_id": "…", "lot_id": "…", "closed_alert_ids": ["…"] }
```
Lỗi: `409 DISCARD_REQUIRED`, `422 EXPIRY_REQUIRED`, `422 EXPIRY_IN_PAST`, `422 EXCEEDS_CAPACITY`, `400 VALIDATION_FAILED` (`quantity ≤ 0`), `404 NOT_FOUND` (ngoài phạm vi). Đặc biệt: nếu chỉ phần `refill` sai, **cả request bị từ chối** (không lưu xả); muốn lưu riêng phần xả dùng endpoint dưới.

### Các thao tác vận hành khác
| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| POST | `/api/v1/slots/{id}/discard` | O **[IK]** | Chỉ xả: `{ quantity, reason: "expired\|replace\|damaged_other", confirmed_empty: true, note? }` → tồn về 0, tạo cảnh báo "hết". Lỗi `422 CONFIRMATION_REQUIRED` |
| POST | `/api/v1/slots/{id}/count` | O **[IK]** | Kiểm đếm: `{ counted_quantity, reason }` → điều chỉnh = đếm − tồn hiện tại. Lỗi `422 EXCEEDS_CAPACITY` |
| POST | `/api/v1/machines/{id}/water-replacements` | O **[IK]** | `{ bottles: 2, ticket_id?: null, note? }` → `201`; tồn nước chuyển `pending_sensor` tới số đo kế tiếp |
| POST | `/api/v1/discards/{id}/notes` | O (người tạo) A M | `{ note }` — chỉ thêm ghi chú; không có sửa/xóa xả |

### Vệ sinh, bảo dưỡng, sự cố (QL-10, VH-05)
| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| GET | `/api/v1/maintenance-tasks` | A M; O (của mình) | Lọc `machine_id, status, type, overdue=true`; mỗi tác vụ có `overdue: boolean` |
| POST | `/api/v1/maintenance-tasks` | A M: giao việc `{ type: "cleaning\|maintenance", machine_id, assignee_id, due_at, description }`; O: `{ type: "incident", machine_id, description }` (báo sự cố → `new`) hoặc `{ type, machine_id, self_reported: true, note }` (tự ghi nhận → `done`, không sửa được) | Lỗi `422 ASSIGNEE_NOT_IN_SCOPE` |
| POST | `/api/v1/maintenance-tasks/{id}/complete` | O (được giao) | `{ note }` → `done`. Lỗi `409 INVALID_STATE` |
| PATCH | `/api/v1/maintenance-tasks/{id}` | A M | Giao lại/sửa khi chưa `done` |

### Thu tiền mặt (VH-06, QL-14)
**GET /api/v1/machines/{id}/cash/expected** — O A M K
```json
{ "since": "2026-12-20T02:00:00Z", "expected_orders": 1250000, "expected_other": 30000, "expected_total": 1280000,
  "other_breakdown": { "overpay": 20000, "underpay_cancel": 10000 },
  "unsynced_warning": true, "unsynced_offline_orders_reported": 4 }
```
**POST /api/v1/machines/{id}/cash-collections** — O **[IK]**: `{ "counted": 1275000, "note": "" }` → `201 { id, expected_total, counted, diff: -5000, collected_at, user }`. Lỗi `400 VALIDATION_FAILED` (âm). Không có sửa.
**POST /api/v1/cash-collections/{id}/notes** — O A M: chỉ thêm ghi chú.

## 6. Đơn hàng, tiền, báo cáo, đối soát

### Đơn hàng
**GET /api/v1/orders** — A M K. Lọc: `from, to` (theo `business_date`), `machine_id, site_id, status, method, origin=online|offline, invoice_status, q` (mã đơn). Trả `OrderSummary[]`.
**GET /api/v1/orders/{id}** — A M K:
```json
{ "id": "…", "display_code": "A123-0457", "machine": { "id": "…", "name": "Sảnh A" }, "origin": "offline",
  "status": "picked_up", "occurred_at": "…", "recorded_at": "…", "business_date": "2026-12-24", "clock_skew_flag": false,
  "lines": [ { "line_no": 1, "product_name": "Cà phê sữa", "quantity": 1, "unit_price": 25000, "tax_rate": 8,
               "options": { "sugar": "Ít", "ice": "Nhiều" }, "brew_status": "succeeded", "unit_cost": 7200 } ],
  "subtotal": 25000, "discount": 5000, "total": 20000,
  "voucher": { "code": "TET2027", "type": "amount", "value": 5000, "status": "redeemed" },
  "payments": [ { "method": "cash_mdb", "amount": 20000, "provider_txn_id": "…", "bank_ref": null, "paid_at": "…" } ],
  "other_income": [ { "amount": 10000, "reason": "overpay" } ],
  "needs_attention_reason": null, "resolution": null,
  "invoice": { "status": "issued", "invoice_no": "0000123", "invoice_date": "2026-12-24", "lookup_url": "…" },
  "sync": { "amis": "synced", "lomas": "synced" } }
```
`unit_cost`, giá vốn chỉ trả cho A K.

**POST /api/v1/orders/{id}/resolution** — A M **[IK]** (QL-15):
```json
{ "result": "refunded_outside | redelivered | no_refund", "refund_amount": 20000, "note": "Bắt buộc" }
```
→ `200 Order(status=resolved)`. Lỗi `409 INVALID_STATE` (không phải `needs_attention` hoặc đã xử lý), `400 VALIDATION_FAILED` (thiếu note). Kích hoạt đồng bộ AMIS trạng thái mới; `redelivered` → đủ điều kiện hóa đơn.

### Mục khác (QL-15)
| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| GET | `/api/v1/other-income` | A M K | Lọc `from, to, machine_id, reason`. `{ items: [{ id, order_id, machine, amount, reason, occurred_at, recorded_at, reviewed }], totals: { by_reason, by_machine, total } }` |
| POST | `/api/v1/other-income/{id}/review` | A M K | `{ note }` → lưu người, thời điểm |

### Báo cáo
**GET /api/v1/reports/sales** — A M K (QL-11). Tham số: `from, to, group_by=site|machine|method|day, site_id?, machine_id?`.
```json
{ "currency": "VND", "timezone": "Asia/Ho_Chi_Minh",
  "totals": { "orders": 120, "gross": 3000000, "voucher_discount": 50000, "revenue": 2950000,
              "cost": 900000, "gross_profit": 2050000, "cost_missing_orders": 0,
              "pending_attention_amount": 25000, "waste_cost": 40000 },
  "groups": [ { "key": "…", "label": "Sảnh A", "orders": 60, "revenue": 1500000, "cost": 450000, "gross_profit": 1050000 } ] }
```
Doanh số theo `business_date` (ngày đồng bộ); không gồm mục khác, đơn thất bại/chưa thanh toán. `cost`, `gross_profit`, `waste_cost` bị bỏ (không có trong JSON) với Manager. Tổng các nhóm = `totals`.

**GET /api/v1/reports/waste** — A K (giá trị); M (chỉ số lượng) (QL-20). `from, to, machine_id?, material_id?, reason?` → `{ items: [{ discard_id, machine, slot_code, material, quantity, unit, lot: { expiry_date, lot_code }, reason, user, occurred_at, value? }], totals: { by_machine, by_material, by_reason, total_value? } }`.

**GET /api/v1/expiry** — A M; O (phạm vi) (QL-20). `status=near_expiry|expired|missing_expiry, site_id?, machine_id?`, sắp theo hạn gần nhất → `[{ site, machine, slot_code, material, expiry_date, quantity, status }]`.

### Đối soát (QL-14)
| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| GET | `/api/v1/reconciliation/summary` | A M K | `from, to` → `{ by_method: [{ method, count, amount }], total (khớp reports/sales), other_income_total, cash: [{ machine, collections: [{ id, expected_total, counted, diff, collected_at }] }], machines_with_unsynced_offline: [machine_id] }` |
| POST | `/api/v1/reconciliation/imports` | A M K **[IK]** | `multipart/form-data`: `method=jetpay\|momo`, `from`, `to`, `file` (CSV/XLSX ≤ 10 MB). → `202 { id, status: "processing" }`. Lỗi `400 FILE_FORMAT_INVALID` (dữ liệu đối soát cũ giữ nguyên) |
| GET | `/api/v1/reconciliation/imports/{id}` | A M K | `{ status: processing\|done\|failed, error?, counts: { matched, amount_diff, missing_partner, missing_system }, amounts: {...} }` |
| GET | `/api/v1/reconciliation/imports/{id}/items` | A M K | Lọc `match_status` → `[{ id, provider_txn_id, order_id, system_amount, partner_amount, match_status, reviewed }]` |
| POST | `/api/v1/reconciliation/items/{id}/review` | A M K | `{ note }` |

Trong MVP, định dạng tệp JetPay/Momo do mock định nghĩa (CSV: `provider_txn_id,amount,paid_at,status`); bản thật thay parser khi có tài liệu.

## 7. Cấu hình thanh toán, hóa đơn, tích hợp

### Thanh toán (QL-13)
| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| GET | `/api/v1/payment-methods` | A | `[{ code, name, kind, connection: { status: "not_configured\|ok\|error", impl: "mock\|real", credentials_hint: "…a9f2" } }]` |
| PUT | `/api/v1/payment-connections/{method}` | A | `{ "credentials": { ...trường theo phương thức } }` → `200` (không trả lại bí mật). Trường bản mock: `{ "merchant_id", "secret_key" }`; bản thật cập nhật khi có tài liệu. Trả `webhook_url` để khai báo với đối tác |
| GET | `/api/v1/machines/{id}/payment-methods` | A | `[{ code, enabled }]` |
| PUT | `/api/v1/machines/{id}/payment-methods` | A | `{ "methods": [ { "code": "jetpay", "enabled": true } ] }`. Lỗi `422 PAYMENT_CONNECTION_MISSING` (`details`: thiếu gì). Áp dụng cho đơn mới; đẩy `config.updated` |

### Hóa đơn (QL-16)
| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| GET | `/api/v1/settings/invoice` | A K | `{ policy: "immediate\|after_delivery\|end_of_day\|manual", cutoff_time: "22:00", effective_from }` |
| PUT | `/api/v1/settings/invoice` | A K | Như trên; áp cho đơn ghi nhận sau lúc đổi |
| GET | `/api/v1/invoices` | A M K | Lọc `status=not_issued\|waiting\|issued\|error\|needs_adjustment, from, to, machine_id` → `[{ order_id, display_code, amount, status, invoice_no, invoice_date, attempts, last_error, lookup_url }]` |
| POST | `/api/v1/invoices/{order_id}/retry` | A K **[IK]** | Thử lại một đơn lỗi. Lỗi `409 INVALID_STATE` (đã lập) |
| POST | `/api/v1/invoices/issue` | A K **[IK]** | Chế độ `manual`: `{ "order_ids": [...] }` → `202 { queued: n, skipped: [{ order_id, reason }] }` |

### Kết nối MISA Hóa đơn, AMIS, Lomas và đồng bộ (QL-17, QL-18, QL-19)
| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| GET | `/api/v1/integrations` | A M K | `[{ target: "misa_einvoice\|amis\|lomas", status, impl: "mock\|real", last_success_at, pending, errors, credentials_hint }]` |
| PUT | `/api/v1/integrations/{target}` | A | `{ "config": {...}, "credentials": {...} }` → `200`; kiểm tra kết nối thử, trả `status`. Khi chuyển từ chưa kết nối sang ok, các bản ghi chờ được gửi theo thứ tự |
| DELETE | `/api/v1/integrations/{target}` | A | Ngắt kết nối → bản ghi mới ở `waiting_connection` |
| GET | `/api/v1/sync/records` | A M K | Lọc `target, status=pending\|error\|synced\|waiting_connection, entity_type` → `[{ id, target, entity_type, entity_id, display, status, attempts, last_error, last_attempt_at, synced_at }]` |
| POST | `/api/v1/sync/records/retry` | A M K **[IK]** | `{ "ids": [...] }` hoặc `{ "target": "amis", "all_errors": true }` → `202 { queued }` |

## 8. Cảnh báo và realtime cho web

### Cảnh báo (VH-03)
| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| GET | `/api/v1/alerts` | A M; O (phạm vi); K (chỉ loại hóa đơn/đồng bộ) | Lọc `status=open\|closed, machine_id, type, from, to` |
| POST | `/api/v1/alerts/{id}/ack` | A M O | Đánh dấu đã xem (không đóng; cảnh báo tự đóng theo điều kiện) |

`Alert`:
```json
{ "id": "…", "type": "stock_low", "severity": "warning", "status": "open",
  "machine": { "id": "…", "name": "Sảnh A", "site_name": "Tòa X" },
  "title": "Bột sữa sắp hết", "payload": { "slot_code": "powder_1", "quantity": "180.000", "threshold": "200.000" },
  "stops_sale": false, "occurred_at": "…", "created_at": "…", "closed_at": null, "acked_by": null }
```
`type` ∈ `offline, machine_error, unknown_error_code, temperature, stock_low, stock_empty, near_expiry, expired, missing_expiry, order_needs_attention, invoice_needs_adjustment, invoice_waiting, sync_backlog, storage_low`.
Người nhận: Operator phụ trách + Manager + Admin cho cảnh báo máy; Admin + Kế toán cho `invoice_*`; Admin + Manager cho `sync_backlog`.

### GET /api/v1/stream — A M K O (SSE)
`Accept: text/event-stream`; cookie phiên. Header `Last-Event-ID` (trình duyệt tự gửi khi nối lại) → máy chủ phát lại sự kiện trong 1 giờ gần nhất. Máy chủ gửi `: ping` mỗi 15 giây. Chỉ gửi sự kiện thuộc doanh nghiệp và phạm vi người dùng.

```
id: 01JFQ8...
event: alert.opened
data: {"alert": Alert}
```

| event | data | Dùng cho |
|---|---|---|
| `alert.opened` | `{ alert }` | VH-03 (đo 3 giây: `alert.created_at` → hiển thị) |
| `alert.closed` | `{ alert_id, machine_id, close_reason }` | VH-03 |
| `machine.status_changed` | `{ machine_id, display_state, conn_state, sell_blocked, last_seen_at, open_errors }` | QL-08, VH-02 |
| `machine.telemetry` | `{ machine_id, tech }` (gộp tối đa 1 lần/5 giây/máy) | QL-08 chi tiết |
| `stock.updated` | `{ machine_id, items: [ { slot_id, quantity, statuses, lot } ] }` | QL-07, VH-02 |
| `order.updated` | `{ order_id, machine_id, status, total }` (chỉ A M K) | QL-15 |
| `sync.updated` | `{ target, pending, errors }` (A M K) | QL-19 |
| `task.assigned` | `{ kind: "refill\|maintenance", id, machine_id }` (Operator được giao) | VH-01 |
| `session.revoked` | `{}` | Client chuyển về đăng nhập |

## 9. API thiết bị (CukCuk Order trên máy)

Tất cả trừ `activate` và `token` dùng `Authorization: Bearer`. `tenant_id`, `machine_id` lấy từ token. Request/response có thể nén `Content-Encoding: gzip`.

### POST /device/v1/activate — P (OD-01)
```json
{ "code": "7KQ4-M2XD", "serial": "LE308GV-000123", "model": "LE308G-V", "app_version": "0.4.0", "sw_version": "1.0.3" }
```
`201`:
```json
{ "device_id": "…", "device_secret": "base64-32-bytes (chỉ trả một lần)", "machine_id": "…", "tenant_timezone": "Asia/Ho_Chi_Minh" }
```
Lỗi: `400 ACTIVATION_CODE_INVALID` (sai/hết hạn/đã dùng), `422 SERIAL_MISMATCH` (serial máy khác serial đã đăng ký cho mã này), `422 MACHINE_INACTIVE`, `409 DEVICE_ALREADY_ACTIVE` (máy đã có màn hình active và mã không có `replace_existing`), `429 RATE_LIMITED` (10 lần/giờ/IP).

### POST /device/v1/token — P
`{ "device_id", "device_secret" }` → `200 { "access_token", "expires_in": 900, "server_time": "…" }`. Lỗi `401 UNAUTHENTICATED`, `403 DEVICE_REVOKED`, `403 MACHINE_INACTIVE`. Máy gọi lại khi còn 2 phút.

### GET /device/v1/config — D (OD-02, OD-03, QL-39)
Header `If-None-Match: "<version>"` → `304` nếu không đổi.
```json
{ "version": 42,
  "machine": { "id": "…", "name": "Sảnh A", "status": "active", "display_code_prefix": "A123" },
  "tenant": { "timezone": "Asia/Ho_Chi_Minh", "currency": "VND" },
  "timeouts": { "payment_s": 180, "pickup_s": 120, "idle_s": 60, "noncash_offline_grace_s": 30 },
  "heartbeat": { "period_s": 30 },
  "payment_methods": [ { "code": "jetpay", "kind": "qr_transfer", "name": "Chuyển khoản", "enabled": true, "requires_online": true },
                       { "code": "cash_mdb", "kind": "cash", "name": "Tiền mặt", "enabled": true, "requires_online": false, "note": "Máy không trả tiền thừa" } ],
  "slots": [ { "slot_id": "…", "code": "powder_1", "material_id": "…", "material_name": "Bột sữa", "unit": "g", "track_expiry": true, "stock_method": "computed" } ],
  "menu": [ { "product_id": "…", "name": "Cà phê sữa", "price": 25000, "tax_rate": 8, "image_url": "…", "sort": 1,
              "recipe": [ { "material_id": "…", "quantity": "18.000" } ],
              "option_groups": [ { "id": "…", "kind": "sugar", "name": "Đường", "levels": [ { "id": "…", "name": "Vừa", "is_default": true, "device_param": {} } ] } ] } ],
  "error_definitions": [ { "code": "E12", "group": "grinder", "severity": "critical" } ],
  "unknown_error_severity": "critical",
  "voucher_enabled": true }
```

### GET /device/v1/stock — D (OD-02)
```json
{ "applied_device_seq": 5123, "as_of": "…",
  "slots": [ { "slot_id": "…", "quantity": "820.000", "lot": { "lot_id": "…", "expiry_date": "2026-12-26" } } ] }
```
Máy hiển thị tồn = `quantity` − tiêu hao cục bộ có `seq > applied_device_seq`.

### POST /device/v1/heartbeat — D (QL-08)
```json
{ "device_time": "…", "sw_version": "1.0.3", "app_version": "0.4.0", "network_type": "wifi|ethernet|4g|3g",
  "signal_dbm": -60, "heartbeat_period_s": 30, "storage_free_pct": 72,
  "outbox_pending": 0, "last_acked_seq": 5123,
  "tech": { "water_temp": 92.5, "water_temp_min": 85, "water_temp_max": 96, "water_level_ml": 41000, "cups_empty": false,
            "current_action": "idle", "action_result": "ok", "controller_comm": { "brewer": "ok", "ice": "ok", "mdb": "ok" }, "reported_at": "…" } }
```
`200 { "server_time": "…", "config_version": 42, "stock_version": 77, "app_release": null }`. Máy so `config_version`/`stock_version` để tải lại nếu WebSocket lỡ thông báo.
Lưu ý: nhiệt độ ngoài khoảng, nước dưới ngưỡng phải gửi ngay qua `sync/events` (không chờ heartbeat) để đạt 3 giây.

### POST /device/v1/sync/events — D **(idempotent theo `event_id`)** (OD-06, OD-08, OD-09, OD-10, QL-08)
Một đường duy nhất cho mọi sự kiện từ máy, trực tuyến và ngoại tuyến.
```json
{ "events": [
  { "event_id": "0194…", "seq": 5124, "type": "order.created", "occurred_at": "…", "payload": { … } },
  { "event_id": "0194…", "seq": 5125, "type": "cash.credited", "occurred_at": "…", "payload": { … } } ],
  "clock_offset_ms": 1200 }
```
Ràng buộc: ≤ 200 sự kiện, ≤ 1 MB/lô; `seq` tăng dần liên tục theo thiết bị; gửi theo thứ tự.
Response `200`:
```json
{ "ack_seq": 5125, "duplicates": 0, "missing_from": null, "rejected": [], "stock_version": 78 }
```
- `ack_seq`: `seq` liền mạch cao nhất đã lưu bền; máy xóa outbox ≤ `ack_seq`.
- Sự kiện trùng `event_id` → bỏ qua, vẫn tính vào ack.
- Thiếu `seq` → `missing_from` = seq thiếu đầu tiên; sự kiện sau được lưu nhưng chưa xử lý đến khi bù.
- `rejected`: `[{ event_id, code, message }]` cho sự kiện sai schema (`EVENT_SCHEMA_INVALID`); vẫn được ack (lưu vào hàng chờ xem xét) để không chặn outbox mãi mãi.
- Lỗi cả lô: `413 PAYLOAD_TOO_LARGE`, `401`, `403 DEVICE_REVOKED` (máy giữ outbox, dừng bán và hiển thị "chưa được kích hoạt"; dữ liệu chưa gửi sẽ gửi sau khi kích hoạt lại với cùng serial).

**Danh mục sự kiện và payload:**
| type | payload | Xử lý trên nền tảng |
|---|---|---|
| `order.created` | `{ order_id, display_code, origin: "online\|offline", lines: [ { line_no, product_id, product_name, quantity, unit_price, tax_rate, options: { sugar_level_id, ice_level_id, labels } } ], subtotal, discount, total, voucher_code?, method }` | Upsert `orders` (id do máy sinh); `recorded_at` = lúc nhận lần đầu |
| `cash.credited` | `{ order_id, amount, credited_total }` | Lưu; cập nhật hiển thị |
| `order.paid` | `{ order_id, method: "cash_mdb", paid_amount, overpay }` | `payments` (provider_txn_id = event_id); chỉ cho tiền mặt |
| `other_income.recorded` | `{ order_id?, amount, reason: "overpay\|underpay_cancel" }` | `other_income` |
| `order.failed` | `{ order_id, reason: "timeout\|cancelled\|payment_rejected", cash_received }` | `failed_expired` |
| `brew.started` | `{ order_id, line_no, cup_index }` | `preparing` |
| `brew.succeeded` | `{ order_id, line_no, cup_index, consumption: [ { slot_id, quantity } ] }` | Tiêu hao vào sổ cái (`movement_id` = event_id + slot) |
| `brew.failed` | `{ order_id, line_no, cup_index, error_code, consumption: [ ... ] \| null }` | `needs_attention`, cảnh báo; `null` → "chưa rõ" |
| `order.ready` | `{ order_id }` | `ready`; kích hoạt hóa đơn `after_delivery` |
| `order.picked_up` | `{ order_id, auto: false }` | `picked_up` |
| `order.needs_attention` | `{ order_id, reason: "brew_failed\|power_loss_unknown\|late_payment" }` | Cảnh báo giao dịch |
| `machine.error_raised` | `{ code, action, details }` | `machine_errors`, mức hiệu lực, `sell_blocked`, cảnh báo |
| `machine.error_cleared` | `{ code }` | Đóng lỗi, gỡ ngừng bán nếu hết lỗi nghiêm trọng |
| `machine.temperature` | `{ water_temp, min, max }` | Ngoài khoảng → lỗi ảo `TEMP_OUT_OF_RANGE` |
| `sensor.water_level` | `{ water_level_ml }` | `sensor_reading`, cảnh báo nước |
| `sensor.cups_empty` | `{ empty: true }` | Tồn ly "hết" |
| `machine.booted` | `{ reason: "power_restored\|restart", recovered_orders: [order_id] }` | Ghi nhận; hiển thị trong chi tiết máy |

### POST /device/v1/orders/{id}/payment-intents — D **[IK]** (OD-04, OD-05)
Yêu cầu: sự kiện `order.created` của đơn đã được ack (nếu chưa, máy gửi `sync/events` trước).
`Idempotency-Key: <order_id>:<method>`.
```json
{ "method": "jetpay|momo", "amount": 20000 }
```
`201`:
```json
{ "intent_id": "…", "method": "jetpay", "amount": 20000, "qr_payload": "000201010212…", "deeplink": null, "expires_at": "…" }
```
Lỗi: `404 NOT_FOUND` (đơn chưa đồng bộ), `409 INVALID_STATE` (đơn không ở `pending_payment`), `422 AMOUNT_MISMATCH`, `422 PAYMENT_METHOD_DISABLED`, `502 UPSTREAM_ERROR`, `504 UPSTREAM_TIMEOUT` (máy hiển thị "không tạo được mã, chọn phương thức khác").

### GET /device/v1/orders/{id}/payment — D
Dự phòng khi WebSocket không nhận được: gọi mỗi 2 giây trong lúc chờ.
`200 { "status": "pending|succeeded|failed|expired|needs_attention", "paid_amount": 20000, "paid_at": "…" }`.

### POST /device/v1/orders/{id}/cancel — D **[IK]**
Hết giờ hoặc Buyer hủy đơn không tiền mặt. Máy chủ khóa đơn: chưa thanh toán → `failed_expired`; đã thanh toán → trả trạng thái thật.
`{ "reason": "timeout|cancelled" }` → `200 { "status": "failed_expired" }` hoặc `200 { "status": "paid" }` (máy phải pha). Tiền về sau khi đã hủy → máy chủ chuyển `needs_attention` + cảnh báo.

### POST /device/v1/vouchers/validate — D (OD-07)
```json
{ "order_id": "…", "code": "TET2027", "subtotal": 25000 }
```
`200`:
```json
{ "valid": true, "type": "amount|percent", "value": 5000, "discount": 5000, "total": 20000, "token": "…" }
```
hoặc `200 { "valid": false, "reason": "not_found|expired|used|not_applicable|discount_exceeds_total" }`.
Lỗi: `504 UPSTREAM_TIMEOUT` / `502 UPSTREAM_ERROR` (Order hiển thị "không áp được", Buyer mua giá gốc). Timeout 5 giây. `token` đi kèm `order.created` (trường `voucher_code`, `voucher_token`) để nền tảng kiểm số giảm. Làm tròn % theo đồng (làm tròn xuống).

### GET /device/v1/app-release — D
`200 { "version": "0.5.0", "url": "https://…/order-0.5.0.apk", "sha256": "…", "mandatory": false }` hoặc `204`.

### WebSocket /device/v1/ws — D
Kết nối: `wss://…/device/v1/ws` với header `Authorization: Bearer`. Máy chủ gửi `ping` 20 giây/lần; mất kết nối → máy tự nối lại (backoff 1, 2, 5, 10, 30 giây) và gọi `heartbeat` để so phiên bản.
Tin nhắn máy chủ → máy (JSON `{ "type", "data" }`):
| type | data | Máy làm gì |
|---|---|---|
| `payment.succeeded` | `{ order_id, method, paid_amount }` | Chuyển `paid`, pha |
| `payment.failed` | `{ order_id, reason }` | Báo thất bại |
| `config.updated` | `{ version }` | Gọi `GET /config` |
| `stock.updated` | `{ version }` | Gọi `GET /stock` |
| `device.revoked` | `{}` | Dừng bán, màn hình "chưa được kích hoạt", giữ outbox |
| `sync.request` | `{}` | Đẩy outbox ngay |
Máy không gửi dữ liệu nghiệp vụ qua WebSocket (chỉ `pong`).

## 10. Webhook thanh toán

### POST /webhooks/payments/{method}/{connection_id} — W (OD-04, OD-05)
- Body và header theo định dạng đối tác; adapter `verifyWebhook` kiểm chữ ký bằng bí mật của `connection_id`.
- Xử lý: lưu thô `webhook_inbox` (trùng → bỏ qua) → chữ ký sai: `401`, ghi log, không xử lý → hỏi lại `queryStatus` → so số tiền → ghi `payments` (UNIQUE `method, provider_txn_id`) → chuyển đơn.
- Luôn trả `200` cho thông báo hợp lệ, kể cả trùng (để đối tác ngừng gửi lại). Thân trả lời theo yêu cầu của đối tác (adapter quyết định).
- Kết quả nghiệp vụ: đúng số tiền + đơn `pending_payment` → `paid`; đơn đã `failed_expired` hoặc sai số tiền → `needs_attention` + cảnh báo; trùng → không đổi gì.
- **Bản mock (MVP):** chữ ký `X-Mock-Signature: hex(HMAC-SHA256(secret_key, raw_body))`; body:
```json
{ "provider_ref": "…", "provider_txn_id": "MOCK-…", "amount": 20000, "status": "succeeded|failed", "paid_at": "…", "bank_ref": "FT2412…" }
```

## 11. API điều khiển mock — chỉ dev/staging (QĐ-009)

Không đăng ký route ở production. Yêu cầu header `X-Mock-Token` (biến môi trường). Dùng cho e2e và demo.

| Method | Path | Mô tả |
|---|---|---|
| POST | `/mock/v1/{port}/next` | `port` ∈ `jetpay, momo, einvoice, accounting, crm`. Ép kết quả cho N lần gọi tới: `{ "outcome": "ok\|rejected\|retryable\|timeout_processed\|timeout_not_processed", "times": 1, "reason": "…" }` |
| POST | `/mock/v1/payments/{provider_ref}/callback` | Bắn callback thủ công: `{ "status": "succeeded\|failed", "amount"?: 20000, "delay_s": 0, "repeat": 1, "bad_signature": false }` |
| POST | `/mock/v1/payments/{provider_ref}/suppress-callback` | Không gửi callback (chỉ trả qua `queryStatus`) |
| GET | `/mock/v1/store/{port}` | Xem dữ liệu mock đã nhận (hóa đơn đã lập, bản ghi AMIS, voucher đã dùng) để khẳng định không trùng |
| POST | `/mock/v1/vouchers` | Tạo voucher mock: `{ code, type, value, expires_at, max_uses }` |
| POST | `/mock/v1/reset` | Xóa dữ liệu mock |

Quy tắc theo dữ liệu (không cần gọi API): 2 chữ số cuối của số tiền thanh toán `01` thất bại, `02` callback trễ 4 phút, `03` callback trùng 3 lần, `04` sai số tiền, `05` timeout, `06` không callback; voucher `MOCK-EXPIRED`, `MOCK-USED`, `MOCK-TIMEOUT`, `MOCK-PCT10`, `MOCK-AMT5000`; pháp nhân tên chứa `[mock-fail]` → hóa đơn bị từ chối.

Bộ mô phỏng máy (`tools/device-sim`) dùng chính các API mục 9; không cần endpoint riêng.

## 12. Tổng hợp mã lỗi nghiệp vụ

| HTTP | code | Endpoint |
|---|---|---|
| 409 | `EMAIL_TAKEN` | signup, users |
| 400 | `TOKEN_INVALID_OR_EXPIRED` | password-reset/confirm, invitations/accept |
| 422 | `LAST_ADMIN` | PATCH users |
| 422 | `NOT_OPERATOR` | assignments |
| 422 | `SITE_HAS_ACTIVE_MACHINES` | DELETE sites |
| 409 | `SERIAL_TAKEN` | POST machines |
| 422 | `UNKNOWN_MODEL` | POST machines |
| 422 | `MACHINE_INACTIVE` | activation-codes, device activate/token |
| 409 | `NAME_TAKEN` | materials |
| 422 | `MATERIAL_IN_ACTIVE_RECIPE` | materials hide |
| 422 | `DUPLICATE_MATERIAL_IN_MACHINE` | PUT slots |
| 422 | `EXCEEDS_CAPACITY` | slots, refill, restock, count |
| 422 | `EXPIRY_REQUIRED` / `EXPIRY_IN_PAST` | slots, restock |
| 409 | `DISCARD_REQUIRED` | restock, refill complete |
| 422 | `CONFIRMATION_REQUIRED` | discard |
| 422 | `USE_WATER_REPLACEMENT` | restock nước |
| 422 | `RECIPE_INVALID` | recipe |
| 422 | `OPTION_GROUP_NO_DEFAULT` | options |
| 422 | `ASSIGNEE_NOT_IN_SCOPE` | refill-tickets, maintenance-tasks |
| 422 | `PAYMENT_CONNECTION_MISSING` | machine payment-methods |
| 422 | `PAYMENT_METHOD_DISABLED` | payment-intents |
| 422 | `AMOUNT_MISMATCH` | payment-intents |
| 400 | `FILE_FORMAT_INVALID` | reconciliation imports |
| 400 | `ACTIVATION_CODE_INVALID` | device activate |
| 422 | `SERIAL_MISMATCH` | device activate |
| 409 | `DEVICE_ALREADY_ACTIVE` | device activate |
| — | `EVENT_SCHEMA_INVALID` | trong `rejected` của sync/events |

## 13. Ma trận quyền tóm tắt theo nhóm endpoint

| Nhóm | A | M | K | O | D |
|---|---|---|---|---|---|
| auth, me | ✓ | ✓ | ✓ | ✓ | — |
| users, assignments | ✓ | — | — | — | — |
| sites, machines (ghi) | ✓ | — | — | — | — |
| machines, dashboard (đọc) | ✓ | ✓ | — | phạm vi | — |
| activation-codes, admin-pin | ✓ | ✓ | — | phạm vi | — |
| materials, slots (ghi), products, menu | ✓ | ✓ | — | — | — |
| stock, expiry (đọc) | ✓ | ✓ | — | phạm vi | — |
| error-definitions (đọc) / severity (ghi) | ✓ / ✓ | ✓ / — | — | ✓ / — | — |
| refill-tickets (tạo/hủy) | ✓ | ✓ | — | — | — |
| restock, discard, count, water, refill complete, cash-collections | — | — | — | phạm vi | — |
| maintenance-tasks (giao) / complete, incident | ✓ / — | ✓ / — | — | — / phạm vi | — |
| orders, other-income, reconciliation | ✓ | ✓ | ✓ | — | — |
| orders resolution | ✓ | ✓ | — | — | — |
| reports/sales (giá vốn, lãi gộp) | ✓ | doanh số | ✓ | — | — |
| reports/waste (giá trị) | ✓ | số lượng | ✓ | — | — |
| payment-methods, payment-connections | ✓ | — | — | — | — |
| settings/invoice, invoices retry/issue | ✓ | — | ✓ | — | — |
| invoices (đọc) | ✓ | ✓ | ✓ | — | — |
| integrations (ghi) / sync (đọc, retry) | ✓ / ✓ | — / ✓ | — / ✓ | — | — |
| alerts, stream | ✓ | ✓ | hóa đơn/đồng bộ | phạm vi | — |
| /device/v1/* | — | — | — | — | ✓ |

"Phạm vi" = chỉ máy/điểm được gán (`operator_assignments`); ngoài phạm vi trả `404`.

## 14. Truy vết

Bảng ánh xạ 38 story P0 → thành phần → endpoint nằm ở `docs/kien-truc.md` mục 15.
