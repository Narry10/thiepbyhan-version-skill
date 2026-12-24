# TTH · Bộ tạo thiệp tốt nghiệp

Mở thư mục này trong VS Code. Mọi lệnh bên dưới chạy từ thư mục chứa `gen.cjs`. Dùng PowerShell hoặc Git Bash trên Windows. Đọc [AUDIT.md](AUDIT.md) để biết những gì đã thay đổi so với bộ gốc.

## 1. Chạy thử trước khi đăng nhập

Cài Node.js và Git for Windows có Git Bash. Nếu cài Git ở đường dẫn khác mặc định, thêm thư mục chứa `sh.exe` vào PATH. Trên macOS và Linux cần Node.js, sh và các tiện ích dòng lệnh thông dụng.

```sh
node gen.cjs A11
node gen.cjs Normal demo-normal
node test.cjs
```

Mở `Version-A11/preview/demo-a11/public/index.html` để xem mẫu. Chạy không có `--deploy` chỉ tạo bản xem thử. Bản này không nối Sheet. Một số phông chữ và bản đồ vẫn cần Internet. `test.cjs` dùng thư mục tạm và giả lập các dịch vụ đám mây.

## 2. Cài đặt một lần trên máy người nhận

1. Đăng nhập tài khoản của bạn bằng các lệnh dưới đây. Nếu dùng nhiều tài khoản, kiểm tra email và Account ID trước khi tạo đơn.
2. Bật [Google Apps Script API](https://script.google.com/home/usersettings) bằng tài khoản sở hữu Sheet. Chấp thuận quyền trong cửa sổ Google và Cloudflare sau khi kiểm tra đúng tài khoản.
3. Sao chép `settings.json` thành `settings.local.json` ở thư mục gốc. Nhập email do `clasp show-authorized-user` trả về và Account ID gồm 32 ký tự từ `wrangler whoami`. Không điền mật khẩu, mã xác minh hoặc token vào file.

```sh
npm install -g @google/clasp wrangler
clasp login
clasp show-authorized-user
wrangler login
wrangler whoami
```

Ví dụ cấu trúc `settings.local.json`. Thay các giá trị minh họa trước khi chạy thật.

```json
{
  "sheetEmail": "ban@example.com",
  "cloudflareAccountId": "DIEN_ACCOUNT_ID_CUA_BAN",
  "normalPrefix": "thiep-"
}
```

`normalPrefix` chỉ dùng với Normal. Thư mục `mai-an` sẽ cho mã `thiep-mai-an`. Nếu tên thư mục đã có tiền tố thì giữ một lần. Mã sau khi chuẩn hóa phải dài 6–30 ký tự, chỉ có chữ thường không dấu, số và dấu gạch ngang, bắt đầu bằng chữ, kết thúc bằng chữ hoặc số.

## 3. Tạo thiệp từ mẫu

Ví dụ tạo đơn A11 với mã `thiep-mai-an`.

1. Tạo `Version-A11/khach/thiep-mai-an/`. Sao chép `Version-A11/config.json` vào thư mục đó. Thay toàn bộ dữ liệu ví dụ. Đặt `TEN_DU_AN` là `thiep-mai-an`. Mỗi khách dùng một mã riêng trên toàn bộ bộ nguồn.
2. Nếu đổi nhạc, đặt file MP3 của khách cạnh config và đặt tên `nhac.mp3`. Để đổi màu, thêm `mau.css` cùng chỗ. Ghi đè CSS trong file riêng này để giữ mẫu gốc.
3. Chạy lệnh xem thử. Đường dẫn config tính từ thư mục của mẫu. Mở file HTML mà chương trình in ra. Kiểm tra tên dài trên điện thoại, ảnh, nhạc, ngày tháng, nút gọi và chỉ đường.
4. Chạy lệnh thứ hai khi đã sẵn sàng đưa thiệp lên mạng.

```sh
node gen.cjs A11 khach/thiep-mai-an/config.json
node gen.cjs A11 khach/thiep-mai-an/config.json --deploy
```

Đổi A11 thành A07, A09, A10, A12, A13, A14, A15 hoặc A16 để dùng mẫu khác. Có thể chạy từ Git Bash bằng `sh Version-A11/tao-thiep.sh khach/thiep-mai-an/config.json --cf --deploy`. Mặc định dùng Cloudflare Pages. Không đưa file trong `preview/` lên mạng.

### Các trường cấu hình

| Trường | Cách điền |
|---|---|
| TEN_DU_AN | Mã duy nhất, giống tên thư mục tài nguyên. Đổi mã demo trước khi deploy. |
| HO_TEN, TEN_GOI | Họ tên đầy đủ và tên gọi ngắn. Giữ nguyên dấu theo khách xác nhận. |
| SDT | Chuỗi 10 chữ số bắt đầu bằng 0, có dấu ngoặc kép trong JSON. |
| NGAY, THU | Ngày dạng dd/mm/yyyy. Để THU là chuỗi rỗng để tính tự động. |
| GIO | Giờ 24 tiếng, ví dụ 09:30 hoặc 09:30 - 11:30. Dùng dấu gạch ngang thường. |
| TRUONG, DIA_CHI | Tên trường hoặc địa điểm và địa chỉ riêng. Với A09 nên dùng THPT hoặc THCS ở đầu tên trường. |
| MAPS_URL | Link HTTPS Google Maps trỏ đến đúng địa điểm. Khi tự tạo query, dùng encodeURIComponent. |
| SHEET_URL, FIREBASE | Chương trình tự ghép vào bản build. Không chép thông tin của khách cũ. |

### Điểm riêng của từng mẫu

| Mẫu | Tùy chỉnh |
|---|---|
| A07 | TINH, TEN_GOI ngắn để chia hai dòng. Ảnh oval `anh1`, ảnh cạnh form `anh2`. Khi thiếu ảnh dùng chữ viết tắt ở khung oval. Muốn có nhạc cần thêm `nhac.mp3`. |
| A08 | Chưa có nguồn trong dự án. Xem [ghi chú](Version-A08/README.md). |
| A09 | TINH, LOP và BANG_CHU. Để BANG_CHU rỗng để lấy chữ đầu và cuối tên trường. |
| A10 | Dùng `BaseMusic.mp3` khi không có nhạc riêng. |
| A11 | LOI_CAM_ON thay lời dưới phần liên hệ. Dùng `\n` trong JSON để chia đoạn. Để trống để giữ lời mẫu. |
| A12 | `anh1` ở phần liên hệ, `anh2` cạnh form. Tự ẩn khi thiếu ảnh. Đổi nhạc riêng sẽ ẩn liên kết bài mặc định. |
| A13 | Mẫu rèm kéo mở, mèo. `TEN_NGAN` (tùy chọn) là chữ trong "Gọi cho ...", trống thì lấy từ cuối `TEN_GOI`. Chưa có ảnh riêng. |
| A14 | Khung hoa hồng, bướm. Cỡ chữ tên trang đầu tự co theo độ dài `HO_TEN`. Chưa có ảnh riêng. |
| A15 | Nàng tiên xanh. Lịch Save the Date tự tính theo `NGAY`; buổi (sáng, trưa, chiều, tối) lấy từ giờ đầu của `GIO`, nên để `GIO` bắt đầu bằng số giờ. Chưa có ảnh riêng. |
| A16 | Công chúa hồng, lịch trái tim, tuần bắt đầu T2. Không có mục liên hệ nên `SDT` không hiện trên thiệp, vẫn phải điền. Chưa có ảnh riêng. |

A07 và A12 nhận ảnh WebP, PNG, JPG, JPEG với đuôi chữ thường, ví dụ `anh1.webp` và `anh2.png`. A09, A11 và A12 có nhạc nhúng sẵn. File nhạc riêng được nhúng nguyên bài, nên cắt trước nếu cần đúng thời lượng.

## 4. Normal cho thiệp custom

Tạo `Version-Normal/mai-an/index.html`. HTML tự chứa ảnh, nhạc và CSS hoặc dùng tài nguyên công khai qua HTTPS. Chỉ file index.html được deploy. Giữ nguyên HTML đầu vào, bản đã gắn Sheet nằm trong output.

```sh
node gen.cjs Normal mai-an
node gen.cjs Normal mai-an --deploy
```

Công cụ nhận `{{SHEET_URL}}`, `FORM_URL`, `data-url` của A11 và một số biến tương đương. Nếu không có form, công cụ thêm form A11 trước thẻ đóng body. Form tự viết cần gửi POST dùng FormData hoặc URLSearchParams với `name`, `attend` (yes/no), `message` và `id` tùy chọn. Chỉ báo thành công khi JSON trả về có `ok: true`. Nếu có nhiều URL Apps Script hoặc không nhận diện được form, hãy chỉ rõ điểm gửi bằng `{{SHEET_URL}}` và kiểm tra mã trước khi deploy.

## 5. Bàn giao và sửa đơn

- Bước deploy tạo project, Sheet và Web App. Khi thấy link, mở **Apps Script → setup → Run → Cho phép** bằng tài khoản tạo Sheet. Thực hiện một lần với Sheet mới. Google Sheet ở Drive của chủ tài khoản, không phụ thuộc thư mục của người gửi bộ nguồn.
- Mở link production khi chưa đăng nhập Google. Thử gửi một phản hồi có tên dễ nhận biết nếu chủ Sheet cho phép, rồi kiểm tra đúng dòng trong Sheet. HTTP 200 với tên trống chỉ chứng minh endpoint có phản hồi.
- Lấy link thiệp, Sheet và Apps Script trong `logs/<mã>.json`. Chỉ gửi link thiệp cho người được mời. Bản public nằm ở `Version-*/output/<mã>/public/index.html`.
- Sửa đúng config hoặc HTML nguồn rồi chạy lại cùng lệnh, mã và tài khoản. Lưu cả `logs/`, `scripts/sheets/`, `scripts/output-firebase/`, thư mục khách và output khi chuyển máy. Mất log có thể khiến không nối lại được đơn cũ.
- Nếu cần Firebase Hosting, cài `npm install -g firebase-tools`, chạy `firebase login` và kiểm tra `firebase login:list`. Thêm `--firebase --deploy` khi tạo đơn mới. Không cần Account ID Cloudflare cho nhánh này. Không tự chuyển hosting của đơn đã chạy.
- Nếu Google báo 403, kiểm tra đúng chủ Sheet, quyền Web App và bước setup. Nếu Cloudflare hết quota hoặc trùng mã, kiểm tra dashboard trước khi thử tài khoản hoặc tên mới. Không dùng project của người khác.
- `deploy-cf.sh` là bản gốc để deploy thủ công từ thư mục đã build. Nó có thể ghi đè project trùng tên và không tự cập nhật log. Ưu tiên chạy `gen.cjs`.

## 6. Hướng dẫn giao việc cho AI

Dán đoạn sau khi mở thư mục này bằng công cụ AI có quyền đọc và chạy mã.

> Đọc README.md và AUDIT.md. Dùng gen.cjs trong thư mục gốc. Xác nhận mẫu và kiểm tra trùng mã trong logs trước khi tạo khách. Chỉ hỏi lại nếu dữ liệu thiếu hoặc mâu thuẫn. Không đoán họ tên hoặc tự đổi năm. Tạo config riêng trong khach, giữ nguyên mẫu chung. Xác minh địa điểm, chuẩn hóa giờ và tính thứ từ ngày. Giữ nhạc mặc định nếu không có file riêng. Chạy preview và kiểm tra thông tin. Khi được yêu cầu deploy, dùng đúng tài khoản trong settings.local.json, báo ngay link Sheet và Apps Script để chủ tài khoản chạy setup. Đối chiếu link production với bản build, báo riêng trạng thái form và lưu log. Không chia sẻ token hay dữ liệu khách khác.

Ví dụ yêu cầu tiếp theo cho AI

> Tạo bản xem thử A11 cho khách mới theo thông tin tôi gửi. Đưa đoạn cảm ơn vào LOI_CAM_ON, lấy 20 giây đầu file MP3 và giảm âm ở giây cuối. Chỉ deploy khi tôi xác nhận.
