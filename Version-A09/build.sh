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

for (const k of TEXT.concat('SHEET_URL', 'THU', 'TINH', 'BANG_CHU', 'LOP'))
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

// phần suy ra từ tên trường và địa chỉ
const esc = t => t.replace(/&/g, '&amp;');
const fold = t => t.normalize('NFD').replace(/[\u0300-\u036f]/g, '').replace(/đ/g, 'd').replace(/Đ/g, 'D');
const day = val(c.TRUONG).normalize();
// cấp học lấy từ đầu tên trường: "THCS ...", "THPT ..." (không ghi thì coi là THPT)
const m2 = /^(Trường\s+)?(THPT|THCS|Trung học phổ thông|Trung học cơ sở)\s+/i.exec(day);
const cap = m2 && /THCS|cơ sở/i.test(m2[2]) ? 'THCS' : 'THPT';
const tenTruong = m2 ? day.slice(m2[0].length) : day;
const words = tenTruong.split(/\s+/);
// địa chỉ trên thiệp chia 2 dòng tại dấu phẩy gần giữa nhất
const dc = val(c.DIA_CHI), cuts = [...dc.matchAll(/,/g)].map(x => x.index + 1);
const cut = cuts.sort((a, z) => Math.abs(a - dc.length / 2) - Math.abs(z - dc.length / 2))[0];
Object.assign(data, {
  CAP: cap, TRUONG: esc(m2 ? cap + ' ' + tenTruong : tenTruong),
  TRUONG_TEN: esc(tenTruong), TRUONG_HOA: esc(tenTruong.toLocaleUpperCase('vi')),
  TRUONG_EN: esc(fold(tenTruong).toUpperCase() + (cap === 'THCS' ? ' SECONDARY SCHOOL' : ' HIGH SCHOOL')),
  TINH_HOA: val(c.TINH) ? ' · ' + esc(val(c.TINH).toLocaleUpperCase('vi')) : '',
  CHU_DAU: words[0][0].toUpperCase(), CHU_CUOI: words[words.length - 1][0].toUpperCase(),
  THU_HOA: esc(thu.toLocaleUpperCase('vi')), GIO_NGAN: esc(val(c.GIO).split('-')[0].trim()),
  DIA_CHI_1: esc(cut ? dc.slice(0, cut) : dc), DIA_CHI_2: esc(cut ? dc.slice(cut).trim() : '')
});

// dải băng trái: BANG_CHU để "" thì ghi 2 chữ cái đầu/cuối tên trường
const letter = (y, t) => `<text x="91" y="${y}" font-size="140" font-family="Playfair Display" fill="#cdb479" text-anchor="middle" font-weight="700">${t}</text>`;
const bang = val(c.BANG_CHU);
data.BANG_TRAI = bang
  ? `<g transform="translate(91,420) rotate(90)"><text x="0" y="34" font-size="100" font-family="Playfair Display" fill="#cdb479" text-anchor="middle" font-weight="700"${bang.length > 11 ? ' textLength="580" lengthAdjust="spacingAndGlyphs"' : ''}>${esc(bang)}</text></g>`
  : letter(400, data.CHU_DAU) + letter(650, data.CHU_CUOI);

// lớp / khoá, in dưới tên trường nếu có
data.LOP_DONG = val(c.LOP) ? `<text x="600" y="415" font-size="44" font-family="Roboto Condensed" fill="#1d4f9c" text-anchor="middle" font-weight="700" letter-spacing="4">${esc(val(c.LOP))}</text>` : '';

const html = fs.readFileSync('index.html', 'utf8').replace(/\{\{(\w+)\}\}/g, (_, k) =>
  k in data ? data[k] : die(`Template có {{${k}}} nhưng build.sh chưa biết giá trị`));

if (process.env.CHI_KIEM_TRA) process.exit(0);

// phần riêng của từng khách: khach/<tên dự án>/nhac.mp3 (thay nhạc) và mau.css (đổi màu)
const rieng = `khach/${id}`;
let trang = html;
if (cf) trang = trang.replace(/<script type="module">\s*import\{initializeApp\}[\s\S]*?<\/script>\s*/, '');
if (fs.existsSync(`${rieng}/nhac.mp3`)) {
  const re = /(<audio id="(?:nhac|au)"[^>]*src="data:audio\/mpeg;base64,)[^"]*/;
  if (!re.test(trang)) die('Không tìm thấy thẻ nhạc trong index.html');
  trang = trang.replace(re, (_, p) => p + fs.readFileSync(`${rieng}/nhac.mp3`).toString('base64'));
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
