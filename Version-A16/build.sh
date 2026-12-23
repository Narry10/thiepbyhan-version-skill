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
  SDT_DEP: data.SDT_SO.replace(/^(\d{4})(\d{3})(\d{3})$/, '$1 $2 $3'),
  NGAY_CACH: `${dd} . ${mm} . ${m[3]}`, NGAY_NGAN: `${dd}/${mm}`,
  NGAY_NGAN_CHAM: `${dd}.${mm}`,
  NGAY_SO: String(+m[1]), LICH_SO: String(new Date(Date.UTC(+m[3], +m[2], 0)).getUTCDate()), LICH_DAU: String((new Date(Date.UTC(+m[3], m[2] - 1, 1)).getUTCDay() + 6) % 7),
  NGAY_GIUA: `${dd} · ${mm} · ${m[3]}`,
  THANG_EN: ['January','February','March','April','May','June','July','August','September','October','November','December'][m[2] - 1],
  GIO_BUOI: (h => h < 11 ? 'giờ sáng' : h < 13 ? 'giờ trưa' : h < 18 ? 'giờ chiều' : 'giờ tối')(parseInt(val(c.GIO), 10) || 0),
  LICH_JSON: JSON.stringify((() => { // thứ 2 tuần lịch bắt đầu Chủ Nhật (Su..Sa)
    const y = +m[3], mo = m[2] - 1, dau = new Date(Date.UTC(y, mo, 1)).getUTCDay(), so = new Date(Date.UTC(y, mo + 1, 0)).getUTCDate();
    const truoc = new Date(Date.UTC(y, mo, 0)).getUTCDate(), o = [];
    for (let i = dau - 1; i >= 0; i--) o.push([truoc - i, 'o']);
    for (let i = 1; i <= so; i++) o.push([i, i === +m[1] ? 'hl' : '']);
    for (let i = 1; o.length % 7; i++) o.push([i, 'o']);
    return o })()),
  FS_TEN: String(Math.min(10.6, +(10.6 * Math.pow(15 / Math.max(15, data.HO_TEN.length), 1.3)).toFixed(2))),
  TEN_NGAN: val(c.TEN_NGAN) || tu[tu.length - 1]
});

const html = fs.readFileSync('index.html', 'utf8');

// phần riêng của từng khách: khach/<tên dự án>/
//   anh1.* (ảnh dưới ô liên hệ), anh2.* (ảnh cạnh ô xác nhận) - nên là ảnh đã tách nền; thiếu thì ẩn
//   nhac.mp3 (thay nhạc), mau.css (đổi màu)
const rieng = `khach/${id}`;
let trang = html;
if (cf) trang = trang.replace(/<script type="module">\s*import\{initializeApp\}[\s\S]*?<\/script>\s*/, '');
trang = trang.replace(/\{\{(\w+)\}\}/g, (_, k) =>
  k in data ? data[k] : die(`Template có {{${k}}} nhưng build.sh chưa biết giá trị`));

if (process.env.CHI_KIEM_TRA) process.exit(0);

if (fs.existsSync(`${rieng}/nhac.mp3`)) { // đổi nhạc thì bỏ luôn nút YouTube của bài mặc định
  const nhac = fs.readFileSync(`${rieng}/nhac.mp3`).toString('base64');
  const reA = /new Audio\('data:audio\/[^']+'\)/, reB = /(<audio id="bgm"[^>]*src=")data:audio\/[^"]+"/;
  if (reA.test(trang)) trang = trang.replace(reA, () => `new Audio('data:audio/mpeg;base64,${nhac}')`);
  else if (reB.test(trang)) trang = trang.replace(reB, (_, a) => `${a}data:audio/mpeg;base64,${nhac}"`);
  else die('Không tìm thấy chỗ đặt nhạc để thay');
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
