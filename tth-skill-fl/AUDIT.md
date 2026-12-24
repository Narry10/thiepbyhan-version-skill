# Rà soát bộ nguồn TTH

Bản đóng gói ngày 21/12/2026. Chỉ điều chỉnh bản sao trong tth-skill-fl. Các đơn đang hoạt động và các thư mục nguồn giữ nguyên.

| Phát hiện | Xử lý trong bản chia sẻ |
|---|---|
| A07 chỉ có HTML của một khách | Thay tên, ngày, giờ, điện thoại, địa chỉ, ảnh cá nhân và link bằng dữ liệu từ config. Bỏ sơ đồ tĩnh và dòng Facebook của khách cũ. Giữ nút chỉ đường, bổ sung ảnh và nhạc tùy chọn. |
| Không có Version-A08 | Ghi rõ tình trạng trong thư mục A08. Không dùng một mẫu khác thay thế. |
| A09–A12 có nhiều bản script tạo Sheet, tạo Firebase và kiểm tra tài khoản khác nhau | Giữ build.sh riêng theo mẫu. Gom điều phối vào gen.cjs, dùng chung scripts/ cho Apps Script và Firebase. Các tao-thiep.sh gọi gen.cjs. |
| A10 có cách viết khác nhau cho tên file nhạc | Dùng đúng BaseMusic.mp3. Không mang theo các file nhạc riêng của từng khách. |
| A11 có lời cảm ơn riêng | Giữ LOI_CAM_ON trong cấu hình mẫu. |
| A12 có ảnh tùy chọn | Giữ logic nhận hai ảnh và ẩn ảnh khi thiếu. |
| Normal trước đây tự ghi đè HTML nguồn và có log riêng | Giữ bộ nhận diện form, xuất HTML sang output. Dùng log chung theo mã. Tham số --deploy là bắt buộc để công khai thiệp. |
| Tài khoản và mã Drive cố định | Loại email, ID thư mục Drive gốc và hồ sơ xác thực. Đọc cấu hình từ máy người nhận. |
| Dữ liệu vận hành trộn với template | Không đóng gói đơn thật, log khách, cache Wrangler, .clasp.json, SDK config thật, bản HTML dự phòng hoặc thư mục Factory. |
| Tên miền thực tế có thể khác tên yêu cầu | Giữ nguyên deploy-cf.sh. Đọc tên miền từ đầu ra của script khi ghi log. |

## Cấu trúc

- `gen.cjs`, `settings.json`, `deploy-cf.sh`, `test.cjs` ở thư mục gốc.
- `Version-Axx/` gồm index.html, config.json, build.sh, tao-thiep.sh cho các mẫu có nguồn.
- `Version-Normal/` gồm ví dụ, bộ xử lý HTML và lệnh tương thích.
- `scripts/` chứa Code.gs, appsscript.json, tao-sheet.sh và tao-project.sh.
- Các thư mục preview, output, logs và sheets được tạo khi sử dụng.

## Phạm vi kiểm thử

Đã chạy build ngoại tuyến cho năm mẫu, thử nhạc riêng, hai ảnh ở A07 và A12, lời cảm ơn A11, form Normal. Kiểm tra script nhúng bằng trình phân tích JavaScript. Dùng CLI giả lập cho luồng Google Sheet, Pages, chạy lại A11 và Firebase A10. Không tạo hay thay đổi project thật khi đóng gói.

Chưa xác minh bằng tài khoản của người nhận hoặc kiểm tra trực quan mọi biến thể trên điện thoại. Cần kiểm tra tên dài ở A07 và A09, vị trí form của HTML custom, quyền Google, nhạc và bản đồ trước bàn giao. Chỉ sử dụng ảnh, font, nhạc và tài nguyên mà bạn được phép phân phối.

Khi gửi lại, nên dùng ZIP ban đầu. Sau khi vận hành, cả cấu hình khách, HTML, bản xem thử và log đều có thể chứa dữ liệu cá nhân. File .gitignore không lọc file khi nén thủ công.

## Bổ sung A13–A16 (23/12/2026)

- Thêm bốn mẫu A13, A14, A15, A16, mỗi mẫu gồm index.html (template), config.json demo, build.sh, tao-thiep.sh. `gen.cjs` và `test.cjs` đã nhận thêm bốn mẫu.
- Bản gốc A13 có nút "Sao chép lời xác nhận" và đoạn JS của nó bị nhân bản hàng chục lần, đã gỡ. Form các mẫu này gửi vào Sheet qua `SHEET_URL` và có vòng quay trên nút Xác nhận.
- A15 và A16 có lịch tự tính theo `NGAY` thay vì cố định tháng 12/2026.
- `build.sh` của bốn mẫu có cùng chỉnh sửa như A12 trong bộ này: kiểm tra `MAPS_URL`, thư mục `preview/` khi `TTH_PREVIEW`.
- Đã chạy `node test.cjs`: cả bốn mẫu build ngoại tuyến, thay nhạc riêng, không còn ô `{{...}}`, script nhúng không lỗi cú pháp. Chưa kiểm tra bằng tài khoản thật và chưa xem trên điện thoại thật.
- Chưa đồng bộ bản A12 mới nhất (bướm 3D, tùy chọn `BAY`) vào bộ này, A12 ở đây vẫn là bản cũ.
