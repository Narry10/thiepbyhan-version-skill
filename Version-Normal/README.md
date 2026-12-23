# Version-Normal

Mỗi khách có một thư mục riêng, ví dụ `Version-Normal/ABC/index.html`. Nhúng nhạc, ảnh và CSS trong HTML hoặc dùng URL công khai. Hosting chỉ nhận một file `index.html`.

## Chạy từ D:\Thiepbyhan

Trong PowerShell dùng lệnh sau.

```powershell
node Version-Normal/tao-thiep.cjs "ABC"
```

Trong Git Bash có thể dùng lệnh tương đương.

```sh
sh Version-Normal/tao-thiep.sh "ABC"
```

Thay ABC bằng tên thư mục. Giữ dấu ngoặc kép nếu có khoảng trắng. Thêm `--check` cuối lệnh để kiểm tra HTML và xem mã dự án mà không sửa file, tạo Sheet hoặc deploy.

Máy cần Node.js, Git Bash trên Windows, Firebase CLI và clasp. Đăng nhập trước bằng `firebase login` và `clasp login`. Dùng tài khoản có quyền truy cập thư mục Drive của A11 trong `scripts/Code.gs`. Bật [Apps Script API](https://script.google.com/home/usersettings) cho tài khoản tạo Sheet.

## Đơn mới

1. Công cụ đọc HTML, lấy tên thư mục làm mã dự án. Ví dụ thư mục `Trà Mi` cho mã `thiepbyhan-trami`. Nếu mã đã thuộc dự án khác, đổi tên thư mục trước khi tạo. Không deploy đè lên dự án Firebase có sẵn ngoài hệ thống này.
2. Tạo Firebase project, chạy `scripts/tao-sheet.sh` để tạo Google Sheet và triển khai Apps Script, thay URL trong file khách rồi deploy Firebase Hosting. Nếu có `{{FIREBASE_CONFIG}}`, công cụ lấy cấu hình Web App theo A11.
3. Với Sheet mới, mở link Apps Script in ra, chọn **setup → Run → Allow** một lần. Sau đó thử gửi xác nhận và kiểm tra Sheet trước khi giao khách. Trạng thái deploy chỉ phản ánh Firebase Hosting.
4. Khi sửa, giữ nguyên tên thư mục và chạy lại cùng lệnh. Công cụ dùng lại Sheet và project. Chạy từng đơn lần lượt.

## Form xác nhận

- Ưu tiên `{{SHEET_URL}}`. Công cụ cũng nhận `data-url` của A11, `FORM_URL` của A07, `SHEET_URL` và một số biến URL tương tự. Kiểm tra URL Apps Script cũ đúng là nơi gửi xác nhận trước khi thay.
- Với form có mã gửi riêng, gửi POST dạng FormData hoặc URLSearchParams gồm `name`, `attend` (yes/no), `message` và `id` tùy chọn để cập nhật phản hồi trên cùng thiết bị. Kiểm tra JSON trả về có `ok: true`.
- Nếu có một form cơ bản với name và attend (yes/no) chưa có xử lý gửi, công cụ gắn xử lý gửi. Nếu chưa có form, công cụ thêm khối A11 ngay trước `</body>`. Kiểm tra bố cục thiệp custom sau khi thêm. Nếu form không nhận diện được hoặc có nhiều URL Apps Script, công cụ dừng để tránh gửi nhầm.

## File quản lý

- `log.json` tổng hợp theo mã dự án. Mỗi mục có tên thư mục, link thiệp, Sheet, Apps Script, endpoint, Firebase Console, đường dẫn file, trạng thái và thời điểm deploy thành công gần nhất.
- `output/<mã>/config.json` lưu cấu hình. `original.html` giữ bản trước lần thay đổi đầu tiên. Chỉ `public/index.html` được đưa lên hosting.
- Giữ lại `scripts/sheets/`, `output/` và `log.json` khi sao lưu hoặc chuyển máy. Không chia sẻ thư mục quản lý với khách.
- Kiểm tra tự động ngoại tuyến bằng `node Version-Normal/scripts/test.cjs`.
