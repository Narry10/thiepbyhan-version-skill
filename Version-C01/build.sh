#!/bin/sh
# Cách dùng:  sh build.sh              (đọc config.json)
#             sh build.sh khach2.json  (đọc file config khác)
# THU trong config không dùng ở mẫu C01 (thiệp chỉ ghi ngày/tháng/năm).
#
# Phần riêng của từng khách: khach/<TEN_DU_AN>/
#   anh.*     ảnh chân dung (jpg/png/webp, ảnh gì cũng được, tự cắt 276x336 và nén webp). Thiếu thì để ảnh trống.
#   bando.*   ảnh bản đồ (tuỳ chọn). Thiếu thì hiện sơ đồ mẫu.
#   nhac.mp3  đổi nhạc (tuỳ chọn)
#   mau.css   đổi màu (tuỳ chọn)
# Đổi ảnh nhanh:  sh thay-hinh.sh <TEN_DU_AN> <đường/dẫn/ảnh>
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

for (const k of TEXT.concat('SHEET_URL'))
  if (k !== 'MAPS_URL' && c[k] != null && /[<>"`\\]/.test(c[k])) die(`${k} không được chứa các ký tự < > " \` \\`);
const sheet = val(c.SHEET_URL), maps = val(c.MAPS_URL), id = val(cf ? c.TEN_DU_AN : fb.projectId);
if (!/^https:\/\/script\.google\.com\/.+\/exec$/.test(sheet)) die('SHEET_URL phải có dạng https://script.google.com/macros/s/.../exec');
if (!/^https:\/\//.test(maps)) die('MAPS_URL phải bắt đầu bằng https://');
if (!/^[a-z0-9-]+$/.test(id)) die('TEN_DU_AN / FIREBASE.projectId không hợp lệ');

const m = /^(\d{1,2})\/(\d{1,2})\/(\d{4})$/.exec(val(c.NGAY));
const d = m && new Date(Date.UTC(+m[3], m[2] - 1, +m[1]));
if (!d || d.getUTCDate() !== +m[1] || d.getUTCMonth() !== m[2] - 1) die('NGAY phải là ngày có thật, dạng dd/mm/yyyy');
const dd = m[1].padStart(2, '0'), mm = m[2].padStart(2, '0');
const sdtSo = val(c.SDT).replace(/[^\d+]/g, '');

const raw = {
  HO_TEN: val(c.HO_TEN), TRUONG: val(c.TRUONG), DIA_CHI: val(c.DIA_CHI), GIO: val(c.GIO), MAPS_URL: maps,
  NGAY_2SO: dd, THANG: String(+m[2]), NAM: m[3],
  SDT_DEP: sdtSo.replace(/^(\d{4})(\d{3})(\d{3})$/, '$1 $2 $3'),
  SHEET_URL: sheet
};
// {{X}} = chữ trong HTML,  [[X]] = chữ trong chuỗi JS '...'
const html = s => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
const js = s => s.replace(/\\/g, '\\\\').replace(/'/g, "\\'").replace(/</g, '\\x3c').replace(/[\r\n]+/g, ' ');

// ---- ảnh: tự cắt/nén bằng ffmpeg ----
const rieng = `khach/${id}`;
const tim = ten => ['webp', 'png', 'jpg', 'jpeg'].map(e => `${rieng}/${ten}.${e}`).find(f => fs.existsSync(f));
function nen(f, w, h, crop) {
  const tmp = path.join(os.tmpdir(), `c01-${process.pid}-${path.basename(f)}.webp`);
  const vf = crop
    ? `scale=${w}:${h}:force_original_aspect_ratio=increase,crop=${w}:${h}:(iw-${w})/2:(ih-${h})*0.15`
    : `scale=${w}:${h}:force_original_aspect_ratio=decrease`;
  const r = spawnSync('ffmpeg', ['-y', '-loglevel', 'error', '-i', f, '-vf', vf, '-frames:v', '1', '-quality', '82', tmp], { encoding: 'utf8' });
  if (r.error || r.status !== 0) {
    console.log(`CHÚ Ý: không chạy được ffmpeg (${(r.error && r.error.message) || r.stderr.trim()}), dùng ảnh gốc ${f}`);
    return `data:image/${/png$/.test(f) ? 'png' : /webp$/.test(f) ? 'webp' : 'jpeg'};base64,` + fs.readFileSync(f).toString('base64');
  }
  const b = fs.readFileSync(tmp); fs.unlinkSync(tmp);
  return 'data:image/webp;base64,' + b.toString('base64');
}
const fa = tim('anh'), fm = tim('bando');
raw.ANH = fa ? nen(fa, 276, 336, true) : '';
raw.BANDO = fm ? nen(fm, 810, 540, false) : '';
console.log(fa ? `Ảnh: ${fa}` : `Không có ${rieng}/anh.* -> để trống ảnh chân dung`);
console.log(fm ? `Bản đồ: ${fm}` : `Không có ${rieng}/bando.* -> dùng sơ đồ mẫu`);

let trang = fs.readFileSync('index.html', 'utf8');
trang = trang.replace(/\{\{(\w+)\}\}/g, (_, k) => k in raw ? html(raw[k]) : die(`Template có {{${k}}} nhưng build.sh chưa biết giá trị`))
  .replace(/\[\[(\w+)\]\]/g, (_, k) => k in raw ? js(raw[k]) : die(`Template có [[${k}]] nhưng build.sh chưa biết giá trị`));

if (process.env.CHI_KIEM_TRA) process.exit(0);

if (fs.existsSync(`${rieng}/nhac.mp3`)) {
  const nhac = fs.readFileSync(`${rieng}/nhac.mp3`).toString('base64');
  trang = trang.replace(/(<audio id="au"[^>]*src=")data:audio\/mpeg;base64,[A-Za-z0-9+\/=]+/, (_, a) => a + 'data:audio/mpeg;base64,' + nhac);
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
console.log(`Ngày: ${dd}/${mm}/${m[3]}`);
console.log(cf ? `Deploy: sh ../deploy-cf.sh ${out}` : `Deploy: cd "${process.cwd().replace(/\\/g, '/')}/${out}" && firebase deploy --only hosting`);
JS
