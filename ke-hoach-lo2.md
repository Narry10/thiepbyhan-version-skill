# Kế hoạch gen lô 2 (24/12/2026)

Tài khoản deploy: hanthiep05 (Cloudflare). Mã đơn đặt theo kiểu thiepbyhan-<tên>.
Thứ tự chạy (gấp trước): k7 (27/12) > k2, k5 (10/01) > k3 > k8 > k1 > k6.

| Khách | Mã đơn | Mẫu | Ngày giờ | Làm riêng |
|---|---|---|---|---|
| k1 Ngo Anh Uyen Nhi | thiepbyhan-uyennhi | A10 | 14/02/2027 (CN) 09:00 | bỏ bản A11 cũ trong danh sách chờ |
| k2 Phạm Cát Tường | thiepbyhan-cattuong | A11 | 10/01/2027 (CN) 10:00 | đổi lựa chọn "Mình bận mất rồi" thành "Bắt buộc phải tới nha" |
| k3 Phạm Thị Thu Trang | thiepbyhan-thutrang | A14 | 10/02/2027 10h hoặc 12h | thêm ?query=A01 (10h), A02 (12h) như A07 |
| k5 Vũ Hồng Anh | thiepbyhan-honganh | A13 | 10/01/2027 10:00 | không |
| k6 Phương Thảo | thiepbyhan-phuongthao | A11 | 14/03/2027 (CN) 10:00 | thay form RSVP bằng đồng hồ đếm ngược, "tốt nghiệp" thành "chụp kỷ yếu" |
| k7 Ngô Đinh Hồng Ngân | thiepbyhan-hongngan | A11 | 27/12/2026 (CN) 11:00 | không (GẤP) |
| k8 Lý Thị Trà | thiepbyhan-lytra | A11 | 23/01/2027 (T7) 09:00 - 11:00 | thay Location Guide bằng thư cảm ơn |

## Cách làm
1. Tạo khach/<id>/config.json cho 7 đơn.
2. Chạy tao-thiep.sh --cf (không --deploy) để dựng + tạo Sheet/Script.
3. Đơn có làm riêng: sửa file output/<id>/public/index.html bằng script patch, lưu ở khach/<id>/patch.py (build lại thì chạy lại patch).
4. Deploy bằng wrangler với CLOUDFLARE_ACCOUNT_ID của hanthiep05, kiểm tra trang live.
5. Ghi ket-qua-lo2.md: link thiệp, Sheet, Script (để mai bấm setup).

## Việc sửa mẫu
- A14: chép cơ chế ?query của A07 (data-gio + bảng giờ), không đụng mẫu gốc, chỉ vá trong output của k3. Giao cho khách 2 link: ...?query=A01 và ...?query=A02.
- A11 đếm ngược (k6): thay section tw-rsvp bằng ngày/giờ/phút/giây đếm tới 14/03/2027 10:00.
- A11 thư cảm ơn (k8): thay nút Chỉ đường bằng nội dung "Thank you for being a part of my youth. This January is my year book photoshoot and I really hope you can come." Giữ tên trường, giờ, ngày.
- A11 bắt buộc đến (k2): chỉ đổi chữ ở lựa chọn thứ hai, giá trị gửi vào Sheet là "yes".

## Cần bạn chốt (mình để mặc định, không chặn chạy)
1. Không thấy khách số 4, mình bỏ qua.
2. k1: giữ tên không dấu "Ngo Anh Uyen Nhi"? (mặc định: giữ nguyên)
3. k2: trường THPT Đào Duy Từ chưa rõ tỉnh nào (k6 ở Đồng Hới, Quảng Trị). Địa chỉ để trống tạm là "THPT Đào Duy Từ". Có cùng trường với k6 không?
4. k3: "10/1 hoặc 12/1" mình hiểu là 10h hoặc 12h. Giờ chung khi không có ?query: "10h - 12h".
5. k8: THPT Nguyễn Du ở huyện nào của Hà Nội?
6. Không có nhạc riêng: dùng nhạc mặc định từng mẫu.
