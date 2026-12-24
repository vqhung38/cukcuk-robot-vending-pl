# Đặc tả sản phẩm MVP: Nền tảng MISA CukCuk Vending

Mã việc: V-001. Trạng thái: bản nháp 6 (theo QĐ-001 đến QĐ-007), **chủ dự án chưa duyệt G1**; bản này nhằm để duyệt. Ngày: 2026-12-24.

Quy ước: mục có nhãn **[Giả định]** là điều PM tự đặt vì chưa có nguồn trong repo; xem mục 11 và 12. Nguồn sự thật: `team/quyet-dinh.md` (QĐ-001 đến QĐ-007; QĐ-007 trả lời Q1 đến Q5 của vòng 5). Spec chỉ ghi ràng buộc ở mức nghiệp vụ, không quyết công nghệ hay kiến trúc.

**Thay đổi so với bản nháp 5 (QĐ-007):** máy chỉ ngừng bán khi gặp lỗi mức nghiêm trọng theo danh mục định nghĩa lỗi (thêm QL-39); cảnh báo realtime tối đa 3 giây (thay 60 giây); Operator thay bình nước, tiếp liệu, vệ sinh, bảo trì đã chốt; hóa đơn lập theo số tiền thực thu sau voucher; AMIS nhận danh sách đơn bán kèm trạng thái. Chỉ còn 3 câu hỏi chặn thiết kế. Mã story giữ nguyên (QL-30, QL-31 bỏ khỏi P1; QL-39 thêm ở P0).

## 1. Vấn đề và người dùng mục tiêu

### 1.1 Vấn đề
Doanh nghiệp vận hành nhiều máy pha đồ uống tự động đặt rải rác nhiều điểm phải theo dõi thủ công: máy còn nguyên vật liệu, ly, nắp, nước gì, hết khi nào, nguyên vật liệu nào sắp hết hạn, máy có lỗi không, bán được bao nhiêu, lãi hay lỗ. Hệ quả: máy hết nguyên vật liệu hoặc hỏng mà không ai biết nên mất doanh thu; dùng nguyên vật liệu hết hạn; nhân viên vận hành đi tiếp hàng, vệ sinh, bảo dưỡng không có việc rõ ràng; tiền thu từ nhiều kênh (chuyển khoản, ví, tiền mặt) khó đối soát; hóa đơn và sổ kế toán phải làm lại bằng tay.

### 1.2 Khách hàng đầu tiên
**Skyline VMAC** (QĐ-002.6), dùng máy **Skyline VMAC LE308G-V**. Số máy, số điểm bán chưa biết (Q7).

### 1.3 Sản phẩm: ba ứng dụng trên một nền tảng
Nền tảng SaaS đa khách hàng (multi-tenant): mỗi doanh nghiệp là một khách hàng, dữ liệu tách biệt hoàn toàn. Gồm 3 ứng dụng (QĐ-001):

| Ứng dụng | Tiền tố story | Người dùng | Mục đích |
|---|---|---|---|
| CukCuk Quản lý | QL- | Chủ doanh nghiệp, quản lý, kế toán | Thiết lập điểm bán, máy, thực đơn, thanh toán; giám sát mạng lưới; doanh số, đối soát, hóa đơn, đồng bộ AMIS/MISA/Lomas |
| CukCuk Order | OD- | Người mua tại máy (ẩn danh), **chạy trên màn hình cảm ứng 32 inch gắn trên máy** (QĐ-004) | Chọn đồ uống, thanh toán, theo dõi tình trạng đơn, nhận đồ uống |
| CukCuk Vận hành | VH- | Nhân viên vận hành | Theo dõi máy, tiếp nguyên vật liệu/ly/nắp/nước, vệ sinh, bảo dưỡng, thu tiền mặt, nhận mọi cảnh báo máy |

### 1.4 Loại máy trong MVP
- **Chỉ một loại máy: Skyline VMAC LE308G-V**, máy pha đồ uống theo công thức dùng nguyên vật liệu và cốc (QĐ-003, QĐ-004).
- **Ra ngoài MVP (P2):** robot pha đồ uống và máy bán hàng đóng gói xếp khay (QL-38, OD-18). Hệ thống giữ khái niệm "mẫu máy" để sau thêm loại mới; MVP chỉ có một giá trị.

### 1.5 Vai trò người dùng
| Vai trò | Ứng dụng | Mô tả | Nhu cầu chính |
|---|---|---|---|
| Quản trị doanh nghiệp (Admin) | Quản lý | Chủ hoặc người được ủy quyền | Cấu hình tất cả, thanh toán, kết nối MISA/AMIS/Lomas, mời người dùng, xem toàn bộ số liệu tài chính |
| Quản lý (Manager) | Quản lý | Phụ trách vận hành một nhóm điểm/máy | Giám sát máy, tồn kho, giao việc, xem doanh số, xử lý đơn lỗi |
| Kế toán (Accountant) **[Giả định]** | Quản lý | Người được Admin gán quyền | Cấu hình thời điểm lập hóa đơn, xem hóa đơn, đối soát, đồng bộ, doanh số và hao hụt |
| Nhân viên vận hành (Operator) | Vận hành | Đi tiếp nguyên vật liệu/ly/nắp/nước, vệ sinh, bảo dưỡng, thu tiền mặt | Xem việc được giao, xác nhận hoàn thành, nhận cảnh báo |
| Người mua tại máy (Buyer) | Order | **Người dùng ẩn danh**, không có tài khoản | Mua đồ uống nhanh trên màn hình máy |
| Quản trị nền tảng (nội bộ) | Ngoài giao diện khách | Nhân sự nhà cung cấp dịch vụ | Hỗ trợ khách hàng, khóa/mở doanh nghiệp |

QĐ-004 nói hóa đơn do "kế toán thiết lập"; vai trò Kế toán là giả định của PM (nếu bác bỏ thì Admin làm việc này).

## 2. Mô hình thu phí và các gói
QĐ-002.3 và QĐ-006: **giá gói, giới hạn số máy và thu phí thuê bao chưa cần**. MVP chưa áp dụng giới hạn theo gói và chưa thu phí thuê bao trong hệ thống; hạng mục này nằm ngoài phạm vi MVP (mục 7).

## 3. Mô hình nghiệp vụ (mức khái niệm, không phải thiết kế dữ liệu)

### 3.1 Khái niệm
| Khái niệm | Mô tả |
|---|---|
| Doanh nghiệp | Khách hàng thuê bao; có 1 hồ sơ pháp nhân cơ bản (tên, mã số thuế) trong MVP; nhiều pháp nhân là P1 |
| Điểm bán | 1..n điểm mỗi doanh nghiệp; chứa 1..n máy |
| Máy | Thuộc một điểm; nhận diện bằng **mã định danh/serial number**; có model, phiên bản phần mềm; mẫu máy MVP: LE308G-V |
| Màn hình Order | Màn hình cảm ứng 32 inch gắn trên máy, chạy CukCuk Order (QĐ-004); mỗi máy một màn hình, không phải thiết bị rời |
| Vị trí chứa (hộp chứa) | Chỗ trên máy chứa một nguyên vật liệu hoặc vật tư: hộp cà phê hạt, các khay bột, ly, nắp, nước; **mỗi vị trí chứa nguyên vật liệu có hạn chỉ chứa một lô, tức một hạn sử dụng** (QĐ-003) |
| Nguyên vật liệu | Cà phê hạt, bột, nước và vật tư tiêu hao: **ly 12oz, nắp**; có đơn vị tính, giá vốn, ngưỡng sắp hết, phương thức xác định tồn (mục 3.2D), cờ theo dõi hạn sử dụng, số ngày cảnh báo trước hết hạn |
| Lô nguyên vật liệu | Phần nguyên vật liệu trong một vị trí chứa, có một hạn sử dụng và mã lô tùy chọn; Operator ghi khi tiếp, phải xả hết lô cũ trước khi tiếp lô mới |
| Hao hụt (xả bỏ) | Lượng nguyên vật liệu Operator xả khỏi vị trí chứa khi thay lô hoặc bỏ do hết hạn/hỏng; ghi số lượng, lý do, giá trị theo giá vốn |
| Công thức đồ uống | Đồ uống bán = nguyên vật liệu và định lượng, kèm ly và nắp; có giá bán (đã gồm thuế), thuế suất, nhóm tùy chọn đường/đá |
| Tùy chọn đường/đá | Nhóm lựa chọn gắn với đồ uống; số mức và tên mức do doanh nghiệp đặt **[Giả định]**, một mức mặc định; **không đổi giá** (QĐ-006); lựa chọn được ghi vào giao dịch (QĐ-004) |
| Thực đơn máy | Danh sách đồ uống bán của một máy |
| Phương thức thanh toán | Danh mục có thể mở rộng: MVP gồm Chuyển khoản qua JetPay, Momo, Tiền mặt (MDB); thêm phương thức sau không đổi cấu trúc đơn, báo cáo, đối soát |
| Voucher | Mã giảm giá do **Lomas tạo và quản lý** (QĐ-006); Buyer nhập mã, hệ thống hỏi Lomas để xác thực; giảm theo số tiền hoặc theo %; mỗi lần dùng được ghi theo đơn |
| Đơn hàng | Do Buyer tạo trên màn hình máy: 1..n dòng (đồ uống kèm lựa chọn đường/đá), voucher (nếu có), tổng tiền, phương thức thanh toán, trạng thái, trạng thái hóa đơn; **ghi thời điểm giao dịch gốc** |
| Trạng thái đơn | Chờ thanh toán, Đã thanh toán, Đang chuẩn bị, Sẵn sàng nhận, Đã nhận; ngoại lệ: Thất bại/Hết hạn, Cần xử lý, Đã xử lý |
| Giao dịch thanh toán | Bản ghi tiền vào của một đơn: máy, số tiền, phương thức, mã giao dịch ngân hàng (nếu có), thông tin hoàn tiền (nếu có), thời điểm |
| Mục khác (thu nhập khác) | Khoản tiền mặt máy đã nhận nhưng không thành doanh số đơn: tiền khách đưa thiếu hoặc hủy mà máy không trả lại (QĐ-006), và tiền khách đưa dư (QĐ-006); ghi riêng theo lý do, đối soát được |
| Đơn ngoại tuyến | Đơn tiền mặt tạo khi máy mất internet, lưu trên máy; **được ghi nhận vào hệ thống (doanh thu, hóa đơn, AMIS) tại thời điểm đồng bộ lên cloud**; thời điểm giao dịch gốc vẫn lưu để tra cứu và đối soát (QĐ-005, QĐ-006) |
| Hóa đơn điện tử | Lập cho **từng đơn** qua MISA Hóa đơn, thời điểm lập theo cấu hình của kế toán; trạng thái: Chưa lập, Chờ lập, Đã lập, Lỗi, Cần điều chỉnh |
| Bản ghi đồng bộ | Một lần gửi dữ liệu sang AMIS Kế toán, MISA Hóa đơn hoặc Lomas/CRM; trạng thái: Chờ, Đã đồng bộ, Lỗi |
| Lần thu tiền mặt | Operator mở máy lấy tiền mặt, ghi số dự kiến và số thực đếm |
| Cảnh báo | Sự kiện cần người xử lý, gửi realtime (mục 3.2F) |
| Phiếu tiếp | Việc tiếp nguyên vật liệu, ly, nắp hoặc thay bình nước cho một máy, giao cho Operator; mỗi lần tiếp nguyên vật liệu có hạn ghi hạn sử dụng |
| Tác vụ vệ sinh/bảo dưỡng | Việc vệ sinh hoặc bảo dưỡng một máy, giao cho Operator |

### 3.2 Máy LE308G-V
**A. Thông tin máy (QĐ-004, nguồn: chủ dự án; không có tài liệu kỹ thuật trong repo):**
- Ứng dụng order chạy trên **Android 7.1**, màn hình **32 inch cảm ứng** gắn trên máy.
- Kết nối mạng: 3G/4G, Wi-Fi, Ethernet.
- Nguyên liệu: **1 hộp cà phê hạt và 5 khay bột**. Sức chứa: **150 ly 12oz, 100 nắp, nước 3 bình × 19 lít**. Sức chứa hộp cà phê hạt và các khay bột: chưa biết, người dùng nhập khi cấu hình.
- Máy kết nối được bộ điều khiển pha chế, bộ điều khiển máy làm đá và hệ thống thanh toán **MDB** qua các kết nối riêng để lấy tình trạng.
- Máy nhận tiền mặt, **không trả tiền thừa** (QĐ-004).
- Ràng buộc nghiệp vụ cho CukCuk Order: phải dùng được trên cấu hình máy nêu trên (Android 7.1, màn hình 32 inch cảm ứng, mọi loại kết nối mạng trên); cách thực hiện do bước thiết kế quyết định.

**B. Dữ liệu máy cung cấp (QĐ-004):**
- *Danh tính thiết bị:* mã định danh/serial number; model; phiên bản phần mềm; trạng thái kết nối internet; thời điểm kết nối gần nhất; loại kết nối mạng; cường độ tín hiệu; chu kỳ gửi heartbeat.
- *Dữ liệu giao dịch:* mã đơn; mã và tên đồ uống; thời điểm giao dịch; tổng số ly đã bán; tổng tiền; giao dịch thanh toán không tiền mặt; trạng thái thành công/thất bại; chi tiết lựa chọn đường, đá; mã giao dịch ngân hàng; thông tin hoàn tiền.
- *Trạng thái kỹ thuật:* nhiệt độ nước hiện tại; nhiệt độ nước tối thiểu/tối đa; lượng nước còn lại; còn/hết ly; mã lỗi; hành động đang thực hiện; kết quả thực hiện; trạng thái giao tiếp với bộ điều khiển; thời điểm cập nhật dữ liệu.

**C. Trạng thái máy, lỗi và ngừng bán.**
- **Mất kết nối** = không nhận heartbeat quá K chu kỳ (mặc định **[Giả định]** K = 3, chỉnh được). Máy mất điện cũng biểu hiện bằng mất heartbeat, nên hệ thống **không phân biệt được** mất điện và mất mạng nếu máy không báo riêng.
- **Mất kết nối không có nghĩa là ngừng bán** (QĐ-005): máy mất internet vẫn bán tiền mặt (OD-10); Quản lý và Vận hành thấy máy "mất kết nối" qua heartbeat.
- **Danh mục định nghĩa lỗi (QĐ-007):** mỗi lỗi có một định nghĩa gồm: mã lỗi; nhóm (một trong 9 nhóm lỗi kỹ thuật của QĐ-004); mô tả; **mức độ nghiêm trọng**; hành vi suy ra từ mức độ. **Máy chỉ ngừng bán khi gặp lỗi ở mức nghiêm trọng.**
- Chín nhóm lỗi (QĐ-004): Nguồn điện (mất điện); Flow Meter (lỗi lưu lượng kế); Water Supply (thiếu nước); Water Pump (bơm chạy quá thời gian); Grinder (lỗi động cơ xay); Temperature Sensor (lỗi cảm biến nhiệt); NTC (lỗi hệ thống đo nhiệt); Brewer (lỗi/quá thời gian động cơ pha); Communication (lỗi giao tiếp serial).
- Mức độ và hành vi **[Giả định về tên mức và hành vi]**:

| Mức độ | Hành vi |
|---|---|
| Nghiêm trọng | Ngừng bán toàn máy; tạo cảnh báo |
| Cảnh báo | Vẫn bán; tạo cảnh báo |
| Thông tin | Vẫn bán; chỉ ghi nhận, không tạo cảnh báo |

- Mức độ mặc định của từng mã lỗi chưa biết (cần tài liệu máy, Q1), nên spec không gán mức cho từng nhóm. Mã lỗi chưa có trong danh mục được xử lý như Nghiêm trọng và kèm cảnh báo "mã lỗi chưa định nghĩa" **[Giả định an toàn]**.
- **Ai chỉnh mức độ [đề xuất, Q1]:** quản trị nền tảng đặt danh mục và mức mặc định theo tài liệu nhà sản xuất; Admin doanh nghiệp chỉnh mức độ từng mã lỗi cho doanh nghiệp mình (không thêm/xóa mã); mọi thay đổi ghi lịch sử (QL-39).
- Có lỗi nghiêm trọng đang mở thì CukCuk Order chặn bán. Khi hết mọi lỗi nghiêm trọng thì máy **tự mở bán lại** mà không cần thao tác **[Giả định]**; còn lỗi nghiêm trọng nào thì vẫn ngừng bán.
- Nhiệt độ nước hiện tại ngoài khoảng tối thiểu/tối đa được xử lý như một sự kiện lỗi có mức độ cấu hình giống mã lỗi, mặc định Nghiêm trọng **[Giả định]**.
- Trạng thái hiển thị của máy: Trực tuyến, Mất kết nối, Lỗi (kèm mã lỗi, nhóm, mức độ), Ngừng hoạt động (do Admin chuyển); cờ riêng "Ngừng bán" khi có lỗi nghiêm trọng.

**D. Phương thức xác định tồn (QĐ-004, QĐ-006):**
1. **Đo trực tiếp bằng cảm biến:** tồn là số thực tế máy báo.
2. **Tính toán theo đơn vị tính:** tồn = tồn ban đầu + tiếp − tiêu hao (tiêu hao theo công thức của mỗi đồ uống pha thành công); sai lệch tích lũy được chỉnh bằng kiểm đếm của Operator (VH-04).
3. **Chỉ cảnh báo thiếu/hết:** máy chỉ báo một trạng thái ngưỡng. Phương thức này vẫn có trong cấu hình nhưng **MVP không mục nào dùng** (QĐ-006 đưa bột sang tính toán).

Gán phương thức (QĐ-006), cảnh báo khi đến **ngưỡng do người dùng thiết lập**, cấu hình được theo từng mục (QL-04):

| Mục | Phương thức | Nguồn |
|---|---|---|
| Ly 12oz | Tính toán; cờ "còn/hết ly" của máy dùng bổ sung để chốt hết | QĐ-006, QĐ-004 |
| Nắp | Tính toán | QĐ-006 |
| Cà phê hạt | Tính toán | QĐ-006 |
| Bột (5 khay) | Tính toán | QĐ-006 |
| Nước (3 bình × 19 lít) | Đo bằng cảm biến | QĐ-006 |
| Đá | Không quản lý tồn; chỉ dùng lỗi/trạng thái từ bộ điều khiển máy làm đá nếu máy báo **[Giả định, chưa rõ máy làm đá báo gì]** | Giả định |

**Tiếp nước (QĐ-007):** Operator thay bình nước, ghi qua phiếu tiếp hoặc ghi nhận trực tiếp (VH-04); các việc tiếp liệu, vệ sinh, bảo trì máy đều do Operator thực hiện.

**E. Hạn sử dụng và xả lô (QĐ-003, đã chốt):**
- Mỗi vị trí chứa chỉ một lô, một hạn. Khi tiếp lô mới vào vị trí còn lô cũ, **bắt buộc xả hết lô cũ trước**; ứng dụng không cho tiếp nếu chưa xác nhận xả; lượng xả ghi nhận là hao hụt (VH-07).
- Cảnh báo sắp hết hạn: mặc định **trước 3 ngày, Manager/Admin chỉnh được** (QĐ-004). Không order đồ uống dùng nguyên vật liệu hết hạn (OD-02).
- **[Giả định, Q4]:** hết hạn khi qua hết ngày hạn theo múi giờ doanh nghiệp; quy tắc xả và theo dõi hạn chỉ áp dụng cho cà phê hạt và bột; ly, nắp, nước không theo dõi hạn; mọi lần tiếp vào vị trí còn tồn là lô mới (kể cả cùng hạn); thiếu hạn thì cảnh báo, không chặn bán; đồ uống không bán được hiện "tạm hết" cho Buyer.

**F. Cảnh báo realtime (QĐ-003, QĐ-007):** ngay tức khắc, **tối đa 3 giây** kể từ lúc nền tảng nhận sự kiện đến lúc cảnh báo hiển thị ở CukCuk Quản lý/Vận hành đang mở; không gom theo lịch. **Rủi ro:** 3 giây chỉ đạt được nếu máy báo sự kiện ngay khi xảy ra; chu kỳ heartbeat không quyết định độ trễ cảnh báo (heartbeat chỉ dùng phát hiện mất kết nối), và nếu máy chỉ báo sự kiện theo chu kỳ thì độ trễ tính từ lúc xảy ra có thể lớn hơn 3 giây (Q3). Cảnh báo phát sinh trong lúc máy mất internet được gửi khi có mạng lại, mang thời điểm phát sinh gốc (QĐ-005). **Đẩy thông báo ngoài ứng dụng giữ ở P1** (VH-08): yêu cầu realtime đã được đáp ứng trong ứng dụng đang mở, kênh ngoài ứng dụng chưa có yêu cầu; nếu Operator cần nhận khi không mở ứng dụng thì nâng lên P0 (Q14).

### 3.3 Quy tắc nghiệp vụ chung
- **Tiêu hao:** sau mỗi đồ uống pha thành công (máy báo), trừ 1 ly, 1 nắp **[Giả định mặc định 1 ly + 1 nắp mỗi đồ uống]** và nguyên vật liệu theo định lượng công thức. Pha lỗi giữa chừng: theo số liệu máy báo, không báo thì ghi "chưa rõ". Giá vốn bán ra = tổng định lượng nhân giá vốn đơn vị, gồm ly và nắp.
- **Hao hụt:** lượng xả (VH-07) là **chi phí hao hụt** = số lượng nhân giá vốn đơn vị; không tính vào giá vốn bán ra và lãi gộp.
- **Bán được:** đồ uống chỉ order được khi máy không ngừng bán (không có lỗi nghiêm trọng đang mở), mọi nguyên vật liệu/ly/nắp trong công thức còn đủ định lượng và chưa hết hạn; ngược lại "tạm hết" hoặc "tạm ngừng phục vụ". Quyết định này dựa trên dữ liệu đang có trên máy, kể cả khi mất internet (QĐ-005).
- **Tiền mặt (máy không trả tiền thừa, không trả lại tiền khi hủy hoặc đưa thiếu):**
  - Trước khi Buyer đưa tiền, màn hình nêu rõ máy không trả tiền thừa và không trả lại số đã bỏ vào nếu hủy hoặc đưa thiếu, kèm số tiền phải trả; Buyer phải xác nhận đã hiểu.
  - Đưa đủ: đơn thanh toán thành công.
  - Đưa dư: đơn thành công, đồ uống vẫn giao, doanh số bằng tổng đơn, phần dư ghi vào "mục khác" (QĐ-006).
  - Đưa thiếu đến hết thời gian chờ, hoặc Buyer hủy sau khi đã bỏ tiền: máy không trả lại (QĐ-006); đơn "Thất bại/Hết hạn", không pha; số tiền đã nhận ghi vào "mục khác" với lý do "thiếu/hủy"; không cần xử lý tay.
  - Đối soát: số dự kiến trong máy = tiền các đơn tiền mặt cộng khoản mục khác; so với số Operator đếm; khoản mục khác hiển thị riêng.
  - Khoản mục khác không vào doanh số đơn và không lập hóa đơn **[Giả định, Q2]**; gửi AMIS dạng "thu khác" **[Giả định]**.
- **Ghi nhận đơn bán lúc mất mạng (QĐ-006):** đơn được ghi nhận vào hệ thống (doanh thu, báo cáo, lập hóa đơn, gửi AMIS/Lomas) tại thời điểm đồng bộ lên cloud; **ngày hóa đơn = ngày đồng bộ**; thời điểm giao dịch gốc luôn lưu và hiển thị để tra cứu, đối soát. Báo cáo doanh số tính theo **ngày đồng bộ** để khớp hóa đơn và AMIS Kế toán (QĐ-006).
- **Mất internet (QĐ-005):** máy vẫn bán bình thường, không giới hạn thời gian hay số đơn; chỉ nhận tiền mặt; JetPay, Momo và voucher không dùng được; đơn lưu trên máy và được ghi nhận khi đồng bộ (OD-10).
- **Hóa đơn điện tử:** lập cho từng đơn đủ điều kiện, thời điểm do kế toán cấu hình (QL-16). Giá bán đã gồm thuế; tách thuế theo thuế suất đồ uống **[Giả định]**. Đơn ngoại tuyến chỉ được lập sau khi đã đồng bộ lên nền tảng; ngày hóa đơn là ngày đồng bộ (QĐ-006).
- **AMIS Kế toán, MISA Hóa đơn, Lomas/CRM là hệ thống ngoài:** bán hàng và thanh toán tại máy **không bị chặn** khi các hệ thống này lỗi; dữ liệu xếp hàng chờ và đồng bộ lại, không mất, không trùng.

## 4. User story theo ứng dụng

### 4.1 CukCuk Quản lý (QL-)
**P0**
| Mã | Story |
|---|---|
| QL-01 | Là chủ doanh nghiệp, tôi muốn đăng ký doanh nghiệp (kèm hồ sơ pháp nhân cơ bản) và đăng nhập để bắt đầu dùng. |
| QL-02 | Là Admin, tôi muốn mời người dùng, gán vai trò (Manager, Operator, Kế toán) và gán Operator phụ trách điểm bán/máy để mỗi người làm đúng việc của mình. |
| QL-03 | Là Admin, tôi muốn thiết lập 1..n điểm bán và đăng ký máy bằng serial number (model LE308G-V; thêm, sửa, ngừng hoạt động) để có danh sách tài sản chính xác. |
| QL-04 | Là Admin/Manager, tôi muốn quản lý danh mục nguyên vật liệu, ly, nắp (đơn vị tính, giá vốn, ngưỡng cảnh báo do tôi thiết lập, theo dõi hạn, số ngày cảnh báo hết hạn) để tính giá vốn, tồn và cảnh báo. |
| QL-05 | Là Admin/Manager, tôi muốn cấu hình vị trí chứa của máy (hộp cà phê hạt, 5 khay bột, ly, nắp, nước; sức chứa, tồn ban đầu, hạn) để hệ thống biết máy đang có gì. |
| QL-06 | Là Admin/Manager, tôi muốn lập thực đơn đồ uống cho máy (công thức nguyên vật liệu, ly, nắp, giá bán, thuế suất, tùy chọn đường/đá) để máy pha đúng đồ uống Buyer chọn. |
| QL-07 | Là Manager, tôi muốn xem tồn nguyên vật liệu, ly, nắp, nước theo máy và vị trí chứa (ly, nắp, cà phê hạt, bột tính toán theo đơn vị tính; nước đo bằng cảm biến), kèm hạn sử dụng, để biết tình trạng máy. |
| QL-08 | Là Admin/Manager, tôi muốn giám sát từng máy và cả mạng lưới (danh tính thiết bị, trạng thái kỹ thuật, kết nối, lỗi và mức độ, ngừng bán, cảnh báo đang mở) để xử lý sớm. |
| QL-09 | Là Manager, tôi muốn tạo phiếu tiếp nguyên vật liệu, ly, nắp, nước giao cho Operator để máy không hết. |
| QL-10 | Là Manager, tôi muốn giao tác vụ vệ sinh/bảo dưỡng cho Operator và theo dõi kết quả để máy luôn sạch và hoạt động tốt. |
| QL-11 | Là Admin/Kế toán, tôi muốn xem doanh số và lãi gộp từ tổng quan xuống từng điểm và máy, tách theo phương thức thanh toán và giảm giá voucher, để đánh giá hiệu quả. |
| QL-12 | Là chủ doanh nghiệp, tôi muốn dữ liệu của tôi không bị doanh nghiệp khác nhìn thấy. |
| QL-13 | Là Admin, tôi muốn bật/tắt từng phương thức thanh toán (JetPay, Momo, tiền mặt) cho từng máy và khai báo thông tin kết nối đối tác để Buyer thanh toán được. |
| QL-14 | Là Admin/Manager/Kế toán, tôi muốn đối soát cơ bản: so giao dịch trong hệ thống với báo cáo JetPay/Momo và với tiền mặt Operator thu thực tế (kể cả khoản mục khác), thấy các khoản lệch. |
| QL-15 | Là Manager, tôi muốn xử lý các đơn "Cần xử lý" và xem các khoản "mục khác" (tiền dư, tiền thiếu/hủy máy không trả lại) để tiền và doanh số luôn rõ ràng. |
| QL-16 | Là Kế toán, tôi muốn hóa đơn điện tử được lập cho từng đơn qua MISA Hóa đơn vào thời điểm tôi cấu hình, và tra cứu được trạng thái, để tuân thủ hóa đơn ngay từ đầu. |
| QL-17 | Là Kế toán, tôi muốn mọi giao dịch phát sinh (kể cả thất bại, hoàn tiền) được đồng bộ từng giao dịch sang AMIS Kế toán theo thời gian kèm trạng thái để hạch toán mà không nhập lại. |
| QL-18 | Là Admin, tôi muốn thông tin khách hàng (nếu có) và voucher đã áp dụng cho đơn được đồng bộ sang Lomas/CRM. |
| QL-19 | Là Admin/Manager, tôi muốn khai báo kết nối với AMIS Kế toán, MISA Hóa đơn, Lomas/CRM, xem trạng thái đồng bộ, xem lỗi và thử lại để không mất dữ liệu khi đồng bộ lỗi. |
| QL-20 | Là Manager/Admin, tôi muốn xem nguyên vật liệu sắp hết hạn, đã hết hạn và báo cáo hao hụt (lượng xả bỏ) theo kỳ, máy, lý do để xử lý kịp và đánh giá thất thoát. |
| QL-39 | Là Admin, tôi muốn xem và chỉnh mức độ nghiêm trọng của từng lỗi trong danh mục định nghĩa lỗi để quyết định lỗi nào làm máy ngừng bán. (Mã bổ sung vòng 6, thuộc P0.) |

**P1**
| Mã | Story |
|---|---|
| QL-21 | Quản lý nhiều pháp nhân và gán điểm bán cho từng pháp nhân. |
| QL-22 | Nhập chi phí khác (thuê mặt bằng, nhân công, điện...) theo điểm bán và xem lợi nhuận ròng, gồm cả chi phí hao hụt từ QL-20. |
| QL-23 | P2P (Procure-to-Pay) phần đầu: nhà cung cấp, đơn mua hàng, nhập kho tổng và chuyển kho ra máy. |
| QL-24 | Báo cáo phân tích bán lẻ chuyên sâu: theo đồ uống, khung giờ, so sánh kỳ, xuất Excel/CSV. |
| QL-25 | Phân quyền theo phạm vi điểm/vùng (Manager chỉ thấy phạm vi được gán). |
| QL-26 | Phân công nhân sự chi tiết: lịch ca, lịch làm việc theo điểm. |
| QL-27 | Hoàn tiền tự động qua đối tác khi đơn lỗi (thay cho ghi nhận thủ công ở QL-15). |
| QL-28 | Đối soát tự động với báo cáo/sao kê của JetPay và Momo (thay cho nhập tệp thủ công ở QL-14). |
| QL-29 | Điều chỉnh, thay thế hoặc hủy hóa đơn đã lập, tự động qua MISA Hóa đơn. |
| QL-32 | Nhật ký thao tác (ai làm gì, khi nào). |

**P2**
| Mã | Story |
|---|---|
| QL-33 | P2P phần sau: thanh toán nhà cung cấp, công nợ phải trả, đối chiếu ba bên. |
| QL-34 | Mở rộng đồng bộ AMIS Kế toán: chi phí, hao hụt, chứng từ mua hàng/P2P, công nợ nhà cung cấp. Hạch toán đầy đủ ở AMIS Kế toán, không xây lại trong CukCuk. |
| QL-35 | Phân tích nâng cao: dự báo bán, đề xuất số lượng tiếp theo tốc độ bán. |
| QL-36 | Khuyến mãi tự động theo máy/điểm (ngoài voucher nhập mã). |
| QL-37 | Đăng nhập chung với tài khoản MISA và API mở. |
| QL-38 | Loại máy sau MVP: robot pha đồ uống và máy bán hàng đóng gói xếp khay. |

Ghi chú: QL-30 (giới hạn gói) và QL-31 (thanh toán thuê bao) đã bỏ khỏi P1 sang ngoài phạm vi MVP (QĐ-006); mã được để trống.

### 4.2 CukCuk Order (OD-)
**P0**
| Mã | Story |
|---|---|
| OD-01 | Là Admin/Manager/Operator phụ trách, tôi muốn kích hoạt CukCuk Order trên máy (gắn đúng một máy theo serial number) để màn hình chỉ bán đồ uống của máy đó. |
| OD-02 | Là người mua, tôi muốn xem thực đơn đồ uống (còn/tạm hết, giá) và chạm chọn vào đơn để mua nhanh không cần tài khoản; đồ uống hết nguyên vật liệu hoặc dùng nguyên vật liệu hết hạn thì không order được. |
| OD-03 | Là người mua, tôi muốn chọn mức đường và đá cho đồ uống để đồ uống đúng ý, không đổi giá (P0 theo QĐ-006). |
| OD-04 | Là người mua, tôi muốn thanh toán bằng chuyển khoản ngân hàng qua JetPay và biết thanh toán đã thành công hay chưa. |
| OD-05 | Là người mua, tôi muốn thanh toán bằng Momo và biết thanh toán đã thành công hay chưa. |
| OD-06 | Là người mua, tôi muốn thanh toán bằng tiền mặt, được cảnh báo rõ trước là máy không trả tiền thừa và không trả lại tiền nếu hủy hoặc đưa thiếu, và biết khi nào máy đã nhận đủ tiền. |
| OD-07 | Là người mua, tôi muốn nhập mã voucher (do Lomas quản lý, giảm theo số tiền hoặc %) để được giảm giá đơn. |
| OD-08 | Là người mua, tôi muốn theo dõi tình trạng đơn và quá trình pha (đã thanh toán, đang pha, sẵn sàng nhận). |
| OD-09 | Là người mua, tôi muốn nhận đồ uống tại máy và được hướng dẫn rõ khi đơn bị lỗi để không mất tiền oan. |
| OD-10 | Là người mua và chủ máy, tôi muốn khi máy mất internet vẫn mua được bằng tiền mặt, và đơn được đồng bộ và ghi nhận đúng khi có mạng lại. |

**P1**
| Mã | Story |
|---|---|
| OD-11 | Hủy đơn/hoàn tiền tự động khi lỗi (gắn với QL-27). |
| OD-12 | Người mua tự nguyện cung cấp thông tin (số điện thoại/tên, đồng ý chia sẻ) hoặc thông tin hóa đơn để gắn đơn và gửi Lomas/CRM (chờ Q5). |
| OD-13 | Thêm phương thức thanh toán mới (thẻ, ví khác...) qua danh mục phương thức. |
| OD-14 | Đa ngôn ngữ trên màn hình. |

**P2**
| Mã | Story |
|---|---|
| OD-15 | Thành viên, tích điểm. |
| OD-16 | Khuyến mãi tự động (gắn với QL-36). |
| OD-17 | Đặt/thanh toán từ điện thoại rồi nhận tại máy. |
| OD-18 | Màn hình cho loại máy khác (gắn với QL-38). |

### 4.3 CukCuk Vận hành (VH-)
**P0**
| Mã | Story |
|---|---|
| VH-01 | Là Operator, tôi muốn đăng nhập và thấy các máy cùng việc (tiếp, vệ sinh, bảo dưỡng) được giao cho tôi. |
| VH-02 | Là Operator, tôi muốn theo dõi trạng thái từng máy tôi phụ trách (kết nối, lỗi, ngừng bán, trạng thái kỹ thuật, tồn và hạn) để biết máy nào cần xử lý. |
| VH-03 | Là Operator, tôi muốn nhận realtime mọi cảnh báo về máy tôi phụ trách (mất kết nối, 9 nhóm lỗi, nhiệt độ, nguyên vật liệu/ly/nắp/nước sắp hết/hết, sắp hết hạn/hết hạn, thiếu hạn, giao dịch cần xử lý) để xử lý kịp; Manager cũng nhận. |
| VH-04 | Là Operator, tôi muốn tiếp nguyên vật liệu, ly, nắp và thay bình nước theo phiếu hoặc ghi nhận trực tiếp, nhập số lượng thực tế và kiểm đếm khi lệch để tồn đúng. |
| VH-05 | Là Operator, tôi muốn xác nhận đã vệ sinh/bảo trì (theo tác vụ được giao hoặc tự ghi nhận) và báo sự cố máy kèm ghi chú. |
| VH-06 | Là Operator, tôi muốn ghi nhận lần thu tiền mặt tại máy (số thực đếm so với số dự kiến, gồm tiền dư) để đối soát tiền mặt. |
| VH-07 | Là Operator, tôi muốn xác nhận đã xả hết lô cũ rồi mới tiếp lô mới và nhập hạn sử dụng, để mỗi vị trí chứa chỉ có một hạn và lượng xả được ghi nhận là hao hụt. |

**P1**
| Mã | Story |
|---|---|
| VH-08 | Đẩy thông báo (điện thoại/email) khi có cảnh báo. |
| VH-09 | Checklist vệ sinh/bảo dưỡng kèm ảnh minh chứng. |
| VH-10 | Lịch vệ sinh/bảo dưỡng định kỳ tự lặp. |
| VH-11 | Operator làm việc khi điện thoại mất mạng, đồng bộ lại sau. |

**P2**
| Mã | Story |
|---|---|
| VH-12 | Tối ưu tuyến đường tiếp. |
| VH-13 | Đề xuất lượng tiếp theo dự báo (gắn với QL-35). |

### 4.4 Tổng số story
| Ứng dụng | P0 | P1 | P2 | Tổng |
|---|---|---|---|---|
| CukCuk Quản lý | 21 | 10 | 6 | 37 |
| CukCuk Order | 10 | 4 | 4 | 18 |
| CukCuk Vận hành | 7 | 4 | 2 | 13 |
| **Cộng** | **38** | **18** | **12** | **68** |

## 5. Các mảng nghiệp vụ lớn: ưu tiên cho MVP

Chủ dự án đồng ý cách chia P0/P1/P2 mảng lớn ở vòng 2 (QĐ-002.5) kèm điều chỉnh: hóa đơn điện tử và tích hợp kế toán lên P0. Cột cuối ghi thay đổi so với bản nháp 3.

| Mảng | P0 (MVP) | P1 / P2 | Thay đổi so với bản nháp 3 |
|---|---|---|---|
| Loại máy | Chỉ LE308G-V (QĐ-003, QĐ-004) | Loại khác: P2 (QL-38, OD-18) | Máy cụ thể thay giả định; màn hình gắn trên máy, bỏ tablet rời |
| Giám sát máy | Danh tính thiết bị, trạng thái kỹ thuật, danh mục định nghĩa lỗi với mức độ (chỉ lỗi nghiêm trọng ngừng bán), mất kết nối qua heartbeat (QL-08, QL-39, VH-02, VH-03) | Đẩy thông báo ngoài ứng dụng: P1 (VH-08) | **Đổi**: ngừng bán theo mức độ lỗi (QĐ-007) |
| Tồn kho | Ly, nắp, cà phê hạt, bột tính toán theo đơn vị tính; nước đo bằng cảm biến; ngưỡng cảnh báo người dùng thiết lập (QL-04, QL-07) | — | **Đổi**: bột chuyển từ chỉ cảnh báo ngưỡng sang tính toán (QĐ-006) |
| Hạn sử dụng, xả lô, hao hụt | Có (QL-20, VH-03, VH-07, OD-02) | Hao hụt vào lợi nhuận ròng: P1 (QL-22); đồng bộ hao hụt sang Kế toán: P2 (QL-34) | Giữ nguyên ý bản 3 |
| Thanh toán và đối soát | JetPay, Momo, tiền mặt không trả tiền thừa và không trả lại khi hủy/đưa thiếu (OD-04..06, QL-13..15, VH-06); khoản thiếu/hủy/dư ghi vào mục khác | Hoàn tiền/đối soát tự động: P1; phương thức mới: P1 | **Đổi**: máy không trả lại tiền thiếu/hủy, ghi mục khác (QĐ-006) |
| Bán khi mất internet | **Tiền mặt ngoại tuyến, ghi nhận và lập hóa đơn tại thời điểm đồng bộ (OD-10)** | Operator làm việc offline: P1 (VH-11) | **Đổi**: ngày hóa đơn = ngày đồng bộ (QĐ-006) |
| Hóa đơn điện tử | Từng đơn, thời điểm lập cấu hình được (QL-16) | Điều chỉnh/hủy tự động: P1 (QL-29) | **Đổi**: thêm cấu hình thời điểm |
| Kế toán | **Đồng bộ từng giao dịch sang AMIS Kế toán (QL-17)** | Mở rộng chi phí/hao hụt/mua hàng: P2 (QL-34) | **Đổi**: từ tổng hợp theo ngày sang từng giao dịch; đổi tên AMIS Kế toán |
| Lomas/CRM, voucher | Đồng bộ khách hàng và voucher (QL-18); voucher tạo ở Lomas, Order nhập mã và hỏi Lomas (OD-07) | Thu thông tin người mua: P1 (OD-12); khuyến mãi tự động: P2 | Đã chốt nguồn voucher |
| Tùy chọn đường/đá | **P0 (OD-03, QL-06)**, không đổi giá (QĐ-006) | — | Đã chốt P0 |
| Pháp nhân | Một hồ sơ cơ bản | Nhiều pháp nhân: P1 | Giữ nguyên |
| P2P | Không | Đầu: P1 (QL-23); sau: P2 (QL-33) | Giữ nguyên |
| Phân công nhân sự | Gán Operator và giao việc | Lịch ca: P1 | Giữ nguyên |
| Doanh số, chi phí, lợi nhuận | Doanh số, lãi gộp (QL-11) | Chi phí khác, lợi nhuận ròng: P1 | Giữ nguyên |
| Gói và giá | Chưa áp dụng giới hạn số máy, chưa thu phí thuê bao | Ngoài phạm vi MVP (QĐ-006) | **Đổi**: QL-30, QL-31 bỏ khỏi P1 |

## 6. Tiêu chí nghiệm thu P0 (Given/When/Then)

### 6.1 CukCuk Quản lý

**QL-01 Đăng ký và đăng nhập**
- Given khách chưa có tài khoản, When điền tên doanh nghiệp, tên pháp nhân, mã số thuế (tùy chọn khi đăng ký), email, mật khẩu hợp lệ và gửi, Then hệ thống tạo doanh nghiệp và tài khoản Admin đầu tiên.
- Given email đã đăng ký, When đăng ký lại bằng email đó, Then bị từ chối với thông báo email đã tồn tại.
- Given tài khoản hợp lệ, When đăng nhập đúng email và mật khẩu, Then vào được trang tổng quan của doanh nghiệp mình.
- Given sai mật khẩu, When gửi, Then bị từ chối và thông báo không tiết lộ email có tồn tại hay không.
- Given người dùng quên mật khẩu, When yêu cầu đặt lại, Then nhận liên kết dùng được một lần và có hạn.

**QL-02 Người dùng, vai trò, phụ trách**
- Given Admin, When mời một email với vai trò Manager, Operator hoặc Kế toán, Then người được mời chấp nhận xong thì tài khoản thuộc đúng doanh nghiệp với đúng vai trò.
- Given Admin, When gán một Operator phụ trách một số điểm/máy, Then Operator đó chỉ thấy và nhận việc của các điểm/máy đó trong CukCuk Vận hành.
- Given Operator, When truy cập quản lý người dùng, giá, báo cáo tài chính, thanh toán, hóa đơn hoặc kết nối (giao diện hoặc gọi trực tiếp), Then bị từ chối.
- Given Kế toán, When truy cập cấu hình hóa đơn, danh sách hóa đơn, đối soát, trạng thái đồng bộ, doanh số, Then được phép; When truy cập quản lý người dùng hoặc thực đơn, Then bị từ chối.
- Given Admin vô hiệu hóa một người dùng, When người đó đăng nhập, Then bị từ chối; thay đổi vai trò có hiệu lực ở thao tác tiếp theo.
- Given doanh nghiệp chỉ còn một Admin, When hạ vai trò hoặc vô hiệu hóa Admin đó, Then bị từ chối.

**QL-03 Điểm bán và máy**
- Given Admin, When tạo điểm bán với tên và địa chỉ, Then điểm xuất hiện trong danh sách; doanh nghiệp tạo được từ 1 đến nhiều điểm.
- Given một điểm bán, When đăng ký máy với serial number, tên và model (trong MVP chỉ có LE308G-V), Then máy gắn với điểm đó và hiển thị serial, model.
- Given serial number đã được đăng ký (ở bất kỳ doanh nghiệp nào), When đăng ký lại, Then bị từ chối.
- Given một máy, When chuyển ngừng hoạt động, Then máy không sinh cảnh báo, không tính vào các trạng thái tổng quan, không nhận đơn mới, lịch sử vẫn xem được.
- Given điểm bán còn máy đang hoạt động, When xóa điểm, Then bị từ chối.

**QL-04 Danh mục nguyên vật liệu, ly, nắp**
- Given Admin/Manager, When tạo mục với tên, loại (cà phê hạt, bột, nước, ly, nắp), đơn vị tính, giá vốn theo đơn vị lớn hơn hoặc bằng 0, phương thức xác định tồn (mặc định tính toán; nước đo bằng cảm biến), ngưỡng cảnh báo sắp hết do người dùng thiết lập (lớn hơn hoặc bằng 0, theo đơn vị tính), cờ theo dõi hạn và số ngày cảnh báo trước hết hạn (mặc định 3), Then lưu thành công.
- Given mục chưa đặt ngưỡng, When lưu, Then dùng mặc định 20% sức chứa vị trí **[Giả định]** và hiển thị rõ giá trị đang dùng.
- Given Admin/Manager đổi ngưỡng cảnh báo hoặc số ngày cảnh báo hết hạn của một mục, When lưu, Then áp dụng cho cảnh báo phát sinh sau đó; Operator không có quyền đổi.
- Given tên trùng, giá âm, ngưỡng âm hoặc không phải số, When lưu, Then bị từ chối và nêu rõ lỗi.
- Given mục đang dùng trong công thức hoặc vị trí chứa, When đổi giá vốn, Then đơn và hao hụt từ lúc đổi dùng giá vốn mới, bản ghi cũ giữ giá đã ghi.
- Given mục đã từng được dùng, When xóa, Then chỉ cho ngừng dùng (ẩn); mục còn trong công thức của đồ uống đang bán thì không cho ngừng dùng.

**QL-05 Vị trí chứa của máy**
- Given máy LE308G-V, When Admin/Manager cấu hình vị trí chứa (hộp cà phê hạt, khay bột 1 đến 5, ly, nắp, nước) với nguyên vật liệu/vật tư và sức chứa tối đa, Then cấu hình lưu thành công và hiển thị trong máy.
- Given sức chứa ly, nắp, nước, When nhập, Then ghi nhận đúng giá trị người dùng nhập (tham chiếu 150 ly, 100 nắp, 3 bình × 19 lít; sức chứa hộp hạt và khay bột do người dùng nhập).
- Given hai vị trí chứa dùng cùng một nguyên vật liệu trong một máy, When lưu, Then bị từ chối **[Giả định một nguyên vật liệu một vị trí]**.
- Given vị trí đổi sang nguyên vật liệu khác, When xác nhận, Then tồn đặt lại theo giá trị nhập, không vượt sức chứa, và nếu có theo dõi hạn thì bắt buộc nhập hạn (một hạn cho cả vị trí).

**QL-06 Thực đơn đồ uống**
- Given máy LE308G-V, When tạo đồ uống với tên, giá bán, thuế suất, công thức gồm ít nhất một nguyên vật liệu với định lượng lớn hơn 0, ly và nắp, Then lưu thành công.
- Given đồ uống thiếu nguyên vật liệu, định lượng bằng 0 hay âm, hoặc thiếu thuế suất, When lưu, Then bị từ chối.
- Given công thức dùng nguyên vật liệu chưa có vị trí chứa trên máy đó, When lưu, Then lưu được nhưng đồ uống đánh dấu "thiếu vị trí chứa" và không order được.
- Given đồ uống, When thêm nhóm tùy chọn Đường hoặc Đá với các mức (số mức và tên mức do doanh nghiệp đặt **[Giả định]**, một mức mặc định, không có giá cộng thêm), Then nhóm lưu thành công và hiển thị ở OD-03; nhóm không có mức mặc định bị từ chối.
- Given đồ uống đang bán, When Admin/Manager đổi trạng thái sang tạm ngừng, Then đồ uống không hiển thị ở CukCuk Order.
- Given đổi giá bán, When lưu, Then đơn từ lúc đổi dùng giá mới, đơn cũ giữ giá đã ghi.
- Given đồ uống được bán, When tính giá vốn, Then giá vốn đơn bằng tổng định lượng nhân giá vốn đơn vị gồm ly và nắp.

**QL-07 Tồn theo phương thức xác định**
- Given ly, nắp, cà phê hạt hoặc bột với tồn đầu T, tiếp A, tiêu hao D, When xem, Then tồn bằng T cộng A trừ D theo đơn vị tính; sau mỗi đồ uống pha thành công tồn giảm theo công thức; chưa pha hoặc lỗi trước khi pha thì không trừ (lỗi giữa chừng trừ theo số liệu máy báo, không báo thì ghi "chưa rõ").
- Given nước (đo bằng cảm biến), When máy báo lượng nước còn lại, Then tồn hiển thị đúng số máy báo kèm thời điểm cập nhật dữ liệu.
- Given máy báo cờ hết ly, When nhận, Then tồn ly hiển thị "hết" bất kể số tính toán.
- Given tồn một mục chạm ngưỡng do người dùng thiết lập, When xem, Then trạng thái "sắp hết"; về 0 thì "hết".
- Given Manager mở tồn một máy, When xem, Then thấy từng vị trí chứa: tên, phương thức xác định tồn, tồn, đơn vị, sức chứa, ngưỡng, hạn của lô trong vị trí (nếu theo dõi), trạng thái (bình thường, sắp hết, hết, sắp hết hạn, hết hạn, thiếu hạn) và thời điểm cập nhật gần nhất.
- Given tồn tính toán lệch thực tế, When Operator kiểm đếm (VH-04), Then tồn được điều chỉnh và ghi lại.
- Given tồn nhập lớn hơn sức chứa hoặc là số âm, When lưu, Then bị từ chối.

**QL-08 Giám sát máy và mạng lưới**
- Given Admin/Manager mở danh sách máy, When xem, Then mỗi máy hiển thị serial number, model, phiên bản phần mềm, loại kết nối mạng, cường độ tín hiệu, trạng thái kết nối internet, thời điểm kết nối gần nhất, chu kỳ heartbeat và trạng thái (Trực tuyến, Mất kết nối, Lỗi, Ngừng hoạt động).
- Given máy không gửi heartbeat quá K chu kỳ (mặc định **[Giả định]** K = 3, chỉnh được), When đến mốc đó, Then máy hiển thị "Mất kết nối" kèm thời điểm kết nối gần nhất; máy không tự bị đánh dấu ngừng bán chỉ vì mất kết nối (QĐ-005).
- Given máy gửi lại heartbeat, When nhận, Then trạng thái trở về "Trực tuyến" và các cảnh báo mất kết nối tự đóng.
- Given máy báo mã lỗi có trong danh mục định nghĩa lỗi, When hệ thống nhận, Then máy hiển thị "Lỗi" kèm mã lỗi, nhóm lỗi (một trong 9 nhóm), mức độ, hành động đang thực hiện, thời điểm.
- Given lỗi mức Nghiêm trọng, When nhận, Then máy hiển thị "Ngừng bán" và CukCuk Order chặn bán (OD-02).
- Given lỗi mức Cảnh báo hoặc Thông tin, When nhận, Then máy không "Ngừng bán" và vẫn bán được.
- Given máy đang ngừng bán vì lỗi nghiêm trọng, When máy báo hết lỗi (và không còn lỗi nghiêm trọng khác), Then "Ngừng bán" tự gỡ và máy bán lại mà không cần thao tác **[Giả định]**; còn lỗi nghiêm trọng khác thì vẫn "Ngừng bán".
- Given mã lỗi chưa có trong danh mục, When nhận, Then xử lý như Nghiêm trọng và tạo cảnh báo "mã lỗi chưa định nghĩa" **[Giả định]**.
- Given mở chi tiết một máy, When xem, Then thấy nhiệt độ nước hiện tại, nhiệt độ tối thiểu/tối đa, lượng nước còn lại, còn/hết ly, hành động đang thực hiện và kết quả, trạng thái giao tiếp với bộ điều khiển, thời điểm cập nhật dữ liệu.
- Given nhiệt độ nước hiện tại ngoài khoảng tối thiểu/tối đa, When hệ thống nhận, Then xử lý như một lỗi có mức độ cấu hình, mặc định Nghiêm trọng: máy hiển thị cảnh báo nhiệt độ và "Ngừng bán" **[Giả định]**.
- Given tổng quan, When mở, Then thấy số máy theo trạng thái, số máy ngừng bán và số cảnh báo đang mở của toàn mạng lưới; chọn một điểm thì chỉ thấy máy và cảnh báo của điểm đó, tổng các điểm bằng toàn mạng lưới.
- Given máy ngừng hoạt động, When xem tổng quan, Then không tính vào các trạng thái trên.

**QL-09 Phiếu tiếp**
- Given Manager, When tạo phiếu cho một máy với danh sách vị trí chứa (nguyên vật liệu, ly, nắp, nước) và số lượng, giao cho Operator phụ trách máy đó, Then phiếu "Đã giao" và hiển thị trong VH-01.
- Given số lượng làm tồn vượt sức chứa, When lưu phiếu, Then bị từ chối nêu mục vi phạm.
- Given phiếu chưa hoàn tất, When Manager hủy, Then phiếu "Đã hủy" và tồn không đổi.
- Given phiếu "Hoàn tất", When cố sửa, Then bị từ chối.
- Given Manager mở phiếu, When xem, Then thấy người thực hiện, số lượng dự kiến và thực tế, thời điểm hoàn tất.

**QL-10 Giao tác vụ vệ sinh/bảo dưỡng**
- Given Manager, When tạo tác vụ (loại, máy, hạn xử lý, mô tả) giao cho Operator phụ trách máy đó, Then tác vụ "Đã giao" và Operator thấy trong VH-01.
- Given Operator xác nhận xong (VH-05), When Manager xem, Then tác vụ "Hoàn tất" kèm người thực hiện, thời điểm, ghi chú.
- Given tác vụ quá hạn chưa hoàn tất, When xem danh sách, Then tác vụ được đánh dấu "Quá hạn".
- Given giao cho Operator không phụ trách máy đó, When lưu, Then bị từ chối.

**QL-11 Doanh số và lãi gộp**
- Given các đơn đã nhận tiền và giao thành công trong kỳ, When Admin/Kế toán chọn khoảng ngày, Then doanh số bằng tổng số tiền các đơn đó (sau giảm voucher, không gồm tiền dư) và số đơn khớp.
- Given báo cáo, When nhóm theo điểm, máy hoặc phương thức thanh toán, Then tổng các nhóm bằng tổng doanh nghiệp.
- Given đơn có voucher, When xem, Then giảm giá voucher hiển thị riêng và doanh số tính theo số tiền sau giảm.
- Given đơn có giá vốn, When xem, Then lãi gộp bằng doanh số trừ tổng giá vốn; mục thiếu giá vốn được đánh dấu rõ; chi phí hao hụt (QL-20) hiển thị riêng, không làm đổi lãi gộp.
- Given đơn thất bại, hết hạn, chưa thanh toán, When xem, Then không cộng vào doanh số; đơn "Cần xử lý" hiển thị riêng là "tiền đã thu chờ xử lý".
- Given đơn ngoại tuyến vừa đồng bộ, When xem báo cáo, Then đơn được tính vào **ngày đồng bộ** (QĐ-006), khớp với hóa đơn và AMIS Kế toán, và hiển thị kèm thời điểm giao dịch gốc để tra cứu; doanh số của ngày giao dịch gốc không thay đổi; khoản "mục khác" không nằm trong doanh số.
- Given Operator hoặc Manager (không có quyền tài chính), When mở giá vốn/lãi gộp, Then bị từ chối. **[Giả định]** Manager xem doanh số nhưng không xem giá vốn/lãi gộp.
- Given khoảng ngày không có giao dịch, When xem, Then hiển thị 0 và thông báo không có dữ liệu. Giờ theo múi giờ doanh nghiệp (mặc định **[Giả định]** UTC+7).

**QL-12 Cách ly dữ liệu**
- Given hai doanh nghiệp A và B, When người dùng A đăng nhập, Then mọi danh sách (máy, thực đơn, đơn, giao dịch, voucher đã dùng, hóa đơn, bản ghi đồng bộ, hao hụt, người dùng, phiếu, tác vụ) chỉ chứa dữ liệu của A.
- Given người dùng A biết mã định danh của đối tượng thuộc B, When truy cập trực tiếp, Then bị từ chối như không tồn tại.
- Given dữ liệu từ máy (heartbeat, giao dịch, lỗi, đơn ngoại tuyến), When nhận, Then được gắn đúng doanh nghiệp sở hữu máy theo serial number.
- Given đồng bộ sang AMIS/MISA/Lomas, When gửi dữ liệu, Then chỉ gửi dữ liệu của đúng doanh nghiệp và dùng đúng kết nối của doanh nghiệp đó.
- Phải có kiểm thử tự động cho từng loại dữ liệu chính, gồm dữ liệu từ CukCuk Order, CukCuk Vận hành, máy và bản ghi đồng bộ.

**QL-13 Cấu hình phương thức thanh toán**
- Given Admin, When bật JetPay hoặc Momo cho một máy mà chưa khai báo thông tin kết nối đối tác, Then bị từ chối và nêu thiếu gì.
- Given Admin khai báo thông tin kết nối đối tác, When lưu, Then lưu thành công; thông tin bí mật không hiển thị lại đầy đủ ở bất kỳ màn hình nào.
- Given Admin, When bật/tắt từng phương thức (JetPay, Momo, tiền mặt) cho một máy, Then thay đổi áp dụng cho đơn mới; đơn đang chờ thanh toán giữ phương thức đã chọn.
- Given tất cả phương thức của một máy đều tắt, When Buyer chạm màn hình, Then hiển thị "tạm ngừng phục vụ" và không tạo được đơn.
- Given Manager hoặc Operator, When mở cấu hình thanh toán, Then bị từ chối.
- Given thêm một phương thức mới vào danh mục bằng dữ liệu cấu hình (kiểm thử bằng phương thức giả), When tạo đơn thanh toán bằng nó, Then đơn, giao dịch, báo cáo và đối soát ghi nhận phương thức đó mà không phải đổi cấu trúc.

**QL-14 Đối soát cơ bản**
- Given Admin/Manager/Kế toán chọn khoảng ngày, When mở đối soát, Then thấy số giao dịch và tổng tiền theo từng phương thức theo hệ thống, tổng khớp QL-11 cùng kỳ; khoản "mục khác" hiển thị riêng.
- Given người dùng tải lên báo cáo giao dịch của JetPay hoặc Momo cho cùng kỳ **[Giả định: nhập tệp; định dạng do đối tác cung cấp]**, When đối soát, Then mỗi giao dịch được phân loại: khớp; lệch số tiền; có ở hệ thống mà thiếu ở đối tác; có ở đối tác mà thiếu ở hệ thống; mỗi nhóm có số lượng và tổng tiền.
- Given tiền mặt của một máy, When có lần thu (VH-06), Then đối soát hiển thị số dự kiến (tiền các đơn tiền mặt cộng khoản mục khác), số thực đếm và chênh lệch từng lần thu.
- Given đơn tiền mặt ngoại tuyến chưa đồng bộ, When đối soát kỳ chứa nó, Then hiển thị cảnh báo "còn đơn ngoại tuyến chưa đồng bộ" cho máy tương ứng.
- Given khoản lệch, When người dùng đánh dấu "đã xem xét" kèm ghi chú, Then lưu người xem xét, thời điểm, ghi chú.
- Given tệp đối tác sai định dạng, When tải lên, Then bị từ chối nêu lỗi và dữ liệu đối soát cũ không đổi.
- Given Operator, When mở đối soát, Then bị từ chối.

**QL-15 Xử lý đơn "Cần xử lý" và khoản mục khác**
- Given đơn "Cần xử lý" (lỗi thanh toán hoặc lỗi pha: OD-04, OD-05, OD-09, OD-10), When Admin/Manager mở danh sách, Then thấy mã đơn, máy, số tiền, phương thức, thời điểm và nguyên nhân.
- Given đơn "Cần xử lý", When Manager chọn "Đã hoàn tiền ngoài hệ thống", "Đã giao bù" hoặc "Không hoàn tiền" kèm ghi chú bắt buộc, Then đơn "Đã xử lý" lưu người xử lý, thời điểm, kết quả.
- Given kết quả "Đã hoàn tiền ngoài hệ thống" hoặc "Không hoàn tiền", When xử lý xong, Then đơn không cộng vào doanh số và không lập hóa đơn; số tiền hoàn hiển thị trong đối soát và được đồng bộ sang AMIS Kế toán như một thay đổi trạng thái.
- Given kết quả "Đã giao bù", When xử lý xong, Then đơn tính vào doanh số và đủ điều kiện lập hóa đơn.
- Given khoản "mục khác" (tiền dư; tiền thiếu/hủy máy không trả lại), When Admin/Manager/Kế toán mở danh sách, Then thấy từng khoản (đơn nếu có, máy, số tiền, lý do, thời điểm gốc, thời điểm ghi nhận) và tổng theo kỳ, máy, lý do; không cần xử lý tay.
- Given khoản mục khác, When người dùng đánh dấu "đã xem xét" kèm ghi chú, Then lưu người, thời điểm, ghi chú.
- Given khoản mục khác, When lập hóa đơn hoặc tính doanh số, Then không lập hóa đơn và không cộng vào doanh số đơn **[Giả định, Q2]**.
- Given đơn "Đã xử lý", When cố đổi kết quả, Then bị từ chối.
- Given Operator, When mở chức năng này, Then bị từ chối.

**QL-16 Hóa đơn điện tử qua MISA Hóa đơn**
- Given Kế toán (hoặc Admin), When mở cấu hình hóa đơn, Then chọn được thời điểm lập: (1) ngay khi thanh toán thành công; (2) sau khi giao đồ uống thành công (mặc định đề xuất); (3) cuối ngày tại giờ chốt do kế toán đặt; (4) thủ công, kế toán duyệt từng đơn hoặc lô. Cả bốn lựa chọn vẫn lập hóa đơn **cho từng đơn**.
- Given đổi thời điểm lập, When lưu, Then áp dụng cho đơn phát sinh sau lúc đổi; đơn trước giữ quy tắc đã áp; Manager/Operator không đổi được.
- Given đơn đủ điều kiện theo thời điểm đã chọn, When đến thời điểm, Then hệ thống gửi yêu cầu lập hóa đơn đến MISA Hóa đơn gồm: bên bán (pháp nhân), từng dòng (tên, số lượng, đơn giá, thuế suất), **số tiền thực thu sau khi trừ voucher (không bao gồm phần voucher)** (QĐ-007), phương thức thanh toán, thời điểm giao dịch; khi MISA Hóa đơn trả kết quả, đơn lưu số hóa đơn và trạng thái "Đã lập".
- Given đơn có nhiều thuế suất hoặc có voucher, When lập, Then hóa đơn tách đúng thuế suất, phần giảm voucher phân bổ theo tỷ lệ giữa các dòng **[Giả định, Q2]**, và tổng tiền hóa đơn bằng số tiền thực thu của đơn (không gồm khoản mục khác **[Giả định, Q2]**).
- Given tùy chọn (1) và đơn sau đó chuyển "Cần xử lý" hoặc hoàn tiền, When xảy ra, Then hóa đơn đã lập đánh "Cần điều chỉnh" và Kế toán nhận cảnh báo (điều chỉnh/hủy tự động là P1, QL-29).
- Given đơn ngoại tuyến (OD-10), When đơn được đồng bộ lên cloud, Then đơn mới đủ điều kiện lập hóa đơn và **ngày hóa đơn là ngày đồng bộ** (QĐ-006); tùy chọn (1) lập ngay sau đồng bộ, tùy chọn (3) lập ở kỳ chốt kế tiếp với ngày hóa đơn vẫn là ngày đồng bộ **[Giả định, Q2]**; thời điểm giao dịch gốc lưu trên đơn và tra cứu được.
- Given pháp nhân chưa có mã số thuế hoặc chưa khai báo kết nối MISA Hóa đơn (QL-19), When đơn đến thời điểm lập, Then đơn "Chờ lập" và Kế toán/Admin nhận cảnh báo; khi bổ sung đủ, các đơn chờ tự được gửi.
- Given MISA Hóa đơn lỗi hoặc không phản hồi, When gửi, Then đơn "Lỗi" kèm lý do, tự thử lại theo chính sách (mặc định **[Giả định]** vài lần trong 1 giờ, sau đó chờ xử lý tay) và người dùng có quyền thử lại thủ công được; mỗi đơn tối đa một hóa đơn hiệu lực.
- Given đơn thất bại, hết hạn, chưa thanh toán hoặc "Cần xử lý" chưa giải quyết, When xem, Then không lập hóa đơn.
- Given Admin/Manager/Kế toán mở một đơn, When xem, Then thấy trạng thái hóa đơn (Chưa lập, Chờ lập, Đã lập kèm số, Lỗi, Cần điều chỉnh) và tra cứu được hóa đơn đã lập; lọc danh sách theo trạng thái hóa đơn.
- Given MISA Hóa đơn không khả dụng, When Buyer mua hàng, Then mua và thanh toán vẫn bình thường.

**QL-17 Đồng bộ từng giao dịch sang AMIS Kế toán**
- Dữ liệu và thời điểm: **danh sách đơn bán kèm trạng thái** (QĐ-007), gửi theo thời gian từng đơn/giao dịch phát sinh, không tổng hợp theo ngày. Mỗi bản ghi gồm: mã đơn, máy, điểm bán, thời điểm ghi nhận (đơn ngoại tuyến: thời điểm đồng bộ), thời điểm giao dịch gốc (tham chiếu), phương thức, số tiền, giảm voucher, trạng thái (thành công, thất bại, hết hạn, Cần xử lý, Đã xử lý, hoàn tiền), mã giao dịch ngân hàng, thông tin hoàn tiền, mã hóa đơn (nếu có); khoản mục khác gửi dạng "thu khác" **[Giả định]**. Tài khoản hạch toán thuộc cấu hình phía AMIS Kế toán, CukCuk không quản lý **[Giả định]**. Gửi sớm nhất có thể sau khi giao dịch được ghi nhận lên nền tảng.
- Given một giao dịch phát sinh (thành công hoặc thất bại), When được ghi nhận, Then một bản ghi tương ứng được gửi sang AMIS Kế toán kèm trạng thái.
- Given trạng thái giao dịch đổi sau đó (ví dụ thành công rồi hoàn tiền, hoặc "Cần xử lý" rồi "Đã xử lý"), When đổi, Then trạng thái mới được gửi cho cùng giao dịch, không tạo bản ghi trùng.
- Given gửi nhiều lần hoặc thử lại, When AMIS nhận, Then mỗi giao dịch chỉ có một bản ghi hiện hành; bản ghi cũ gửi muộn không ghi đè trạng thái mới hơn.
- Given gửi thành công, When xem, Then bản ghi có trạng thái đồng bộ "Đã đồng bộ" kèm thời điểm.
- Given AMIS lỗi hoặc không phản hồi, When gửi, Then bản ghi "Lỗi" kèm lý do, dữ liệu giữ nguyên, thử lại được (QL-19) và giữ đúng thứ tự thời gian giao dịch khi gửi lại.
- Given đơn ngoại tuyến vừa đồng bộ, When gửi AMIS, Then bản ghi được ghi nhận tại thời điểm đồng bộ và kèm thời điểm giao dịch gốc làm trường tham chiếu.
- Given doanh nghiệp chưa kết nối AMIS Kế toán, When giao dịch phát sinh, Then bản ghi "Chờ" và Admin được nhắc; khi kết nối xong, các bản ghi tồn đọng được gửi theo thứ tự thời gian.
- Given một kỳ, When so tổng giao dịch thành công trong AMIS với doanh số QL-11 cùng kỳ và phạm vi, Then bằng nhau (gồm cả khoản hoàn tiền hiển thị riêng).

**QL-18 Đồng bộ khách hàng và voucher sang Lomas/CRM**
- Dữ liệu: **thông tin khách hàng (nếu có) và voucher đã áp dụng** (QĐ-004). Voucher do Lomas tạo và quản lý (QĐ-006). Người mua ẩn danh nên thông tin khách chỉ có khi Lomas trả về cùng voucher hoặc người mua tự nguyện (P1, OD-12) **[Giả định, Q5]**.
- Given đơn có voucher đã áp và đã thanh toán thành công, When đơn được ghi nhận, Then Lomas/CRM nhận bản ghi: mã voucher, mã đơn, máy, điểm bán, thời điểm, giá trị giảm, trạng thái đơn.
- Given đơn đã gửi voucher sau đó thất bại hoặc hoàn tiền, When trạng thái đổi, Then Lomas/CRM nhận cập nhật để voucher không bị tính đã dùng sai **[Giả định]**.
- Given đơn gắn thông tin khách hàng, When đồng bộ, Then Lomas/CRM nhận thông tin khách khả dụng kèm mã đơn; khách đã có trên Lomas thì cập nhật, không tạo trùng.
- Given đơn không có voucher và không có thông tin khách, When đồng bộ, Then không gửi gì cho Lomas.
- Given đơn ngoại tuyến vừa đồng bộ, When gửi Lomas, Then bản ghi được ghi nhận tại thời điểm đồng bộ và kèm thời điểm giao dịch gốc.
- Given Lomas/CRM lỗi hoặc không phản hồi, When gửi, Then bán hàng và các chức năng khác vẫn bình thường; bản ghi "Lỗi", giữ dữ liệu, thử lại được (QL-19), không gửi trùng.

**QL-19 Kết nối và theo dõi đồng bộ**
- Given Admin, When khai báo hoặc ngắt kết nối với AMIS Kế toán, MISA Hóa đơn, Lomas/CRM (Lomas cũng là nguồn xác thực voucher), Then lưu thành công; thông tin bí mật không hiển thị lại đầy đủ; Manager/Kế toán chỉ xem trạng thái, Operator bị từ chối.
- Given Admin/Manager/Kế toán mở trang trạng thái đồng bộ, When xem, Then với từng nền tảng thấy: tình trạng kết nối, số bản ghi chờ, số bản ghi lỗi, thời điểm đồng bộ thành công gần nhất.
- Given có bản ghi lỗi, When mở danh sách lỗi, Then thấy đối tượng (đơn, giao dịch, khách), lý do, số lần thử, thời điểm thử gần nhất; lọc được theo nền tảng.
- Given bản ghi lỗi, When người có quyền thử lại một hoặc tất cả, Then thành công thì "Đã đồng bộ" và không trùng; thất bại thì giữ "Lỗi" và cập nhật lý do.
- Given bản ghi chưa đồng bộ được quá ngưỡng (mặc định **[Giả định]** 1 giờ, chỉnh được), When quá ngưỡng, Then tạo cảnh báo cho Admin/Manager; tự đóng khi hết bản ghi lỗi.
- Given một nền tảng ngoài lỗi, When người dùng dùng chức năng khác hoặc Buyer mua, Then không bị chặn.

**QL-20 Hết hạn và hao hụt**
- Given Manager mở danh sách hạn sử dụng, When xem, Then thấy các vị trí có nguyên vật liệu sắp hết hạn (trong ngưỡng) và đã hết hạn, kèm điểm bán, máy, vị trí, hạn, tồn; lọc được theo điểm, máy, trạng thái và sắp xếp theo hạn gần nhất.
- Given Operator xả lô cũ (VH-07), When Admin/Kế toán mở báo cáo hao hụt theo kỳ, Then thấy từng lần xả (máy, vị trí, nguyên vật liệu, số lượng, lô/hạn cũ, lý do, người, thời điểm), giá trị bằng số lượng nhân giá vốn đơn vị tại thời điểm xả, và tổng theo máy, nguyên vật liệu, lý do; tổng các nhóm bằng tổng kỳ.
- Given báo cáo hao hụt và báo cáo doanh số/lãi gộp cùng kỳ, When xem, Then hao hụt hiển thị riêng là "chi phí hao hụt" và không đổi giá vốn bán ra hay lãi gộp.
- Given Manager hoặc Operator, When mở giá trị hao hụt, Then bị từ chối; Manager vẫn thấy số lượng xả trong phạm vi mình.
- Given vị trí có nguyên vật liệu theo dõi hạn nhưng chưa có hạn, When xem, Then trạng thái "thiếu hạn sử dụng" và có cảnh báo (VH-03); đồ uống vẫn bán được.

**QL-39 Danh mục định nghĩa lỗi**
- Given Admin/Manager/Operator, When mở danh mục định nghĩa lỗi, Then thấy từng định nghĩa: mã lỗi, nhóm (một trong 9 nhóm), mô tả, mức độ, hành vi (ngừng bán hay không).
- Given Admin, When đổi mức độ của một mã lỗi (Nghiêm trọng, Cảnh báo, Thông tin), Then thay đổi áp dụng cho lỗi phát sinh sau đó và ghi lịch sử (ai, khi nào, mức cũ, mức mới); Manager và Operator không đổi được.
- Given lỗi đang mở ở mức Nghiêm trọng, When Admin hạ mức độ của mã lỗi đó xuống Cảnh báo hoặc Thông tin và không còn lỗi nghiêm trọng khác, Then máy được mở bán lại; ngược lại, nâng mức lên Nghiêm trọng thì máy ngừng bán ngay khi lỗi đang mở.
- Given Admin, When cố thêm hoặc xóa mã lỗi, hoặc đổi nhóm của mã lỗi **[Giả định: danh mục do quản trị nền tảng quản lý, Q1]**, Then bị từ chối.
- Given doanh nghiệp A đổi mức độ, When doanh nghiệp B xem danh mục, Then B không thấy thay đổi của A.
- Given danh mục mặc định do quản trị nền tảng, When doanh nghiệp chưa chỉnh gì, Then dùng mức mặc định của nền tảng.

### 6.2 CukCuk Order

**OD-01 Kích hoạt CukCuk Order trên máy**
- Given máy đã đăng ký ở QL-03 (có serial number), When người có quyền kích hoạt CukCuk Order trên máy đó, Then ứng dụng gắn đúng máy theo serial number và chỉ hiển thị thực đơn của máy đó.
- Given CukCuk Order chạy trên máy có serial chưa đăng ký hoặc đã ngừng hoạt động, When mở ứng dụng, Then hiển thị "chưa được kích hoạt" và không tạo được đơn.
- Given máy đã kích hoạt, When kích hoạt lại trên một màn hình khác cùng serial, Then bị từ chối hoặc thay thế bản cũ có xác nhận; không có hai màn hình cùng bán một máy.
- Given đang ở chế độ bán hàng, When Buyer thao tác, Then Buyer không vào được chức năng quản trị.

**OD-02 Xem thực đơn và chọn đồ uống**
- Given máy hoạt động, không ở trạng thái ngừng bán và có ít nhất một phương thức thanh toán khả dụng, When Buyer chạm màn hình, Then thấy thực đơn đúng máy gồm tên, giá, tình trạng còn/tạm hết; không yêu cầu đăng nhập.
- Given đồ uống có nguyên vật liệu, ly hoặc nắp hết (tồn nhỏ hơn định lượng, hoặc máy báo hết/thiếu), When hiển thị, Then đồ uống "tạm hết" và không chọn được.
- Given đồ uống có nguyên vật liệu có theo dõi hạn đã hết hạn, When hiển thị, Then đồ uống "tạm hết", không chọn được, không order được; Buyer không thấy lý do.
- Given nguyên vật liệu không theo dõi hạn (ly, nắp, nước), When xét khả năng bán, Then chỉ xét tồn, không xét hạn.
- Given máy có lỗi mức Nghiêm trọng đang mở (hoặc nhiệt độ ngoài khoảng), When Buyer chạm, Then hiển thị "tạm ngừng phục vụ" và không cho tạo đơn.
- Given máy có lỗi mức Cảnh báo hoặc Thông tin, When Buyer chạm, Then vẫn hiển thị thực đơn và bán bình thường.
- Given lỗi nghiêm trọng cuối cùng được gỡ, When máy báo hết lỗi, Then Order tự mở bán lại mà không cần thao tác của Buyer hay nhân viên **[Giả định]**.
- Given máy đang mất internet, When Buyer xem thực đơn, Then thực đơn, tình trạng còn/hết và hạn sử dụng dùng dữ liệu gần nhất trên máy, vẫn chặn đồ uống hết hoặc hết hạn theo dữ liệu đó.
- Given nguyên vật liệu của đồ uống chạm trạng thái hết hoặc hết hạn, When hệ thống ghi nhận, Then đồ uống chuyển "tạm hết" trên màn hình trong vòng 3 giây mà không cần thao tác của Buyer (QĐ-007).
- Given Buyer đã thêm đồ uống vào đơn, When nguyên vật liệu đó hết hạn hoặc không còn đủ trước khi chọn thanh toán, Then bị chặn, nêu đồ uống nào không bán được, không hiển thị mã thanh toán.
- Given vị trí đã xả lô cũ và tiếp lô mới còn hạn (VH-07), When xác nhận, Then đồ uống bán lại được mà không cần cài lại.
- Given Buyer chọn nhiều đồ uống cùng dùng một nguyên vật liệu, ly hoặc nắp, When tổng định lượng vượt tồn hiện có, Then bị chặn kèm thông báo.
- Given Buyer chọn nhiều đồ uống, When xem đơn, Then thấy từng dòng, số lượng và tổng tiền đúng; bỏ bớt dòng thì tổng cập nhật.
- Given máy ngừng hoạt động hoặc mọi phương thức thanh toán tắt, When Buyer chạm, Then hiển thị "tạm ngừng phục vụ" và không cho tạo đơn.
- Given không thao tác trong một thời gian (đặt sau), When hết thời gian, Then đơn chưa thanh toán bị hủy và về màn hình chính.

**OD-03 Tùy chọn đường và đá** (P0, QĐ-006)
- Given đồ uống có nhóm Đường/Đá (QL-06), When Buyer mở đồ uống, Then thấy từng nhóm với các mức, mức mặc định chọn sẵn.
- Given Buyer đổi mức, When xem đơn, Then dòng đồ uống hiển thị mức đã chọn và tổng tiền không đổi (không đổi giá, QĐ-006).
- Given đồ uống không có nhóm tùy chọn, When Buyer mở, Then không hiển thị tùy chọn.
- Given đơn đã thanh toán, When chuyển sang pha, Then lựa chọn đường, đá của từng đồ uống được gửi cho máy cùng đơn và ghi vào dữ liệu giao dịch.
- Given lựa chọn của hai đồ uống cùng loại trong một đơn khác nhau, When pha, Then mỗi cốc dùng đúng lựa chọn của dòng mình.

**OD-04 Thanh toán chuyển khoản qua JetPay**
- Given máy có internet và Buyer xác nhận đơn, When chọn chuyển khoản, Then hiển thị hướng dẫn/mã thanh toán đúng số tiền, định danh được đơn, và đếm lùi thời gian chờ (mặc định **[Giả định]** 3 phút).
- Given JetPay xác nhận nhận đủ tiền, When hệ thống nhận kết quả, Then đơn "Đã thanh toán" và ghi giao dịch gồm máy, dòng hàng, số tiền, phương thức JetPay, mã giao dịch ngân hàng, thời điểm.
- Given quá thời gian chờ hoặc đối tác từ chối, When hết hạn, Then đơn "Thất bại/Hết hạn", không trừ tồn, không giao hàng, và vẫn được ghi để đồng bộ AMIS (QL-17).
- Given thông báo kết quả gửi lại nhiều lần, When nhận, Then chỉ ghi một giao dịch, đồ uống chỉ pha một lần.
- Given đối tác báo đã nhận tiền sau khi đơn hết hạn, hoặc số tiền nhận khác số tiền đơn, When nhận, Then đơn "Cần xử lý" và không tự giao; có cảnh báo (VH-03).
- Given Buyer nhấn hủy trước khi thanh toán, When hủy, Then đơn đóng và không phát sinh doanh số.

**OD-05 Thanh toán Momo**
- Given máy có internet và Buyer xác nhận đơn, When chọn Momo, Then hiển thị mã thanh toán đúng số tiền và đếm lùi như OD-04.
- Given Momo xác nhận thành công, When hệ thống nhận kết quả, Then đơn "Đã thanh toán" và ghi giao dịch với phương thức Momo, mã giao dịch, thời điểm.
- Given quá thời gian chờ hoặc bị từ chối, When hết hạn, Then đơn "Thất bại/Hết hạn", không trừ tồn, không giao hàng.
- Given thông báo gửi lại nhiều lần, When nhận, Then chỉ ghi một giao dịch, đồ uống chỉ pha một lần.
- Given kết quả đến muộn hoặc sai số tiền, When nhận, Then xử lý như OD-04 ("Cần xử lý").

**OD-06 Thanh toán tiền mặt (không trả tiền thừa)**
- Given Buyer xác nhận đơn, When chọn tiền mặt, Then trước khi cho đưa tiền, màn hình hiển thị rõ "Máy không trả tiền thừa" và "Hủy hoặc đưa thiếu tiền thì máy không trả lại số tiền đã bỏ vào", kèm số tiền phải trả, và Buyer phải xác nhận đã hiểu mới tiếp tục.
- Given danh sách phương thức thanh toán, When hiển thị lựa chọn tiền mặt, Then cạnh nhãn "Tiền mặt" luôn có dòng nhắc "không trả tiền thừa".
- Given Buyer đã xác nhận, When đưa tiền, Then màn hình hiển thị số đã nhận cập nhật theo báo cáo của máy và số còn thiếu.
- Given số tiền nhận bằng tổng đơn, When máy báo đủ, Then đơn "Đã thanh toán", ghi giao dịch tiền mặt (máy, số tiền, thời điểm), đồ uống được pha.
- Given số tiền nhận lớn hơn tổng đơn, When máy báo, Then đơn "Đã thanh toán" và đồ uống được pha; phần dư không được trả lại, ghi vào "mục khác" gắn đơn (số tiền, máy, thời điểm) và màn hình thông báo điều này; doanh số của đơn bằng tổng đơn (QĐ-006).
- Given số tiền nhận nhỏ hơn tổng đơn và Buyer đưa thêm trong thời gian chờ, When đủ, Then xử lý như trường hợp đủ hoặc dư.
- Given quá thời gian chờ chưa đủ tiền hoặc Buyer hủy sau khi đã bỏ tiền, When hết hạn/hủy, Then đơn "Thất bại/Hết hạn", không pha; máy không trả lại tiền (QĐ-006) và số tiền đã nhận ghi vào "mục khác" với lý do "thiếu/hủy"; không phải xử lý tay.
- Given tiền mặt bị tắt cho máy (QL-13) hoặc máy báo không nhận được tiền mặt, When Buyer xem phương thức, Then không hiển thị lựa chọn tiền mặt.
- Given đơn tiền mặt "Đã thanh toán", When có lần thu (VH-06), Then tiền các đơn và khoản mục khác của máy được cộng vào số dự kiến.

**OD-07 Voucher** (P0; voucher do Lomas tạo và quản lý, QĐ-006)
- Quy tắc: voucher tạo và quản lý ở Lomas, giảm theo số tiền hoặc theo %, Order nhập mã và hỏi Lomas để xác thực (QĐ-006). **[Giả định, Q5]**: mỗi đơn tối đa một voucher; không áp được khi mất internet.
- Given Buyer ở màn hình đơn và máy có internet, When nhập mã voucher hợp lệ (Lomas xác nhận còn hiệu lực, chưa dùng, áp dụng được cho đơn/máy), Then hiển thị mức giảm và tổng tiền mới; voucher theo số tiền giảm đúng số tiền, voucher theo % giảm đúng % của tổng đơn (làm tròn theo VND **[Giả định]**).
- Given mức giảm lớn hơn hoặc bằng tổng đơn **[Giả định, Q5]**, When nhập mã, Then không áp, thông báo voucher không dùng được cho đơn này; đơn 0 đồng nằm ngoài MVP.
- Given mã sai, hết hạn hoặc đã dùng, When nhập, Then bị từ chối nêu lý do và giá không đổi.
- Given không xác thực được voucher (Lomas lỗi hoặc không phản hồi), When nhập, Then thông báo không áp được; Buyer vẫn mua theo giá gốc.
- Given Buyer đã áp voucher rồi bỏ đi, When đơn hết hạn hoặc bị hủy, Then voucher không bị tính đã dùng.
- Given đơn có voucher thanh toán thành công, When ghi nhận, Then voucher ghi "đã dùng" đúng một lần dù thông báo kết quả gửi lại nhiều lần; giá thanh toán là tổng sau giảm.
- Given máy mất internet, When Buyer xem màn hình đơn, Then không hiển thị ô nhập voucher hoặc hiển thị "voucher tạm không dùng được" (OD-10).
- Given đơn có voucher, When lập hóa đơn và đồng bộ, Then hóa đơn theo số tiền sau giảm **[Giả định, Q2]**, AMIS nhận số tiền sau giảm kèm giảm voucher, Lomas nhận voucher đã áp (QL-18).

**OD-08 Theo dõi tình trạng đơn**
- Given đơn "Đã thanh toán", When máy bắt đầu xử lý, Then màn hình hiển thị "Đang chuẩn bị" rồi "Đang pha" kèm tên đồ uống, theo trạng thái máy báo (hành động đang thực hiện).
- Given đơn nhiều đồ uống, When máy pha lần lượt, Then màn hình cho thấy đồ uống nào đang pha, đã xong, đang chờ.
- Given máy hoàn tất, When sẵn sàng, Then hiển thị "Sẵn sàng nhận" kèm hướng dẫn nhận.
- Given trạng thái đơn chưa xác định được, When đang chờ, Then hiển thị trạng thái gần nhất kèm thông báo chờ, không hiển thị trạng thái sai.

**OD-09 Nhận đồ uống và xử lý lỗi**
- Given máy pha xong thành công, When Buyer lấy đồ uống, Then đơn "Đã nhận" (hoặc tự "Đã nhận" sau hết thời gian chờ nhận **[Giả định]** 2 phút).
- Given thanh toán thành công nhưng máy báo pha lỗi (một trong 9 nhóm lỗi), When ghi nhận, Then đơn "Cần xử lý", màn hình hiển thị thông báo lỗi kèm mã đơn và cách liên hệ; tồn không bị trừ nếu máy chưa pha, nếu pha dở thì trừ theo số liệu máy báo.
- Given đơn "Cần xử lý", When Operator/Manager mở, Then thấy trong cảnh báo (VH-03) kèm mã đơn, máy, số tiền; hướng xử lý ở QL-15.
- Given máy lỗi giữa chừng khi pha, When báo lỗi, Then đơn "Cần xử lý" và nguyên vật liệu, ly, nắp tiêu hao theo số liệu máy báo (không báo thì ghi "chưa rõ").

**OD-10 Bán tiền mặt khi mất internet và đồng bộ lại** (QĐ-005)
- Quy tắc (QĐ-005, QĐ-006): mất internet thì máy vẫn bán bình thường, **không giới hạn thời gian hay số đơn**; thanh toán khi ngoại tuyến chỉ có tiền mặt. CukCuk Order lưu đầy đủ đơn trên máy; đơn **được ghi nhận vào hệ thống tại thời điểm đồng bộ lên cloud**, thời điểm giao dịch gốc vẫn lưu để tra cứu và đối soát. Mỗi đơn có mã duy nhất và thời điểm giao dịch gốc (giờ máy) **[Giả định]**.
- Given máy mất internet nhưng máy không ở trạng thái ngừng bán, When Buyer chạm màn hình, Then Order vẫn cho mua và **chỉ hiển thị tiền mặt**; JetPay và Momo bị ẩn hoặc vô hiệu kèm thông báo rõ "Máy đang mất kết nối internet, hiện chỉ nhận tiền mặt".
- Given máy mất internet và Buyer chọn tiền mặt, When hiển thị, Then vẫn nhắc "Máy không trả tiền thừa" và yêu cầu xác nhận như OD-06.
- Given máy mất internet, When Buyer xem thực đơn, Then đồ uống hết hoặc dùng nguyên vật liệu hết hạn vẫn bị chặn theo dữ liệu gần nhất trên máy; tồn trên máy trừ ngay theo mỗi đồ uống pha thành công.
- Given đơn tiền mặt ngoại tuyến thanh toán xong, When pha xong, Then đơn lưu đủ thông tin (máy, dòng, lựa chọn đường/đá, số tiền, tiền dư, trạng thái, thời điểm gốc) trên máy.
- Given máy có internet trở lại, When đồng bộ, Then mọi đơn ngoại tuyến lên nền tảng đúng một lần (không mất, không trùng dù đồng bộ nhiều lần hoặc ngắt giữa chừng), giữ nguyên thời điểm giao dịch gốc và thứ tự; đơn được ghi nhận (doanh thu, báo cáo) tại thời điểm đồng bộ và tồn cập nhật lại theo sự kiện.
- Given đơn ngoại tuyến vừa đồng bộ, When nền tảng nhận, Then sau đó mới: lập hóa đơn theo cấu hình QL-16 (ngày hóa đơn là ngày đồng bộ), gửi AMIS Kế toán (QL-17), gửi Lomas/CRM nếu cần (QL-18); không đơn nào được gửi cho các hệ thống đó trước khi đồng bộ lên nền tảng.
- Given đơn ngoại tuyến có kết quả lỗi (pha lỗi sau khi nhận tiền), When đồng bộ, Then đơn "Cần xử lý" và tạo cảnh báo (VH-03); trên máy Buyer đã thấy thông báo lỗi kèm mã đơn lúc xảy ra.
- Given cảnh báo phát sinh trong lúc mất mạng (sắp hết, hết, lỗi, hết hạn), When có mạng lại, Then cảnh báo hiển thị trong vòng 3 giây kể từ lúc nền tảng nhận, mang thời điểm phát sinh gốc.
- Given máy mất internet, When Manager/Operator xem, Then máy hiển thị "Mất kết nối" qua heartbeat (QL-08, VH-02) và có chú thích "có thể đang bán tiền mặt ngoại tuyến"; khi có mạng lại, trạng thái trở về "Trực tuyến".
- Given máy khởi động lại, hoặc mất điện rồi có điện lại, khi còn đơn ngoại tuyến chưa đồng bộ (kể cả đơn đã nhận tiền), When mở lại, Then mọi đơn vẫn còn nguyên (nội dung, số tiền, tiền dư, lựa chọn đường/đá, trạng thái, thời điểm gốc) và vẫn được đồng bộ sau.
- Given mất điện hoặc khởi động lại giữa lúc đang pha một đơn đã nhận tiền, When có điện lại, Then đơn giữ trạng thái đã lưu gần nhất; nếu kết quả pha không xác định được thì đơn "Cần xử lý", không tự "Đã nhận", không mất khoản tiền đã ghi.
- Given máy mất internet trong thời gian dài và có nhiều đơn ngoại tuyến (không giới hạn thời gian hay số đơn), When có mạng lại, Then toàn bộ đơn được đồng bộ, không bỏ sót, theo đúng thứ tự thời điểm giao dịch gốc, kể cả khi quá trình đồng bộ bị ngắt và tiếp tục nhiều lần.
- Given máy ngoại tuyến có đơn chưa đồng bộ, When Quản lý xem trạng thái máy, Then thấy số đơn ngoại tuyến chờ đồng bộ sau lần nối gần nhất.

### 6.3 CukCuk Vận hành

**VH-01 Đăng nhập và việc được giao**
- Given Operator hợp lệ, When đăng nhập, Then thấy danh sách máy mình phụ trách và các phiếu tiếp, tác vụ vệ sinh/bảo dưỡng "Đã giao".
- Given Operator, When mở máy hoặc việc không thuộc phụ trách, Then bị từ chối.
- Given Operator bị vô hiệu hóa, When đăng nhập, Then bị từ chối.
- Given màn hình điện thoại, When dùng, Then các thao tác chính dùng được trên màn hình nhỏ.

**VH-02 Theo dõi trạng thái máy**
- Given Operator mở máy mình phụ trách, When xem, Then thấy trạng thái (Trực tuyến, Mất kết nối, Lỗi kèm mã lỗi, nhóm lỗi và mức độ, Ngừng bán chỉ khi lỗi Nghiêm trọng), danh tính thiết bị (serial, model, phiên bản phần mềm, loại kết nối, cường độ tín hiệu, thời điểm kết nối gần nhất), trạng thái kỹ thuật (nhiệt độ hiện tại và khoảng tối thiểu/tối đa, lượng nước còn lại, còn/hết ly, hành động đang thực hiện và kết quả, trạng thái giao tiếp bộ điều khiển, thời điểm cập nhật), tồn theo phương thức xác định tồn và hạn của từng vị trí chứa.
- Given máy chuyển trạng thái, When Operator đang xem danh sách, Then trạng thái cập nhật mà không cần đăng nhập lại.
- Given máy mất kết nối, When Operator xem, Then thấy "Mất kết nối" kèm thời điểm kết nối gần nhất, và dữ liệu hiển thị đánh dấu là dữ liệu cũ tới thời điểm đó.

**VH-03 Nhận mọi cảnh báo máy (realtime)**
- **Realtime (QĐ-007):** từ lúc nền tảng nhận sự kiện đến lúc cảnh báo hiển thị trên CukCuk Vận hành và Quản lý đang mở là **tối đa 3 giây**, không cần tải lại trang và không gom theo lịch.
- Given kiểm thử đo thời gian, When nền tảng nhận sự kiện lúc T1 và cảnh báo hiển thị trên màn hình đang mở lúc T2, Then T2 trừ T1 không quá 3 giây với mọi loại cảnh báo (mất kết nối, lỗi, nhiệt độ, sắp hết, hết, sắp hết hạn, hết hạn, thiếu hạn, giao dịch cần xử lý).
- Given máy chuyển sang "Mất kết nối" (mất heartbeat), When quá K chu kỳ, Then trong vòng 3 giây tạo cảnh báo cho Operator phụ trách và Manager; tự đóng khi heartbeat trở lại.
- Given máy báo mã lỗi trong danh mục, When hệ thống nhận, Then trong vòng 3 giây tạo cảnh báo ghi mã lỗi, nhóm, mức độ, máy và nói rõ máy có ngừng bán hay không (chỉ lỗi Nghiêm trọng ngừng bán); lỗi mức Thông tin không tạo cảnh báo; cảnh báo tự đóng khi lỗi hết.
- Given nhiệt độ nước ngoài khoảng tối thiểu/tối đa, When nhận, Then trong vòng 3 giây tạo cảnh báo nhiệt độ (và ngừng bán nếu mức độ là Nghiêm trọng).
- Given nguyên vật liệu, ly, nắp (tồn tính toán) hoặc nước (đo bằng cảm biến) chạm ngưỡng cảnh báo do người dùng thiết lập theo từng mục (mặc định **[Giả định]** 20% sức chứa nếu chưa đặt), When hệ thống ghi nhận, Then trong vòng 3 giây tạo cảnh báo "sắp hết" cho Operator phụ trách và Manager; về 0 hoặc máy báo hết thì tạo cảnh báo "hết".
- Given nguyên vật liệu có theo dõi hạn còn không quá số ngày cảnh báo trước (mặc định 3, Manager/Admin chỉnh được), When đến ngưỡng, Then trong vòng 3 giây tạo cảnh báo "sắp hết hạn" kèm máy, vị trí, nguyên vật liệu, hạn.
- Given hạn sử dụng đã qua (hết ngày hạn theo múi giờ doanh nghiệp), When qua mốc đó, Then trong vòng 3 giây tạo cảnh báo "hết hạn" cho Operator phụ trách và Manager (thay cho "sắp hết hạn", không trùng) và CukCuk Order ngừng bán đồ uống dùng nguyên vật liệu đó.
- Given vị trí có nguyên vật liệu theo dõi hạn nhưng thiếu hạn, When phát hiện, Then tạo cảnh báo "thiếu hạn sử dụng".
- Given đơn "Cần xử lý", When ghi nhận, Then tạo cảnh báo giao dịch kèm mã đơn, máy, số tiền.
- Given máy mất internet rồi nối lại và có cảnh báo phát sinh lúc mất mạng, When nền tảng nhận, Then cảnh báo được tạo trong vòng 3 giây kể từ lúc nhận và mang thời điểm phát sinh gốc.
- Given cảnh báo đang mở cho cùng đối tượng và mức, When tiếp tục xấu đi, Then không tạo cảnh báo trùng.
- Given vị trí được tiếp vượt ngưỡng (VH-04, VH-07), When xác nhận, Then cảnh báo "sắp hết/hết" tự đóng; cảnh báo hết hạn/thiếu hạn tự đóng khi đã xả lô quá hạn và có lô mới còn hạn.
- Given Operator mở danh sách cảnh báo, When lọc theo máy hoặc loại, Then chỉ thấy cảnh báo của máy mình phụ trách thỏa bộ lọc; máy ngừng hoạt động không sinh cảnh báo.

**VH-04 Tiếp theo phiếu**
- Given Operator được giao phiếu, When nhập số lượng thực tế đã tiếp cho từng vị trí chứa (nguyên vật liệu, ly, nắp, nước) và xác nhận hoàn tất, Then tồn tăng đúng số thực tế, phiếu "Hoàn tất" kèm thời điểm và người thực hiện.
- Given vị trí chứa nguyên vật liệu có theo dõi hạn trong phiếu, When tiếp, Then thực hiện theo VH-07; phiếu không hoàn tất khi còn vị trí chưa hoàn thành VH-07.
- Given tiếp ly, nắp hoặc nước (không theo dõi hạn), When xác nhận, Then cộng dồn tồn, không yêu cầu hạn và không yêu cầu xả.
- Given Operator thay bình nước (theo phiếu hoặc ghi nhận trực tiếp), When ghi số bình đã thay và xác nhận, Then lưu lần thay (máy, người, thời điểm, số bình); tồn nước hiển thị theo số cảm biến máy báo sau đó, chưa có số mới thì hiển thị "đang chờ số đo" kèm ghi chú thay vì tự cộng; cảnh báo nước sắp hết/hết tự đóng khi cảm biến báo trên ngưỡng.
- Given Operator được giao phụ trách máy nhưng không có phiếu, When ghi nhận tiếp trực tiếp (nguyên vật liệu, ly, nắp, bình nước), Then tạo bản ghi tiếp trực tiếp (người, thời điểm, số lượng) và áp dụng cùng quy tắc kiểm tra như phiếu **[Giả định]**; Operator không phụ trách máy thì bị từ chối.
- Given số thực tế làm tồn vượt sức chứa, When xác nhận, Then bị từ chối nêu mục vi phạm.
- Given Operator không được giao phiếu, When mở phiếu, Then bị từ chối.
- Given kết quả kiểm đếm tại máy khác tồn tính toán, When Operator nhập số kiểm đếm kèm lý do, Then tồn được điều chỉnh và điều chỉnh được ghi lại với lý do, người thực hiện.

**VH-05 Vệ sinh, bảo dưỡng và báo sự cố**
- Given tác vụ vệ sinh/bảo dưỡng được giao, When Operator xác nhận hoàn thành kèm ghi chú, Then tác vụ "Hoàn tất" kèm thời điểm và người thực hiện.
- Given tác vụ đã "Hoàn tất", When cố sửa, Then bị từ chối.
- Given Operator thấy máy hỏng, When báo sự cố kèm mô tả, Then tạo tác vụ bảo dưỡng "Mới" gửi Manager xử lý và hiển thị trong QL-10.
- Given máy đang có tác vụ bảo dưỡng mở, When xem máy, Then thấy dấu hiệu máy đang bảo dưỡng.
- Given Operator phụ trách máy, When tự ghi nhận đã vệ sinh hoặc bảo trì (loại, ghi chú) mà không có tác vụ giao trước, Then tạo bản ghi "Hoàn tất" (máy, người, thời điểm, loại, ghi chú) hiển thị cho Manager trong QL-10; không sửa được sau khi lưu.

**VH-06 Thu tiền mặt tại máy**
- Given Operator phụ trách máy có thu tiền mặt, When mở chức năng thu tiền mặt, Then thấy số tiền mặt dự kiến kể từ lần thu trước (tiền các đơn tiền mặt, gồm đơn ngoại tuyến đã đồng bộ, cộng khoản mục khác gồm tiền dư và tiền thiếu/hủy máy không trả lại), tách riêng khoản mục khác.
- Given máy còn đơn ngoại tuyến chưa đồng bộ, When Operator mở thu tiền mặt, Then thấy cảnh báo số dự kiến có thể chưa đầy đủ.
- Given Operator đếm tiền, When nhập số thực đếm (lớn hơn hoặc bằng 0) kèm ghi chú tùy chọn và xác nhận, Then lưu lần thu gồm người thu, thời điểm, số dự kiến, số thực đếm, chênh lệch; lần thu kế tiếp tính từ mốc này.
- Given số thực đếm là số âm hoặc không phải số, When xác nhận, Then bị từ chối.
- Given lần thu đã xác nhận, When cố sửa, Then bị từ chối (chỉ thêm ghi chú).
- Given Operator không phụ trách máy, When mở thu tiền mặt, Then bị từ chối.
- Given lần thu có chênh lệch, When Admin/Manager/Kế toán mở đối soát (QL-14), Then thấy lần thu và chênh lệch.

**VH-07 Xả lô cũ, tiếp lô mới và ghi hạn sử dụng**
- Quy tắc đã chốt (QĐ-003): mỗi vị trí một lô; bắt buộc xả hết lô cũ trước khi tiếp lô mới; ứng dụng không cho tiếp nếu chưa xác nhận xả. Áp dụng cho nguyên vật liệu theo dõi hạn (cà phê hạt, bột) **[Giả định phạm vi, Q4]**.
- Given vị trí chứa theo dõi hạn còn tồn lớn hơn 0, When Operator bắt đầu tiếp lô mới, Then ứng dụng hiển thị bước xả trước: nguyên vật liệu, vị trí, hạn và tồn của lô cũ, và yêu cầu nhập lượng thực tế đã xả (lớn hơn hoặc bằng 0), lý do (hết hạn, thay lô còn hạn, hỏng/khác) và tích xác nhận "đã xả hết lô cũ khỏi vị trí".
- Given chưa xác nhận xả, When Operator nhập số lượng và hạn của lô mới rồi xác nhận tiếp (qua giao diện hoặc gọi trực tiếp), Then bị từ chối, nêu cần xác nhận xả trước; tồn và hạn không đổi.
- Given đã xác nhận xả, When lưu, Then tồn lô cũ về 0 và ghi bản ghi hao hụt: máy, vị trí, nguyên vật liệu, lượng xả, lô/hạn cũ, lý do, người, thời điểm, giá trị bằng lượng xả nhân giá vốn đơn vị tại thời điểm đó.
- Given lượng xả khác tồn hệ thống, When lưu, Then hao hụt ghi theo lượng thực xả và phần chênh lệch với tồn hệ thống ghi riêng là điều chỉnh kiểm đếm kèm lý do.
- Given đã xả, When Operator nhập số lượng tiếp (lớn hơn 0, không vượt sức chứa) và hạn sử dụng hợp lệ (không trước ngày hiện tại) cùng mã lô tùy chọn rồi xác nhận, Then vị trí có tồn bằng số tiếp, một hạn duy nhất là hạn mới, lô/hạn lưu vào lịch sử, và đồ uống dùng nguyên vật liệu đó bán lại được (OD-02).
- Given Operator xác nhận xả và tiếp trong cùng một thao tác, When lưu, Then hai bước lưu cùng lúc hoặc không lưu gì; không tạo cảnh báo "hết" tạm thời giữa hai bước.
- Given đã xác nhận xả nhưng chưa tiếp lô mới, When lưu phần xả, Then vị trí về 0, hao hụt đã ghi và cảnh báo "hết" tạo theo VH-03.
- Given thiếu hạn sử dụng hoặc hạn đã qua, When xác nhận tiếp, Then bị từ chối nêu lỗi; lô cũ đã xả (nếu đã lưu) không bị hoàn lại.
- Given vị trí rỗng, When tiếp lô mới, Then bỏ qua bước xả, chỉ nhập số lượng, hạn và mã lô.
- Given Operator không phụ trách máy, When mở thao tác này, Then bị từ chối.
- Given lần xả đã lưu, When cố sửa hoặc xóa, Then bị từ chối (chỉ thêm ghi chú); Admin/Manager thấy trong báo cáo hao hụt (QL-20).

## 7. Ngoài phạm vi MVP
- Robot pha đồ uống, máy bán hàng đóng gói xếp khay và mọi loại máy khác ngoài LE308G-V (P2).
- Hoàn tiền tự động, đối soát tự động, phương thức thanh toán ngoài JetPay/Momo/tiền mặt (P1).
- Thu thông tin người mua tự nguyện, thông tin hóa đơn của người mua (P1, OD-12); thành viên, tích điểm, khuyến mãi tự động (P2).
- Điều chỉnh/hủy hóa đơn tự động (P1).
- Giá gói, giới hạn số máy/người dùng theo gói, thu phí thuê bao và thanh toán thuê bao trực tuyến (chưa cần, QĐ-006; QL-30, QL-31 bỏ khỏi P1).
- Nhiều pháp nhân, P2P, báo cáo bán lẻ chuyên sâu, chi phí khác và lợi nhuận ròng (P1/P2 theo mục 5).
- Kế toán đầy đủ trong CukCuk (hạch toán ở AMIS Kế toán); đồng bộ chi phí, hao hụt, mua hàng, công nợ (P2).
- Đăng nhập chung với tài khoản MISA, API mở (P2).
- Phân quyền theo vùng, nhật ký thao tác, lịch ca (P1).
- Nhiều lô trong một vị trí chứa (QĐ-003: mỗi vị trí một lô).
- Làm việc ngoại tuyến cho Operator, đẩy thông báo ngoài ứng dụng (P1).
- Dự báo, tối ưu tuyến tiếp (P2).
- Lập trình firmware máy, sản xuất phần cứng máy và màn hình.
- Quyết định công nghệ và kiến trúc (thuộc bước thiết kế sau).

## 8. Chỉ số thành công
Chưa có số liệu nền; chỉ số dưới đây là **giả định**, cần xác nhận với Skyline VMAC.
| Chỉ số | Cách đo | Mục tiêu đề xuất |
|---|---|---|
| Kích hoạt | Skyline VMAC đăng ký điểm bán, máy (serial), thực đơn và kích hoạt CukCuk Order trên máy đầu tiên | Hoàn tất khi triển khai; đặt mốc thời gian sau khi biết số máy |
| Dùng thật | Có đơn thanh toán thành công mỗi ngày trên máy đã kích hoạt trong 30 ngày liền | Đặt mốc sau khi biết số máy |
| Độ tin cậy thanh toán | Tỷ lệ giao dịch JetPay/Momo khớp báo cáo đối tác trong đối soát mẫu | 100% khớp hoặc mọi khoản lệch được giải thích |
| Đối soát tiền mặt | Chênh lệch giữa số dự kiến (gồm tiền dư) và số thực đếm | Mọi chênh lệch được ghi nhận và xem xét; mức chấp nhận đặt sau thử nghiệm |
| Bán ngoại tuyến | Tỷ lệ đơn ngoại tuyến đồng bộ đủ, không trùng, đúng thời điểm gốc | 100% |
| Hóa đơn | Tỷ lệ đơn đủ điều kiện có hóa đơn "Đã lập" hoặc nằm trong danh sách lỗi có lý do; hóa đơn trùng | Không đơn nào thiếu mà không giải thích; 0 hóa đơn trùng |
| Đồng bộ AMIS/MISA/Lomas | Số bản ghi lỗi tồn đọng quá ngưỡng cảnh báo; chênh lệch tổng giao dịch với doanh số CukCuk | 0 quá ngưỡng; 100% khớp |
| Hạn sử dụng | Số đồ uống bán ra có dùng nguyên vật liệu hết hạn; số lần tiếp lô mới không có bản ghi xả khi còn lô cũ | 0 |
| Cảnh báo realtime | Thời gian từ lúc nền tảng nhận sự kiện đến lúc cảnh báo hiển thị trên màn hình đang mở | 100% không quá 3 giây (QĐ-007) |
| Hiệu quả vận hành | Thời gian từ cảnh báo hết/sắp hết đến phiếu tiếp hoàn tất | Giảm so với cách làm cũ của Skyline VMAC |
| Trải nghiệm mua | Tỷ lệ đơn đã thanh toán đến "Đã nhận" không phải xử lý | Đặt mốc sau thử nghiệm |
| Cách ly dữ liệu | Số sự cố lộ dữ liệu chéo doanh nghiệp | 0 |

## 9. Yêu cầu phi chức năng ở mức nghiệp vụ
- Giao diện tiếng Việt; tiền tệ VND **[Giả định]**.
- CukCuk Order: dùng được trên Android 7.1, màn hình 32 inch cảm ứng, với kết nối 3G/4G, Wi-Fi hoặc Ethernet (QĐ-004); chạm, chữ và nút đủ lớn; không cần đăng nhập để mua; tự về màn hình chính khi không thao tác (thời gian đặt sau); chạy bán hàng ngoại tuyến bằng tiền mặt khi mất internet (OD-10).
- CukCuk Vận hành: dùng được trên điện thoại.
- Mật khẩu và thông tin kết nối đối tác/AMIS/MISA/Lomas không lưu hay hiển thị dạng đọc được; phân quyền theo vai trò chặn ở phía máy chủ.
- Không để mất hoặc trùng tiền, đơn, voucher, hóa đơn, bản ghi kế toán: mọi thông báo gửi lại, đồng bộ lại, thử lại đều cho kết quả như một lần.
- Thời điểm giao dịch gốc được giữ nguyên qua mọi lần đồng bộ để tra cứu và đối soát; ghi nhận doanh thu, hóa đơn, AMIS tính từ thời điểm đồng bộ (QĐ-006); giả định đồng hồ máy đủ chính xác.
- Số liệu doanh số, tồn kho, hao hụt nhất quán với giao dịch gốc.
- Chi tiết kỹ thuật (hiệu năng, kiến trúc, cách tích hợp, cách máy báo dữ liệu) do bước thiết kế quyết định.

## 10. Phụ thuộc ngoài (mức nghiệp vụ)
Trong repo chưa có tài liệu kỹ thuật của máy, JetPay, Momo, AMIS, MISA, Lomas; các khả năng dưới là **giả định** cần xác nhận khi có tài liệu.
- **Máy Skyline VMAC LE308G-V** (QĐ-004): Android 7.1, màn hình 32 inch cảm ứng, 3G/4G/Wi-Fi/Ethernet; bộ điều khiển pha chế, bộ điều khiển máy làm đá, thanh toán MDB; gửi heartbeat, danh tính thiết bị, dữ liệu giao dịch, trạng thái kỹ thuật, 9 nhóm lỗi; nhận thực đơn/công thức. Cần: tài liệu kỹ thuật và máy mẫu (danh sách mã lỗi và mức độ mặc định, cách máy báo sự kiện ngay khi xảy ra, cách báo tồn, cờ ly, lượng nước, tiền mặt, lưu giao dịch khi mất mạng). Nên có bộ mô phỏng máy để kiểm thử.
- **JetPay** (chuyển khoản ngân hàng): tạo yêu cầu thanh toán theo đơn, báo kết quả, cung cấp báo cáo để đối soát. Cần hợp đồng/thông tin kết nối (Q6).
- **Momo**: tương tự JetPay (Q6).
- **MISA Hóa đơn**: nhận yêu cầu lập hóa đơn điện tử từng đơn, trả số/trạng thái, cho tra cứu. Cần thông tin pháp nhân, quy tắc hóa đơn bán lẻ (Q2).
- **AMIS Kế toán**: nhận danh sách đơn bán kèm trạng thái theo thời gian (QĐ-007); tài khoản hạch toán thuộc cấu hình phía AMIS.
- **Lomas/CRM**: tạo và quản lý voucher (QĐ-006), xác thực mã voucher khi Order nhập, nhận thông tin khách hàng và voucher đã áp dụng (Q5).
- **Quy định hóa đơn điện tử**: do kế toán/pháp lý của chủ dự án xác nhận; spec không viện dẫn điều khoản cụ thể.

## 11. Giả định
1. Giá bán đã gồm thuế; hóa đơn lập theo số tiền thực thu sau khi trừ voucher (QĐ-007), tách thuế theo thuế suất đồ uống, phần giảm voucher phân bổ theo tỷ lệ giữa các dòng; khoản "mục khác" không lập hóa đơn và không vào doanh số đơn. Chờ Q2.
2. Vai trò Kế toán do PM thêm (QĐ-004 chỉ nói "kế toán thiết lập" hóa đơn).
3. Heartbeat: mất kết nối sau K = 3 chu kỳ (chủ dự án không phản đối); mất kết nối không đồng nghĩa ngừng bán.
4. Lỗi: tên ba mức độ (Nghiêm trọng, Cảnh báo, Thông tin) và hành vi của từng mức; mã lỗi chưa định nghĩa xử lý như Nghiêm trọng; nhiệt độ ngoài khoảng mặc định Nghiêm trọng; hết lỗi nghiêm trọng thì máy tự mở bán lại. Mức độ mặc định của từng mã lỗi và ai chỉnh chờ Q1 (đề xuất: quản trị nền tảng đặt mặc định, Admin doanh nghiệp chỉnh).
5. Tồn (QĐ-006 chốt phương thức): đá không quản lý tồn; ngưỡng mặc định 20% sức chứa nếu người dùng chưa đặt; một nguyên vật liệu một vị trí; mỗi đồ uống 1 ly + 1 nắp.
6. Operator thay bình nước, tiếp liệu, vệ sinh, bảo trì (QĐ-007); Operator được ghi nhận trực tiếp khi không có phiếu hoặc tác vụ giao trước **[Giả định]**.
7. Tiền mặt: máy không trả tiền thừa; tiền thiếu, hủy và tiền dư đều ghi "mục khác" (QĐ-006).
8. Bán ngoại tuyến: không giới hạn thời gian/số đơn (QĐ-005); đơn ghi nhận, lập hóa đơn và tính doanh số theo ngày đồng bộ, ngày hóa đơn = ngày đồng bộ, đơn vẫn lưu thời điểm giao dịch gốc (QĐ-006); mã đơn duy nhất, giờ máy; voucher không dùng khi mất internet. Với tùy chọn hóa đơn "cuối ngày", đơn đồng bộ sau giờ chốt được lập ở kỳ kế tiếp, ngày hóa đơn vẫn là ngày đồng bộ (chờ Q2).
9. Voucher: mỗi đơn một voucher; mức giảm lớn hơn hoặc bằng tổng đơn thì không áp; làm tròn theo VND; thông tin khách chỉ có khi Lomas trả về hoặc người mua tự nguyện (P1). Chờ Q5.
10. Đường/đá: số mức và tên mức do doanh nghiệp đặt; không đổi giá, không đổi định lượng.
11. AMIS nhận từng đơn/giao dịch kèm trạng thái, gửi sớm nhất có thể, kèm khoản "thu khác"; tài khoản hạch toán cấu hình phía AMIS.
12. Hạn sử dụng: hết hạn khi qua hết ngày hạn theo múi giờ doanh nghiệp; chỉ cà phê hạt và bột theo dõi hạn; xả lô áp dụng cho các mục đó; mọi lần tiếp vào vị trí còn tồn là lô mới; thiếu hạn thì cảnh báo, không chặn bán; Buyer thấy "tạm hết". Chờ Q4.
13. Cảnh báo realtime tối đa 3 giây (QĐ-007) trong ứng dụng đang mở, với điều kiện máy báo sự kiện ngay; đẩy thông báo ngoài ứng dụng là P1 (Q14).
14. Hao hụt ghi nhận ở P0 và có báo cáo cơ bản; tính vào lợi nhuận ròng ở P1; không nằm trong giá vốn bán ra và lãi gộp.
15. Đối soát với JetPay/Momo bằng tệp báo cáo tải lên, định dạng do đối tác cung cấp.
16. Mỗi doanh nghiệp có kết nối riêng với JetPay/Momo và tiền về tài khoản doanh nghiệp. Chờ Q6.
17. Người mua ẩn danh; mỗi máy một màn hình Order gắn theo serial number.
18. Mỗi doanh nghiệp một múi giờ, mặc định UTC+7; tiền tệ VND.
19. Chờ thanh toán 3 phút; chờ nhận hàng 2 phút; cảnh báo đồng bộ lỗi 1 giờ. Chỉnh được hoặc xác nhận sau.
20. Manager xem doanh số, không xem giá vốn, lãi gộp và giá trị hao hụt; chỉ Admin (và Kế toán với doanh số, hao hụt) xem.
21. Một hồ sơ pháp nhân cơ bản mỗi doanh nghiệp trong MVP; MVP dùng tài khoản riêng, chưa đăng nhập chung với MISA (P2).

## 12. Câu hỏi mở
Đã được QĐ-001 đến QĐ-007 trả lời, bỏ khỏi danh sách: cấu trúc sản phẩm, vai trò, thiết bị Order, thông tin máy LE308G-V, thanh toán, hóa đơn từng đơn và thời điểm kế toán cấu hình, hóa đơn theo số tiền thực thu, AMIS nhận danh sách đơn bán kèm trạng thái, Lomas và voucher, đường/đá P0, phương thức xác định tồn, tiền mặt, mất internet vẫn bán, ghi nhận theo ngày đồng bộ, chưa cần giới hạn số máy và thu phí thuê bao, ngừng bán theo mức độ lỗi nghiêm trọng, realtime tối đa 3 giây, Operator thay bình nước/tiếp liệu/vệ sinh/bảo trì. Heartbeat 3 chu kỳ để ở mục 11 (không phản đối).

### Quan trọng nhất (chặn thiết kế)
| # | Câu hỏi | Phương án đề xuất |
|---|---|---|
| Q1 | Danh sách mã lỗi của máy LE308G-V và mức độ mặc định của từng mã (Nghiêm trọng/Cảnh báo/Thông tin); ai được chỉnh mức độ? | Lấy từ tài liệu nhà sản xuất; quản trị nền tảng đặt danh mục và mức mặc định, Admin doanh nghiệp chỉnh mức cho doanh nghiệp mình; mã chưa định nghĩa xử lý như Nghiêm trọng |
| Q2 | Hóa đơn (kế toán xác nhận): khoản "mục khác" không lập hóa đơn; thông tin người mua mặc định; cách phân bổ giảm voucher giữa các dòng; tùy chọn "cuối ngày" với đơn đồng bộ sau giờ chốt, ngày hóa đơn = ngày đồng bộ có phù hợp quy định? | Mục khác không lập hóa đơn; không thông tin người mua; phân bổ theo tỷ lệ; đơn đồng bộ sau giờ chốt lập kỳ kế tiếp, ngày hóa đơn vẫn là ngày đồng bộ; mặc định lập "sau khi giao thành công" |
| Q3 | Máy LE308G-V báo sự kiện (lỗi, hết nguyên liệu, giao dịch) ngay khi xảy ra hay theo chu kỳ? Quyết định mục tiêu 3 giây có đạt được không. | Máy báo theo sự kiện, heartbeat chỉ để phát hiện mất kết nối; nếu máy chỉ báo theo chu kỳ thì báo lại chủ dự án mức trễ thực tế |

### Khác
| # | Câu hỏi | Phương án đề xuất |
|---|---|---|
| Q4 | Hạn sử dụng: hết hạn tính hết ngày hay theo giờ; ly, nắp có hạn không; đồ uống không bán được hiện "tạm hết" hay ẩn; thiếu hạn thì chặn bán hay cảnh báo? | Cuối ngày; ly, nắp, nước không có hạn; "tạm hết"; thiếu hạn chỉ cảnh báo |
| Q5 | Voucher chi tiết: một voucher mỗi đơn; mức giảm vượt giá trị đơn; luồng thu thông tin người mua để gửi Lomas? | Một voucher mỗi đơn; mức giảm lớn hơn hoặc bằng tổng đơn thì không áp; thông tin khách lấy từ voucher nếu Lomas trả về, thu số điện thoại/tên tự nguyện kèm đồng ý chia sẻ là P1 (OD-12) |
| Q6 | JetPay/Momo: doanh nghiệp tự ký hợp đồng hay nhà cung cấp dịch vụ ký chung; tiền về tài khoản nào; phí ai chịu? | Mỗi doanh nghiệp có kết nối riêng, tiền về tài khoản doanh nghiệp; nền tảng không giữ tiền |
| Q7 | Skyline VMAC có bao nhiêu máy, điểm bán; có máy mẫu để thử không? | Bắt đầu 1 điểm, 1 máy thử nghiệm rồi mở rộng |
| Q8 | Cần phân quyền theo vùng ngay MVP không? | P1; MVP Manager thấy toàn doanh nghiệp |
| Q9 | Chính sách dữ liệu: lưu bao lâu, xóa khi doanh nghiệp rời đi? | Lưu trong thời gian sử dụng; xuất và xóa theo yêu cầu sau khi hủy; dữ liệu hóa đơn/kế toán theo quy định lưu trữ do kế toán xác nhận |
| Q10 | Ngôn ngữ ngoài tiếng Việt, thị trường ngoài Việt Nam? | Chỉ tiếng Việt, VND trong MVP; đa ngôn ngữ ở Order là P1 |
| Q11 | Khi nào làm loại máy sau MVP (robot, máy bán hàng đóng gói xếp khay)? | P2; hỏi lại sau khi MVP chạy ổn với LE308G-V |
| Q12 | Khi máy pha lỗi giữa chừng, nguyên vật liệu hao tính thế nào và ai chịu chi phí? | Ghi theo số liệu máy báo, không tính vào doanh số, hiển thị riêng trong báo cáo |
| Q13 | Máy làm đá báo gì về tình trạng (thiếu đá, lỗi)? | Đá không quản lý tồn; chỉ hiển thị lỗi/trạng thái nếu máy báo |
| Q14 | Operator có cần nhận cảnh báo khi không mở ứng dụng (đẩy thông báo điện thoại/email) ngay từ MVP không? | P1 (VH-08): yêu cầu realtime đã đáp ứng trong ứng dụng đang mở; nâng lên P0 nếu Operator thường không mở ứng dụng khi đi tiếp liệu |
