const fs = require('node:fs');
const path = require('node:path');

const endpoint = /https:\/\/script\.google\.com\/macros\/s\/[\w-]+\/exec/g;
const slot = '{{SHEET_URL}}';
const sdk = '{{FIREBASE_CONFIG}}';

function prepare(source) {
  let html = source;
  const forms = html.match(/<form\b[^>]*>[\s\S]*?<\/form\s*>/gi) || [];
  const urls = new Set(html.match(endpoint) || []);
  if (urls.size > 1) throw Error('Có nhiều URL Apps Script khác nhau. Kiểm tra lại form trước khi chạy.');
  let mode;
  if (html.includes(slot)) {
    mode = 'Điền {{SHEET_URL}}';
  } else if (/<[^>]+\b(?:tw-rsvp|id=["']rsvp["'])[^>]*\sdata-url\s*=/i.test(html)) {
    mode = 'Form A11';
    html = html.replace(/(<[^>]+\b(?:tw-rsvp|id=["']rsvp["'])[^>]*\sdata-url\s*=\s*)(["'])[^"']*\2/i,
      (_, start, q) => start + q + slot + q);
  } else if (/\b(?:FORM_URL|SHEET_URL|GOOGLE_SCRIPT_URL|SCRIPT_URL|WEB_APP_URL)\s*[:=]\s*["']/i.test(html)) {
    mode = 'Cấu hình JavaScript';
    html = html.replace(/(\b(?:FORM_URL|SHEET_URL|GOOGLE_SCRIPT_URL|SCRIPT_URL|WEB_APP_URL)\s*[:=]\s*)(["'])[^"']*\2/i,
      (_, start, q) => start + q + slot + q);
  } else if (urls.size && /fetch\s*\(|<form\b/i.test(html)) {
    mode = 'Thay URL Apps Script cũ';
    html = html.replace(endpoint, slot);
  } else if (forms.length === 1 && /\bname=["']name["']/i.test(forms[0]) &&
      /\bname=["']attend["']/i.test(forms[0]) && /\bvalue=["']yes["']/i.test(forms[0]) &&
      /\bvalue=["']no["']/i.test(forms[0]) && !/onsubmit|addEventListener\s*\(\s*["']submit|<form\b[^>]*\baction\s*=/i.test(html)) {
    mode = 'Kết nối form xác nhận có sẵn';
    const handler = fs.readFileSync(path.join(__dirname, 'submit.html'), 'utf8');
    html = html.replace(forms[0], form => form + handler);
  } else if (!forms.length && !urls.size && !/id=["']rsvp["']|class=["']tw-rsvp\b/i.test(html)) {
    mode = 'Thêm form A11 cuối trang';
    const block = fs.readFileSync(path.join(__dirname, 'rsvp.html'), 'utf8');
    if (!/<\/body\s*>/i.test(html)) throw Error('Thiếu thẻ </body> để thêm form.');
    html = html.replace(/<\/body\s*>/i, end => '\n' + block + '\n' + end);
  } else {
    throw Error('Chưa nhận diện được form. Gắn {{SHEET_URL}} vào URL gửi xác nhận trong index.html.');
  }
  if (!html.includes(slot) || html.match(endpoint)) {
    throw Error('Còn URL Apps Script ngoài vị trí gửi form. Kiểm tra index.html.');
  }
  const missing = html.replaceAll(slot, '').replaceAll(sdk, '').match(/\{\{[A-Z_0-9]+\}\}/g);
  if (missing) throw Error('Thiệp chưa điền đủ thông tin: ' + [...new Set(missing)].join(', '));
  const needsSdk = html.includes(sdk);
  return {
    mode, needsSdk,
    render(url, firebase) {
      if (!/^https:\/\/script\.google\.com\/macros\/s\/AKfy[\w-]+\/exec$/.test(url))
        throw Error('SHEET_URL không hợp lệ.');
      if (needsSdk && !firebase?.projectId) throw Error('Thiếu cấu hình Firebase.');
      const result = html.replaceAll(slot, url);
      return needsSdk ? result.replaceAll(sdk, () => JSON.stringify(firebase).replaceAll('<', '\\u003c')) : result;
    }
  };
}
module.exports = {prepare};
