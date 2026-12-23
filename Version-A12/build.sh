#!/bin/sh
# Cách dùng:  sh build.sh              (đọc config.json)
#             sh build.sh khach2.json  (đọc file config khác)
# THU trong config: để "" thì tự tính từ NGAY; muốn ghi khác thì điền, ví dụ "Thứ Bảy".
cd "$(dirname "$0")" || exit 1
node - "${1:-config.json}" <<'JS'
const fs = require('fs');
const die = m => { console.error('\n' + m + '\n'); process.exit(1) };
const file = process.argv[2];
let c;
try { c = JSON.parse(fs.readFileSync(file, 'utf8').replace(/^\uFEFF/, '')) }
catch (e) { die(`Không đọc được ${file}: ${e.message}`) }

const val = v => String(v ?? '').trim();
const TEXT = ['HO_TEN', 'TEN_GOI', 'SDT', 'GIO', 'NGAY', 'TRUONG', 'DIA_CHI', 'MAPS_URL'];
const FB = ['apiKey', 'authDomain', 'projectId', 'storageBucket', 'messagingSenderId', 'appId'];
const fb = c.FIREBASE || {};
const cf = c.HOST === 'cloudflare'; // Cloudflare Pages: không cần Firebase
const missing = [
  ...TEXT.filter(k => !val(c[k])),
  ...(val(c.SHEET_URL) ? [] : ['SHEET_URL  (Apps Script > Deploy > Web app, link kết thúc bằng /exec)']),
  ...(cf ? [] : FB).filter(k => !val(fb[k])).map(k => `FIREBASE.${k}  (Firebase Console > Project settings > Your apps > Config)`)
];
if (missing.length) die(`Bạn còn thiếu trong ${file}, vui lòng điền rồi chạy lại:\n  - ` + missing.join('\n  - '));

for (const k of TEXT.concat('SHEET_URL', 'THU'))
  if (k !== 'MAPS_URL' && c[k] != null && /[<>"'`\\]/.test(c[k])) die(`${k} không được chứa các ký tự < > " ' \` \\`);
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

const data = {};
for (const k of TEXT) data[k] = val(c[k]).replace(/&/g, '&amp;');
Object.assign(data, {
  SDT_SO: val(c.SDT).replace(/[^\d+]/g, ''),
  THU: thu.replace(/&/g, '&amp;'),
  NGAY: `${dd}/${mm}/${m[3]}`, NGAY_CHAM: `${dd}.${mm}.${m[3]}`, NGAY_2SO: dd, THANG: String(+m[2]), NAM: m[3],
  SHEET_URL: sheet,
  FIREBASE_CONFIG: JSON.stringify(Object.fromEntries(Object.entries(fb).filter(([, v]) => val(v)))).replace(/</g, '\\u003c')
});

// chữ viết tắt lấy từ tên gọi: "Linh Đan" -> L và LĐ
const tu = val(c.TEN_GOI).normalize().split(/\s+/);
Object.assign(data, {
  HO_TEN_HOA: data.HO_TEN.toLocaleUpperCase('vi').replace(/&AMP;/g, '&amp;'),
  CHU_CAI: tu[0][0].toLocaleUpperCase('vi'),
  CHU_TAT: tu.slice(-2).map(w => w[0]).join('').toLocaleUpperCase('vi'),
  GIO_NGAN: data.GIO.split('-')[0].trim(),
  THU_HOA: data.THU.toLocaleUpperCase('vi'),
  SDT_DEP: data.SDT_SO.replace(/^(\d{4})(\d{3})(\d{3})$/, '$1 $2 $3')
});

const html = fs.readFileSync('index.html', 'utf8');

// phần riêng của từng khách: khach/<tên dự án>/
//   anh1.* (ảnh dưới ô liên hệ), anh2.* (ảnh cạnh ô xác nhận) - nên là ảnh đã tách nền; thiếu thì ẩn
//   nhac.mp3 (thay nhạc), mau.css (đổi màu)
const rieng = `khach/${id}`;
let trang = html;
if (cf) trang = trang.replace(/<script type="module">\s*import\{initializeApp\}[\s\S]*?<\/script>\s*/, '');
const MIME = { webp: 'webp', png: 'png', jpg: 'jpeg', jpeg: 'jpeg' };
for (const n of [1, 2]) {
  const ext = Object.keys(MIME).find(e => fs.existsSync(`${rieng}/anh${n}.${e}`));
  if (ext) data['ANH_' + n] = `data:image/${MIME[ext]};base64,` + fs.readFileSync(`${rieng}/anh${n}.${ext}`).toString('base64');
  console.log(ext ? `Ảnh ${n}: ${rieng}/anh${n}.${ext}` : `Không có ${rieng}/anh${n}.* -> ẩn ảnh ${n}`);
}
// BAY trong config (tuỳ chọn): khách không có ảnh 1 thì thay bằng bướm / cánh hoa bay. "buom", "hoa" hoặc "buom-hoa".
// Không đặt BAY thì như cũ: bỏ hẳn khối ảnh 1.
const bay = val(c.BAY).toLowerCase();
// Bướm 3D của mẫu A11: cánh + thân là ảnh webp trong assets/, cánh đập bằng rotateY. Bay qua lại gần hoa.
const BF = '<span class="t"><span class="w l"></span><span class="w"></span><span class="b"></span></span>';
// [cỡ px, trái %, trên px, biên độ ngang px, biên độ dọc px, chu kỳ bay s, trễ s, nhịp đập s]
const BAY_BUOM = [[70, 6, 112, 150, 30, 7.5, 0, .45], [54, 62, 74, -120, 26, 6.2, -2.1, .4], [44, 30, 150, 110, 22, 5.4, -3.3, .36]];
const MAU_HOA = ['#f6c6d2', '#f2a7b8', '#fbe0e6', '#f8b8c8', '#fad2da', '#f2a7b8', '#fbe0e6'];
const bayHtml = '<div class="tw-bay" aria-hidden="true">'
  + (bay.includes('buom') ? BAY_BUOM.map(([s, x, y, ax, ay, fd, dl, d]) => `<span class="bf" style="--s:${s}px;left:${x}%;top:${y}px;--ax:${ax}px;--ay:${ay}px;--fd:${fd}s;--dl:${dl}s;--d:${d}s">${BF}</span>`).join('') : '')
  + (bay.includes('hoa') ? MAU_HOA.map((cl, i) => `<i class="p" style="--c:${cl};--s:${10 + (i % 3) * 3}px;--x:${8 + i * 13}%;--dx:${i % 2 ? 40 : -40}px;--d:${(6 + i * 0.7).toFixed(1)}s;--dl:-${(i * 1.1).toFixed(1)}s"></i>`).join('') : '')
  + '</div>';
if (!data.ANH_1 && bay.includes('buom')) {
  const du = f => 'data:image/webp;base64,' + fs.readFileSync(f).toString('base64');
  trang = trang.replace('</head>', () => `<style>.tw-bay{--tw-wing:url(${du('assets/buom-canh.webp')});--tw-body:url(${du('assets/buom-than.webp')})}</style>\n</head>`);
}
if (!data.ANH_1 && /buom|hoa/.test(bay)) {
  trang = trang.replace(/<img alt="[^"]*" src="\{\{ANH_1\}\}">/, () => bayHtml);
  console.log('Ảnh 1: không có -> thay bằng ' + bay + ' bay');
} else if (!data.ANH_1) trang = trang.replace(/<div class="tw-con-p">.*<\/div>/, '');
if (!data.ANH_2) trang = trang.replace(/<img alt="[^"]*" src="\{\{ANH_2\}\}">/, '');
trang = trang.replace(/\{\{(\w+)\}\}/g, (_, k) =>
  k in data ? data[k] : die(`Template có {{${k}}} nhưng build.sh chưa biết giá trị`));

if (process.env.CHI_KIEM_TRA) process.exit(0);

if (fs.existsSync(`${rieng}/nhac.mp3`)) { // đổi nhạc thì bỏ luôn nút YouTube của bài mặc định
  const nhac = fs.readFileSync(`${rieng}/nhac.mp3`).toString('base64');
  trang = trang.replace(/atob\('[^']{1000,}'\)/, () => `atob('${nhac}')`)
    .replace(/\s*<a class="song rv"[\s\S]*?<\/a>/, '')
    .replace("$('.song').addEventListener", "$('.song')?.addEventListener");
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

console.log(`Đã tạo ${out}/public/index.html`);
console.log(`Ngày: ${thu}, ${data.NGAY}`);
if (thu.normalize().toLowerCase() !== thuLich.toLowerCase())
  console.log(`CHÚ Ý: theo lịch, ${data.NGAY} là ${thuLich}, nhưng thiệp đang ghi "${thu}" (lấy từ THU).`);
console.log(cf ? `Deploy: sh ../deploy-cf.sh ${out}` : `Deploy: cd "${process.cwd().replace(/\\/g, '/')}/${out}" && firebase deploy --only hosting`);
JS
