#!/bin/sh
# Cách dùng:  sh build.sh              (đọc config.json)
#             sh build.sh khach2.json  (đọc file config khác)
# THU trong config: để "" thì tự tính từ NGAY; muốn ghi khác thì điền, ví dụ "Thứ Bảy".
# GIO_HEN trong config (tuỳ chọn): danh sách khung giờ, ví dụ ["9h30","10h","10h30","11h","11h30","12h"].
#   Khách mở link ?query=A01 thấy khung thứ 1, ?query=A02 khung thứ 2, ... (A01-A99, theo thứ tự).
#   Thêm 1 section "Giờ hẹn" liệt kê các khung và tô sáng khung của khách; giờ ở thiệp vàng, Location Guide
#   và màn cảm ơn đổi theo. Muốn đặt mã riêng: dùng object {"A01":"9h30","VIP":"10h"}.
#   Không có GIO_HEN thì không có section này. GIO vẫn là giờ chung hiện khi không có ?query (vd "9h30 - 12h").
# FACEBOOK trong config (tuỳ chọn): tên hiển thị ở ô liên hệ. Để trống thì bỏ dòng Facebook.
#
# Phần riêng của từng khách: khach/<TEN_DU_AN>/
#   anh1.*   ảnh trong khung oval (dọc, tự cắt 368x516)
#   anh2.*   ảnh trong phong bì (ngang, tự cắt 416x300)
#   anh3.*   ảnh người đứng trên form xác nhận, CẮT NỀN + VIỀN TRẮNG tự động
#            (ảnh chụp phông trơn, hoặc PNG/WebP đã tách nền sẵn đều được)
#            Kết quả cất ở anh3-da-tach.webp. Nếu tách chưa đẹp: xem scripts/tach-nen.py
#            (--keep / --drop / --bottom), tự chạy rồi đặt file ra anh3-da-tach.webp.
#   nhac.mp3 đổi nhạc,  mau.css đổi màu (tuỳ chọn)
#   Thiếu ảnh nào thì ô đó để trống, không dùng ảnh của khách khác.
# Đổi ảnh nhanh:  sh thay-hinh.sh <TEN_DU_AN> --oval a.jpg --phongbi b.jpg --nguoi c.jpg [--deploy]
cd "$(dirname "$0")" || exit 1
node - "${1:-config.json}" <<'JS'
const fs = require('fs'), os = require('os'), path = require('path'), { spawnSync } = require('child_process');
const die = m => { console.error('\n' + m + '\n'); process.exit(1) };
const file = process.argv[2];
let c;
try { c = JSON.parse(fs.readFileSync(file, 'utf8').replace(/^\uFEFF/, '')) }
catch (e) { die(`Không đọc được ${file}: ${e.message}`) }

const val = v => String(v ?? '').trim();
const TEXT = ['HO_TEN', 'TEN_GOI', 'SDT', 'GIO', 'NGAY', 'TRUONG', 'DIA_CHI', 'MAPS_URL'];
const FB = ['apiKey', 'authDomain', 'projectId', 'storageBucket', 'messagingSenderId', 'appId'];
const fb = c.FIREBASE || {};
const cf = c.HOST === 'cloudflare';
const missing = [
  ...TEXT.filter(k => !val(c[k])),
  ...(val(c.SHEET_URL) ? [] : ['SHEET_URL  (Apps Script > Deploy > Web app, link kết thúc bằng /exec)']),
  ...(cf ? [] : FB).filter(k => !val(fb[k])).map(k => `FIREBASE.${k}`)
];
if (missing.length) die(`Bạn còn thiếu trong ${file}, vui lòng điền rồi chạy lại:\n  - ` + missing.join('\n  - '));

const hen = c.GIO_HEN == null ? {} : Array.isArray(c.GIO_HEN)
  ? Object.fromEntries(c.GIO_HEN.map((g, i) => ['A' + String(i + 1).padStart(2, '0'), val(g)]))
  : Object.fromEntries(Object.entries(c.GIO_HEN).map(([k, g]) => [val(k).toUpperCase(), val(g)]));
for (const [k, g] of Object.entries(hen)) {
  if (!g || /[<>"`\\']/.test(g)) die(`GIO_HEN: khung giờ của ${k} trống hoặc có ký tự < > " ' \` \\`);
  if (!/^[A-Z0-9_-]{1,12}$/.test(k)) die(`GIO_HEN: mã ${k} chỉ gồm chữ, số, - và _`);
}
for (const k of TEXT.concat('SHEET_URL', 'THU', 'FACEBOOK'))
  if (k !== 'MAPS_URL' && c[k] != null && /[<>"`\\]/.test(c[k])) die(`${k} không được chứa các ký tự < > " \` \\`);
const sheet = val(c.SHEET_URL), maps = val(c.MAPS_URL), id = val(cf ? c.TEN_DU_AN : fb.projectId);
if (!/^https:\/\/script\.google\.com\/.+\/exec$/.test(sheet)) die('SHEET_URL phải có dạng https://script.google.com/macros/s/.../exec');
if (!/^https:\/\//.test(maps)) die('MAPS_URL phải bắt đầu bằng https://');
if (!/^[a-z0-9-]+$/.test(id)) die('TEN_DU_AN / FIREBASE.projectId không hợp lệ');

const m = /^(\d{1,2})\/(\d{1,2})\/(\d{4})$/.exec(val(c.NGAY));
const d = m && new Date(Date.UTC(+m[3], m[2] - 1, +m[1]));
if (!d || d.getUTCDate() !== +m[1] || d.getUTCMonth() !== m[2] - 1) die('NGAY phải là ngày có thật, dạng dd/mm/yyyy');
const dd = m[1].padStart(2, '0'), mm = m[2].padStart(2, '0');
const thuLich = ['Chủ Nhật', 'Thứ Hai', 'Thứ Ba', 'Thứ Tư', 'Thứ Năm', 'Thứ Sáu', 'Thứ Bảy'][d.getUTCDay()];
const thu = val(c.THU) || thuLich;
const sdtSo = val(c.SDT).replace(/[^\d+]/g, '');
const tu = val(c.TEN_GOI).normalize().split(/\s+/);

const html = s => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
const js = s => s.replace(/\\/g, '\\\\').replace(/'/g, "\\'").replace(/</g, '\\x3c').replace(/[\r\n]+/g, ' ');

// tên trên tấm thiệp vàng: 2 dòng, dòng 1 lệch trái, dòng 2 lệch phải; chữ tự nhỏ lại nếu tên dài
const dong = tu.length === 1 ? [tu[0], ''] : [tu.slice(0, -1).join(' '), tu[tu.length - 1]];
const co = t => Math.min(92, Math.floor(215 / (0.42 * Math.max(t.length, 1))));
const tenChu = (dong[1]
  ? [[dong[0], 448, 462], [dong[1], 494, 532]]
  : [[dong[0], 470, 500]])
  .map(([t, x, y]) => `<text x="${x}" y="${y}" class="s" font-size="${co(t)}">${html(t)}</text>`).join('');

const raw = {
  HO_TEN: val(c.HO_TEN), TEN_GOI: val(c.TEN_GOI), TRUONG: val(c.TRUONG), DIA_CHI: val(c.DIA_CHI), GIO: val(c.GIO),
  THU: thu, NGAY: `${dd}/${mm}/${m[3]}`, NGAY_CHAM: `${dd}.${mm}.${m[3]}`, NGAY_NGAN: `${dd}.${mm}`, NAM: m[3],
  MAPS_URL: maps, SDT_SO: sdtSo, SDT_DEP: sdtSo.replace(/^(\d{4})(\d{3})(\d{3})$/, '$1 $2 $3'),
  CHU_TAT: tu.slice(-2).map(w => w[0]).join('').toLocaleUpperCase('vi'),
  FACEBOOK: val(c.FACEBOOK), SHEET_URL: sheet
};

// ---- ảnh ----
const rieng = `khach/${id}`;
const tim = ten => ['webp', 'png', 'jpg', 'jpeg'].map(e => `${rieng}/${ten}.${e}`).find(f => fs.existsSync(f));
const mime = f => /png$/.test(f) ? 'png' : /webp$/.test(f) ? 'webp' : 'jpeg';
function nen(f, w, h) { // cắt kín khung w×h (lệch lên trên một chút để giữ mặt), nén webp
  const tmp = path.join(os.tmpdir(), `a07-${process.pid}-${path.basename(f)}.webp`);
  const vf = `scale=${w}:${h}:force_original_aspect_ratio=increase,crop=${w}:${h}:(iw-${w})/2:(ih-${h})*0.15`;
  const r = spawnSync('ffmpeg', ['-y', '-loglevel', 'error', '-i', f, '-vf', vf, '-frames:v', '1', '-quality', '82', tmp], { encoding: 'utf8' });
  if (r.error || r.status !== 0) {
    console.log(`CHÚ Ý: không chạy được ffmpeg (${(r.error && r.error.message) || r.stderr.trim()}), dùng ảnh gốc ${f}`);
    return `data:image/${mime(f)};base64,` + fs.readFileSync(f).toString('base64');
  }
  const b = fs.readFileSync(tmp); fs.unlinkSync(tmp);
  return 'data:image/webp;base64,' + b.toString('base64');
}
// anh3: cắt nền + viền trắng, cất ở anh3-da-tach.webp (không tách lại nếu ảnh nguồn không đổi)
function nguoi() {
  const da = `${rieng}/anh3-da-tach.webp`, nguon = tim('anh3');
  if (nguon && (!fs.existsSync(da) || fs.statSync(da).mtimeMs < fs.statSync(nguon).mtimeMs)) {
    let ok = false;
    for (const py of ['python', 'python3', 'py']) {
      const r = spawnSync(py, ['-X', 'utf8', '-I', 'scripts/tach-nen.py', nguon, da, '--bottom', '0.88'], { encoding: 'utf8' });
      if (r.status === 0) { ok = true; console.log(`Đã tách nền ${nguon} -> ${da}\n  Mở ${da}.preview.png để xem viền. Chưa đẹp thì chạy scripts/tach-nen.py với --keep/--drop.`); break }
      if (!r.error && r.stderr) { console.log('CHÚ Ý: tách nền lỗi: ' + r.stderr.trim().split('\n').pop()); break }
    }
    if (!ok) console.log('CHÚ Ý: chưa tách được nền (cần: pip install opencv-python-headless pillow numpy). Ảnh người sẽ bị ẩn.');
  }
  return fs.existsSync(da) ? 'data:image/webp;base64,' + fs.readFileSync(da).toString('base64') : '';
}
const a1 = tim('anh1'), a2 = tim('anh2'), a3 = nguoi();
console.log(a1 ? `Ảnh oval: ${a1}` : `Không có ${rieng}/anh1.* -> khung oval để trống`);
console.log(a2 ? `Ảnh phong bì: ${a2}` : `Không có ${rieng}/anh2.* -> ảnh phong bì để trống`);
console.log(a3 ? 'Ảnh người tách nền: có' : `Không có ${rieng}/anh3.* -> ẩn ảnh người trên form`);
const ten = raw.TEN_GOI;
// Không có ảnh: phối lại thành khung chữ, không để ô trống
const CHU = html(raw.CHU_TAT), NAMSTR = html(raw.NAM);
raw.OVAL = a1 ? `<image href="${nen(a1, 368, 516)}" x="148" y="589" width="184" height="258" preserveAspectRatio="xMidYMid slice"/>`
  : `<defs><linearGradient id="ovg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#f8eae6"/><stop offset="1" stop-color="#ebd0cb"/></linearGradient></defs>`
  + `<rect x="148" y="589" width="184" height="258" fill="url(#ovg)"/>`
  + `<ellipse cx="240" cy="718" rx="76" ry="111" fill="none" stroke="#a06a61" stroke-opacity=".4" stroke-width="1.2"/>`
  + `<use href="#cap" x="212" y="646" width="56" height="42"/>`
  + `<text x="240" y="752" class="s" font-size="${CHU.length > 2 ? 64 : 84}" fill="#a06a61" text-anchor="middle">${CHU}</text>`
  + `<text x="240" y="796" class="p" font-size="15" fill="#a06a61" letter-spacing="3" text-anchor="middle">CLASS OF ${NAMSTR}</text>`;
raw.PHONGBI = a2 ? `<image href="${nen(a2, 416, 300)}" x="108" y="378" width="208" height="150" preserveAspectRatio="xMidYMid slice" transform="rotate(-4.6 212 453)"/>`
  : `<g transform="rotate(-4.6 212 453)"><rect x="100" y="370" width="224" height="170" fill="#fbf1e7"/>`
  + `<use href="#cap" x="186" y="390" width="52" height="39"/>`
  + `<text x="212" y="472" class="s" font-size="38" fill="#a06a61" text-anchor="middle">Thanh xuân</text></g>`;
raw.NGUOI_CLASS = a3 ? '' : ' no';
raw.NGUOI = a3 ? `<img alt="${html(ten)}" src="${a3}">` : '';
raw.TEN_CHU = tenChu;
raw.SLOT_CHIPS = Object.entries(hen).map(([k, g]) => `<li data-k="${k}">${html(g)}</li>`).join('');
raw.SLOTS_JSON = JSON.stringify(hen);
const THO = new Set(['NGUOI_CLASS', 'OVAL', 'PHONGBI', 'NGUOI', 'TEN_CHU', 'SLOT_CHIPS']); // đã là HTML/SVG, không escape lại

let trang = fs.readFileSync('index.html', 'utf8');
if (!raw.FACEBOOK) trang = trang.replace(/<!--fb-->[\s\S]*?<!--\/fb-->/, '');
trang = trang.replace(/<!--\/?fb-->/g, '');
if (!Object.keys(hen).length) trang = trang.replace(/<!--slots-->[\s\S]*?<!--\/slots-->/, '');
trang = trang.replace(/<!--\/?slots-->/g, '');
if (Object.keys(hen).length) console.log('Giờ hẹn theo query: ' + Object.entries(hen).map(([k, g]) => `${k}=${g}`).join(', '));
trang = trang.replace(/\{\{(\w+)\}\}/g, (_, k) => k in raw ? (THO.has(k) ? raw[k] : html(raw[k])) : die(`Template có {{${k}}} nhưng build.sh chưa biết giá trị`))
  .replace(/\[\[(\w+)\]\]/g, (_, k) => k in raw ? js(raw[k]) : die(`Template có [[${k}]] nhưng build.sh chưa biết giá trị`));

if (process.env.CHI_KIEM_TRA) process.exit(0);

if (fs.existsSync(`${rieng}/nhac.mp3`)) {
  const nhac = fs.readFileSync(`${rieng}/nhac.mp3`).toString('base64');
  trang = trang.replace(/(<audio id="bgm" src=")data:audio\/mpeg;base64,[A-Za-z0-9+\/=]+/, (_, a) => a + 'data:audio/mpeg;base64,' + nhac);
  console.log('Đã thay nhạc riêng');
}
if (fs.existsSync(`${rieng}/mau.css`)) {
  trang = trang.replace('</body>', () => `<style>\n${fs.readFileSync(`${rieng}/mau.css`, 'utf8')}</style>\n</body>`);
  console.log('Đã áp màu riêng');
}
const out = `output/${id}`;
fs.mkdirSync(`${out}/public`, { recursive: true });
fs.writeFileSync(`${out}/public/index.html`, trang);
fs.writeFileSync(`${out}/firebase.json`, JSON.stringify({ hosting: { public: 'public', ignore: ['firebase.json', '**/.*', '**/node_modules/**'] } }, null, 2) + '\n');
fs.writeFileSync(`${out}/.firebaserc`, JSON.stringify({ projects: { default: id } }, null, 2) + '\n');

console.log(`Đã tạo ${out}/public/index.html (${(trang.length / 1048576).toFixed(2)} MB)`);
console.log(`Ngày: ${thu}, ${raw.NGAY}`);
if (thu.normalize().toLowerCase() !== thuLich.toLowerCase())
  console.log(`CHÚ Ý: theo lịch, ${raw.NGAY} là ${thuLich}, nhưng thiệp đang ghi "${thu}" (lấy từ THU).`);
console.log(cf ? `Deploy: sh ../deploy-cf.sh ${out}` : `Deploy: cd "${process.cwd().replace(/\\/g, '/')}/${out}" && firebase deploy --only hosting`);
JS
