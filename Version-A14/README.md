# Mẫu A14: khung hoa hồng, bướm (hướng dẫn cho AI)

Thiệp tốt nghiệp hồng pastel: màn mở bằng bướm, khung gương hoa, bướm bay, Location Guide, Contact me, form xác nhận.

Quy trình gen, deploy, sửa đơn, thêm mẫu: xem [../HUONG-DAN-AI.md](../HUONG-DAN-AI.md). Tóm tắt:

```sh
cd /d/Thiepbyhan/Version-A14
# 1. tạo khach/<TEN_DU_AN>/config.json (chép từ config.json mẫu), có nhạc thì thêm nhac.mp3
sh tao-thiep.sh khach/<TEN_DU_AN>/config.json --cf --deploy
```

## Đặc điểm của mẫu này

- Có: Location Guide, Contact me, form xác nhận. Tên hiện ở màn rèm, trang đầu.
- Cỡ chữ tên trang đầu tự co theo độ dài `HO_TEN` (ô `{{FS_TEN}}`), tên khoảng 15 ký tự trở xuống giữ cỡ gốc.
- Nhạc nằm trong thẻ `<audio id="bgm">`. Chưa có chỗ chèn ảnh riêng.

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
