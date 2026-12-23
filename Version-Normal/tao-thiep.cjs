const fs = require('node:fs');
const path = require('node:path');
const {spawnSync} = require('node:child_process');
const {createHash} = require('node:crypto');
const {prepare} = require('./scripts/html.cjs');

const read = file => fs.readFileSync(file, 'utf8');
const json = file => JSON.parse(read(file).replace(/^\uFEFF/, ''));
const mkdir = folder => fs.mkdirSync(folder, {recursive:true});
function write(file, data) {
  const tmp = file + '.' + process.pid + '.tmp';
  fs.writeFileSync(tmp, typeof data === 'string' ? data : JSON.stringify(data, null, 2) + '\n');
  fs.renameSync(tmp, file);
}

function command(cwd, ...args) {
  const git = path.join(process.env.ProgramFiles || 'C:/Program Files', 'Git/bin/sh.exe');
  const shell = process.platform === 'win32' && fs.existsSync(git) ? git : 'sh';
  const proc = spawnSync(shell, ['-c', '"$@"', 'normal', ...args], {cwd, stdio:'inherit'});
  if (proc.error) throw proc.error;
  if (proc.status !== 0) throw Error('Lỗi khi chạy ' + args.slice(0,2).join(' '));
}

function projectId(folder) {
  const slug = folder.normalize('NFD').replace(/\p{M}/gu, '').toLowerCase().replaceAll('đ','d')
    .replace(/[^a-z0-9-]/g,'').replace(/^thiepbyhan-/, '').replace(/^-+|-+$/g,'');
  if (!slug) throw Error('Tên thư mục cần có chữ hoặc số.');
  const suffix = slug.length > 19 ? slug.slice(0,12) + '-' + createHash('sha256').update(folder).digest('hex').slice(0,6) : slug;
  return 'thiepbyhan-' + suffix;
}

function main(args, run = command) {
  const [folder, option, extra] = args;
  if (!folder || /[\\/:]/.test(folder) || /^\.+$|^(scripts|logs|output)$/i.test(folder) ||
      (option && !['--check','--cf'].includes(option)) || extra)
    throw Error('Cách dùng: node Version-Normal/tao-thiep.cjs "Tên khách" [--check | --cf]');
  const file = path.join(folder, 'index.html');
  if (!fs.existsSync(file)) throw Error('Không tìm thấy Version-Normal/' + folder + '/index.html');
  const source = read(file);
  const plan = prepare(source);
  const id = projectId(folder);
  const dir = 'output/' + id;
  const config = dir + '/config.json';
  const state = fs.existsSync(config) ? json(config) : {folder, TEN_DU_AN:id};
  const sheetLog = 'scripts/sheets/' + (state.sheetProfile ? state.sheetProfile + '/' : '') + id + '/log.json';
  const cf = state.HOST === 'cloudflare' || option === '--cf';
  if (cf && state.created && state.HOST !== 'cloudflare') throw Error('Đơn đã có Firebase. Kiểm tra trước khi chuyển hosting.');
  if (cf && plan.needsSdk) throw Error('File cần cấu hình Firebase. Kiểm tra trước khi chuyển hosting.');
  const loadRecords = () => fs.existsSync('log.json') ? json('log.json') : {};
  const records = loadRecords();
  if (state.folder !== folder || state.TEN_DU_AN !== id || (records[id] && records[id].folder !== folder))
    throw Error('Trùng mã ' + id + ' với khách khác. Hãy thêm ký tự phân biệt vào tên thư mục.');
  if ((!state.created && (records[id] || (fs.existsSync(sheetLog) && !state.SHEET_URL))) ||
      (state.SHEET_URL && (!fs.existsSync(sheetLog) || json(sheetLog).SHEET_URL !== state.SHEET_URL)))
    throw Error('Thiếu hoặc lệch dữ liệu dự án cũ. Kiểm tra config.json và log Sheet.');
  console.log(folder, '→', id, '•', plan.mode);
  if (option === '--check') {
    plan.render('https://script.google.com/macros/s/AKfyTEST/exec', {projectId:id});
    console.log('Kiểm tra xong. Chưa sửa file hoặc tạo tài nguyên.');
    return;
  }
  mkdir(dir);
  if (cf && state.cfProfile) {
    if (!/^[a-z0-9_-]+$/.test(state.cfProfile) || !process.env.APPDATA) throw Error('Kiểm tra hồ sơ Cloudflare trên Windows.');
    process.env.XDG_CONFIG_HOME = path.join(process.env.APPDATA, 'xdg.config-' + state.cfProfile);
    if (state.cfAccountId) process.env.CLOUDFLARE_ACCOUNT_ID = state.cfAccountId;
  }
  if (fs.existsSync(dir + '/public') && fs.readdirSync(dir + '/public').some(f => f !== 'index.html'))
    throw Error('public/ có tệp lạ. Chỉ cho phép index.html.');
  if (!state.created) {
    if (!fs.existsSync(sheetLog)) run('scripts', 'clasp', ...(state.sheetProfile ? ['-u',state.sheetProfile] : []), 'show-authorized-user');
    // Không tự nhận một project đã tồn tại trên Firebase của khách khác.
    if (cf) {
      run(dir, 'wrangler', 'pages', 'project', 'create', id, '--production-branch', 'main', '--force');
      state.HOST = 'cloudflare';
    } else run(dir, 'firebase', 'projects:create', id, '--display-name', id, '--non-interactive');
    state.created = new Date().toISOString();
    write(config, state);
  }
  if (plan.needsSdk && !state.FIREBASE) {
    run('scripts', 'sh', 'tao-project.sh', id);
    state.FIREBASE = json('scripts/output-firebase/' + id + '.json').FIREBASE;
    write(config, state);
  }
  if (!fs.existsSync(sheetLog)) {
    const profile = state.sheetProfile ? [state.sheetProfile, state.sheetOwner] : [];
    run('scripts', 'sh', 'tao-sheet.sh', id, '', ...profile);
  }
  const sheet = json(sheetLog);
  if (sheet.name !== id || !sheet.sheet || !sheet.script) throw Error('Log Sheet thiếu thông tin: ' + sheetLog);
  const html = plan.render(sheet.SHEET_URL, state.FIREBASE);
  Object.assign(state, sheet);
  write(config, state);
  const entry = {
    folder, ...sheet, sheetOwner:state.sheetOwner, ...(cf ? {host:'cloudflare',cfProfile:state.cfProfile} : {firebase:'https://console.firebase.google.com/project/' + id}),
    web:'https://' + id + (cf ? '.pages.dev' : '.web.app'), file, lastDeploy:records[id]?.lastDeploy || null,
    status:'pending'
  };
  const save = () => write('log.json', {...loadRecords(), [id]:entry});
  save();
  if (read(file) !== source) throw Error('File vừa được sửa. Chạy lại để dùng bản mới.');
  if (source !== html) {
    if (!fs.existsSync(dir + '/original.html')) write(dir + '/original.html', source);
    write(file, html);
  }
  mkdir(dir + '/public');
  write(dir + '/public/index.html', html);
  if (!cf) write(dir + '/firebase.json', {hosting:{public:'public', ignore:['**/.*','**/node_modules/**']}});
  try {
    if (cf) run(dir, 'sh', '../../../deploy-cf.sh', '.', id);
    else run(dir, 'firebase', 'deploy', '--only', 'hosting', '--project', id, '--non-interactive');
    entry.status = 'deployed';
    entry.lastDeploy = new Date().toISOString();
  } catch (err) {
    entry.status = 'failed';
    throw err;
  } finally {
    save();
  }
  console.log('Thiệp:', entry.web, '\nSheet:', entry.sheet, '\nApps Script:', entry.script);
  console.log('Với Sheet mới, chạy setup → Run → Allow một lần trong Apps Script.');
}

if (require.main === module) {
  process.chdir(__dirname);
  try { main(process.argv.slice(2)); }
  catch (e) { console.error(e.message); process.exitCode = 1; }
}
module.exports = {main, projectId};
