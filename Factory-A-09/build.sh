#!/bin/sh
# Cách dùng:  sh build.sh              (đọc config.json)
#             sh build.sh khach2.json  (đọc file config khác)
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
const missing = [
  ...TEXT.filter(k => !val(c[k])),
  ...(val(c.SHEET_URL) ? [] : ['SHEET_URL  (Apps Script > Deploy > Web app, link kết thúc bằng /exec)']),
  ...FB.filter(k => !val(fb[k])).map(k => `FIREBASE.${k}  (Firebase Console > Project settings > Your apps > Config)`)
];
if (missing.length) die(`Bạn còn thiếu trong ${file}, vui lòng điền rồi chạy lại:\n  - ` + missing.join('\n  - '));

for (const k of TEXT.concat('SHEET_URL'))
  if (k !== 'MAPS_URL' && /[<>"'`\\]/.test(c[k])) die(`${k} không được chứa các ký tự < > " ' \` \\`);
const sheet = val(c.SHEET_URL), maps = val(c.MAPS_URL), id = val(fb.projectId);
if (!/^https:\/\/script\.google\.com\/.+\/exec$/.test(sheet)) die('SHEET_URL phải có dạng https://script.google.com/macros/s/.../exec');
if (!/^https:\/\//.test(maps)) die('MAPS_URL phải bắt đầu bằng https://');
if (!/^[a-z0-9-]+$/.test(id)) die('FIREBASE.projectId không hợp lệ');

const m = /^(\d{1,2})\/(\d{1,2})\/(\d{4})$/.exec(val(c.NGAY));
const d = m && new Date(Date.UTC(+m[3], m[2] - 1, +m[1]));
if (!d || d.getUTCDate() !== +m[1] || d.getUTCMonth() !== m[2] - 1) die('NGAY phải là ngày có thật, dạng dd/mm/yyyy');
const dd = m[1].padStart(2, '0'), mm = m[2].padStart(2, '0');
const fold = t => t.normalize('NFD').replace(/[\u0300-\u036f]/g, '').replace(/đ/g, 'd').replace(/Đ/g, 'D');
const tenTruong = val(c.TRUONG).replace(/^THPT\s+/i, '');
const tenWords = tenTruong.split(/\s+/);

const data = {};
for (const k of TEXT) data[k] = val(c[k]).replace(/&/g, '&amp;');
Object.assign(data, {
  SDT_SO: val(c.SDT).replace(/[^\d+]/g, ''),
  THU: ['Chủ Nhật', 'Thứ Hai', 'Thứ Ba', 'Thứ Tư', 'Thứ Năm', 'Thứ Sáu', 'Thứ Bảy'][d.getUTCDay()],
  NGAY: `${dd}/${mm}/${m[3]}`, NGAY_CHAM: `${dd}.${mm}.${m[3]}`, NGAY_2SO: dd, THANG: String(+m[2]), NAM: m[3],
  SHEET_URL: sheet,
  THU_HOA: ['CHỦ NHẬT', 'THỨ HAI', 'THỨ BA', 'THỨ TƯ', 'THỨ NĂM', 'THỨ SÁU', 'THỨ BẢY'][d.getUTCDay()],
  TRUONG_TEN: tenTruong.replace(/&/g, '&amp;'),
  TRUONG_EN: fold(tenTruong).toUpperCase() + ' HIGH SCHOOL',
  CHU_DAU: tenWords[0][0].toUpperCase(),
  CHU_CUOI: tenWords[tenWords.length - 1][0].toUpperCase(),
  GIO_NGAN: val(c.GIO).split('-')[0].trim(),
  FIREBASE_CONFIG: JSON.stringify(Object.fromEntries(Object.entries(fb).filter(([, v]) => val(v)))).replace(/</g, '\\u003c')
});

const html = fs.readFileSync('index.html', 'utf8').replace(/\{\{(\w+)\}\}/g, (_, k) =>
  k in data ? data[k] : die(`Template có {{${k}}} nhưng build.sh chưa biết giá trị`));

const out = `output/${id}`;
fs.mkdirSync(`${out}/public`, { recursive: true });
fs.writeFileSync(`${out}/public/index.html`, html);
fs.writeFileSync(`${out}/firebase.json`, JSON.stringify({ hosting: { public: 'public', ignore: ['firebase.json', '**/.*', '**/node_modules/**'] } }, null, 2) + '\n');
fs.writeFileSync(`${out}/.firebaserc`, JSON.stringify({ projects: { default: id } }, null, 2) + '\n');

console.log(`Đã tạo ${out}/public/index.html`);
console.log(`Ngày: ${data.THU}, ${data.NGAY}`);
console.log(`Deploy: cd "${process.cwd().replace(/\\/g, '/')}/${out}" && firebase deploy --only hosting`);
JS
