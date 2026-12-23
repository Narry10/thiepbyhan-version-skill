# Mẫu A13: rèm kéo mở, mèo (hướng dẫn cho AI)

Thiệp tốt nghiệp màu xanh ngọc: màn rèm satin kéo mở, 3 chú mèo, vòng sáng lấp lánh, lời nhắn Location Guide / Contact me / Xác nhận tham dự.

Quy trình gen, deploy, sửa đơn, thêm mẫu: xem [../HUONG-DAN-AI.md](../HUONG-DAN-AI.md). Tóm tắt:

```sh
cd /d/Thiepbyhan/Version-A13
# 1. tạo khach/<TEN_DU_AN>/config.json (chép từ config.json mẫu), có nhạc thì thêm nhac.mp3
sh tao-thiep.sh khach/<TEN_DU_AN>/config.json --cf --deploy
```

## Đặc điểm của mẫu này

- Có: Location Guide, Contact me (số điện thoại bấm gọi được), form xác nhận gửi vào Sheet.
- `TEN_NGAN` (tùy chọn) là chữ trong "Gọi cho ..."; trống thì lấy từ cuối của `TEN_GOI`.
- Bản gốc bị nhân bản nút "Sao chép lời xác nhận" và đoạn JS của nó hàng chục lần; đã gỡ hẳn (form gửi thẳng vào Sheet).
- Nhạc nằm trong thẻ `<audio id="bgm">`. Chưa có chỗ chèn ảnh riêng của khách.

## File

| File | Việc |
|---|---|
| `index.html` | template có ô `{{...}}`. Sửa thiết kế ở đây |
| `index.goc.html` | bản gốc (tên Linh Đan). Không sửa, không deploy |
| `build.sh` | ghép config vào template ra `output/<ten>/public/index.html` |
| `tao-thiep.sh` | chạy cả chuỗi: kiểm tra, tạo Sheet, dựng, deploy |
| `tao-sheet.sh`, `Code.gs`, `appsscript.json` | Sheet + Apps Script nhận xác nhận |
| `config.json` | config mẫu (đổi `TEN_DU_AN` trước khi dùng) |

Khách mới phải chạy hàm `setup` → Run → Allow một lần trong link script do lệnh in ra.
