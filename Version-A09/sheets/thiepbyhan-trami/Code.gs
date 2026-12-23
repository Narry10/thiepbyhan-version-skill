/**
 * Thiệp: ghi xác nhận tham dự + lời chúc vào Google Sheet.
 * File này được tao-sheet.sh đẩy lên script gắn với từng Sheet.
 *
 * Cột: ID | Name | Trạng thái | Lời chúc | Mã máy (cột ẩn, để khách sửa phản hồi không bị thêm dòng)
 * ID: người gửi mới nhất = 1 và nằm trên cùng, người gửi trước có ID to hơn.
 */
const SHEET_NAME = ''; // để trống = dùng sheet đầu tiên
const FOLDER_ID = '14EWz9YTA689aK_0M9s3hC-rV7Q3RWtlS'; // thư mục Drive chứa các Sheet
const HEADERS = ['ID', 'Name', 'Trạng thái', 'Lời chúc', 'Mã máy'];

function sheet_() {
  const ss = SpreadsheetApp.getActiveSpreadsheet();
  return SHEET_NAME ? ss.getSheetByName(SHEET_NAME) : ss.getSheets()[0];
}

// Chạy 1 lần để cấp quyền, tạo tiêu đề và chuyển Sheet vào thư mục
function setup() {
  header_();
  const id = SpreadsheetApp.getActiveSpreadsheet().getId();
  DriveApp.getFileById(id).moveTo(DriveApp.getFolderById(FOLDER_ID));
}

function header_() {
  const sh = sheet_();
  sh.getRange(1, 1, 1, 5).setValues([HEADERS]).setFontWeight('bold');
  sh.setFrozenRows(1);
  sh.hideColumns(5);
}

// Chữ khách gõ luôn được ghi là chữ, không bao giờ thành công thức
function text_(v, max) {
  const s = String(v || '').trim().slice(0, max);
  return /^[=+\-@']/.test(s) ? "'" + s : s;
}

function doPost(e) {
  // Kiểm tra quyền ghi mà không tạo phản hồi hay đọc dữ liệu khách.
  if (e.parameter.probe === 'ready' && !e.parameter.name) {
    try {
      return out_({ ready: sheet_().getRange('A2:E2').canEdit() });
    } catch (err) {
      console.error(err);
      return out_({ ready: false });
    }
  }
  const lock = LockService.getScriptLock();
  try {
    lock.waitLock(20000); // nhiều khách gửi cùng lúc thì ghi lần lượt
    const d = e.parameter;
    const name = text_(d.name, 80), msg = text_(d.message, 500), key = text_(d.id, 40);
    if (!name || (d.attend !== 'yes' && d.attend !== 'no')) return out_({ ok: false });

    const sh = sheet_();
    if (!sh.getLastRow()) header_();
    const n = sh.getLastRow() - 1;
    const keys = n > 0 ? sh.getRange(2, 5, n, 1).getValues().map(r => String(r[0])) : [];
    let r = key ? keys.indexOf(key) + 2 : 1;

    if (r < 2) { // khách mới: đẩy ID các dòng cũ lên 1, dòng mới nhận ID 1
      if (n > 0) {
        const ids = sh.getRange(2, 1, n, 1).getValues().map(x => Number(x[0]) || 0);
        const order = ids.map((id, i) => i).sort((a, b) => ids[a] - ids[b] || a - b);
        const next = [];
        order.forEach((row, i) => { next[row] = [i + 2]; });
        sh.getRange(2, 1, n, 1).setValues(next);
      }
      sh.insertRowAfter(1);
      r = 2;
      sh.getRange(r, 1, 1, 5).setFontWeight('normal').setValues([[1, '', '', '', key]]);
    }

    const yes = d.attend === 'yes';
    sh.getRange(r, 2).setValue(name);
    sh.getRange(r, 3).setValue(yes ? 'Tham gia' : 'Vắng').setBackground(yes ? '#b7e1a1' : '#f4a6a6');
    if (msg) sh.getRange(r, 4).setValue(msg); // gửi lại mà để trống thì giữ lời chúc cũ
    SpreadsheetApp.flush();
    return out_({ ok: true });
  } catch (err) {
    console.error(err);
    return out_({ ok: false });
  } finally {
    lock.releaseLock();
  }
}

function out_(o) {
  return ContentService.createTextOutput(JSON.stringify(o)).setMimeType(ContentService.MimeType.JSON);
}
