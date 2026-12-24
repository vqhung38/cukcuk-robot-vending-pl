# Quyết định đã chốt

## QĐ-001 (2026-12-24) — Cấu trúc sản phẩm do chủ dự án xác định
Nguồn: chủ dự án cung cấp trực tiếp trong chat. Sản phẩm MISA CukCuk Vending gồm 3 ứng dụng:
- **CukCuk Quản lý** (chủ doanh nghiệp/nhà hàng): thiết lập 1..n điểm bán; pháp nhân, P2P, kế toán, hóa đơn, phân công nhân sự; thực đơn bán theo loại máy (máy bán hàng truyền thống: hàng hóa, số lượng, khay; robot pha đồ uống: thêm công thức món, tùy chọn sở thích); theo dõi tình trạng từng điểm bán và cả mạng lưới; doanh số, chi phí, lợi nhuận từ tổng quan tới từng điểm; báo cáo phân tích bán lẻ chuyên sâu.
- **CukCuk Order** (người mua tại máy): chạm chọn hàng, thanh toán, theo dõi tình trạng, nhận hàng tại máy.
- **CukCuk Vận hành** (nhân viên vận hành): theo dõi, vệ sinh, bảo dưỡng, tiếp hàng, nhận mọi cảnh báo về máy.
Hai loại máy: bán hàng truyền thống và robot pha đồ uống.

## QĐ-002 (2026-12-24) — Trả lời câu hỏi mở G1 (chủ dự án)
1. **Thiết bị CukCuk Order:** tablet gắn theo từng máy; kết nối với máy qua mạng local/internet.
2. **Thanh toán MVP:** linh hoạt, trước mắt gồm chuyển khoản ngân hàng qua đối tác JetPay, Momo, tiền mặt.
3. **Giá gói:** chưa cần quy định.
4. **Tích hợp MISA ngay từ bản đầu:** Kế toán, Hóa đơn (điện tử), Lomas/CRM.
5. **P2P** = Procure-to-Pay. Đồng ý cách chia P0/P1/P2 các mảng lớn (spec vòng 2, mục 5). **Hóa đơn điện tử bắt buộc ngay từ đầu (P0).**
6. **Khách hàng đầu tiên:** Skyline VMAC. MVP chỉ cần một loại máy: máy vending truyền thống có pha chế, mã Skyline VMAC LE308G-V. Robot pha đồ uống để sau MVP.

## QĐ-003 (2026-12-24) — Loại máy MVP (chủ dự án)
Máy Skyline VMAC LE308G-V là **máy pha đồ uống theo công thức, dùng nguyên liệu và cốc** (không phải máy bán hàng đóng gói xếp khay).
Bổ sung (chủ dự án xác nhận):
- Máy trừ cốc và nguyên vật liệu sau mỗi cốc pha thành công; cảnh báo nguyên vật liệu sắp hết và đã hết.
- **Cảnh báo nguyên vật liệu hết hạn sử dụng; không cho order món có dùng nguyên vật liệu hết hạn.**
- Nhân viên vận hành tiếp nguyên vật liệu và cốc qua CukCuk Vận hành.
- Người mua xem trạng thái đơn trên CukCuk Order.
- **Cảnh báo realtime:** gửi ngay khi hệ thống phát hiện nguyên vật liệu chạm ngưỡng sắp hết hoặc đã hết.
- **Mỗi hộp chứa chỉ chứa 1 lô nguyên vật liệu, tức 1 hạn sử dụng.**
- **Tiếp nguyên vật liệu:** bắt buộc xả hết lô cũ trước khi tiếp lô mới vào hộp, để mỗi hộp luôn chỉ có 1 hạn sử dụng (phương án a).

## QĐ-004 (2026-12-24) — Thông tin máy LE308G-V và trả lời Q1–Q5 vòng 3 (chủ dự án)
### Máy LE308G-V
- Ứng dụng order chạy trên **Android 7.1**, màn hình **32 inch cảm ứng** gắn trên máy.
- Kết nối mạng: 3G/4G, Wi-Fi, Ethernet.
- Nguyên liệu: **1 hộp cà phê hạt + 5 khay bột**. Sức chứa: **150 ly 12oz, 100 nắp, nước 3 bình × 19 lít**.
- Máy kết nối được bộ điều khiển pha chế, bộ điều khiển máy làm đá, hệ thống thanh toán **MDB**, qua các kết nối riêng, để lấy tình trạng.
- **Danh tính thiết bị:** mã định danh/serial number; model; phiên bản phần mềm; trạng thái kết nối internet; thời điểm kết nối gần nhất; loại kết nối mạng; cường độ tín hiệu; chu kỳ gửi heartbeat.
- **Dữ liệu giao dịch:** mã đơn; mã và tên đồ uống; thời điểm giao dịch; tổng số ly đã bán; tổng tiền; giao dịch thanh toán không tiền mặt; trạng thái thành công/thất bại; chi tiết lựa chọn đường, đá; mã giao dịch ngân hàng; thông tin hoàn tiền.
- **Trạng thái kỹ thuật:** nhiệt độ nước hiện tại; nhiệt độ nước tối thiểu/tối đa; lượng nước còn lại; còn/hết ly; mã lỗi; hành động đang thực hiện; kết quả thực hiện; trạng thái giao tiếp với bộ điều khiển; thời điểm cập nhật dữ liệu.
- **Phương thức xác định tồn:** (1) tồn đo trực tiếp bằng cảm biến (số lượng/khối lượng thực tế); (2) tồn tính toán = tồn ban đầu + tiếp hàng − tiêu hao; (3) cảnh báo hết/thiếu: chỉ phản ánh một ngưỡng trạng thái.
- **Lỗi kỹ thuật:** nguồn điện (mất điện); Flow Meter (lỗi lưu lượng kế); Water Supply (thiếu nước); Water Pump (bơm chạy quá thời gian); Grinder (lỗi động cơ xay); Temperature Sensor (lỗi cảm biến nhiệt); NTC (lỗi hệ thống đo nhiệt); Brewer (lỗi/quá thời gian động cơ pha); Communication (lỗi giao tiếp serial).
### Trả lời câu hỏi
- **Tiền mặt:** máy nhận tiền mặt, **không trả tiền thừa**.
- **Hóa đơn điện tử:** lập **cho từng đơn**; thời điểm lập do **kế toán thiết lập** (cấu hình được).
- **Cảnh báo sắp hết hạn NVL:** mặc định **trước 3 ngày**, quản lý tự thiết lập được.
- **AMIS Kế toán:** nhận **toàn bộ giao dịch phát sinh theo thời gian, kèm trạng thái**.
- **Lomas/CRM:** nhận **thông tin khách hàng hoặc voucher được áp dụng**.

## QĐ-005 (2026-12-24) — Bán khi mất internet (chủ dự án)
Mất internet thì máy **vẫn bán được, thu tiền mặt**. (Thay đề xuất "mất internet thì ngừng bán" ở spec vòng 3.)
- Bán ngoại tuyến **không giới hạn** thời gian hay số đơn; app Order lưu đầy đủ đơn hàng trên máy và đồng bộ lên server khi có mạng.

## QĐ-006 (2026-12-24) — Trả lời Q1–Q5 vòng 4 (chủ dự án)
- **Voucher:** tạo và quản lý ở **Lomas**; giảm theo **số tiền hoặc tỷ lệ %**.
- **Tùy chọn đường, đá:** có trong bản đầu tiên (P0); **không thay đổi giá**.
- **Xác định tồn:** ly, nắp, cà phê hạt, bột: **tính toán theo đơn vị tính**, cảnh báo khi đến **ngưỡng do người dùng thiết lập**. Nước: **đo bằng cảm biến**.
- **Khách hủy hoặc đưa thiếu tiền:** máy **không trả lại tiền**; số tiền này **ghi vào mục khác**.
- **Đơn bán lúc mất mạng:** **ghi nhận đơn tại thời điểm có mạng (đồng bộ lên cloud)**; **ngày hóa đơn = ngày đồng bộ** về cloud.
- **Giới hạn số máy và thu phí thuê bao:** chưa cần.
- **Báo cáo doanh số của đơn ngoại tuyến:** tính theo **ngày đồng bộ** (khớp hóa đơn và kế toán); đơn vẫn lưu thời điểm giao dịch gốc để tra cứu.
- **Khách đưa thừa tiền:** máy không trả tiền thừa; tiền thừa **ghi vào mục khác** (như hủy/đưa thiếu).

## QĐ-007 (2026-12-24) — Trả lời Q1–Q5 vòng 5 (chủ dự án)
- **Ngừng bán:** mỗi lỗi có **mức độ nghiêm trọng theo định nghĩa lỗi**; máy ngừng bán khi gặp lỗi thuộc mức nghiêm trọng.
- **Realtime:** ngay tức khắc, **tối đa 3 giây**.
- **Nhân viên vận hành:** thay bình nước, tiếp liệu, vệ sinh, bảo trì máy.
- **Hóa đơn:** lập theo **số tiền thực thu** (sau khi trừ voucher; không bao gồm phần voucher).
- **AMIS Kế toán:** nhận **danh sách đơn bán kèm trạng thái**.

## QĐ-008 (2026-12-24) — G1 đã duyệt
Chủ dự án **duyệt docs/spec.md bản nháp 6** (68 story, 38 P0). Q1–Q3 ở mục 12 (mã lỗi & mức mặc định LE308G-V; xác nhận kế toán về hóa đơn; máy báo sự kiện ngay hay theo chu kỳ) **tạm theo giả định hiện tại**, thiết kế phải cho phép điều chỉnh bằng cấu hình; cập nhật khi có tài liệu máy và ý kiến kế toán.

## QĐ-009 (2026-12-24) — Làm trước, tích hợp thật sau (chủ dự án)
Hiện **chưa có tài liệu** máy LE308G-V và API đối tác (JetPay, Momo, MISA Hóa đơn, AMIS Kế toán, Lomas). Thiết kế và xử lý luồng trước theo giả định hợp lý, dùng **adapter + bộ mô phỏng (mock)**; **tích hợp thật làm sau** khi có tài liệu.

## QĐ-010 (2026-12-24) — Push không cần duyệt khi V-003 xong
Remote: github.com/vqhung38/cukcuk-robot-vending-pl (public), làm việc trên nhánh **my-office**; không động vào main/work. Khi V-003 (Vy, docs/ui.md) xong: Minh tự commit và push lên origin/my-office, không cần chủ dự án duyệt. Vẫn không commit bí mật (.env...) và không push nhánh khác.
