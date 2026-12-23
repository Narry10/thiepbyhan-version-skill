# Hướng dẫn cho AI: gen thiệp mới từ các mẫu A13 → A16 (và A12)

Mỗi khách là **một file `index.html` tự chứa** (nhạc, ảnh, font nhúng sẵn), đưa lên Cloudflare Pages ở `https://<TEN_DU_AN>.pages.dev`. Form xác nhận ghi vào Google Sheet riêng của khách qua Apps Script.

Mỗi mẫu có thư mục riêng: `Version-A13` (rèm + mèo), `Version-A14` (khung hoa hồng + bướm), `Version-A15` (nàng tiên xanh, lịch Save the Date), `Version-A16` (công chúa hồng, lịch trái tim). Xem `README.md` trong từng thư mục để biết khác biệt.

## 1. Quy trình gen thiệp mới (một lệnh)

**Bước 1. Lấy thông tin khách.** Thiếu mục bắt buộc thì hỏi một lần, không tự bịa:

| Khóa | Ví dụ | Ghi chú |
|---|---|---|
| `TEN_DU_AN` | `thiepbyhan-linhdan` | 6-30 ký tự, chữ thường, số, gạch ngang. **Giữ đúng tên khách yêu cầu.** Trùng tên thì dùng lại Sheet/project cũ |
| `HO_TEN` | `Trương Linh Đan` | tên đầy đủ |
| `TEN_GOI` | `Linh Đan` | tên thân mật (dùng ở lời chào, tên trang) |
| `SDT` | `0899123456` | A16 không hiện số này nhưng vẫn phải điền |
| `GIO` | `11:00` hoặc `10:00 - 11:30` | hiện nguyên văn |
| `NGAY` | `25/12/2026` | dd/mm/yyyy, phải là ngày có thật |
| `TRUONG` | `Trường THPT Bắc Ninh` | tên địa điểm |
| `DIA_CHI` | `Tỉnh Bắc Ninh` | |
| `MAPS_URL` | `https://www.google.com/maps/search/?api=1&query=...` | bắt buộc bắt đầu bằng `https://` |
| `THU` | để `""` | tự tính từ `NGAY`; chỉ điền khi khách muốn ghi khác |
| `TEN_NGAN` | `Đan` | tùy chọn, chỉ A13 ("Gọi cho Đan"); trống thì lấy từ cuối của `TEN_GOI` |

Không dùng các ký tự `< > " ' \` và dấu backtick trong chữ (build sẽ từ chối).

**Bước 2.** Tạo `Version-A1x/khach/<TEN_DU_AN>/config.json` (chép `config.json` mẫu trong thư mục mẫu rồi sửa). Có nhạc riêng thì đặt `nhac.mp3` cạnh nó (nên cắt khoảng 20-30 giây, ffmpeg).

**Bước 3. Chạy một lệnh** (ví dụ mẫu A15):

```sh
cd /d/Thiepbyhan/Version-A15
sh tao-thiep.sh khach/thiepbyhan-linhdan/config.json --cf --deploy
```

`tao-thiep.sh` tự làm 4 việc: (1) kiểm tra config, chưa tạo gì nếu config sai; (2) bỏ qua Firebase vì có `--cf`; (3) tạo Google Sheet + Apps Script (`tao-sheet.sh`, cần `clasp`); (4) dựng `output/<ten>/public/index.html` rồi deploy Cloudflare Pages. Bỏ `--deploy` nếu chỉ muốn dựng để xem trước. Kết quả: `logs/<ten>.json` (link web, link Sheet, link script) và `logs/<ten>.log`.

Chỉ dựng, không động tới Google/Cloudflare (dùng để thử): đặt thêm `"SHEET_URL": "https://script.google.com/macros/s/x/exec"` và `"HOST": "cloudflare"` vào một file config tạm rồi `sh build.sh file.json`. Ra `output/<ten>/public/index.html`. Xong thì xóa `output/<ten>` và `khach/<ten>` tạm.

**Bước 4. Báo cho chủ:** link thiệp, link Sheet, và nhắc: **Sheet mới phải mở link script → chọn hàm `setup` → Run → Allow (một lần)**. Chưa làm thì khách bấm Xác nhận sẽ báo "Chưa gửi được".

## 2. Quy trình deploy

- Deploy dùng `../deploy-cf.sh` (gọi sẵn bởi `--deploy`). Chạy riêng: `sh ../deploy-cf.sh output/<ten>` từ thư mục mẫu. Link: `https://<ten>.pages.dev`.
- **Kiểm tra tài khoản trước khi deploy:** `wrangler whoami`. Có 3 tài khoản Cloudflare, mỗi lần chỉ đăng nhập một cái. Khách mới dùng tài khoản đang đăng nhập (hiện là `hanthiep05`). **Sửa đơn cũ phải vào đúng tài khoản chứa project đó** (xem `tai-khoan-cloudflare-theo-thiep.md` trong bộ nhớ); nếu không, `deploy-cf.sh` sẽ TẠO project mới trùng tên ở tài khoản sai. Không biết thì hỏi, đừng đoán. Không tự `wrangler logout/login` khi chưa hỏi.
- Sau deploy: `curl -s "https://<ten>.pages.dev/?v=$RANDOM" -o /tmp/l.html; cmp /tmp/l.html output/<ten>/public/index.html`. Ngay sau deploy bộ nhớ đệm có thể trả bản cũ, đợi vài giây thử lại.
- Mở thử trang live (hoặc chụp bằng Edge headless) trước khi báo xong. Trong headless thường không bấm mở được rèm/bì thư và cuộn hay lệch, nên chụp bằng cửa sổ cao (`--window-size=390,2200`) và nói rõ phần nào chưa xem trên điện thoại thật.
- Lỗi hay gặp: `Authentication error 10000` (đặt `CLOUDFLARE_ACCOUNT_ID` đúng cho lệnh), `8000027` (tài khoản đầy project, hỏi chủ, không tự xóa), `8000000`/"Không đọc được danh sách project" (lỗi tạm, chạy lại riêng bước deploy).

## 3. Sửa đơn của khách đã gen

- Khách yêu cầu sửa chữ nhỏ: **chỉ sửa `output/<ten>/public/index.html`** rồi `sh ../deploy-cf.sh output/<ten>` (đúng tài khoản). Không sửa template. Chạy lại `build.sh` sẽ ghi đè các sửa tay đó.
- Đổi cho mọi khách thì mới sửa `index.html` (template) của mẫu. `index.goc.html` là bản gốc, không sửa, không deploy.
- Chuyển sang Sheet cũ khi gen ở mẫu khác: chép `sheets/<ten>/` của mẫu cũ sang `sheets/` của mẫu mới trước khi chạy `tao-thiep.sh`.

## 4. Thêm mẫu mới (A17...)

1. Đặt bản thiết kế vào `Version-A17/index.html`, giữ lại làm `index.goc.html`.
2. Thay chữ của khách trong `index.html` bằng ô `{{TEN}}` (xem danh sách ở `build.sh`: `HO_TEN, TEN_GOI, TEN_NGAN, SDT_SO, SDT_DEP, GIO, THU, NGAY, NGAY_CACH, NGAY_GIUA, NGAY_NGAN, NGAY_NGAN_CHAM, NGAY_SO, THANG, THANG_EN, NAM, GIO_BUOI, TRUONG, DIA_CHI, MAPS_URL, SHEET_URL, LICH_DAU, LICH_SO, LICH_JSON, FS_TEN`). Template có `{{X}}` mà build chưa biết thì build báo lỗi.
3. Lịch/ngày cứng trong mã (tháng, ngày tô, thứ) phải đổi thành ô tính sẵn. Xem A15, A16.
4. Nối form: `data-url="{{SHEET_URL}}"`, bỏ chữ "Bản demo/Trang chưa tự gửi", thêm vòng quay nút Xác nhận (class `ld`, xem A13).
5. Chép `build.sh, tao-*.sh, Code.gs, appsscript.json, config.json` từ mẫu gần nhất; sửa phần thay nhạc trong `build.sh` cho đúng chỗ nhạc của mẫu (thẻ `<audio id="bgm">` hoặc `new Audio('data:audio...')`).
6. Thử bằng bộ ca: tên dài, tên 1 từ, `GIO` dạng khoảng, thiếu trường, ngày sai, ký tự cấm, có và không có nhạc. Kiểm tra: không còn `{{...}}`, JS không lỗi cú pháp, không có `undefined`/`NaN`.
