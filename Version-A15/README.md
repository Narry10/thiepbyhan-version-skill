# Mẫu A15: nàng tiên xanh, Save the Date (hướng dẫn cho AI)

Thiệp tốt nghiệp xanh lá: bìa mở bằng chạm, bụi tiên lấp lánh, lịch Save the Date, Location Guide, Contact me, form xác nhận.

Quy trình gen, deploy, sửa đơn, thêm mẫu: xem [../HUONG-DAN-AI.md](../HUONG-DAN-AI.md). Tóm tắt:

```sh
cd /d/Thiepbyhan/Version-A15
# 1. tạo khach/<TEN_DU_AN>/config.json (chép từ config.json mẫu), có nhạc thì thêm nhac.mp3
sh tao-thiep.sh khach/<TEN_DU_AN>/config.json --cf --deploy
```

## Đặc điểm của mẫu này

- Lịch Save the Date tự tính theo `NGAY`: tên tháng tiếng Anh, thứ của ngày 1, số ngày, ô ngày hẹn tô sáng (`{{LICH_JSON}}`).
- Dòng giờ tự thêm buổi (sáng <11h, trưa 11-13h, chiều 13-18h, tối từ 18h) lấy từ `GIO`; `GIO` nên bắt đầu bằng giờ số, ví dụ `11:00`.
- Nhạc nằm trong `new Audio('data:audio/...')`. Chưa có chỗ chèn ảnh riêng.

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
