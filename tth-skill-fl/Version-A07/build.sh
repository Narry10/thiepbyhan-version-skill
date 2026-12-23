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
const sheet = val(c.SHEET_URL), maps = val(c.MAPS_URL).replace(/&/g,'&amp;'), id = val(cf ? c.TEN_DU_AN : fb.projectId);
if (!/^https:\/\/script\.google\.com\/.+\/exec$/.test(sheet)) die('SHEET_URL phải có dạng https://script.google.com/macros/s/.../exec');
if (!/^https:\/\//.test(maps) || /["<>\s]/.test(maps)) die('MAPS_URL phải bắt đầu bằng https://');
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
//   anh1.* (ảnh trong khung oval), anh2.* (ảnh cạnh ô xác nhận) - nên là ảnh đã tách nền; thiếu thì ẩn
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
data.TINH=val(c.TINH).replace(/&/g,'&amp;').replace(/</g,'&lt;');
data.TEN_1=data.TEN_GOI.split(/\s+/)[0];
data.TEN_2=data.TEN_GOI.split(/\s+/).slice(1).join(' ');
data.DD_MM=dd+'.'+mm;
if(!data.ANH_1) trang=trang.replace(/<image href="\{\{ANH_1\}\}"[^>]*>/,'<ellipse cx="240" cy="718" rx="92" ry="129" fill="#f6e2db"/><text x="240" y="730" text-anchor="middle" font-size="48" fill="#a06a61">{{CHU_TAT}}</text>');
if(!data.ANH_2) trang=trang.replace(/<img alt="[^"]*" src="\{\{ANH_2\}\}">/,'');
const song=rieng+'/nhac.mp3';data.AUDIO=fs.existsSync(song)?'data:audio/mpeg;base64,'+fs.readFileSync(song).toString('base64'):'';
if(!data.AUDIO)trang=trang.replace(' src="{{AUDIO}}"','');
trang = trang.replace(/\{\{(\w+)\}\}/g, (_, k) =>
  k in data ? data[k] : die(`Template có {{${k}}} nhưng build.sh chưa biết giá trị`));

if (process.env.CHI_KIEM_TRA) process.exit(0);

if (fs.existsSync(`${rieng}/mau.css`)) {
  trang = trang.replace('</body>', () => `<style>\n${fs.readFileSync(`${rieng}/mau.css`, 'utf8')}</style>\n</body>`);
  console.log('Đã áp màu riêng');
}
const out = process.env.TTH_PREVIEW ? "preview/"+id : `output/${id}`;
fs.mkdirSync(`${out}/public`, { recursive: true });
fs.writeFileSync(`${out}/public/index.html`, trang);
fs.writeFileSync(`${out}/firebase.json`, JSON.stringify({ hosting: { public: 'public', ignore: ['firebase.json', '**/.*', '**/node_modules/**'] } }, null, 2) + '\n');
fs.writeFileSync(`${out}/.firebaserc`, JSON.stringify({ projects: { default: id } }, null, 2) + '\n');

console.log(`Đã tạo ${out}/public/index.html`);
console.log(`Ngày: ${thu}, ${data.NGAY}`);
if (thu.normalize().toLowerCase() !== thuLich.toLowerCase())
  console.log(`CHÚ Ý: theo lịch, ${data.NGAY} là ${thuLich}, nhưng thiệp đang ghi "${thu}" (lấy từ THU).`);

JS
