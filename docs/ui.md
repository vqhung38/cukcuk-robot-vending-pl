# Thiết kế giao diện MVP: MISA CukCuk Vending

Mã việc: V-003. Trạng thái: bản nháp 1, chờ duyệt cùng G2. Ngày: 2026-12-24.
Nguồn: `docs/spec.md` (G1 đã duyệt, QĐ-008), `docs/kien-truc.md`, `docs/api.md`, `team/quyet-dinh.md` (QĐ-001…QĐ-009).
Tích hợp ngoài chạy bằng mock (QĐ-009); giao diện không đổi khi chuyển sang tích hợp thật, trừ nhãn "MOCK" ở màn kết nối.
Ngoài phạm vi: nâng cấp gói, thu phí thuê bao (QĐ-006). Không có màn hình nào về giá gói.

## 1. Nguyên tắc thiết kế

1. **Việc chính trước, đường ngắn nhất.** Mục tiêu: Buyer mua một ly không đổi tùy chọn trong ≤ 5 lần chạm với JetPay/Momo (chạm bắt đầu, chọn đồ uống, Thêm vào đơn, Thanh toán, chọn phương thức) và ≤ 7 với tiền mặt (thêm tích "Tôi đã hiểu" và Tiếp tục, do bước cảnh báo bắt buộc); Operator từ thông báo đến hành động xử lý trong ≤ 3 lần chạm. Admin mới đăng ký đến lúc máy bán được đồ uống đầu tiên đi theo một danh sách bước duy nhất (mục 4.3).
2. **Tiền không bao giờ gây bất ngờ.** Mọi chỗ có thể mất tiền (tiền mặt không trả thừa, hủy sau khi bỏ tiền, tiền dư, đưa thiếu) đều nói rõ bằng chữ trước khi người dùng hành động, bằng số tiền cụ thể.
3. **Không chặn một mình bằng màu.** Trạng thái luôn có chữ và biểu tượng đi kèm màu.
4. **Hành động không thể hoàn tác thì có bước xác nhận bằng chữ**, không dùng hộp thoại "OK/Hủy" chung chung (xả lô, hủy đơn đã bỏ tiền, thu hồi màn hình Order, ngừng hoạt động máy).
5. **Nhấn hai lần không gây hại.** Nút ghi dữ liệu bị khóa sau lần bấm đầu cho đến khi có phản hồi; mỗi lần mở form tạo một `Idempotency-Key`, giữ nguyên khi thử lại cùng nội dung (các endpoint [IK] trong `docs/api.md`).
6. **Hiển thị đúng điều máy chủ quyết định.** Giao diện ẩn/hiện theo `GET /api/v1/me` → `permissions`, nhưng luôn xử lý `403`/`404` từ máy chủ (QL-12).
7. Tiếng Việt, VND dạng `25.000 đ`, ngày `24/12/2026`, giờ 24h theo múi giờ doanh nghiệp (`tenant.timezone`); số lượng tồn kèm đơn vị (`1.250,5 g`).

## 2. Vai trò và quyền xem màn hình

Ký hiệu: A Admin, M Manager, K Kế toán, O Operator, B Buyer (ẩn danh). `✓` đầy đủ, `đọc` chỉ xem, `p` chỉ máy/điểm được gán (ngoài phạm vi trả 404 và giao diện hiện "Không tìm thấy"), `—` không thấy mục menu và truy cập trực tiếp ra màn "Không có quyền". Ma trận bám mục 13 của `docs/api.md`.

### 2.1 CukCuk Quản lý (web; A, M, K)
Operator đăng nhập ở cùng địa chỉ nhưng được chuyển thẳng sang CukCuk Vận hành (mục 3.2); Operator vào đường dẫn Quản lý thì thấy "Không có quyền".

| Mã | Màn hình | A | M | K | Ghi chú theo vai trò |
|---|---|---|---|---|---|
| MQ-01…04 | Đăng nhập, đăng ký, đặt lại mật khẩu, nhận lời mời | công khai | | | |
| MQ-05 | Bắt đầu (onboarding) | ✓ | — | — | Chỉ Admin thấy |
| MQ-06 | Tổng quan mạng lưới | ✓ | ✓ | — | |
| MQ-07 | Danh sách máy | ✓ | đọc | — | Thêm/ngừng/hoạt động lại chỉ A |
| MQ-08 | Chi tiết máy | ✓ | ✓ | — | Tab Thanh toán chỉ A |
| MQ-09 | Vị trí chứa của máy | ✓ | ✓ | — | |
| MQ-10 | Thực đơn của máy | ✓ | ✓ | — | |
| MQ-11 | Thanh toán của máy | ✓ | — | — | |
| MQ-12 | Kích hoạt CukCuk Order | ✓ | ✓ | — | Thu hồi màn hình: A, M |
| MQ-13 | Điểm bán | ✓ | đọc | — | |
| MQ-14 | Thêm/sửa máy | ✓ | — | — | |
| MQ-15 | Danh sách đồ uống | ✓ | ✓ | — | Giá vốn ước tính chỉ A (xem 9, mục A5) |
| MQ-16 | Chi tiết đồ uống: công thức, tùy chọn | ✓ | ✓ | — | |
| MQ-17 | Nguyên vật liệu | ✓ | ✓ | — | Giá vốn đơn vị: A, M sửa được (QL-04) |
| MQ-18 | Hết hạn và hao hụt | ✓ | ✓ (không giá trị) | chỉ tab Hao hụt | M thấy số lượng, không thấy giá trị |
| MQ-19 | Cảnh báo | ✓ | ✓ | chỉ loại hóa đơn/đồng bộ | |
| MQ-20 | Phiếu tiếp liệu | ✓ | ✓ | — | |
| MQ-21 | Việc vệ sinh/bảo trì | ✓ | ✓ | — | |
| MQ-22 | Danh mục lỗi | ✓ sửa mức | đọc | — | |
| MQ-23 | Doanh số và lãi gộp | ✓ | doanh số (ẩn giá vốn, lãi gộp, hao hụt) | ✓ | |
| MQ-24 | Đơn hàng và đơn "Cần xử lý" | ✓ | ✓ xử lý | đọc | Giá vốn dòng hàng chỉ A, K |
| MQ-25 | Mục khác | ✓ | ✓ | ✓ | Xác nhận đã xem: A, M, K |
| MQ-26 | Đối soát | ✓ | ✓ | ✓ | |
| MQ-27 | Cấu hình thanh toán | ✓ | — | — | |
| MQ-28 | Hóa đơn điện tử | ✓ | đọc danh sách | ✓ | Cấu hình, thử lại, lập tay: A, K |
| MQ-29 | Kết nối và đồng bộ | ✓ | xem, thử lại | xem, thử lại | Khai báo, ngắt kết nối chỉ A |
| MQ-30 | Người dùng và phân quyền | ✓ | — | — | |
| MQ-31 | Hồ sơ doanh nghiệp | ✓ | — | — | Cần API mới (mục 9, A1) |
| MQ-32 | Tài khoản của tôi | ✓ | ✓ | ✓ | |

### 2.2 CukCuk Vận hành (PWA; O; A và M xem được để hỗ trợ)
Admin và Manager vào được `/van-hanh` với dữ liệu toàn doanh nghiệp (giao diện xem và thao tác cảnh báo/máy, không có thao tác tiếp liệu/thu tiền vì chỉ Operator có quyền ghi, `docs/api.md` mục 13). Mặc định, A và M đăng nhập vào Quản lý.

| Mã | Màn hình | O | A, M |
|---|---|---|---|
| MV-01 | Đăng nhập | công khai | |
| MV-02 | Việc của tôi (trang chủ) | p | — (dùng MQ-06) |
| MV-03 | Máy của tôi | p | toàn bộ, chỉ xem |
| MV-04 | Chi tiết máy | p | chỉ xem |
| MV-05 | Cảnh báo | p | ✓ (xác nhận đã xem) |
| MV-06 | Chi tiết phiếu tiếp | p | đọc |
| MV-07 | Tiếp nguyên vật liệu/ly/nắp (xả rồi tiếp) | p | — |
| MV-08 | Thay bình nước | p | — |
| MV-09 | Kiểm đếm | p | — |
| MV-10 | Vệ sinh và bảo trì | p | đọc |
| MV-11 | Báo sự cố | p | — |
| MV-12 | Thu tiền mặt | p | — |
| MV-13 | Hỗ trợ kích hoạt Order (mã kích hoạt, PIN) | p | ✓ |
| MV-14 | Tài khoản | ✓ | ✓ |

### 2.3 CukCuk Order (Buyer ẩn danh, không đăng nhập)
Không có vai trò. Quản trị tại máy chỉ qua PIN một lần do web sinh (MV-13/MQ-12); Buyer không có đường vào.

## 3. Sơ đồ điều hướng

### 3.1 CukCuk Quản lý
Bố cục máy tính: thanh bên trái cố định, thanh trên có chuông cảnh báo, tên doanh nghiệp, tài khoản. Mục hiện theo vai trò; trong ngoặc là vai trò thấy mục.

```
Quản lý
├─ Công khai: Đăng nhập · Đăng ký doanh nghiệp · Quên mật khẩu / Đặt lại · Nhận lời mời
├─ Bắt đầu (A, khi chưa hoàn tất bước nào)                       MQ-05
├─ Tổng quan (A, M)                                              MQ-06
├─ Máy (A, M)
│   ├─ Danh sách máy                                             MQ-07
│   └─ Chi tiết máy                                              MQ-08
│        ├─ Tab Trạng thái · Tồn và hạn · Lỗi đang mở
│        ├─ Vị trí chứa (MQ-09) · Thực đơn máy (MQ-10)
│        ├─ Thanh toán của máy (MQ-11, A) · Kích hoạt Order (MQ-12)
├─ Thực đơn (A, M)
│   ├─ Đồ uống (MQ-15) → Chi tiết: công thức, tùy chọn đường/đá (MQ-16)
│   └─ Nguyên vật liệu (MQ-17)
├─ Vận hành (A, M)
│   ├─ Cảnh báo (MQ-19; K chỉ hóa đơn/đồng bộ)
│   ├─ Phiếu tiếp liệu (MQ-20)
│   ├─ Vệ sinh và bảo trì (MQ-21)
│   └─ Hết hạn và hao hụt (MQ-18; K chỉ Hao hụt)
├─ Bán hàng (A, M, K)
│   ├─ Doanh số và lãi gộp (MQ-23)
│   ├─ Đơn hàng (MQ-24) · Đơn "Cần xử lý" là bộ lọc có huy hiệu số lượng
│   ├─ Mục khác (MQ-25)
│   └─ Đối soát (MQ-26)
├─ Hóa đơn và kế toán (A, M, K)
│   ├─ Hóa đơn điện tử (MQ-28)
│   └─ Kết nối và đồng bộ (MQ-29)
└─ Cài đặt
    ├─ Điểm bán (MQ-13; A, M đọc)
    ├─ Thanh toán (MQ-27; A)
    ├─ Danh mục lỗi (MQ-22; A, M, đọc với M)
    ├─ Người dùng (MQ-30; A)
    ├─ Hồ sơ doanh nghiệp (MQ-31; A)
    └─ Tài khoản của tôi (MQ-32; tất cả)
```

### 3.2 CukCuk Vận hành (điện thoại, PWA)
Thanh điều hướng dưới cùng 4 mục, mục "Cảnh báo" có huy hiệu số cảnh báo mở. Đăng nhập xong: Operator vào `/van-hanh`; A, M vào Quản lý.

```
Vận hành
├─ Đăng nhập                                                     MV-01
├─ Việc (trang chủ)                                              MV-02
│   ├─ Cảnh báo cần xử lý (rút gọn)
│   ├─ Phiếu tiếp liệu được giao → MV-06 → MV-07 / MV-08
│   ├─ Việc vệ sinh/bảo trì được giao → MV-10
│   └─ Lối tắt: Thu tiền mặt (MV-12) · Báo sự cố (MV-11) · Ghi nhận vệ sinh/bảo trì (MV-10)
├─ Máy                                                           MV-03
│   └─ Chi tiết máy                                              MV-04
│        ├─ Tồn và hạn → Tiếp (MV-07) · Thay bình (MV-08) · Kiểm đếm (MV-09)
│        ├─ Lỗi đang mở → Báo sự cố (MV-11)
│        └─ Kích hoạt Order / PIN quản trị (MV-13) · Thu tiền mặt (MV-12)
├─ Cảnh báo (đang mở / đã đóng)                                  MV-05
└─ Tôi (tài khoản, đăng xuất)                                    MV-14
```

### 3.3 CukCuk Order (màn hình 32" trên máy)
Một luồng tuyến tính, không có menu, không có thanh điều hướng. Mọi màn có nút "Quay lại" hoặc "Hủy" hợp lý trước thanh toán.

```
Order
├─ Chưa kích hoạt (MO-15) ── (cử chỉ ẩn + PIN) ──► Quản trị (MO-16) → kích hoạt bằng mã
└─ Đã kích hoạt
    ├─ Chờ (MO-01) ──chạm──► Thực đơn (MO-02)
    │     ├─ Tùy chọn đường/đá (MO-03) ──► Đơn của bạn (MO-04) ◄── Nhập voucher (MO-05)
    │     └─ Đơn của bạn (MO-04) → Chọn thanh toán (MO-06)
    │          ├─ Tiền mặt: Cảnh báo (MO-07) → Nhận tiền (MO-08)
    │          └─ JetPay / Momo: Quét mã (MO-09)
    ├─ Thanh toán không thành công (MO-10)
    ├─ Đang pha (MO-11) → Nhận đồ uống (MO-12)
    ├─ Cần hỗ trợ - đơn lỗi (MO-13)
    ├─ Tạm ngừng phục vụ (MO-14)
    └─ Thành phần chung: dải thông báo mất mạng; xác nhận hủy; nhắc "Bạn còn ở đó không?"
```
Cử chỉ vào Quản trị: chạm giữ 3 giây vào logo ở góc màn hình MO-01 hoặc MO-15, sau đó nhập PIN 6 số (`POST /machines/{id}/admin-pin`). Sai PIN 5 lần: khóa 5 phút.

## 4. Luồng chính

### 4.1 Order: từ chọn đồ uống đến nhận đồ uống

```mermaid
flowchart TD
  A[MO-01 Chờ] -- chạm --> B{Máy bán được?}
  B -- lỗi nghiêm trọng / mọi thanh toán tắt / ngừng hoạt động --> Z[MO-14 Tạm ngừng phục vụ]
  B -- được --> C[MO-02 Thực đơn: đồ uống còn / Tạm hết]
  C -- chạm đồ uống còn --> D{Có tùy chọn?}
  D -- có --> E[MO-03 Đường / Đá, mặc định chọn sẵn]
  D -- không --> F
  E --> F[MO-04 Đơn của bạn: dòng, tổng tiền]
  F -- thêm đồ uống --> C
  F -- Nhập voucher, chỉ khi có mạng --> G[MO-05 Voucher]
  G -- hợp lệ: hiện tổng mới --> F
  G -- sai / hết hạn / lỗi Lomas: nêu lý do, giá gốc --> F
  F -- Thanh toán --> H{Còn đủ NVL, chưa hết hạn?}
  H -- không: nêu đồ uống bị chặn, không hiện mã --> C
  H -- có --> I[MO-06 Chọn thanh toán]
  I -- Tiền mặt --> J[MO-07 Cảnh báo không trả tiền thừa + xác nhận]
  J -- Tôi hiểu, tiếp tục --> K[MO-08 Nhận tiền: đã nhận / còn thiếu]
  I -- JetPay hoặc Momo --> L[MO-09 Quét mã + đếm lùi]
  K -- đủ hoặc dư --> M[MO-11 Đang pha]
  L -- payment.succeeded --> M
  K -- hết giờ hoặc hủy --> N[MO-10 Không thành công]
  L -- hết giờ / từ chối / hủy --> N
  M -- pha xong --> O[MO-12 Nhận đồ uống]
  M -- pha lỗi / mất điện không rõ --> P[MO-13 Cần hỗ trợ: mã đơn + liên hệ]
  O -- lấy xong hoặc hết 120 giây --> A
  N --> A
  P --> A
```

Chi tiết các nhánh (mỗi nhánh nêu màn hình và câu chữ chính, đã bám `docs/spec.md` OD-02…OD-10):

| Nhánh | Hành vi giao diện |
|---|---|
| Đồ uống "tạm hết" | Thẻ đồ uống xám, nhãn "Tạm hết", không chạm chọn được, không nêu lý do (hết hàng hay hết hạn, OD-02). Chuyển trạng thái trong ≤ 3 giây khi có `stock.updated`/hết hạn theo đồng hồ, không cần thao tác. Nếu Buyer đã có đồ uống đó trong đơn lúc nó thành "tạm hết" hoặc tổng định lượng vượt tồn: MO-04 hiện dòng đỏ "Đồ uống X tạm hết, vui lòng bỏ khỏi đơn", khóa nút Thanh toán và không hiện mã thanh toán. |
| Máy ngừng bán do lỗi nghiêm trọng | Toàn màn hình MO-14: "Máy tạm ngừng phục vụ. Xin lỗi vì sự bất tiện." kèm tên máy, không nêu mã lỗi kỹ thuật cho Buyer. Tự mở bán lại khi hết lỗi nghiêm trọng, không cần thao tác. Nếu xảy ra khi Buyer đang ở MO-02/04: đơn chưa thanh toán bị hủy, về MO-14. Nếu Buyer đã bỏ một phần tiền mặt: xử lý như hết giờ (MO-10, tiền ghi "mục khác") và nói rõ; xem rủi ro R1 mục 11. |
| Voucher | MO-05 chỉ hiện khi có mạng và `voucher_enabled`. Gọi `POST /device/v1/vouchers/validate` timeout 5 giây: hiện vòng chờ "Đang kiểm tra mã…", quá 5 giây: "Không áp dụng được mã lúc này. Bạn vẫn có thể mua với giá gốc." Lý do từ chối: `not_found` "Mã không đúng", `expired` "Mã đã hết hạn", `used` "Mã đã được dùng", `not_applicable` "Mã không áp dụng cho đơn này", `discount_exceeds_total` "Mã không dùng được cho đơn này". Một voucher mỗi đơn; có nút "Bỏ mã". |
| Chọn thanh toán | MO-06 liệt kê phương thức bật cho máy (`payment_methods` trong config). Cạnh "Tiền mặt" luôn có dòng nhỏ "Máy không trả tiền thừa" (OD-06). Khi mất mạng JetPay/Momo ẩn và hiện dải thông báo: "Máy đang mất kết nối internet, hiện chỉ nhận tiền mặt." Không còn phương thức nào: MO-14. |
| Tiền mặt, cảnh báo | MO-07: tiêu đề "Trước khi bỏ tiền, xin lưu ý"; hai dòng chữ lớn: "Máy KHÔNG trả tiền thừa." và "Nếu hủy hoặc đưa thiếu, máy KHÔNG trả lại số tiền đã bỏ vào."; dòng số tiền phải trả `20.000 đ`; ô tích "Tôi đã hiểu" kèm nút "Tiếp tục" chỉ bật sau khi tích; nút phụ "Quay lại chọn cách thanh toán". Không có hành vi mặc định, xác nhận là thao tác chủ động (`cashEnable` chỉ sau bước này). Hiển thị cả khi mất mạng. |
| Tiền mặt, nhận tiền | MO-08: số lớn "Đã nhận 10.000 đ · Còn thiếu 10.000 đ", cập nhật theo `cash.credited`; vòng đếm lùi (mặc định 180 giây, `timeouts.payment_s`). Đủ: sang MO-11. Dư: sang MO-11 kèm khung thông báo trước khi pha "Bạn đưa dư 5.000 đ. Máy không trả tiền thừa; khoản này đã được ghi nhận." tồn tại 6 giây trên MO-11. |
| Tiền mặt, đưa thiếu hoặc hủy | Nút "Hủy" luôn có. Khi đã nhận > 0 đ, bấm Hủy mở hộp xác nhận chữ lớn: "Bạn đã bỏ 10.000 đ. Hủy bây giờ máy sẽ KHÔNG trả lại số tiền này." Hai nút: "Tiếp tục thanh toán" (nhấn mạnh, tiêu điểm mặc định) và "Vẫn hủy" (viền đỏ). Hết giờ: MO-10 nêu "Chưa đủ tiền trong thời gian chờ. Số tiền đã bỏ vào (10.000 đ) không được hoàn lại." Chưa bỏ tiền thì chỉ "Đơn đã hủy". |
| JetPay/Momo | MO-09: mã QR lớn (cạnh ≥ 480 px), số tiền, tên phương thức, hướng dẫn 3 bước ngắn, đếm lùi theo `expires_at`. Nhận `payment.succeeded` qua WebSocket hoặc hỏi `GET /device/v1/orders/{id}/payment` mỗi 2 giây. Hủy bởi Buyer: `POST /device/v1/orders/{id}/cancel`; nếu máy chủ trả `paid` thì sang MO-11 (không hủy được). Không tạo được mã (`502/504`): "Không tạo được mã thanh toán. Vui lòng chọn cách khác." quay MO-06. |
| Thanh toán thất bại, hết giờ | MO-10 theo lý do: hết giờ, đối tác từ chối, hủy. Chữ rõ "Đơn chưa được thanh toán. Không có đồ uống nào được pha." Với JetPay/Momo thêm: "Nếu bạn đã chuyển tiền, vui lòng liên hệ… kèm mã đơn A123-0457." (đối tác báo muộn sẽ thành "Cần xử lý" ở web). Nút "Về màn hình chính", tự về sau 20 giây. |
| Mạng đứt khi đang chờ JetPay/Momo | Chuyển trạng thái "Đang kiểm tra thanh toán…" tối đa 30 giây (`noncash_offline_grace_s`), rồi MO-10 hết giờ kèm câu liên hệ ở dòng trên. Không cho thử lại bằng JetPay/Momo; cho "Chọn tiền mặt". |
| Theo dõi pha | MO-11: tên từng đồ uống, trạng thái từng cốc ("Đang chờ", "Đang pha", "Xong") và tiến trình tổng ("Đang chuẩn bị", "Đang pha"). Không xác định được trạng thái: giữ trạng thái gần nhất kèm "Vui lòng chờ trong giây lát", không đoán. |
| Nhận đồ uống | MO-12: "Đồ uống của bạn đã sẵn sàng. Mời bạn lấy ở cửa nhận." kèm hình minh họa vị trí; về MO-01 khi nhận (máy báo `picked_up`) hoặc sau 120 giây (`timeouts.pickup_s`). |
| Pha lỗi hoặc không rõ | MO-13: "Rất tiếc, máy gặp sự cố khi pha đồ uống của bạn." Hiển thị mã đơn cỡ lớn, "Vui lòng giữ lại mã này và liên hệ [thông tin liên hệ điểm bán]." Không hứa hoàn tiền tự động. Về MO-01 khi bấm "Đã ghi nhận mã" hoặc sau 120 giây; mã đơn vẫn còn trong ngoại lệ ở web. Mất điện giữa chừng rồi có điện lại: cùng MO-13 (đơn "Cần xử lý", không tự "Đã nhận"). |
| Mất mạng (OD-10) | Dải vàng cố định ở đầu màn mọi màn của luồng mua: "Máy đang mất kết nối internet. Hiện chỉ nhận tiền mặt, không dùng được mã giảm giá." Thực đơn dùng dữ liệu đã lưu; đồ uống hết hoặc hết hạn vẫn bị chặn. Hiển thị tức thì khi mất kết nối, biến mất tự động khi có mạng. Không cho Buyer thấy số đơn chờ đồng bộ. |
| Không thao tác | Sau `idle_s` (60 giây) ở MO-02/03/04/05/06: hiện lời nhắc "Bạn còn ở đó không?" đếm lùi 10 giây; không chạm thì hủy đơn chưa thanh toán, trả voucher, về MO-01. Không áp dụng cho MO-08/09 (đã có đếm lùi thanh toán). |

### 4.2 Vận hành

**Luồng 1: nhận cảnh báo realtime, mở việc**
```mermaid
flowchart LR
  S[SSE alert.opened] --> T[Toast + huy hiệu + dải đầu màn trong ≤3 giây]
  T -- chạm --> U[MV-05 Chi tiết cảnh báo]
  U -- Đã xem --> V[POST /alerts/id/ack]
  U -- hành động nhanh theo loại --> W{Loại}
  W -- stock_low / stock_empty --> X[MV-07 hoặc MV-08]
  W -- near_expiry / expired / missing_expiry --> Y[MV-07 xả lô cũ, tiếp lô mới]
  W -- machine_error / temperature / unknown_error_code --> Z[MV-04 Lỗi đang mở → MV-11 Báo sự cố]
  W -- offline --> Q[MV-04: có thể đang bán ngoại tuyến]
  W -- order_needs_attention --> R[Đọc thông tin, báo Manager; Operator không xử lý đơn]
  X --> C[Cảnh báo tự đóng khi điều kiện hết: alert.closed]
  Y --> C
```
Quy tắc: "Đã xem" không đóng cảnh báo (`docs/api.md`); cảnh báo tự đóng khi điều kiện hết, thẻ cảnh báo chuyển sang "Đã đóng" ngay khi nhận `alert.closed`.

**Luồng 2: tiếp liệu theo phiếu**
1. MV-02 → thẻ "Phiếu tiếp: Sảnh A, 4 dòng" → MV-06 (danh sách dòng: vị trí, nguyên vật liệu, dự kiến, tồn hiện tại, trạng thái ✓/chưa).
2. Từng dòng → MV-07 (cà phê/bột/ly/nắp) hoặc MV-08 (nước); ly/nắp chỉ nhập số lượng thực tế.
3. Mỗi dòng hoàn tất đánh ✓ ngay tại máy khách; nút "Hoàn tất phiếu" ở cuối bật khi mọi dòng đã nhập → `POST /refill-tickets/{id}/complete` gửi tất cả dòng trong một lần (một transaction). Có dòng lỗi thì không dòng nào lưu, màn hình chỉ rõ dòng sai.
4. Không có phiếu: nút "Tiếp trực tiếp" ở MV-04 (ghi nhận không cần phiếu, `POST /slots/{id}/restock`).

**Luồng 3: xả lô cũ bắt buộc rồi tiếp lô mới (MV-07)**
```mermaid
flowchart TD
  A[Chọn vị trí theo dõi hạn] --> B{Tồn > 0?}
  B -- không --> D
  B -- có --> C[Bước 1 Xả lô cũ: tồn, hạn lô cũ, nhập số lượng đã xả, lý do, tích xác nhận đã xả hết]
  C -- chưa tích --> C1[Nút Tiếp bị khóa kèm chữ giải thích]
  C -- đã tích --> D[Bước 2 Tiếp lô mới: số lượng, hạn sử dụng, mã lô]
  D -- thiếu hạn / hạn đã qua / vượt sức chứa --> D1[Lỗi tại ô, không lưu gì]
  D -- hợp lệ --> E[Bước 3 Xem lại và Lưu]
  E --> F[POST /slots/id/restock gộp xả + tiếp]
  F -- 200 --> G[Màn xác nhận: tồn mới, hạn mới; cảnh báo hết tự đóng]
  F -- 409 DISCARD_REQUIRED --> C
  F -- 422 phần tiếp sai --> H[Quay Bước 2, giữ dữ liệu, phần xả chưa lưu, có nút Chỉ lưu phần xả]
```
Chặn: khi chưa tích "Tôi xác nhận đã xả hết lô cũ khỏi hộp", nút Tiếp/Lưu bị vô hiệu hóa kèm câu "Cần xác nhận đã xả hết lô cũ trước khi tiếp lô mới." (VH-07). Lượng xả khác tồn hệ thống: hiện "Chênh lệch 20 g so với hệ thống, sẽ ghi điều chỉnh kiểm đếm." Vị trí rỗng: bỏ Bước 1. Chỉ xả chưa tiếp: nút phụ "Chỉ xả, tiếp sau" gọi `POST /slots/{id}/discard`, sau đó cảnh báo "hết" tạo theo VH-03 và màn hình nói rõ điều đó.

**Luồng 4: thay bình nước (MV-08)**: chọn số bình thay (1…3, bình 19 lít) → ghi chú tùy chọn → Lưu (`POST /machines/{id}/water-replacements`). Sau khi lưu: "Đã ghi nhận. Lượng nước sẽ cập nhật khi cảm biến đo lần tiếp theo." (`pending_sensor`).

**Luồng 5: vệ sinh, bảo trì (MV-10)**: "Việc của tôi" liệt kê tác vụ được giao (trễ hạn đánh dấu "Quá hạn") → mở → ghi chú → "Đã hoàn thành" (`POST /maintenance-tasks/{id}/complete`). Không có việc được giao: nút "Tự ghi nhận" chọn loại (vệ sinh/bảo trì), máy, ghi chú → lưu thành "Đã xong", không sửa được (hiện thông báo trước khi lưu).

**Luồng 6: xử lý lỗi máy**: MV-04 hiện danh sách "Lỗi đang mở" (mã, nhóm, mô tả, mức, đã ngừng bán chưa, từ lúc nào) → "Báo sự cố" (MV-11: ghi chú bắt buộc, `type=incident`) → tạo tác vụ mới cho Manager thấy ở MQ-21. Hết lỗi, máy tự gỡ ngừng bán và lỗi biến mất qua `machine.status_changed`. Lỗi nghiêm trọng có biểu ngữ đỏ "Máy đang ngừng bán".

### 4.3 Quản lý

**Đăng nhập và onboarding doanh nghiệp (Admin lần đầu)**
1. MQ-02 Đăng ký: tên doanh nghiệp, tên pháp nhân, mã số thuế (tùy chọn), họ tên, email, mật khẩu ≥ 10 ký tự → vào MQ-05.
2. MQ-05 "Bắt đầu" là danh sách 7 bước, mỗi bước một nút đến màn tương ứng, bước xong có dấu ✓; bước chưa xong không chặn bước khác nhưng nút "Máy sẵn sàng bán" chỉ sáng khi đủ điều kiện:
   1. Hồ sơ pháp nhân (MQ-31).
   2. Điểm bán đầu tiên (MQ-13).
   3. Máy: nhập serial, tên, điểm (MQ-14).
   4. Nguyên vật liệu và vị trí chứa (MQ-17 → MQ-09).
   5. Đồ uống: công thức, đường/đá, đưa vào thực đơn máy (MQ-16 → MQ-10).
   6. Thanh toán: khai báo kết nối, bật phương thức cho máy (MQ-27 → MQ-11); tiền mặt không cần kết nối nên bán thử được ngay.
   7. Kích hoạt CukCuk Order trên màn hình máy (MQ-12).
   Điều kiện "ít nhất một đồ uống orderable và một phương thức thanh toán bật" tính từ `GET /machines/{id}/menu` (`orderable`) và `GET /machines/{id}/payment-methods`.
3. Mời nhân sự (MQ-30), cấu hình hóa đơn (MQ-28), kết nối MISA/AMIS/Lomas (MQ-29) nằm ở mục "Làm sau" cùng danh sách, không chặn bán.

**Thực đơn và công thức**: MQ-17 tạo nguyên vật liệu/ly/nắp (loại, đơn vị, giá vốn, ngưỡng, theo dõi hạn, số ngày cảnh báo) → MQ-16 tạo đồ uống: tên, giá, thuế suất, ảnh, công thức (cà phê/bột/nước + ly + nắp, có kiểm tra tức thì: ≥ 1 nguyên liệu, có ly và nắp, định lượng > 0), nhóm tùy chọn Đường/Đá (mức, mặc định, "không đổi giá" ghi sẵn) → MQ-10 thêm vào thực đơn máy, sắp xếp, bật/tạm ngừng; cột "Bán được?" cho biết đồ uống nào đang bị chặn và vì sao (`blocked_reasons`).

**Nguyên vật liệu, ngưỡng, hết hạn**: ngưỡng trống = "20% sức chứa" (hiển thị giá trị đang dùng); "Cảnh báo hết hạn trước" mặc định 3 ngày, sửa được ở từng nguyên vật liệu; MQ-18 liệt kê sắp hết hạn/đã hết hạn/thiếu hạn, sắp theo hạn gần nhất.

**Giám sát mạng lưới realtime**: MQ-06 (số máy theo trạng thái, máy ngừng bán, cảnh báo mở, theo điểm) → lọc bấm vào ô → MQ-07 → MQ-08. Cập nhật qua `machine.status_changed`, không cần tải lại.

**Danh mục lỗi và mức độ**: MQ-22 bảng nhóm lỗi/mã, mức mặc định, mức hiện tại, "ngừng bán?"; Admin đổi mức bằng danh sách chọn, hộp xác nhận nói rõ ảnh hưởng ("Lỗi này sẽ làm máy ngừng bán" khi chọn Nghiêm trọng, và tính lại cho lỗi đang mở); lịch sử thay đổi trong ngăn bên.

**Giao việc**: MQ-20 (phiếu tiếp: máy → chọn dòng vị trí + số lượng dự kiến, kiểm sức chứa → Operator) và MQ-21 (vệ sinh/bảo trì: loại, máy, người, hạn, mô tả); Operator chọn chỉ trong danh sách người phụ trách máy đó.

**Doanh số, lãi gộp, hao hụt, mục khác**: MQ-23 (bộ lọc ngày, nhóm theo điểm/máy/phương thức/ngày; tổng quan trên cùng, bảng bên dưới; Manager không thấy giá vốn/lãi gộp/hao hụt giá trị); đơn "Cần xử lý" và số tiền chờ xử lý hiện thành thẻ bấm vào MQ-24; mục khác ở MQ-25 tách riêng, không cộng vào doanh số (có chú thích).

**Thanh toán, hóa đơn, đồng bộ**: MQ-27 (kết nối JetPay/Momo, nhãn MOCK, copy webhook URL), MQ-28 (thời điểm lập: ngay khi ghi nhận / sau khi giao / cuối ngày kèm giờ chốt / thủ công; thay đổi áp cho đơn ghi nhận sau lúc đổi, hiển thị `effective_from`), MQ-29 (3 thẻ kết nối: MISA Hóa đơn, AMIS Kế toán, Lomas; bảng bản ghi lỗi/chờ, "Thử lại" từng dòng và "Thử lại tất cả lỗi").

**Người dùng**: MQ-30 mời bằng email + vai trò, gán Operator phụ trách điểm/máy; không thể bỏ Admin cuối cùng (`LAST_ADMIN`).

## 5. Đặc tả màn hình

### 5.0 Quy ước chung cho mọi màn hình

**Trạng thái chuẩn** (từng màn chỉ nêu phần khác biệt):
| Trạng thái | Cách hiển thị |
|---|---|
| Đang tải | Khung xương (skeleton) đúng bố cục; không dùng vòng quay toàn trang. Quá 10 giây: thêm dòng "Đang tải lâu hơn bình thường" và nút "Thử lại". Nút ghi dữ liệu có chữ "Đang lưu…" và bị khóa. |
| Rỗng | Hình minh họa nhỏ + một câu nói vì sao rỗng + một nút hành động chính (ví dụ "Thêm điểm bán đầu tiên"); với vai trò không có quyền tạo thì chỉ câu giải thích. |
| Lỗi tải / lỗi mạng | Khung lỗi tại chỗ: `error.message` tiếng Việt + mã yêu cầu nhỏ (`request_id`) + nút "Thử lại". Dữ liệu cũ (nếu có) vẫn hiện, có nhãn "Có thể đã cũ". |
| Lỗi biểu mẫu | Dòng lỗi dưới từng ô theo `error.details[].field`; tóm tắt lỗi ở đầu biểu mẫu, đưa tiêu điểm vào lỗi đầu tiên. Lỗi nghiệp vụ (`422`, `409`) nêu nguyên nhân và cách sửa bằng tiếng Việt, không hiện mã. |
| Không có quyền | `403`: màn "Bạn không có quyền xem trang này" + "Liên hệ quản trị viên doanh nghiệp để được cấp quyền" + nút về trang chủ. Mục menu không hiện nên người dùng thường không tới đây. |
| Không tìm thấy | `404` (kể cả ngoài phạm vi, QL-12): "Không tìm thấy nội dung này". Không nói vì sao. |
| Phiên hết hạn | `401` hoặc `session.revoked`: chuyển đến MQ-01 (hoặc MV-01) kèm "Phiên đã hết hạn, vui lòng đăng nhập lại" và quay lại đúng trang sau khi đăng nhập. Dữ liệu biểu mẫu đang nhập được giữ trong bộ nhớ phiên cho tới khi gửi được. |
| Quá tần suất | `429`: "Bạn thao tác quá nhanh, thử lại sau X giây" từ `Retry-After`. |

**Realtime (Quản lý và Vận hành)**, nguồn `GET /api/v1/stream` (SSE):
- **Cảnh báo mới (`alert.opened`):** hiển thị trong ≤ 3 giây tính từ `alert.created_at`. Cách làm: (1) tăng huy hiệu số cảnh báo mở trên chuông/thanh dưới; (2) hiện thông báo nổi (toast) ở đầu màn hình, không tự biến mất với mức Nghiêm trọng, 10 giây với Cảnh báo/Thông tin; chứa biểu tượng mức, tên máy + điểm, tiêu đề (`title`), nút "Xem"; (3) nếu đang ở danh sách cảnh báo hoặc chi tiết máy liên quan, dòng mới chèn lên đầu có nền nhấn 3 giây; (4) mức Nghiêm trọng đọc ngay bằng trình đọc màn hình (`role="alert"`, assertive), các mức còn lại `aria-live="polite"`. Âm thanh/rung: mặc định tắt trên web, bật được trong MV-14 (PWA dùng rung khi cảnh báo Nghiêm trọng; không phụ thuộc, vì đẩy thông báo ngoài ứng dụng là P1/VH-08).
- Toast gộp khi có > 3 cảnh báo trong 5 giây: "Có 5 cảnh báo mới" kèm nút xem danh sách, để không che màn hình.
- **Đóng cảnh báo (`alert.closed`):** dòng chuyển "Đã đóng" kèm lý do, huy hiệu giảm.
- **Thời gian thực khác:** `machine.status_changed` đổi thẻ máy tại chỗ với nhấp nhẹ 1 giây; `stock.updated` cập nhật tồn và nhãn trạng thái; `machine.telemetry` cập nhật chỉ số kỹ thuật (tối đa 5 giây một lần/máy); `sync.updated` đổi số bản ghi chờ/lỗi; `task.assigned` hiện toast "Bạn có phiếu/việc mới" (Operator).
- **Mất kết nối thời gian thực:** nếu `EventSource` báo lỗi hoặc > 35 giây không nhận được dòng nào (máy chủ ping 15 giây), hiện dải vàng dưới thanh trên: "Mất kết nối thời gian thực. Dữ liệu có thể đã cũ. Đang kết nối lại…" (`role="status"`). Trong lúc mất kết nối: mọi nhãn thời gian cập nhật hiện "Cập nhật lúc hh:mm:ss"; thẻ máy có chấm xám "dữ liệu cũ"; tải lại danh sách cảnh báo mở bằng `GET /alerts?status=open` mỗi 15 giây như dự phòng. Khi nối lại: trình duyệt gửi `Last-Event-ID` để phát lại tối đa 1 giờ; sau đó giao diện tải lại dữ liệu hiện tại để chắc chắn và đổi dải thành xanh "Đã kết nối lại. Đã cập nhật N cảnh báo mới." trong 4 giây. Mất kết nối > 1 giờ: tải lại toàn bộ (vì bộ đệm 1 giờ).
- Hết phiên (`session.revoked`): về trang đăng nhập.

**Vận hành hỗ trợ mạng yếu:** PWA cài được (manifest, biểu tượng), có màn dự phòng khi mở không mạng: "Không có kết nối. Các thao tác ghi cần có mạng." Bản P0 không ghi ngoại tuyến (VH-11 là P1), nhưng dữ liệu đang nhập trong form tiếp liệu/thu tiền được lưu cục bộ để không mất khi mạng chập chờn.

**Quản lý, đáp ứng:** ≥ 1280 px: thanh bên đầy đủ; 768–1279 px (tablet): thanh bên thu thành biểu tượng, bảng ẩn cột phụ (nút "Cột" để bật lại) hoặc cuộn ngang trong khung, hộp thoại chiếm tối đa 90% rộng; < 768 px: thanh bên thành ngăn kéo, bảng thành danh sách thẻ (không phải mục tiêu chính nhưng không được vỡ bố cục).

### 5.1 CukCuk Order (16 màn hình)

Kích thước tham chiếu 1080 × 1920 px (dọc) nhưng bố cục co giãn sang ngang (câu hỏi Q1, mục 10). Mọi màn dùng bộ chữ và kích thước chạm ở mục 6.3. Dải mất mạng nằm trên cùng khi cần. Mọi nút chính nằm ở nửa dưới màn hình. Trạng thái chuẩn của Order: không có "không có quyền"; lỗi tải/mạng được xử lý bằng dữ liệu đã lưu và dải thông báo như đã nêu.

**MO-01 Chờ (màn hình quảng bá)**
- Mục đích: mời Buyer chạm; đảm bảo máy sẵn sàng. Story: OD-02.
- Bố cục: logo + tên máy ở trên; vùng giữa luân phiên ảnh các đồ uống đang bán được (không nêu giá); nút chạm lớn chiếm cả dải dưới "Chạm để bắt đầu".
- Thành phần: dải mất mạng; cử chỉ ẩn (giữ logo 3 giây) vào MO-16.
- Dữ liệu: cache `GET /device/v1/config` (menu, ảnh); trạng thái bán được tính cục bộ.
- Trạng thái: chưa nạp được config lần đầu → "Đang chuẩn bị" (không cho mua); máy chặn bán → chuyển MO-14 ngay (không qua MO-01).

**MO-02 Thực đơn**
- Mục đích: chọn đồ uống. Story: OD-02.
- Bố cục (dọc): tiêu đề "Chọn đồ uống"; lưới 2 cột thẻ đồ uống (ảnh, tên, giá) cuộn dọc; dải dưới cố định: "Đơn của bạn: 1 ly · 25.000 đ" + nút "Xem đơn" (chỉ khi đơn có dòng) + nút "Hủy". Ngang: lưới 3-4 cột.
- Thành phần: thẻ đồ uống (ảnh ≥ 280 px), nhãn "Tạm hết" (thẻ xám, tương phản đạt AA, không chạm được), dấu số lượng đã chọn.
- Dữ liệu: `config.menu`, tính cục bộ "bán được" từ stock + lô + lỗi (kiến trúc 6.1); `stock.updated`/`config.updated` qua WebSocket.
- Trạng thái: rỗng (không đồ uống nào bán được) → MO-14; tải/lỗi: dùng dữ liệu đã lưu; thẻ cập nhật "Tạm hết" ≤ 3 giây.

**MO-03 Tùy chọn đường và đá (bảng trượt lên)**
- Mục đích: chọn mức đường, đá. Story: OD-03.
- Bố cục: ảnh + tên + giá (không đổi) ở đầu; mỗi nhóm một hàng nút phân đoạn lớn ("Đường: Không · Ít · Vừa · Nhiều"), mức mặc định được chọn sẵn; nút "Thêm vào đơn" chiếm toàn chiều rộng ở đáy; nút "Đóng".
- Dữ liệu: `config.menu[].option_groups`. Đồ uống không có nhóm: không hiện bảng, thêm thẳng vào đơn.
- Trạng thái: chọn chính xác một mức mỗi nhóm; ghi chú "Giá không đổi".

**MO-04 Đơn của bạn**
- Mục đích: xem lại đơn, nhập voucher, đi tới thanh toán. Story: OD-02, OD-07, OD-03.
- Bố cục: danh sách dòng (tên, tùy chọn đã chọn, số lượng với nút −/+, giá, nút "Bỏ"); khối voucher; khối tổng (tạm tính, giảm giá, **Tổng phải trả** chữ rất lớn); dải đáy: "Thêm đồ uống" (phụ) và "Thanh toán" (chính).
- Thành phần: nút "Nhập mã giảm giá" (ẩn khi mất mạng hoặc `voucher_enabled = false`); chip voucher đã áp "TET2027 −5.000 đ ✕".
- Dữ liệu: cục bộ; voucher: `POST /device/v1/vouchers/validate`.
- Trạng thái: đơn rỗng → về MO-02; dòng bị chặn (hết, hết hạn, vượt tồn) → khung đỏ nêu đồ uống và khóa "Thanh toán"; voucher lỗi → xem 4.1.

**MO-05 Nhập mã giảm giá (bảng trượt lên)**
- Mục đích: nhập mã voucher. Story: OD-07.
- Bố cục: ô mã lớn, bàn phím chữ-số trên màn hình (phím ≥ 120 px, có phím xóa, không tự viết hoa sai), nút "Áp dụng", "Đóng".
- Trạng thái: đang kiểm tra (vòng chờ, tối đa 5 giây, khóa nút); thành công (hiện mức giảm và tổng mới rồi đóng); thất bại (câu lý do ngay dưới ô, giữ mã đã nhập để sửa); mất mạng → bảng không mở, thay bằng dòng "Mã giảm giá tạm không dùng được".

**MO-06 Chọn cách thanh toán**
- Mục đích: chọn JetPay, Momo, tiền mặt. Story: OD-04, OD-05, OD-06, OD-10.
- Bố cục: số tiền phải trả lớn ở trên; các nút phương thức xếp dọc, cao ≥ 160 px, có biểu tượng và tên ("Chuyển khoản ngân hàng", "Ví Momo", "Tiền mặt" kèm dòng nhỏ "Máy không trả tiền thừa"); nút "Quay lại đơn".
- Dữ liệu: `config.payment_methods` (`requires_online`).
- Trạng thái: mất mạng → ẩn JetPay/Momo, hiện dải thông báo; chỉ còn tiền mặt thì vẫn qua MO-07; không còn phương thức nào → MO-14. Chọn JetPay/Momo: tạo đơn, `POST .../payment-intents`; chờ ≤ 5 giây với "Đang tạo mã…".

**MO-07 Cảnh báo tiền mặt và xác nhận**
- Mục đích: bảo đảm Buyer hiểu trước khi bỏ tiền. Story: OD-06, OD-10.
- Bố cục và câu chữ: xem hàng "Tiền mặt, cảnh báo" ở 4.1. Biểu tượng cảnh báo lớn, nền vàng nhạt, chữ đen; số tiền phải trả; ô tích 96 px; "Tiếp tục" (khóa tới khi tích); "Chọn cách khác".
- Trạng thái: cùng nội dung khi trực tuyến và ngoại tuyến; không tự tiếp tục; đếm lùi không chạy ở bước này (idle 60 giây vẫn áp dụng).

**MO-08 Nhận tiền mặt**
- Mục đích: theo dõi số tiền đã bỏ vào. Story: OD-06.
- Bố cục: "Vui lòng bỏ tiền vào khe nhận tiền" + hình chỉ vị trí khe; số lớn: Cần trả / Đã nhận / Còn thiếu; thanh tiến trình; đếm lùi; nút "Hủy".
- Dữ liệu: cục bộ qua MDB (`cash.credited`).
- Trạng thái: đủ/dư → MO-11; hết giờ hoặc hủy → MO-10; có tiền thì "Hủy" mở hộp xác nhận (4.1); lỗi đầu đọc tiền (máy báo) → "Máy không nhận được tiền mặt lúc này", về MO-06 nếu chưa nhận đồng nào.

**MO-09 Quét mã thanh toán (JetPay/Momo)**
- Mục đích: thanh toán không tiền mặt. Story: OD-04, OD-05.
- Bố cục: tiêu đề phương thức; QR lớn giữa màn; số tiền và mã đơn; 3 bước hướng dẫn; đếm lùi (`expires_at`); nút "Hủy" và "Chọn cách khác".
- Dữ liệu: `POST /device/v1/orders/{id}/payment-intents` (`qr_payload`), `payment.succeeded`/`payment.failed` qua WebSocket, dự phòng `GET .../payment` mỗi 2 giây.
- Trạng thái: chờ; "Đang kiểm tra thanh toán…" khi mất mạng/hủy chờ trả lời; thành công → MO-11 (hiện dấu tích 1 giây); lỗi tạo mã → "Không tạo được mã thanh toán. Vui lòng chọn cách khác."

**MO-10 Thanh toán không thành công**
- Mục đích: nói rõ kết cục và việc tiếp theo. Story: OD-04, OD-05, OD-06.
- Bố cục: biểu tượng, tiêu đề "Đơn chưa được thanh toán" + 1-2 câu theo lý do (hết giờ, bị từ chối, đã hủy, chưa đủ tiền), dòng tiền đã bỏ vào và hệ quả khi có, mã đơn nếu cần liên hệ; nút "Về màn hình chính" và "Thử lại" (nếu còn khả năng bán).
- Trạng thái: các biến thể trong bảng 4.1; tự về MO-01 sau 20 giây.

**MO-11 Đang pha**
- Mục đích: theo dõi trạng thái pha. Story: OD-08.
- Bố cục: tên đơn/mã đơn; danh sách từng cốc với trạng thái; một hình động lớn "đang pha" (tôn trọng giảm chuyển động); dòng trạng thái lớn ("Đang chuẩn bị", "Đang pha cà phê sữa").
- Dữ liệu: cục bộ từ `MachinePort` (`brew.started`…).
- Trạng thái: pha lỗi → MO-13; xong → MO-12; trạng thái chưa rõ → giữ trạng thái gần nhất + "Vui lòng chờ trong giây lát". Không có nút hủy (đã thanh toán).

**MO-12 Nhận đồ uống**
- Mục đích: hướng dẫn nhận. Story: OD-08, OD-09.
- Bố cục: chữ rất lớn "Đồ uống của bạn đã sẵn sàng", hình mũi tên chỉ cửa nhận, nhiều ly: "Còn 1 ly nữa" khi pha tiếp; đếm lùi nhỏ nhận hàng.
- Trạng thái: nhận xong/hết `pickup_s` → MO-01 (đơn `picked_up` hoặc tự đóng).

**MO-13 Cần hỗ trợ (đơn lỗi)**
- Mục đích: không để Buyer mất tiền oan, cho cách liên hệ. Story: OD-09, OD-10.
- Bố cục: "Rất tiếc, đơn của bạn chưa hoàn tất" ; mã đơn (chữ rất lớn, ví dụ `A123-0457`); "Vui lòng liên hệ" + thông tin liên hệ (Q2); số tiền đã thanh toán; nút "Tôi đã ghi lại mã".
- Dữ liệu: `display_code` cục bộ; thông tin liên hệ cần thêm vào config (mục 9, A2).
- Trạng thái: tự về MO-01 sau 120 giây; mã đơn tìm lại được ở web (MQ-24).

**MO-14 Tạm ngừng phục vụ**
- Mục đích: thông báo máy không bán được. Story: OD-02.
- Bố cục: biểu tượng, "Máy tạm ngừng phục vụ", "Xin lỗi vì sự bất tiện", tên máy, thông tin liên hệ. Không có nút; tự thoát khi bán được trở lại.
- Trạng thái: nguyên nhân hiển thị chung cho mọi lý do (lỗi nghiêm trọng, ngừng hoạt động, thiếu phương thức thanh toán); `device.revoked` → MO-15.

**MO-15 Chưa được kích hoạt**
- Mục đích: màn hình khi serial chưa đăng ký/ngừng hoạt động/bị thu hồi. Story: OD-01.
- Bố cục: "Máy chưa được kích hoạt" + chỉ dẫn ngắn cho nhân viên ("Liên hệ quản trị viên để lấy mã kích hoạt"); logo ẩn mở MO-16.
- Trạng thái: không tạo được đơn; khi bị thu hồi giữ outbox, dữ liệu chưa gửi gửi sau khi kích hoạt lại cùng serial.

**MO-16 Quản trị tại máy (nhân viên)**
- Mục đích: kích hoạt, xem thông tin, cấu hình mạng. Story: OD-01.
- Bố cục: bước 1 nhập PIN 6 số (bàn phím số lớn); bước 2 menu: "Kích hoạt bằng mã" (ô mã 8 ký tự `7KQ4-M2XD`, phân biệt chữ/số dễ nhầm), "Thông tin máy" (serial, phiên bản, mạng, tín hiệu, số đơn chờ đồng bộ, thời điểm đồng bộ), "Cài đặt mạng" (mở cài đặt Wi-Fi/Ethernet của Android), "Thoát".
- Dữ liệu: `POST /device/v1/activate`; lỗi: `ACTIVATION_CODE_INVALID` "Mã không đúng hoặc đã hết hạn", `SERIAL_MISMATCH` "Mã này dành cho máy khác", `MACHINE_INACTIVE` "Máy đang ngừng hoạt động", `DEVICE_ALREADY_ACTIVE` "Máy đã có màn hình khác; yêu cầu quản trị viên xác nhận thay thế trên web", `429`.
- Trạng thái: tự thoát về MO-01/MO-15 sau 60 giây không thao tác; Buyer không thấy đường vào.

### 5.2 CukCuk Vận hành (14 màn hình)

Thiết kế cho một tay, đứng tại máy, có thể mang găng: nút ≥ 48 px, thao tác chính ở nửa dưới màn hình, chữ ≥ 16 px. Thanh dưới: Việc · Máy · Cảnh báo · Tôi.

**MV-01 Đăng nhập** (VH-01): email, mật khẩu (nút hiện/ẩn), "Ghi nhớ trên thiết bị này", "Quên mật khẩu" (đến MQ-03). `POST /auth/login`. Lỗi `INVALID_CREDENTIALS` "Email hoặc mật khẩu không đúng" (không lộ email nào tồn tại); `ACCOUNT_DISABLED` "Tài khoản đã bị vô hiệu hóa, liên hệ quản trị viên"; `429` "Sai quá nhiều lần, thử lại sau 15 phút". Đăng nhập thành công: Operator vào MV-02; A, M vào Quản lý.

**MV-02 Việc của tôi** (VH-01, VH-03)
- Mục đích: trang chủ, thấy ngay việc cần làm. Bố cục từ trên: lời chào + tên; thẻ "Cảnh báo đang mở (N)" liệt kê tối đa 3 cảnh báo mới nhất, ưu tiên Nghiêm trọng, "Xem tất cả"; "Phiếu tiếp liệu (N)" (máy, số dòng, người giao); "Vệ sinh và bảo trì (N)" (quá hạn đứng đầu, nhãn đỏ "Quá hạn"); dải lối tắt "Thu tiền mặt", "Báo sự cố".
- Dữ liệu: `GET /me/work` (máy, phiếu, tác vụ, `open_alert_count`); `task.assigned` làm xuất hiện thẻ mới.
- Trạng thái: rỗng "Hiện chưa có việc nào được giao" kèm "Xem máy của tôi"; chưa được gán máy nào: "Bạn chưa được phân công máy nào. Liên hệ quản lý." Có realtime theo 5.0.

**MV-03 Máy của tôi** (VH-02): danh sách thẻ máy (tên, điểm, trạng thái bằng chữ và biểu tượng: Trực tuyến/Mất kết nối/Lỗi/Ngừng hoạt động, huy hiệu "Ngừng bán", số cảnh báo, "N đơn chờ đồng bộ" khi có), sắp theo mức khẩn (ngừng bán > lỗi > mất kết nối > bình thường); bộ lọc nhanh theo trạng thái; ô tìm theo tên/serial. Dữ liệu `GET /machines` (phạm vi), `machine.status_changed`. Rỗng: "Chưa có máy nào". Lỗi: Khung lỗi chuẩn.

**MV-04 Chi tiết máy** (VH-02, VH-04, VH-05)
- Tiêu đề: tên máy, điểm, trạng thái, dải đỏ "Máy đang ngừng bán" khi `sell_blocked`; dòng "Cập nhật lúc …" và nhãn "Dữ liệu cũ" khi `stale`. Dải "Máy đang mất kết nối: có thể đang bán tiền mặt ngoại tuyến; tồn trên máy chưa cập nhật" khi offline.
- Các khối: (1) Lỗi đang mở (mã, mô tả, mức, từ lúc nào, nút "Báo sự cố"); (2) Tồn và hạn: danh sách vị trí (cà phê hạt, 5 khay bột, ly, nắp, nước) mỗi dòng có tên nguyên liệu, thanh tồn so với sức chứa, số liệu có đơn vị, nhãn trạng thái (Đủ / Sắp hết / Hết / Sắp hết hạn / Hết hạn / Thiếu hạn) và nút "Tiếp" (hoặc "Thay bình" cho nước, "Kiểm đếm"); nước `pending_sensor` hiện "Đang chờ số đo"; (3) Trạng thái kỹ thuật (nhiệt độ nước kèm khoảng, lượng nước, còn/hết ly, hành động đang làm, kết quả, giao tiếp bộ điều khiển pha/đá/MDB, phiên bản, mạng, tín hiệu); (4) Công việc: Thu tiền mặt, Mã kích hoạt Order/PIN (MV-13).
- Dữ liệu: `GET /machines/{id}`, `GET /machines/{id}/stock`, SSE `machine.status_changed`, `machine.telemetry`, `stock.updated`.
- Trạng thái: không có lỗi → "Không có lỗi"; ngoài phạm vi → 404.

**MV-05 Cảnh báo** (VH-03): hai tab "Đang mở" / "Đã đóng" (7 ngày gần nhất); thẻ cảnh báo: biểu tượng + chữ mức (Nghiêm trọng, Cảnh báo, Thông tin), tiêu đề, máy · điểm, thời gian tương đối ("2 phút trước") kèm giờ tuyệt đối trong thuộc tính; dòng "Đã ngừng bán" khi `stops_sale`; "Đã xem bởi …" khi có. Chạm thẻ → ngăn chi tiết dưới lên: nội dung `payload` dịch ra tiếng Việt (ví dụ "Bột sữa còn 180 g, ngưỡng 200 g"), nút "Đã xem" (`POST /alerts/{id}/ack`), nút hành động theo loại (bảng ở luồng 1). Lọc theo máy/loại. Rỗng: "Không có cảnh báo nào, mọi thứ đều ổn". Realtime theo 5.0; toast đưa thẳng vào đây.

**MV-06 Chi tiết phiếu tiếp** (VH-04): thông tin phiếu (máy, người giao, thời điểm giao), danh sách dòng (vị trí, nguyên liệu, tồn hiện tại, dự kiến, thực tế đã nhập, ✓), nút từng dòng "Nhập thực tế", cuối trang "Hoàn tất phiếu". Dữ liệu `GET /refill-tickets/{id}`, `POST /refill-tickets/{id}/complete` [IK]. Lỗi `409 INVALID_STATE` (phiếu đã bị hủy/hoàn tất): "Phiếu này không còn hiệu lực" quay về MV-02; `EXCEEDS_CAPACITY`/`DISCARD_REQUIRED`: chỉ vào dòng sai.

**MV-07 Tiếp nguyên vật liệu, ly, nắp** (VH-04, VH-07): 3 bước như luồng 3 (4.2), chỉ báo bước "1 Xả · 2 Tiếp · 3 Xác nhận" (bước 1 ẩn khi vị trí rỗng hoặc là ly/nắp). Ô nhập số với bàn phím số (`inputmode="decimal"`), đơn vị gắn cạnh ô, gợi ý "Sức chứa tối đa: 1.500 g, đang có: 120 g". Hạn sử dụng chọn bằng ô ngày gốc của hệ điều hành; hiện cảnh báo vàng khi hạn ≤ số ngày cảnh báo ("Hạn này sắp tới hạn cảnh báo"). Màn xác nhận tóm tắt: "Xả 120 g (lô L01, hạn 26/12/2026) → Tiếp 1.000 g, hạn 28/02/2027, lô B13". Khi mất mạng: "Cần có mạng để lưu"; nút Lưu khóa. Khi máy offline: dòng "Máy đang mất kết nối nên tồn trên máy cập nhật khi máy có mạng lại" (kiến trúc D6). Thành công: tick xanh + tồn mới + "Cảnh báo hết đã được đóng" nếu `closed_alert_ids` có phần tử. Lỗi: `EXPIRY_REQUIRED` "Cần nhập hạn sử dụng", `EXPIRY_IN_PAST` "Hạn sử dụng không được trước hôm nay", `EXCEEDS_CAPACITY` "Vượt sức chứa 1.500 g", `422 USE_WATER_REPLACEMENT` chuyển sang MV-08. Không có sửa/xóa sau khi lưu; chỉ "Thêm ghi chú" cho bản ghi xả (`POST /discards/{id}/notes`).

**MV-08 Thay bình nước** (VH-04): chọn số bình (nút −/+ từ 1 đến 3, mỗi bình 19 lít), ghi chú tùy chọn, "Lưu". Dữ liệu `POST /machines/{id}/water-replacements` [IK]. Sau lưu: "Đã ghi nhận" và nhãn "Đang chờ số đo từ cảm biến".

**MV-09 Kiểm đếm** (VH-04): chọn vị trí, nhập "Số lượng đếm được", lý do; hiện "Hệ thống đang ghi: 820 g. Chênh lệch: −20 g." trước khi lưu; `POST /slots/{id}/count` [IK]; lỗi `EXCEEDS_CAPACITY`.

**MV-10 Vệ sinh và bảo trì** (VH-05): hai tab "Được giao" và "Đã xong"; thẻ tác vụ (loại, máy, hạn, mô tả, nhãn "Quá hạn"); mở thẻ → nút "Đã hoàn thành" kèm ghi chú (tùy chọn) → `POST /maintenance-tasks/{id}/complete`; nút "Tự ghi nhận" cho việc không giao trước: chọn loại + máy + ghi chú, câu cảnh báo "Sau khi lưu, bản ghi không sửa được" → `POST /maintenance-tasks` (`self_reported`). Rỗng: "Không có việc được giao". Lỗi `INVALID_STATE`: "Việc này đã hoàn thành".

**MV-11 Báo sự cố** (VH-05): chọn máy (điền sẵn khi vào từ MV-04), ô ghi chú bắt buộc (≥ 5 ký tự, bộ đếm), "Gửi". `POST /maintenance-tasks {type: "incident"}`. Thành công: "Đã gửi cho quản lý" + liên kết quay lại. Hiển thị lỗi máy đang mở ở đầu để Operator chọn đúng.

**MV-12 Thu tiền mặt** (VH-06): chọn máy (nếu vào từ MV-03); khối "Dự kiến kể từ lần thu trước (dd/mm hh:mm)": Tổng dự kiến lớn, tách "Tiền đơn hàng", "Mục khác" (dư, thiếu/hủy) theo `other_breakdown`; dải vàng khi `unsynced_warning`: "Máy còn N đơn ngoại tuyến chưa đồng bộ, số dự kiến có thể chưa đủ."; ô "Số tiền đếm được" (số nguyên ≥ 0, hiện định dạng nghìn khi gõ), ghi chú tùy chọn; sau khi nhập hiện chênh lệch tức thì ("Lệch −5.000 đ") với màu và chữ; "Xác nhận thu tiền" → hộp xác nhận "Sau khi xác nhận không sửa được, chỉ thêm ghi chú." → `POST /machines/{id}/cash-collections` [IK]. Dữ liệu `GET /machines/{id}/cash/expected`. Hiển thị số dự kiến trước khi đếm (theo spec) — xem câu hỏi Q4.

**MV-13 Hỗ trợ kích hoạt CukCuk Order** (OD-01): hai hành động: "Tạo mã kích hoạt" (hiện mã 8 ký tự rất lớn, hạn dùng đếm lùi 15 phút, nút sao chép; nếu máy đã có màn hình active hỏi "Thay màn hình hiện tại?" rồi gửi `replace_existing: true`) và "Tạo PIN quản trị" (6 số, hạn 10 phút, dùng một lần). Dữ liệu `POST /machines/{id}/activation-codes`, `POST /machines/{id}/admin-pin`. Lỗi `MACHINE_INACTIVE`.

**MV-14 Tài khoản** (VH-01): tên, email, vai trò, phạm vi được gán (máy/điểm), chuyển đổi âm thanh/rung cảnh báo, phiên bản ứng dụng, "Đăng xuất" (`POST /auth/logout`). Đổi mật khẩu: qua "Quên mật khẩu" (xem 9, A8).

### 5.3 CukCuk Quản lý (32 màn hình)

Quy ước: bảng có tìm kiếm, bộ lọc, sắp xếp theo cột; phân trang theo cursor ("Tải thêm"); ô ngày dùng `from/to`. Hộp thoại biểu mẫu có `Esc` để đóng và giữ tiêu điểm trong hộp.

**MQ-01 Đăng nhập** (QL-01): email, mật khẩu, "Ghi nhớ"; liên kết "Quên mật khẩu", "Đăng ký doanh nghiệp". `POST /auth/login`. Lỗi như MV-01. Vai trò O được chuyển sang Vận hành.

**MQ-02 Đăng ký doanh nghiệp** (QL-01): biểu mẫu một cột, 6 ô: tên doanh nghiệp, tên pháp nhân, mã số thuế (tùy chọn, ghi "có thể bổ sung sau"), họ tên, email, mật khẩu (≥ 10 ký tự, thể hiện rõ yêu cầu, không ép ký tự đặc biệt). `POST /auth/signup`. Lỗi `EMAIL_TAKEN` "Email này đã được dùng. Đăng nhập?" kèm liên kết. Xong vào MQ-05.

**MQ-03 Quên mật khẩu / đặt lại** (QL-01): bước 1 nhập email → luôn "Nếu email tồn tại, chúng tôi đã gửi liên kết (hiệu lực 30 phút)" (`/password-reset/request`); bước 2 từ liên kết: mật khẩu mới ×2 (`/password-reset/confirm`), lỗi `TOKEN_INVALID_OR_EXPIRED` "Liên kết hết hạn hoặc đã dùng. Gửi lại" . Xong: mọi phiên cũ bị xóa, về đăng nhập.

**MQ-04 Nhận lời mời** (QL-02): từ liên kết email: hiển thị tên doanh nghiệp, vai trò, đặt mật khẩu (`POST /invitations/accept`); lỗi `TOKEN_INVALID_OR_EXPIRED`. Xong: vào đúng ứng dụng theo vai trò.

**MQ-05 Bắt đầu (onboarding)** (QL-01, QL-03…QL-06, QL-13, OD-01): danh sách 7 bước (4.3) dạng thẻ có trạng thái (Chưa làm / Đang làm / Xong), thanh tiến độ "3/7", nút đến màn tương ứng; khối cuối "Máy đã sẵn sàng bán?" kiểm tra điều kiện bằng chữ. Có nút "Ẩn" sau khi hoàn tất (về Tổng quan). Dữ liệu: tính từ các danh sách (`/sites`, `/machines`, `/materials`, `/products`, `/machines/{id}/menu`, `/machines/{id}/payment-methods`). Rỗng: không có. Chỉ A.

**MQ-06 Tổng quan mạng lưới** (QL-08, VH-03)
- Mục đích: thấy ngay tình trạng mạng lưới. Bố cục: hàng 4 ô số (Trực tuyến, Mất kết nối, Lỗi, Ngừng hoạt động) kèm ô "Đang ngừng bán" và "Cảnh báo đang mở"; bên dưới bảng theo điểm bán (cùng các số) có thể mở rộng thành danh sách máy; bên phải (hoặc dưới trên tablet) ô "Cảnh báo mới nhất" 5 dòng.
- Tương tác: bấm ô số → MQ-07 đã lọc; bấm điểm → MQ-07 lọc điểm; bộ lọc điểm bán ở trên cùng.
- Dữ liệu: `GET /dashboard/overview`, `machine.status_changed`, `alert.opened` (realtime 5.0).
- Trạng thái: rỗng (chưa có máy) → "Chưa có máy nào" + "Thêm máy" (A) hoặc chỉ giải thích (M).

**MQ-07 Danh sách máy** (QL-03, QL-08, OD-10): bảng: Tên, Serial, Điểm, Trạng thái (chữ + biểu tượng), Ngừng bán, Kết nối lần cuối, Cảnh báo mở, Đơn ngoại tuyến chờ đồng bộ, Việc bảo trì mở; bộ lọc điểm, trạng thái, "Ngừng bán". Nút "Thêm máy" (A) → MQ-14. Dòng bấm vào MQ-08. Dữ liệu `GET /machines`, `machine.status_changed`. Rỗng: "Chưa có máy. Thêm máy bằng số serial." (A).

**MQ-08 Chi tiết máy** (QL-07, QL-08, VH-02): đầu trang: tên, serial, điểm, trạng thái, dải "Đang ngừng bán" nếu có, nút "Sửa", "Ngừng hoạt động"/"Hoạt động lại" (A, có hộp xác nhận nêu hệ quả: không nhận đơn, thu hồi màn hình). Tab: **Trạng thái** (danh tính thiết bị, chỉ số kỹ thuật, giao tiếp bộ điều khiển, nhãn "dữ liệu cũ tới lúc …" khi `stale`, "có thể đang bán ngoại tuyến"), **Tồn và hạn** (bảng vị trí như MV-04 nhưng không có nút thao tác, thêm nút "Tạo phiếu tiếp" cho dòng sắp hết), **Lỗi** (lỗi đang mở với mức, ngừng bán), **Thực đơn** (đến MQ-10), **Vị trí chứa** (MQ-09), **Thanh toán** (MQ-11, chỉ A), **CukCuk Order** (MQ-12). Dữ liệu `GET /machines/{id}`, `/stock`, SSE `machine.status_changed`, `machine.telemetry`, `stock.updated`. Realtime theo 5.0.

**MQ-09 Vị trí chứa của máy** (QL-05): bảng đúng mẫu LE308G-V gồm Hộp cà phê hạt, Bột 1…5, Ly, Nắp, Nước; mỗi dòng chọn nguyên vật liệu (một nguyên vật liệu một vị trí trong máy), sức chứa, tồn ban đầu, hạn (bắt buộc nếu theo dõi hạn), mã lô. Thông báo cảnh báo trước khi lưu khi đổi nguyên vật liệu của vị trí: "Đổi nguyên vật liệu sẽ đặt lại tồn". Dữ liệu `GET/PUT /machines/{id}/slots`. Lỗi: `DUPLICATE_MATERIAL_IN_MACHINE` chỉ ra dòng trùng, `EXCEEDS_CAPACITY`, `EXPIRY_REQUIRED`. Lưu cả bảng một lần.

**MQ-10 Thực đơn của máy** (QL-06): bảng đồ uống đang có trong máy: kéo/nút ↑↓ đổi thứ tự (có tay cầm và bàn phím), công tắc "Đang bán/Tạm ngừng", cột "Bán được?" (Có / Không: thiếu vị trí chứa, hết, hết hạn), nút "Thêm đồ uống vào máy" (danh sách đồ uống chưa có). Lưu → `PUT /machines/{id}/menu`; sau khi lưu: "Đã gửi đến máy" (đẩy `config.updated`). Dữ liệu `GET /machines/{id}/menu`.

**MQ-11 Thanh toán của máy** (QL-13): danh sách JetPay, Momo, Tiền mặt, mỗi dòng công tắc bật/tắt và trạng thái kết nối của doanh nghiệp (Chưa cấu hình/OK/Lỗi). Bật JetPay/Momo khi chưa cấu hình: lỗi `PAYMENT_CONNECTION_MISSING` → hộp thông báo "Cần khai báo kết nối JetPay trước" + liên kết MQ-27. Dòng "Tiền mặt: máy không trả tiền thừa" cố định. Dữ liệu `GET/PUT /machines/{id}/payment-methods`, `GET /payment-methods`.

**MQ-12 Kích hoạt CukCuk Order** (OD-01): trạng thái hiện tại của màn hình Order (xem 9, A3); nút "Tạo mã kích hoạt" → hộp thoại hiện mã rất lớn, hạn đếm lùi 15 phút, hướng dẫn 3 bước ("Trên màn hình máy: giữ logo 3 giây → nhập PIN → nhập mã này"), nút "Tạo PIN quản trị"; nếu máy đã có màn hình active hiện cảnh báo xác nhận thay thế (`replace_existing`); nút "Thu hồi màn hình hiện tại" (A, M) có hộp xác nhận nêu "Máy sẽ ngừng bán cho đến khi kích hoạt lại". Dữ liệu `POST /machines/{id}/activation-codes`, `/devices/revoke`, `/admin-pin`.

**MQ-13 Điểm bán** (QL-03): bảng tên, địa chỉ, số máy, trạng thái; thêm/sửa trong hộp thoại; xóa (A) bị chặn bởi `SITE_HAS_ACTIVE_MACHINES` → "Điểm này còn máy đang hoạt động. Ngừng hoạt động các máy trước." Rỗng: "Chưa có điểm bán nào" + "Thêm điểm bán đầu tiên". Dữ liệu `GET/POST/PATCH/DELETE /sites`.

**MQ-14 Thêm/sửa máy** (QL-03): hộp thoại: điểm, tên, serial (in hoa, gợi ý "Xem nhãn dưới thân máy"), model (cố định LE308G-V, chọn một giá trị). Lỗi `SERIAL_TAKEN` "Số serial này đã được đăng ký", `UNKNOWN_MODEL`. Sau khi tạo: dẫn "Cấu hình vị trí chứa" (MQ-09). Dữ liệu `POST/PATCH /machines`.

**MQ-15 Danh sách đồ uống** (QL-06): bảng tên, giá, thuế suất, trạng thái (Đang bán/Tạm ngừng), số máy dùng; "Thêm đồ uống". Giá vốn ước tính chỉ hiện cho vai trò có quyền (A). Dữ liệu `GET /products`, `POST/PATCH /products`. Rỗng: "Chưa có đồ uống". Ảnh: nhập `image_url` (xem 9, A4).

**MQ-16 Chi tiết đồ uống: công thức và tùy chọn** (QL-06): hai phần. Công thức: bảng dòng nguyên vật liệu (chọn từ MQ-17, định lượng, đơn vị) có dòng Ly và Nắp bắt buộc, tổng giá vốn ước tính (A). Tùy chọn: nhóm "Đường" và "Đá", mỗi nhóm danh sách mức (tên, đánh dấu mặc định bằng nút chọn một); ghi chú cố định "Tùy chọn không đổi giá". Lưu công thức: `PUT /products/{id}/recipe` (`RECIPE_INVALID` chỉ ra thiếu gì); lưu tùy chọn: `PUT /products/{id}/options` (`OPTION_GROUP_NO_DEFAULT` "Nhóm Đường cần có một mức mặc định"). Trường `device_param` không hiện trong MVP (để trống), đã ghi ở 9, A7.

**MQ-17 Nguyên vật liệu** (QL-04): bảng tên, loại (cà phê hạt/bột/nước/ly/nắp), đơn vị, giá vốn đơn vị, cách xác định tồn (tính toán/cảm biến), ngưỡng (hiện "Mặc định 20% sức chứa" khi trống), theo dõi hạn, cảnh báo hết hạn trước N ngày; "Thêm", "Sửa", "Ngừng dùng" (`MATERIAL_IN_ACTIVE_RECIPE` → liệt kê công thức đang dùng). Đổi giá vốn có thông báo "Áp dụng từ bây giờ, giá vốn của đơn cũ không đổi". Ô "Cảnh báo hết hạn trước (ngày)" mặc định 3. Dữ liệu `GET/POST/PATCH /materials`, `POST /materials/{id}/hide`. Lỗi `NAME_TAKEN`. Nước: cách xác định tồn bị khóa ở "Cảm biến".

**MQ-18 Hết hạn và hao hụt** (QL-20): tab **Sắp hết hạn/Đã hết hạn** (lọc điểm, máy, trạng thái: Sắp hết hạn, Đã hết hạn, Thiếu hạn; sắp theo hạn gần nhất; cột: điểm, máy, vị trí, nguyên vật liệu, hạn, tồn, trạng thái; `GET /expiry`) và tab **Hao hụt** (lọc kỳ, máy, nguyên vật liệu, lý do; thẻ tổng; bảng từng lần xả: máy, vị trí, nguyên vật liệu, lô/hạn, lượng, lý do, người, thời điểm; cột giá trị chỉ A và K, M thấy lượng; `GET /reports/waste`). Rỗng: "Không có nguyên vật liệu nào sắp hết hạn".

**MQ-19 Cảnh báo** (VH-03, QL-08, QL-16…19): danh sách cảnh báo như MV-05 nhưng có thêm bộ lọc loại/điểm/máy/khoảng ngày và cột người đã xem; K chỉ thấy loại `invoice_*`, `sync_backlog`. Hành động: "Đã xem", mở máy, mở đơn (cảnh báo giao dịch), mở trang đồng bộ/hóa đơn. Realtime theo 5.0 (ở mọi trang Quản lý chuông + toast, không chỉ ở trang này).

**MQ-20 Phiếu tiếp liệu** (QL-09): bảng phiếu (máy, Operator, số dòng, trạng thái, tạo lúc, hoàn tất lúc); lọc theo máy/trạng thái/người; "Tạo phiếu" (bước 1 chọn máy; bước 2 chọn Operator (danh sách chỉ người phụ trách máy đó); bước 3 các dòng: vị trí, tồn hiện tại, dự kiến, kiểm sức chứa tức thì); mở phiếu xem người thực hiện, dự kiến/thực tế; "Hủy phiếu" (nếu chưa hoàn tất, xác nhận). Lỗi `ASSIGNEE_NOT_IN_SCOPE`, `EXCEEDS_CAPACITY` chỉ rõ dòng. Rỗng: "Chưa có phiếu tiếp".

**MQ-21 Vệ sinh và bảo trì** (QL-10): bảng tác vụ (loại, máy, người, hạn, trạng thái, nhãn "Quá hạn"), lọc; "Giao việc" (loại, máy, người, hạn, mô tả); sửa/giao lại khi chưa xong; xem ghi chú hoàn thành; sự cố Operator báo (`incident`, trạng thái "Mới") đứng đầu kèm nhãn "Cần xem". Lỗi `ASSIGNEE_NOT_IN_SCOPE`. Rỗng: "Chưa có việc nào".

**MQ-22 Danh mục lỗi** (QL-39): bảng nhóm (9 nhóm + nhiệt độ + không xác định), mã, mô tả, mức mặc định, mức hiện tại (nhãn "Đã chỉnh" nếu khác), "Làm máy ngừng bán" (Có/Không). Admin đổi mức bằng danh sách chọn + hộp xác nhận ("Áp dụng cho lỗi phát sinh sau và tính lại ngừng bán cho lỗi đang mở"); M và O chỉ xem. Ngăn "Lịch sử" (`GET /error-definitions/{id}/history`): ai, khi nào, từ mức nào sang mức nào. Khối đầu trang: "Mã lỗi chưa định nghĩa xử lý như Nghiêm trọng" (giải thích chính sách, không sửa được trong MVP). Dữ liệu `GET /error-definitions`, `PATCH .../severity`. Rỗng: không có (danh mục luôn có); lỗi 403 cho người ngoài A,M,O.

**MQ-23 Doanh số và lãi gộp** (QL-11): bộ lọc: kỳ (hôm nay, 7 ngày, tháng này, tùy chọn), điểm, máy; "Nhóm theo" điểm/máy/phương thức/ngày. Hàng thẻ tổng: Số đơn, Doanh thu, Giảm voucher, và với A/K: Giá vốn, Lãi gộp, Hao hụt (giá trị); chú thích "Doanh số tính theo ngày đồng bộ về hệ thống"; thẻ "Đơn cần xử lý: 25.000 đ" bấm vào MQ-24, thẻ cảnh báo "N đơn thiếu giá vốn" khi `cost_missing_orders > 0`. Bảng nhóm (cột như `groups`), tổng khớp tổng. Biểu đồ cột theo ngày/nhóm phía trên bảng, có bảng dữ liệu thay thế bằng chữ cho trình đọc màn hình. Với M: các trường giá vốn/lãi gộp/hao hụt không tồn tại trong phản hồi nên cột không hiện. Dữ liệu `GET /reports/sales`. Rỗng: "Chưa có đơn nào trong kỳ này". Mục khác không nằm trong số này (chú thích có liên kết MQ-25).

**MQ-24 Đơn hàng** (QL-15, QL-16, QL-17): bảng (mã đơn, máy, thời điểm giao dịch gốc, thời điểm ghi nhận, nguồn trực tuyến/ngoại tuyến, trạng thái, phương thức, tổng, hóa đơn, đồng bộ AMIS/Lomas); lọc trạng thái (gồm "Cần xử lý" có huy hiệu số), máy, phương thức, nguồn, trạng thái hóa đơn, tìm mã đơn; `GET /orders`. Chi tiết (ngăn bên phải): dòng hàng và tùy chọn, voucher, thanh toán (mã giao dịch, mã ngân hàng), mục khác, hóa đơn, đồng bộ; đơn ngoại tuyến có dòng "Giao dịch lúc 14:02 · Ghi nhận lúc 18:30 (đồng bộ)" và cảnh báo `clock_skew_flag` nếu có. Đơn "Cần xử lý": khung nổi lý do (`needs_attention_reason`: pha lỗi, mất điện không rõ, thanh toán muộn) và nút "Xử lý" cho A, M → hộp thoại: kết quả (Đã hoàn tiền ngoài hệ thống / Đã giao lại đồ uống / Không hoàn tiền), số tiền hoàn (khi chọn hoàn), ghi chú bắt buộc; xác nhận nói rõ "Hệ thống không tự hoàn tiền; đây chỉ là ghi nhận" (`POST /orders/{id}/resolution` [IK]). K chỉ xem. Giá vốn dòng hàng ẩn với M.

**MQ-25 Mục khác** (QL-15, QL-14): tổng theo lý do (Dư tiền, Thiếu/hủy) và theo máy, bảng khoản (đơn, máy, số tiền, lý do, thời điểm, "Đã xem"); nút "Đánh dấu đã xem" kèm ghi chú (`POST /other-income/{id}/review`). Ghi chú đầu trang: "Khoản mục khác không tính vào doanh số đơn và không lập hóa đơn." Dữ liệu `GET /other-income`. Rỗng: "Không có khoản mục khác trong kỳ".

**MQ-26 Đối soát** (QL-14): (1) khối "Tổng hợp theo phương thức" (JetPay, Momo, tiền mặt: số giao dịch, số tiền; tổng khớp báo cáo doanh số; mục khác tách riêng); (2) "Tiền mặt theo máy": từng lần thu (dự kiến, thực đếm, chênh lệch tô màu và chữ, thời điểm, người thu); cảnh báo "Máy còn đơn ngoại tuyến chưa đồng bộ"; (3) "Nhập báo cáo đối tác": chọn JetPay/Momo, kỳ, tải tệp CSV/XLSX ≤ 10 MB (kéo thả hoặc nút chọn tệp, có mô tả cột `provider_txn_id,amount,paid_at,status`), tiến trình `processing → done/failed`, kết quả 4 nhóm (Khớp, Lệch số tiền, Thiếu bên đối tác, Thiếu trong hệ thống) mỗi nhóm bấm vào xem dòng và "Đánh dấu đã xem" + ghi chú. Lỗi `FILE_FORMAT_INVALID` "Tệp không đúng định dạng; dữ liệu đối soát cũ vẫn giữ nguyên." Dữ liệu `GET /reconciliation/summary`, `POST/GET /reconciliation/imports`, `.../items`, `POST /reconciliation/items/{id}/review`.

**MQ-27 Cấu hình thanh toán** (QL-13): thẻ cho JetPay, Momo (và Tiền mặt, không cần kết nối): trạng thái kết nối (Chưa cấu hình/OK/Lỗi), nhãn "MOCK" khi `impl = mock` kèm giải thích "Đang dùng bộ mô phỏng, chưa có tiền thật", gợi ý thông tin (…a9f2). Nút "Khai báo kết nối" → biểu mẫu `merchant_id`, `secret_key` (ô mật khẩu, không hiển thị lại, ghi "Đã lưu, không thể xem lại"); sau lưu hiển thị `webhook_url` có nút sao chép "Khai báo địa chỉ này với đối tác". Chỉ A. Dữ liệu `GET /payment-methods`, `PUT /payment-connections/{method}`.

**MQ-28 Hóa đơn điện tử** (QL-16): hai tab. **Danh sách hóa đơn**: lọc trạng thái (Chưa lập, Chờ lập, Đã lập, Lỗi, Cần điều chỉnh), ngày, máy; bảng (mã đơn, số tiền, trạng thái, số hóa đơn, ngày hóa đơn, số lần thử, lỗi gần nhất, nút "Tra cứu"); "Thử lại" từng dòng (A, K), chọn nhiều và "Lập hóa đơn" ở chế độ thủ công (kết quả `queued` và `skipped` có lý do). **Cấu hình**: chọn thời điểm lập (Ngay khi ghi nhận / Sau khi giao thành công (mặc định) / Cuối ngày + giờ chốt / Thủ công), mỗi lựa chọn có một dòng giải thích; ghi chú hiển thị "Ngày hóa đơn là ngày đơn được đồng bộ về hệ thống; hóa đơn theo số tiền thực thu sau khi trừ voucher; khoản mục khác không lập hóa đơn"; "Thay đổi áp cho đơn ghi nhận từ lúc lưu (hiệu lực từ …)". Chỉ A, K đổi; M chỉ danh sách. Dữ liệu `GET/PUT /settings/invoice`, `GET /invoices`, `POST /invoices/{id}/retry`, `POST /invoices/issue`. Lỗi `INVALID_STATE` "Hóa đơn đã được lập".

**MQ-29 Kết nối và đồng bộ** (QL-17, QL-18, QL-19): ba thẻ MISA Hóa đơn, AMIS Kế toán, Lomas/CRM: trạng thái, nhãn "MOCK", lần thành công gần nhất, số chờ, số lỗi; A có "Khai báo kết nối"/"Ngắt kết nối" (biểu mẫu cấu hình + thông tin xác thực, kiểm tra kết nối ngay khi lưu; khi nối thành công các bản ghi chờ được gửi theo thứ tự và hiển thị thông báo); tất cả A, M, K xem bảng "Bản ghi đồng bộ" (lọc đích, trạng thái: Chờ/Lỗi/Đã đồng bộ/Chờ kết nối; cột: đối tượng, nội dung, số lần thử, lỗi, thời điểm thử gần nhất) và "Thử lại" từng dòng/chọn nhiều/"Thử lại tất cả lỗi" của một đích. Cảnh báo đỏ ở đầu trang khi có lỗi quá 1 giờ (`sync_backlog`). Số chờ/lỗi cập nhật realtime (`sync.updated`). Một câu cố định: "Bán hàng không bị chặn khi các hệ thống này lỗi; dữ liệu được xếp hàng và gửi lại." Dữ liệu `GET /integrations`, `PUT/DELETE /integrations/{target}`, `GET /sync/records`, `POST /sync/records/retry` [IK].

**MQ-30 Người dùng và phân quyền** (QL-02): bảng (họ tên, email, vai trò, trạng thái Đã mời/Hoạt động/Vô hiệu hóa, phạm vi gán); "Mời người dùng" (email, họ tên, vai trò Admin/Manager/Kế toán/Operator) → trạng thái "Đã mời" (gửi email); Operator có thêm ô "Phụ trách" (chọn điểm bán và/hoặc máy, `PUT /users/{id}/assignments`); đổi vai trò/vô hiệu hóa kèm hộp xác nhận "Người này sẽ bị đăng xuất"; lỗi `LAST_ADMIN` "Cần ít nhất một quản trị viên". Có bảng "Vai trò này làm được gì" dạng tóm tắt (đọc từ mục 2.1). Dữ liệu `GET/POST/PATCH /users`.

**MQ-31 Hồ sơ doanh nghiệp** (QL-01, QL-16): tên doanh nghiệp, pháp nhân, mã số thuế, địa chỉ, múi giờ (đọc, mặc định Asia/Ho_Chi_Minh), tiền tệ VND (đọc). Cần API mới (9, A1); trước đó chỉ hiển thị thông tin từ `GET /me`.

**MQ-32 Tài khoản của tôi** (mọi vai trò): họ tên, email, vai trò, đổi mật khẩu (xem 9, A8), "Đăng xuất" (`POST /auth/logout`).

## 6. Design token

Dùng chung cho Quản lý và Vận hành (mục 6.1, 6.2). Order dùng cùng bảng màu nhưng bộ cỡ chữ/kích thước chạm riêng (6.3). Triển khai bằng biến CSS (web) và tài nguyên màu Android (Order); tên token giống nhau ở cả hai nơi.

Tỷ lệ tương phản dưới đây đã tính theo công thức WCAG 2.x (luminance tương đối), không phải ước lượng.

### 6.1 Màu
| Token | Giá trị | Dùng cho | Tương phản |
|---|---|---|---|
| `color-bg` | `#FFFFFF` | Nền trang | |
| `color-bg-subtle` | `#F3F4F6` | Nền khu vực phụ, hàng so le | |
| `color-text` | `#111827` | Chữ chính | 17,7:1 trên trắng; 16,1:1 trên `bg-subtle` |
| `color-text-muted` | `#4B5563` | Chữ phụ, nhãn | 7,6:1 trên trắng; 6,9:1 trên `bg-subtle` |
| `color-primary` | `#1D4ED8` | Nút chính, liên kết, tiêu điểm | 6,7:1 trên trắng (chữ trắng trên nút chính cũng 6,7:1) |
| `color-primary-bg` | `#EFF6FF` | Nền mục chọn | chữ `primary` 6,2:1 |
| `color-border` | `#6B7280` | Viền ô nhập, nút (cần đạt 3:1 cho thành phần giao diện) | 4,8:1 trên trắng |
| `color-border-subtle` | `#D1D5DB` | Đường kẻ trang trí (không thông tin) | |
| `color-success` / `-bg` | `#166534` / `#ECFDF5` | Trực tuyến, thành công, Đã lập | chữ 7,1:1 trên trắng; 6,8:1 trên nền `-bg` |
| `color-warning` / `-bg` | `#92400E` / `#FEF3C7` | Cảnh báo, mất kết nối, sắp hết hạn | chữ 6,4:1 trên nền `-bg` |
| `color-danger` / `-bg` | `#B91C1C` / `#FEF2F2` (chữ trên nền: `#991B1B`) | Lỗi, Nghiêm trọng, ngừng bán, Hết/Hết hạn | 6,5:1 trên trắng; 7,6:1 chữ `#991B1B` trên nền `-bg` |
| `color-info` / `-bg` | `#075985` / `#E0F2FE` | Thông tin | 6,6:1 trên nền `-bg` |
| `color-disabled` | `#9CA3AF` chỉ cho biểu tượng/viền của phần tử bị vô hiệu | Không dùng cho chữ cần đọc; chữ "Tạm hết" dùng `text-muted` trên `bg-subtle` | (2,5:1, ngoại lệ vô hiệu hóa theo WCAG) |
| `color-focus` | `#1D4ED8` vòng 3 px cách 2 px, kèm viền trắng ngoài | Tiêu điểm bàn phím | ≥ 3:1 với mọi nền trên |

Quy tắc: không dùng màu một mình để truyền đạt trạng thái; mỗi nhãn trạng thái có biểu tượng + chữ (ví dụ ● Trực tuyến, ▲ Cảnh báo, ■ Lỗi, ✕ Ngừng hoạt động, ⏻ Mất kết nối).
Mức độ cảnh báo: Nghiêm trọng = danger + biểu tượng tam giác đặc; Cảnh báo = warning + tam giác viền; Thông tin = info + chữ "i" tròn.
Chế độ tối: không làm ở MVP (ghi nhận để sau); riêng Order chỉ dùng nền sáng.

### 6.2 Chữ, khoảng cách, bo góc, nổi (Quản lý và Vận hành)
| Nhóm | Token | Giá trị |
|---|---|---|
| Họ chữ | `font-sans` | `"Be Vietnam Pro", "Inter", system-ui, "Segoe UI", Roboto, sans-serif`; bắt buộc có dấu tiếng Việt đủ bộ. Số dùng `font-variant-numeric: tabular-nums` trong bảng và số tiền |
| Cỡ chữ (Quản lý, rem 16 px) | `text-xs 12 / sm 14 / base 16 / lg 18 / xl 20 / 2xl 24 / 3xl 30` | Nội dung bảng 14, nội dung chính 16, tiêu đề trang 24 |
| Cỡ chữ (Vận hành) | `base 16 / lg 18 / xl 22 / 2xl 28` | Không có chữ nhỏ hơn 14 (chỉ nhãn phụ), chữ nội dung 16 |
| Trọng lượng | 400 thường, 500 nhấn nhẹ, 600 tiêu đề | |
| Giãn dòng | 1,5 cho đoạn văn; 1,3 cho tiêu đề | |
| Khoảng cách | `space-1…8` = 4, 8, 12, 16, 24, 32, 48, 64 px | Lưới 4 px; khoảng cách giữa các khối 24; trong thẻ 16 |
| Bo góc | `radius-sm 4 / md 8 / lg 12 / full 9999` | Ô nhập, nút: 8; thẻ: 12; huy hiệu: full |
| Đổ bóng | `shadow-1` `0 1px 2px rgba(17,24,39,.08)`; `shadow-2` `0 8px 24px rgba(17,24,39,.16)` (hộp thoại, toast) | |
| Kích thước chạm | Quản lý ≥ 40 × 40 px (≥ 44 px trên màn cảm ứng/tablet); Vận hành ≥ 48 × 48 px, khoảng cách giữa hai mục chạm ≥ 8 px | |
| Độ rộng nội dung | Quản lý tối đa 1440 px; biểu mẫu tối đa 640 px | |
| Điểm ngắt | 768 (tablet), 1280 (máy tính); Vận hành thiết kế từ 360 px | |
| Chuyển động | 150–200 ms cho chuyển trạng thái; `prefers-reduced-motion` tắt mọi hiệu ứng ngoài đổi màu/mờ | |

### 6.3 Riêng CukCuk Order (màn 32", Android 7.1, đứng cách ~0,6–1 m)
Màn 32" độ phân giải 1080 × 1920 (giả định, Q1) có mật độ ≈ 69 điểm ảnh/inch, tức 1 mm ≈ 2,7 px. Các số dưới là **px tại độ phân giải tham chiếu 1080 × 1920**; khi dựng bằng dp/sp phải đo lại trên màn thật (nhiệm vụ nghiệm thu), không suy từ ảnh trình giả lập.

| Token | Giá trị | Ghi chú |
|---|---|---|
| `order-touch-min` | 96 px (≈ 35 mm) | Mọi phần tử chạm; khoảng cách giữa hai phần tử chạm ≥ 24 px |
| `order-button-primary` | cao 144 px, rộng toàn khối hoặc ≥ 480 px, chữ 44 px đậm | Nút chính; luôn nửa dưới màn |
| `order-button-secondary` | cao 112 px, viền 3 px, chữ 36 px | |
| `order-text-body` | 36 px (không có chữ dưới 32 px, kể cả ghi chú) | Đọc ở 1 m |
| `order-text-title` | 64 px đậm | Tiêu đề màn |
| `order-text-price` | 56 px đậm (tổng phải trả: 80 px) | |
| `order-text-warning` | 44 px đậm | Câu cảnh báo tiền mặt |
| `order-text-code` | 96 px đậm, chữ mono | Mã đơn ở MO-13, QR rộng ≥ 480 px |
| `order-card-drink` | 480 × 600 px (2 cột dọc), ảnh 480 × 360, tên 40 px, giá 44 px | |
| `order-space` | 24 / 48 / 72 px | |
| `order-radius` | 24 px (nút, thẻ) | |
| `order-focus` | Không cần vòng tiêu điểm cho cảm ứng thuần, nhưng nút có trạng thái "đang nhấn" đổi màu rõ trong ≤ 100 ms | |
| Phản hồi chạm | Đổi màu + (nếu máy hỗ trợ) âm "tách" ngắn | Âm có thể tắt trong MO-16 |
| Tương phản | Chữ chính ≥ 7:1 (đạt AAA; dùng `color-text` trên trắng 17,7:1); chữ cảnh báo trên nền vàng nhạt `#92400E`/`#FEF3C7` 6,4:1 | Không dùng chữ xám nhạt |
| Vùng với tay | Mọi nút chính nằm trong nửa dưới màn; không đặt nút ở sát mép trên | Theo chiều cao lắp màn thật (Q1) |

## 7. Khả năng truy cập (WCAG 2.1 AA) và bàn phím

Áp dụng cho Quản lý và Vận hành (web); Order áp dụng các mục chạm, tương phản, chữ, màu và thời gian.

1. **Tương phản:** chữ thường ≥ 4,5:1; chữ lớn (≥ 24 px hoặc ≥ 18,7 px đậm) và biểu tượng/viền thành phần giao diện ≥ 3:1. Bảng token ở trên đã đạt; mọi cặp màu mới phải kiểm bằng công cụ trước khi vào token.
2. **Bàn phím (web):** mọi chức năng dùng được chỉ bằng bàn phím; thứ tự Tab theo thứ tự đọc; vòng tiêu điểm luôn thấy (`color-focus`); liên kết "Bỏ qua đến nội dung chính" ở đầu trang; thanh bên có thể thu và vào bằng Tab; hộp thoại bẫy tiêu điểm, `Esc` đóng, trả tiêu điểm về nút mở; menu thả xuống dùng mũi tên; bảng có thể điều hướng và hành động bằng Tab/Enter, nút thao tác dòng có nhãn đọc được ("Thử lại hóa đơn 0000123"). Không có thao tác chỉ làm được bằng kéo thả: sắp thứ tự thực đơn có nút ↑↓ thay thế.
3. **Ngữ nghĩa:** dùng đúng thẻ (`nav`, `main`, `table` với `th scope`, `button`, `label` gắn ô nhập); biểu đồ có bảng dữ liệu thay thế; ngôn ngữ trang `vi`.
4. **Biểu mẫu:** nhãn luôn hiện (không chỉ placeholder); lỗi gắn `aria-describedby`; đưa tiêu điểm vào lỗi đầu tiên; ô bắt buộc ghi rõ bằng chữ "(bắt buộc)".
5. **Thông báo động:** toast Nghiêm trọng `role="alert"`; các toast khác và dải trạng thái `role="status"`/`aria-live="polite"`; không chiếm tiêu điểm của người dùng.
6. **Thời gian:** Order có đếm lùi nên luôn hiển thị số giây còn lại bằng chữ; nhắc "Bạn còn ở đó không?" trước khi hủy do không thao tác; thông báo toast cảnh báo Nghiêm trọng không tự đóng.
7. **Không phụ thuộc màu:** xem 6.1. **Chuyển động:** tôn trọng `prefers-reduced-motion`; không nhấp nháy > 3 lần/giây.
8. **Thu phóng:** giao diện web vẫn dùng được ở phóng 200% và cỡ chữ trình duyệt lớn hơn; không khóa phóng trên Vận hành.
9. **Kiểm tra trước nghiệm thu:** axe/Lighthouse không có lỗi mức nghiêm trọng; duyệt tay bằng bàn phím các luồng 4.2 và 4.3; kiểm Order trên màn thật về cỡ chữ, tương phản dưới ánh sáng, vùng chạm.

## 8. Bảng truy vết story P0 → màn hình (38/38)

| Story | Màn hình |
|---|---|
| QL-01 | MQ-01, MQ-02, MQ-03, MQ-05, MQ-31 |
| QL-02 | MQ-30, MQ-04 |
| QL-03 | MQ-07, MQ-13, MQ-14, MQ-05 |
| QL-04 | MQ-17 |
| QL-05 | MQ-09 |
| QL-06 | MQ-15, MQ-16, MQ-10 |
| QL-07 | MQ-08 (tab Tồn và hạn), MV-04 |
| QL-08 | MQ-06, MQ-07, MQ-08, MQ-19 |
| QL-09 | MQ-20 |
| QL-10 | MQ-21 |
| QL-11 | MQ-23 |
| QL-12 | Mọi màn hình (404 cho ngoài phạm vi, ẩn menu theo quyền); không có màn riêng |
| QL-13 | MQ-27, MQ-11 |
| QL-14 | MQ-26, MQ-25 |
| QL-15 | MQ-24, MQ-25 |
| QL-16 | MQ-28 |
| QL-17 | MQ-29, MQ-24 (cột AMIS) |
| QL-18 | MQ-29, MQ-24 (cột Lomas) |
| QL-19 | MQ-29 |
| QL-20 | MQ-18 |
| QL-39 | MQ-22 |
| OD-01 | MO-15, MO-16, MQ-12, MV-13 |
| OD-02 | MO-01, MO-02, MO-04, MO-14 |
| OD-03 | MO-03, MO-04, MQ-16 |
| OD-04 | MO-06, MO-09, MO-10 |
| OD-05 | MO-06, MO-09, MO-10 |
| OD-06 | MO-06, MO-07, MO-08, MO-10 |
| OD-07 | MO-04, MO-05 |
| OD-08 | MO-11, MO-12 |
| OD-09 | MO-12, MO-13 |
| OD-10 | Dải mất mạng (mọi màn MO), MO-02, MO-06, MO-07, MO-08; MQ-07 và MV-04 (đơn chờ đồng bộ) |
| VH-01 | MV-01, MV-02 |
| VH-02 | MV-03, MV-04 |
| VH-03 | MV-05, MV-02, thông báo toàn cục (5.0); MQ-19 |
| VH-04 | MV-06, MV-07, MV-08, MV-09 |
| VH-05 | MV-10, MV-11 |
| VH-06 | MV-12 |
| VH-07 | MV-07 (xả rồi tiếp), MQ-18 |

Tổng: 21 QL + 10 OD + 7 VH = 38 story P0, đều có màn hình. Số màn hình: Order 16, Vận hành 14, Quản lý 32 (tổng 62).

## 9. Đề xuất sửa API (Minh chuyển Khoa; không sửa `docs/api.md`)

Mức: **Chặn** = màn hình không làm được P0 nếu thiếu; **Nên** = làm được nhưng kém hoặc phải đoán.

| # | Mức | Vấn đề | Đề xuất |
|---|---|---|---|
| A1 | Chặn | Không có endpoint đọc/sửa hồ sơ pháp nhân sau khi đăng ký (QL-01 "hồ sơ pháp nhân cơ bản", QL-16 hóa đơn cần thông tin bên bán). MQ-05 bước 1 và MQ-31 cần. | `GET/PATCH /api/v1/tenant` (A): `name, legal_name, tax_code, address, phone, email, timezone` (timezone chỉ đọc). Tối thiểu cho MVP: `legal_name, tax_code, address`. |
| A2 | Chặn | Màn MO-13/MO-14 cần "cách liên hệ" (spec OD-09) nhưng không có dữ liệu nào cho nó trong `config` hay `sites`. | Thêm `support_contact` (chuỗi ngắn, ví dụ số hotline/tên điểm) ở điểm bán (`POST/PATCH /sites`) và trả trong `GET /device/v1/config` `machine.support_contact`. |
| A3 | Nên | Web không biết máy đã có màn hình Order active hay chưa (MQ-12, MQ-08), buộc đoán nên gửi `replace_existing`. | `MachineDetail` thêm `order_device: { status: "none\|active\|revoked", activated_at, app_version, last_token_at }`. |
| A4 | Nên | Ảnh đồ uống (MO-02 cần ảnh): `image_url` chỉ là chuỗi, không có đường tải ảnh lên. | Thêm `POST /api/v1/products/{id}/image` (multipart, ≤ 2 MB, jpg/png) hoặc endpoint media chung trả `image_url`. |
| A5 | Nên | Manager tạo phiếu tiếp (MQ-20) và giao việc (MQ-21) phải chọn Operator, nhưng `GET /users` chỉ A. Giá vốn ước tính đồ uống (`cost_estimate`) trả cho A và K nhưng K không có quyền `GET /products`, nên K không thấy. | `GET /api/v1/users?role=operator&machine_id=` cho A, M (chỉ `id, full_name, assignments` của Operator). Giữ nguyên quyền K với products hoặc ghi rõ MQ-16 chỉ A thấy giá vốn. |
| A6 | Nên | K cần lọc theo điểm/máy ở MQ-23, MQ-24, MQ-26, MQ-28 nhưng `GET /sites`, `GET /machines` không cho K. | Cho K đọc rút gọn `GET /sites`, `GET /machines` (chỉ `id, name, site`, không trạng thái kỹ thuật) hoặc endpoint `GET /api/v1/lookups/machines`. |
| A7 | Nên | `device_param` trong tùy chọn đường/đá là đối tượng tự do; giao diện MVP không có nhập liệu cho nó (không đổi định lượng, QĐ-006). | Xác nhận để trống mặc định; nếu máy cần tham số, định nghĩa schema để dựng ô nhập. |
| A8 | Nên | Không có đổi mật khẩu khi đã đăng nhập (MQ-32, MV-14); hiện chỉ có luồng quên mật khẩu qua email. | `POST /api/v1/me/password` `{ current_password, new_password }` → 204; xóa các phiên khác. Nếu hoãn: dùng luồng quên mật khẩu như giải pháp tạm. |
| A9 | Nên | `GET /payment-methods` không trả lại `webhook_url`, chỉ trả khi `PUT`; Admin sẽ không tìm lại được địa chỉ cần khai báo với đối tác (MQ-27). | Thêm `webhook_url` vào `GET /payment-methods` cho từng kết nối đã cấu hình. |
| A10 | Nên | Cảnh báo `order_needs_attention`, `invoice_*`, `sync_backlog` cần `payload` có đủ để hiển thị mà không phải mở đơn (Operator không có quyền xem đơn). | Quy định `payload` tối thiểu: `order_needs_attention { order_id, display_code, total, reason }`; `invoice_* { order_id, display_code, last_error }`; `sync_backlog { target, errors, oldest_age_s }`. |
| A11 | Nên | QL-19 nói "Admin/Manager khai báo kết nối" nhưng `PUT/DELETE /integrations/{target}` chỉ A. | Giữ API và sửa spec (M chỉ xem, thử lại), hoặc cho M quyền ghi. Giao diện hiện làm theo API (chỉ A khai báo). |
| A12 | Nên | Các mốc thời gian chỉnh được (chờ thanh toán 3 phút, chờ nhận hàng 2 phút, không thao tác 60 giây, ngưỡng cảnh báo đồng bộ 1 giờ: spec giả định 19) có trong `config.timeouts` nhưng không có chỗ chỉnh trên web. | `GET/PUT /api/v1/settings/order-timeouts` (A) hoặc xác nhận cố định trong MVP. Giao diện hiện không có màn chỉnh. |
| A13 | Nên | Voucher: `vouchers/validate` yêu cầu `order_id` nhưng đơn thường chưa được ack (voucher nhập trước khi chọn thanh toán). | Xác nhận máy chủ không đòi đơn đã tồn tại khi validate (`order_id` chỉ để gắn token); giao diện sinh `order_id` ngay lúc có dòng đầu tiên. |
| A14 | Nên | Lịch sử các lần thu tiền mặt của một máy chỉ có trong `reconciliation/summary`; Operator không xem lại lần thu của mình. | Thêm `GET /api/v1/machines/{id}/cash-collections` (A M K O phạm vi) để MV-12 hiển thị "lần thu gần nhất". Không chặn. |

## 10. Câu hỏi cần chủ dự án chốt (tối đa 5)

| # | Câu hỏi | Phương án đề xuất |
|---|---|---|
| Q1 | Màn hình Order 32" lắp **dọc hay ngang**, độ phân giải bao nhiêu? (spec/kiến trúc không nói). Ảnh hưởng toàn bộ bố cục Order. | Giả định **dọc 1080 × 1920** (kiểu máy bán đồ uống); bố cục co giãn được sang ngang; chốt trước khi dựng Order, đo trên màn thật. |
| Q2 | Màn "Cần hỗ trợ" và "Tạm ngừng phục vụ" hiển thị **thông tin liên hệ nào** (số điện thoại hỗ trợ, tên điểm)? Ai nhập? | Một trường "Liên hệ hỗ trợ" ở mỗi điểm bán do Admin nhập; trống thì chỉ hiện mã đơn và "Vui lòng liên hệ nhân viên tại điểm bán". |
| Q3 | Khi Buyer đã bỏ tiền mặt một phần rồi bấm Hủy (hoặc đã bỏ một phần và máy ngừng bán): **cho phép hủy kèm cảnh báo** (máy không trả lại, ghi mục khác) hay **khóa nút Hủy** đến hết thời gian chờ? Liên quan tiền. | Cho phép hủy nhưng bắt xác nhận bằng hộp thoại đỏ nêu rõ số tiền mất (như 4.1), vì QĐ-006 đã chốt không trả tiền; không khóa Buyer trong màn chờ. |
| Q4 | Thu tiền mặt (MV-12): Operator thấy **số dự kiến trước** khi đếm (như spec VH-06) hay **chỉ thấy sau khi nhập số đếm** (đếm mù, giảm rủi ro điền cho khớp)? | Giữ spec: hiện số dự kiến trước; chênh lệch được ghi và nằm trong đối soát Quản lý. Đếm mù để P1 nếu xảy ra thất thoát. |
| Q5 | Ngoài Operator, **Admin/Manager có cần thao tác tiếp liệu và thu tiền mặt** trong Vận hành (hiện API chỉ cho Operator)? | Không trong MVP: A, M xem và giao phiếu ở Quản lý, Operator thực hiện; nếu cần thì mở quyền ghi cho A, M ở P1 kèm ghi nhận người thực hiện. |

## 11. Giả định và rủi ro

**Giả định**
- G1 Order dọc 1080 × 1920 (Q1). G2 Kế toán là vai trò thật (spec 1.5). G3 Chưa làm chế độ tối, đa ngôn ngữ (OD-14 là P1), âm thanh cảnh báo mặc định tắt. G4 Một điểm bán/doanh nghiệp không giới hạn máy (không có màn giới hạn gói).
- G5 Số mức đường/đá tùy doanh nghiệp đặt (spec giả định 10); MO-03 dùng nút phân đoạn tối đa 5 mức, hơn 5 mức thì lưới 2 hàng.
- G6 Thông tin liên hệ lấy từ điểm bán (A2/Q2). G7 Phông "Be Vietnam Pro" có thể thay bằng phông hệ thống nếu không đóng gói được cho Android 7.1.
- G8 Máy báo sự kiện ngay (spec Q3, QĐ-008): con số "≤ 3 giây" ở giao diện đo từ `alert.created_at` ở máy chủ; nếu máy báo theo chu kỳ, độ trễ thực tế lớn hơn và là việc ngoài giao diện.

**Rủi ro**
- R1 Máy ngừng bán giữa lúc Buyer đã bỏ một phần tiền mặt: spec không nói. Thiết kế chọn: coi như hết giờ (mục khác), nêu rõ cho Buyer. Cần chủ dự án xác nhận (Q3). Liên quan tiền.
- R2 Cỡ chữ/kích thước chạm Order tính theo mật độ 69 ppi giả định; sai mật độ thì sai kích thước thật. Phải đo trên màn thật trước khi chốt token.
- R3 Mất mạng giữa lúc chờ JetPay/Momo: người mua có thể đã chuyển tiền nhưng đơn hết hạn; thiết kế chỉ cho nhắn liên hệ + mã đơn, sau đó là "Cần xử lý" ở web (đúng kiến trúc 6.2) nhưng trải nghiệm Buyer vẫn không tốt; hoàn tiền tự động là P1 (QL-27).
- R4 Chưa có tài liệu máy và đối tác (QĐ-009): nội dung thông báo lỗi, mã lỗi hiển thị và nhãn MOCK có thể đổi khi có tài liệu thật.
- R5 Thiết kế chưa kiểm thử với người dùng thật (Buyer, Operator). Đề nghị thử nhanh với 3-5 người trên màn hình mô phỏng trước khi khóa.
