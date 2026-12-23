# Mẫu A07: thiệp mời kỷ yếu (hướng dẫn cho AI)

Thiệp vintage hồng pastel: bì thư mở ra, tấm thiệp vàng "Save the date", khung oval, đĩa nhạc, rồi Location Guide, Contact me và form xác nhận có ảnh người tách nền viền trắng. Mỗi khách là một file `index.html` tự chứa (nhạc, ảnh nhúng sẵn).

## Việc của AI khi nhận một đơn

1. Lấy thông tin khách. Thiếu thì hỏi một lần, không tự bịa:
   `HO_TEN`, `TEN_GOI`, `SDT`, `GIO`, `NGAY` (dd/mm/yyyy), `TRUONG`, `DIA_CHI`. Không bắt buộc: `FACEBOOK`, `THU`.
2. Tạo `khach/<TEN_DU_AN>/config.json` (xem mẫu bên dưới) và đặt ảnh, nhạc của khách vào cùng thư mục.
3. Chạy: `sh tao-thiep.sh khach/<TEN_DU_AN>/config.json --cf --deploy`
4. Báo link thiệp, link Sheet, và nhắc chủ thiệp bước Allow (mục "Sheet" bên dưới).
5. Mở thử bản live (hoặc chụp màn hình) trước khi báo xong. Đừng chỉ tin lệnh chạy không lỗi.

`TEN_DU_AN`: 6-30 ký tự, chữ thường, số, gạch ngang, ví dụ `thiepbyhan-baonhi`. Trùng tên thì dùng lại đúng Sheet và project cũ.

### config.json

```json
{
  "TEN_DU_AN": "thiepbyhan-tenkhach",
  "HO_TEN": "Nguyễn Bảo Nhi",
  "TEN_GOI": "Bảo Nhi",
  "SDT": "0355618040",
  "GIO": "10:00 - 11:30",
  "NGAY": "24/01/2027",
  "THU": "",
  "TRUONG": "Trường THPT Chu Văn An",
  "DIA_CHI": "Quốc lộ 1K, Biên Hòa, Đồng Nai",
  "MAPS_URL": "https://www.google.com/maps/search/?api=1&query=<tên trường + địa chỉ, đã mã hóa URL>",
  "FACEBOOK": ""
}
```

- `TEN_GOI` hiện trên thiệp vàng, chia 2 dòng (từ cuối xuống dòng 2) và lấy 2 chữ cái viết tắt cho con dấu, đĩa nhạc. Tên 1 từ thì chỉ 1 dòng.
- `GIO` hiện nguyên văn như bạn điền, nên điền sẵn dạng khách muốn ("10:00 - 11:30", "9h").
- `THU` để trống thì tự tính từ `NGAY`.
- `FACEBOOK` trống thì ô Facebook trong Contact me tự biến mất.
- `GIO_HEN` (tùy chọn): danh sách khung giờ, ví dụ `["9h30","10h","10h30","11h","11h30","12h"]`. Có thì thiệp có thêm section "Giờ hẹn" và giờ theo link của từng khách: `?query=A01` là khung 1, `?query=A02` là khung 2, ... (A01 đến A99, theo thứ tự trong danh sách). Giờ ở thiệp vàng, Location Guide, màn cảm ơn đổi theo, section Giờ hẹn tô sáng khung của khách. Link không có `?query` thì hiện `GIO` chung (nên điền dạng khoảng, ví dụ "9h30 - 12h"). Có thể đặt mã riêng bằng object `{"A01":"9h30","VIP":"10h"}`. Không có `GIO_HEN` thì không có section này.
- Khi khách mở bằng `?query=`, tên trong Sheet được ghi kèm khung giờ, ví dụ "Lan (10h30)", để chủ thiệp thấy ai hẹn giờ nào.
- Không dùng các ký tự `< > " \` và dấu backtick trong chữ. `SHEET_URL` và `HOST` do `tao-thiep.sh` tự ghép, không cần điền.

## Ảnh và nhạc của khách

Đặt trong `khach/<TEN_DU_AN>/`:

| File | Vị trí trên thiệp | Ghi chú |
|---|---|---|
| `anh1.*` | khung oval | ảnh dọc, tự cắt 368x516, giữ phần mặt |
| `anh2.*` | trong phong bì hồng | ảnh ngang, tự cắt 416x300 |
| `anh3.*` | người đứng trên mép form xác nhận | tự tách nền + viền trắng + cắt ngang thân |
| `nhac.mp3` | nhạc nền | không có thì dùng nhạc mặc định |
| `mau.css` | đổi màu | tùy chọn |

Chấp nhận jpg, png, webp. Khách không muốn chèn ảnh thì cứ không đặt file, build tự phối lại: khung oval thành monogram chữ viết tắt + mũ tốt nghiệp + "CLASS OF <năm>", ảnh phong bì thành tờ thư kem "Thanh xuân", ảnh người trên form ẩn và tiêu đề "Xác nhận tham dự" căn giữa. Có ảnh nào thì ô đó dùng ảnh, thiếu ô nào thì ô đó tự phối lại. **Không bao giờ dùng ảnh của khách khác để lấp chỗ trống.**

### Đổi ảnh nhanh cho khách đã có

```
sh thay-hinh.sh <TEN_DU_AN> [--oval a.jpg] [--phongbi b.jpg] [--nguoi c.png] [--deploy]
```

Script chép ảnh vào đúng chỗ, cất ảnh cũ vào `khach/<ten>/goc/`, dựng lại và deploy nếu có `--deploy`. Chỉ chạy được với khách đã qua `tao-thiep.sh` (cần `output/<ten>/config.day-du.json`).

### Ảnh người tách nền (phần dễ hỏng nhất)

- Tốt nhất: ảnh chụp phông trơn, hoặc PNG/WebP **đã tách nền sẵn** (script dùng luôn kênh trong suốt, chỉ thêm viền trắng). Ảnh nền rối thì tách tự động không sạch.
- Kết quả nằm ở `khach/<ten>/anh3-da-tach.webp`, kèm `anh3-da-tach.webp.preview.png`. **Luôn mở file preview xem viền** rồi mới deploy.
- Áo trắng bị thủng hoặc còn sót nền: chạy tay `python -X utf8 scripts/tach-nen.py anh.png out.webp --keep "x,y x,y x,y" --drop "x,y x,y x,y" --bottom 0.88`, rồi đặt `out.webp` thành `khach/<ten>/anh3-da-tach.webp` và chạy lại `build.sh`. Tọa độ là pixel ảnh gốc.
- Build chỉ tách lại khi ảnh nguồn `anh3.*` mới hơn `anh3-da-tach.webp`.
- Ảnh không có sẵn kênh trong suốt thì tách bằng AI (`rembg`, model `u2net_human_seg`, giữ đủ tay chân kể cả nền rối như thác nước). Chưa có rembg thì tự rơi về grabCut, chỉ hợp ảnh phông trơn. Ép dùng grabCut bằng `--grabcut`. Model isnet-general-use từng làm mất cả cánh tay, đừng dùng.
- Cần Python có `opencv-python-headless pillow numpy "rembg[cpu]"` (rembg tải model khoảng 170 MB lần đầu). Chỉ cắt khung và tách nền, không chỉnh mặt hay dáng người.

## Các file trong thư mục

| File | Việc |
|---|---|
| `index.html` | template có chỗ trống `{{...}}` (chữ HTML) và `[[...]]` (chữ trong chuỗi JS). Sửa thiết kế ở đây |
| `index.goc.html` | bản gốc có sẵn nội dung của bé Bảo Nhi. Không sửa, không dùng để deploy |
| `build.sh` | ghép config + ảnh vào template, ra `output/<ten>/public/index.html` |
| `tao-thiep.sh` | chạy cả chuỗi: kiểm tra config, tạo Sheet, dựng, deploy |
| `tao-sheet.sh`, `Code.gs`, `appsscript.json` | tạo Sheet và Apps Script nhận xác nhận |
| `tao-project.sh` | chỉ dùng khi host Firebase (không dùng với `--cf`) |
| `thay-hinh.sh` | đổi ảnh nhanh |
| `scripts/tach-nen.py` | tách nền + viền trắng |
| `../deploy-cf.sh` | đưa lên Cloudflare Pages, link `https://<TEN_DU_AN>.pages.dev` |

Sửa đơn khách yêu cầu chỉnh chữ nhỏ: sửa trực tiếp `output/<ten>/public/index.html` rồi `sh ../deploy-cf.sh output/<ten>`. Nhớ rằng chạy lại `build.sh` sẽ ghi đè các sửa tay đó.

## Sheet nhận xác nhận

- `tao-thiep.sh` tạo Sheet + Apps Script cho khách và ghi `SHEET_URL` vào thiệp. Chạy lại cùng `TEN_DU_AN` thì giữ nguyên Sheet.
- **Khách mới phải làm 1 lần:** mở link script do lệnh in ra, chọn hàm `setup`, bấm Run, rồi Allow. Chưa làm thì thiệp báo "Chưa gửi được" khi khách bấm xác nhận.
- Nút "Xác nhận" có vòng quay khi đang gửi, báo lỗi và mở lại nút nếu mạng hỏng.
- Muốn dùng lại Sheet cũ cho thiệp dựng lại ở mẫu khác: chép `sheets/<ten>/` sang thư mục `sheets/` của mẫu mới trước khi chạy.

## Tài khoản và lỗi hay gặp

- Cloudflare (`wrangler`), Sheet (`clasp`) đều phải đăng nhập đúng tài khoản trong `TK_SHEET` ở `tao-thiep.sh`. Kiểm tra bằng `wrangler whoami` và `clasp show-authorized-user`. Không tự đăng xuất hay đổi tài khoản khi chưa hỏi.
- `Authentication error 10000` khi liệt kê project: wrangler nhớ nhầm account. Đặt `CLOUDFLARE_ACCOUNT_ID` đúng cho lần chạy đó.
- `8000027`: tài khoản Cloudflare đầy số project. Không tự xóa project nào, hỏi chủ.
- `8000000 unknown error` hoặc `Không đọc được danh sách project Cloudflare`: thường là lỗi tạm. Kiểm tra `wrangler pages project list`, project đã tạo thì chạy lại riêng `sh ../deploy-cf.sh output/<ten>`.
- Link live có thể chậm vài giây sau deploy, đợi rồi kiểm tra lại.
- Yêu cầu xóa chữ hay đổi nội dung của một khách cụ thể chỉ sửa trong `output/<ten>/`, không sửa template, trừ khi chủ bảo đổi cho mọi khách.
