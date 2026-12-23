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
const cf = c.HOST === 'cloudflare';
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
if (!/^[a-z0-9-]+$/.test(id)) die('Mã dự án không hợp lệ');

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
  GIO_NGAN: data.GIO.split('-')[0].trim()
});

const html = fs.readFileSync('index.html', 'utf8').replace(/\{\{(\w+)\}\}/g, (_, k) =>
  k in data ? data[k] : die(`Template có {{${k}}} nhưng build.sh chưa biết giá trị`));

if (process.env.CHI_KIEM_TRA) process.exit(0);

// phần riêng của từng khách: khach/<tên dự án>/nhac.mp3 (thay nhạc) và mau.css (đổi màu)
const rieng = `khach/${id}`;
let trang = html;
if (cf) trang = trang.replace(/<script type="module">\s*import\{initializeApp\}[\s\S]*?<\/script>\s*/, '');
// nhạc riêng của khách được ưu tiên, không có thì dùng basemusic.mp3
const nhacFile = [`${rieng}/nhac.mp3`, 'basemusic.mp3'].find(f => fs.existsSync(f));
if (nhacFile) { // mẫu A10 không có sẵn nhạc: thêm trình phát + nút bật/tắt
  const nhac = fs.readFileSync(nhacFile).toString('base64');
  const player = `<style>#nhac-nut{position:fixed;right:14px;bottom:16px;z-index:20;width:48px;height:48px;border:1px solid #c98a96;border-radius:50%;background:#fff;color:#a3566a;font:400 24px/1 Georgia,serif;box-shadow:0 4px 14px #7a4b5540;cursor:pointer}#nhac-nut[aria-pressed=false]{opacity:.55;text-decoration:line-through}</style>
<button id="nhac-nut" type="button" aria-label="Bật hoặc tắt nhạc" aria-pressed="false">&#9835;</button>
<audio id="nhac" loop preload="auto" src="data:audio/mpeg;base64,${nhac}"></audio>
<script>{const a=document.getElementById('nhac'),b=document.getElementById('nhac-nut');let want=true,was=false;
const play=()=>a.play().catch(()=>{});
a.onplay=a.onpause=()=>b.setAttribute('aria-pressed',String(!a.paused));
addEventListener('thiep:opened',()=>{a.currentTime=0;if(want)play()});
b.onclick=()=>{want=a.paused;want?play():a.pause()};
document.addEventListener('visibilitychange',()=>{if(document.hidden){was=!a.paused;a.pause()}else if(was)play()});}</script>
`;
  const cuoi = trang.lastIndexOf('</body>');
  trang = trang.slice(0, cuoi) + player + trang.slice(cuoi);
  console.log('Đã thêm nhạc: ' + nhacFile);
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
