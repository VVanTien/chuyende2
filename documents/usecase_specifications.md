# TÀI LIỆU ĐẶC TẢ CA SỬ DỤNG (USE CASE SPECIFICATIONS)

Tài liệu này đặc tả chi tiết các ca sử dụng cốt lõi của ứng dụng **Finova – Quản lý đầu tư cá nhân**, bao gồm các phân hệ: Xác thực & Ví, Giao dịch Đầu tư, Tiết kiệm & Vay vốn. Cấu trúc đặc tả tuân thủ theo chuẩn tài liệu phân tích thiết kế hệ thống phần mềm.

---

## I. PHÂN HỆ QUẢN LÝ TÀI KHOẢN & VÍ

### 1. Ca sử dụng: Đăng ký / Đăng nhập tài khoản

| Thuộc tính | Nội dung |
|---|---|
| **Tên use case** | Đăng ký / Đăng nhập |
| **Tác nhân chính** | Người dùng (User) |
| **Mức** | 3 (Mức người dùng - User Goal) |
| **Người chịu trách nhiệm** | Bộ phận Xác thực hệ thống |
| **Tiền điều kiện** | Người dùng chưa đăng nhập vào ứng dụng. |
| **Đảm bảo tối thiểu** | Nếu thông tin sai hoặc lỗi kết nối, hệ thống báo lỗi cụ thể và yêu cầu nhập lại thông tin. |
| **Đảm bảo thành công** | Người dùng đăng ký/đăng nhập thành công và được cấp mã xác thực JWT Token để truy cập các dịch vụ bảo mật của hệ thống. |
| **Kích hoạt** | Người dùng chọn chức năng "Đăng ký" hoặc "Đăng nhập" trên giao diện di động Flutter. |
| **Chuỗi sự kiện chính** | **1.** Hệ thống hiển thị biểu mẫu (form) Đăng ký/Đăng nhập.<br>**2.** Người dùng nhập thông tin tài khoản (Email, Mật khẩu, họ tên đối với đăng ký).<br>**3.** Hệ thống gửi yêu cầu xác thực lên Server qua giao thức HTTPS.<br>**4.** Server kiểm tra thông tin, thực hiện mã hóa bcrypt và đối chiếu cơ sở dữ liệu MongoDB Atlas.<br>**5.** Nếu thông tin hợp lệ, hệ thống tạo JWT Token (hết hạn trong 30 ngày) và gửi về ứng dụng di động.<br>**6.** Ứng dụng di động lưu trữ token cục bộ vào SharedPreferences và chuyển hướng người dùng vào màn hình trang chủ (Dashboard). |
| **Ngoại lệ** | **3.a. Đăng ký trùng email:**<br>&nbsp;&nbsp;&nbsp;&nbsp;3.a.1. Hệ thống báo lỗi "Email đã tồn tại".<br>&nbsp;&nbsp;&nbsp;&nbsp;3.a.2. Người dùng nhập email khác hoặc chuyển sang chức năng Đăng nhập.<br>**3.b. Đăng nhập sai thông tin:**<br>&nbsp;&nbsp;&nbsp;&nbsp;3.b.1. Hệ thống báo lỗi "Sai tài khoản hoặc mật khẩu".<br>&nbsp;&nbsp;&nbsp;&nbsp;3.b.2. Người dùng nhập lại thông tin hoặc sử dụng tính năng "Quên mật khẩu". |

---

### 2. Ca sử dụng: Nạp tiền giả lập vào ví

| Thuộc tính | Nội dung |
|---|---|
| **Tên use case** | Nạp tiền vào ví |
| **Tác nhân chính** | Người dùng (User) |
| **Mức** | 3 (Mức người dùng - User Goal) |
| **Người chịu trách nhiệm** | Bộ phận Giao dịch & Ví |
| **Tiền điều kiện** | Người dùng đã đăng nhập thành công vào hệ thống. |
| **Đảm bảo tối thiểu** | Giao dịch bị hủy nếu xảy ra lỗi hệ thống, số dư ví không thay đổi. |
| **Đảm bảo thành công** | Số dư ví người dùng được cộng thêm chính xác số tiền nạp, một bản ghi lịch sử giao dịch nạp tiền được tạo thành công trong cơ sở dữ liệu. |
| **Kích hoạt** | Người dùng chọn chức năng "Nạp tiền" tại màn hình Ví (WalletScreen). |
| **Chuỗi sự kiện chính** | **1.** Hệ thống hiển thị giao diện nhập số tiền và nội dung nạp tiền.<br>**2.** Người dùng nhập số tiền hợp lệ (> 0) và nội dung ghi chú.<br>**3.** Người dùng nhấn nút xác nhận nạp tiền.<br>**4.** Hệ thống gửi yêu cầu nạp tiền kèm JWT Token lên Server.<br>**5.** Server kiểm tra tính hợp lệ của token và số tiền.<br>**6.** Server thực hiện cộng số dư tài khoản của người dùng trong cơ sở dữ liệu và tạo lịch sử giao dịch loại "DEPOSIT" thành công.<br>**7.** Hệ thống thông báo nạp tiền thành công và cập nhật số dư mới trên giao diện. |
| **Ngoại lệ** | **2.a. Số tiền nạp không hợp lệ (số âm, bằng 0, hoặc ký tự chữ):**<br>&nbsp;&nbsp;&nbsp;&nbsp;2.a.1. Hệ thống báo lỗi "Số tiền nạp phải lớn hơn 0".<br>&nbsp;&nbsp;&nbsp;&nbsp;2.a.2. Người dùng nhập lại số tiền hợp lệ.<br>**5.a. JWT Token hết hạn hoặc không hợp lệ:**<br>&nbsp;&nbsp;&nbsp;&nbsp;5.a.1. Hệ thống thông báo phiên làm việc hết hạn và yêu cầu đăng nhập lại. |

---

## II. PHÂN HỆ GIAO DỊCH & DANH MỤC ĐẦU TƯ

### 3. Ca sử dụng: Mua tài sản đầu tư (Cổ phiếu, Crypto, ETF, Hàng hóa)

| Thuộc tính | Nội dung |
|---|---|
| **Tên use case** | Mua tài sản |
| **Tác nhân chính** | Người dùng (User) |
| **Mức** | 3 (Mức người dùng - User Goal) |
| **Người chịu trách nhiệm** | Bộ phận nghiệp vụ Giao dịch (Trading) |
| **Tiền điều kiện** | Người dùng đã đăng nhập, chọn một tài sản cụ thể và số dư ví khả dụng lớn hơn hoặc bằng tổng giá trị mua cộng phí giao dịch. |
| **Đảm bảo tối thiểu** | Số tiền trong ví không bị trừ và danh mục đầu tư không đổi nếu giao dịch thất bại. |
| **Đảm bảo thành công** | Ví người dùng bị trừ tiền tương ứng, danh mục đầu tư (Portfolio) được tạo mới hoặc cập nhật số lượng và tính lại giá vốn trung bình, lịch sử giao dịch mua (BUY) được lưu lại. |
| **Kích hoạt** | Người dùng nhấn nút "Mua" tại màn hình chi tiết tài sản. |
| **Chuỗi sự kiện chính** | **1.** Hệ thống hiển thị biểu mẫu mua tài sản với giá thị trường hiện tại.<br>**2.** Người dùng nhập số lượng cần mua.<br>**3.** Hệ thống tính toán tổng số tiền (Số lượng * Giá hiện tại) và phí giao dịch giả định (0.1%).<br>**4.** Người dùng nhấn xác nhận giao dịch.<br>**5.** Hệ thống gửi yêu cầu giao dịch lên Server trong một Mongoose Session (sử dụng MongoDB Transactions).<br>**6.** Server xác minh số dư ví khả dụng của người dùng.<br>**7.** Server trừ số dư tài khoản, tạo/cập nhật bản ghi sở hữu tài sản (Portfolio), và ghi nhận giao dịch loại "BUY" thành công.<br>**8.** Hệ thống thông báo mua thành công và cập nhật lại thông tin ví cùng danh mục. |
| **Ngoại lệ** | **6.a. Số dư ví không đủ chi trả cho giao dịch (bao gồm cả phí):**<br>&nbsp;&nbsp;&nbsp;&nbsp;6.a.1. Hệ thống thông báo lỗi "Số dư ví không đủ để thực hiện giao dịch".<br>&nbsp;&nbsp;&nbsp;&nbsp;6.a.2. Giao dịch bị hủy.<br>**7.a. Giá tài sản biến động mạnh trong quá trình xử lý (trượt giá):**<br>&nbsp;&nbsp;&nbsp;&nbsp;7.a.1. Hệ thống báo lỗi cập nhật giá và tự động rollback giao dịch để bảo toàn số dư. |

---

### 4. Ca sử dụng: Bán tài sản đầu tư

| Thuộc tính | Nội dung |
|---|---|
| **Tên use case** | Bán tài sản |
| **Tác nhân chính** | Người dùng (User) |
| **Mức** | 3 (Mức người dùng - User Goal) |
| **Người chịu trách nhiệm** | Bộ phận nghiệp vụ Giao dịch (Trading) |
| **Tiền điều kiện** | Người dùng đã đăng nhập và đang sở hữu tài sản đó với số lượng khả dụng lớn hơn hoặc bằng số lượng muốn bán. |
| **Đảm bảo tối thiểu** | Số lượng tài sản sở hữu và ví không đổi nếu giao dịch lỗi. |
| **Đảm bảo thành công** | Số lượng tài sản trong danh mục đầu tư giảm đi (hoặc xóa bỏ hoàn toàn nếu bán hết), ví được cộng tiền bán tài sản sau khi trừ phí giao dịch (0.1%), ghi nhận giao dịch bán (SELL) và cập nhật lợi nhuận thực tế (Realized PnL). |
| **Kích hoạt** | Người dùng nhấn nút "Bán" tại màn hình chi tiết tài sản đang sở hữu. |
| **Chuỗi sự kiện chính** | **1.** Hệ thống hiển thị biểu mẫu bán tài sản với số lượng khả dụng tối đa đang sở hữu.<br>**2.** Người dùng nhập số lượng tài sản muốn bán.<br>**3.** Hệ thống tính toán số tiền nhận được và phí giao dịch (0.1%).<br>**4.** Người dùng nhấn xác nhận giao dịch bán.<br>**5.** Hệ thống gửi yêu cầu giao dịch bán lên Server (sử dụng MongoDB Transactions).<br>**6.** Server kiểm tra số lượng tài sản người dùng hiện đang nắm giữ.<br>**7.** Server thực hiện giảm số lượng tài sản sở hữu (xóa record Portfolio nếu bán hết), cộng tiền vào ví người dùng, và ghi nhận giao dịch loại "SELL" kèm thông số PnL đã hiện thực hóa.<br>**8.** Hệ thống thông báo bán thành công và cập nhật lại giao diện. |
| **Ngoại lệ** | **6.a. Số lượng tài sản muốn bán vượt quá số lượng đang sở hữu:**<br>&nbsp;&nbsp;&nbsp;&nbsp;6.a.1. Hệ thống báo lỗi "Số lượng tài sản không đủ để bán".<br>&nbsp;&nbsp;&nbsp;&nbsp;6.a.2. Giao dịch bị hủy. |

---

## III. PHÂN HỆ TIẾT KIỆM & VAY VỐN

### 5. Ca sử dụng: Tạo kế hoạch gửi tiết kiệm mới

| Thuộc tính | Nội dung |
|---|---|
| **Tên use case** | Gửi tiết kiệm |
| **Tác nhân chính** | Người dùng (User) |
| **Mức** | 3 (Mức người dùng - User Goal) |
| **Người chịu trách nhiệm** | Bộ phận Tiết kiệm & Tích lũy |
| **Tiền điều kiện** | Người dùng đã đăng nhập, số dư ví lớn hơn hoặc bằng số tiền gốc muốn gửi tiết kiệm. |
| **Đảm bảo tối thiểu** | Ví không bị trừ tiền và không có gói tiết kiệm nào được tạo nếu giao dịch lỗi. |
| **Đảm bảo thành công** | Ví của người dùng bị khấu trừ số tiền gốc, một gói tiết kiệm mới được tạo ở trạng thái "ACTIVE" kèm thông tin kỳ hạn, lãi suất, ngày đáo hạn và số tiền lãi dự kiến nhận. |
| **Kích hoạt** | Người dùng chọn chức năng "Tạo gói tiết kiệm" tại phân hệ Tiết kiệm. |
| **Chuỗi sự kiện chính** | **1.** Hệ thống hiển thị danh sách kỳ hạn gửi (3 tháng, 6 tháng, 12 tháng...) cùng lãi suất tương ứng.<br>**2.** Người dùng nhập số tiền gốc muốn gửi và chọn kỳ hạn, phương thức tính lãi (lãi đơn/lãi kép).<br>**3.** Hệ thống tự động tính toán ngày đáo hạn và lãi dự kiến nhận được khi đến hạn.<br>**4.** Người dùng nhấn xác nhận gửi tiền.<br>**5.** Hệ thống gửi yêu cầu tạo gói tiết kiệm lên Server.<br>**6.** Server trừ tiền ví của người dùng, tạo bản ghi `SavingsPlan` mới với trạng thái "ACTIVE".<br>**7.** Hệ thống thông báo tạo kế hoạch tiết kiệm thành công và hiển thị chi tiết gói vừa tạo. |
| **Ngoại lệ** | **6.a. Số dư ví không đủ để gửi số tiền gốc mong muốn:**<br>&nbsp;&nbsp;&nbsp;&nbsp;6.a.1. Hệ thống thông báo lỗi "Số dư tài khoản không đủ".<br>&nbsp;&nbsp;&nbsp;&nbsp;6.a.2. Yêu cầu tạo gói bị từ chối. |

---

### 6. Ca sử dụng: Đăng ký khoản vay mới

| Thuộc tính | Nội dung |
|---|---|
| **Tên use case** | Đăng ký khoản vay (EMI) |
| **Tác nhân chính** | Người dùng (User) |
| **Mức** | 3 (Mức người dùng - User Goal) |
| **Người chịu trách nhiệm** | Bộ phận Vay vốn & Tín dụng |
| **Tiền điều kiện** | Người dùng đã đăng nhập thành công. |
| **Đảm bảo tối thiểu** | Không giải ngân và không phát sinh khoản nợ mới nếu thủ tục đăng ký lỗi. |
| **Đảm bảo thành công** | Một khoản vay mới được tạo với trạng thái "ACTIVE", số tiền gốc được giải ngân (cộng trực tiếp) vào ví người dùng, hệ thống lập lịch chi tiết thanh toán hàng tháng (EMI) bao gồm gốc và lãi theo phương thức dư nợ giảm dần. |
| **Kích hoạt** | Người dùng chọn chức năng "Đăng ký khoản vay" tại phân hệ Vay vốn. |
| **Chuỗi sự kiện chính** | **1.** Hệ thống hiển thị form nhập số tiền vay, mục đích vay và chọn kỳ hạn vay (ví dụ 6, 12, 24 tháng).<br>**2.** Người dùng nhập đầy đủ thông tin yêu cầu.<br>**3.** Hệ thống tính toán lãi suất vay áp dụng, số tiền thanh toán hàng tháng (EMI) và tổng số tiền phải trả.<br>**4.** Người dùng xác nhận đăng ký vay vốn.<br>**5.** Hệ thống gửi yêu cầu vay vốn lên Server.<br>**6.** Server tạo bản ghi khoản vay `Loan` mới, thực hiện cộng tiền giải ngân vào ví người dùng.<br>**7.** Hệ thống hiển thị thông báo đăng ký khoản vay thành công và cập nhật ví người dùng lập tức. |
| **Ngoại lệ** | **2.a. Số tiền vay vượt hạn mức cho phép tối đa của hệ thống giả lập:**<br>&nbsp;&nbsp;&nbsp;&nbsp;2.a.1. Hệ thống báo lỗi "Số tiền vay vượt quá hạn mức tối đa".<br>&nbsp;&nbsp;&nbsp;&nbsp;2.a.2. Người dùng nhập lại số tiền hợp lệ. |

---
