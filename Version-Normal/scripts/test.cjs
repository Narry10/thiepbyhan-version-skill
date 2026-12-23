const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const {prepare} = require('./html.cjs');
const {main, projectId} = require('../tao-thiep.cjs');
const url = 'https://script.google.com/macros/s/AKfyTEST/exec';
const plain = '<html><body>Xin chào</body></html>';
const form = '<form><input name="name"><input name="attend" value="yes"><input name="attend" value="no"></form>';
for (const source of [plain,form,'<section id="rsvp" data-url=""></section>',
  "<script>const FORM_URL=''</script>",'const SHEET_URL="{{SHEET_URL}}"',
  '<section class="tw-rsvp" data-url="' + url + '"></section>']) {
  const html = prepare(source).render(url);
  assert.ok(html.includes(url));
  assert.equal(prepare(html).render(url),html);
  for (const m of html.matchAll(/<script>([\s\S]*?)<\/script>/g)) new Function(m[1]);
}
assert.throws(() => prepare('<form></form>'));
assert.throws(() => prepare(plain + '{{HO_TEN}}'));
assert.throws(() => prepare(plain + url + ' ' + url.replace('TEST','OTHER')));
assert.equal(projectId('Đặng Ánh'), 'thiepbyhan-danganh');
assert.ok(projectId('Tên dài hơn giới hạn của Firebase Hosting').length <= 30);

const root = process.cwd();
const tmp = fs.mkdtempSync(path.join(require('node:os').tmpdir(), 'normal-'));
try {
  process.chdir(tmp);
  const folder = 'Đặng Ánh';
  const id = projectId(folder);
  const file = folder + '/index.html';
  fs.mkdirSync(folder);
  fs.writeFileSync(file,plain);
  const calls = [];
  function mock(cwd,tool,action,name) {
    calls.push(action);
    if (action === 'tao-sheet.sh') {
      const dir = cwd + '/sheets/' + name;
      fs.mkdirSync(dir,{recursive:true});
      fs.writeFileSync(dir + '/log.json',JSON.stringify({name,SHEET_URL:url,sheet:'sheet',script:'script'}));
    }
    if (action === 'deploy') {
      assert.deepEqual(fs.readdirSync(cwd + '/public'),['index.html']);
      assert.equal(fs.readFileSync(file,'utf8'),fs.readFileSync(cwd + '/public/index.html','utf8'));
    }
  }
  main([folder,'--check'],mock);
  assert.deepEqual(calls,[]);
  main([folder],mock);
  assert.equal(fs.readFileSync('output/' + id + '/original.html','utf8'),plain);
  const log = () => JSON.parse(fs.readFileSync('log.json'))[id];
  assert.equal(log().web,'https://' + id + '.web.app');
  const prior = log().lastDeploy;
  assert.throws(() => main([folder],()=>{throw Error('offline')}),/offline/);
  assert.equal(log().status,'failed');
  assert.equal(log().lastDeploy,prior);
  main([folder],mock);
  assert.equal(log().status,'deployed');
  assert.deepEqual(calls,['show-authorized-user','projects:create','tao-sheet.sh','deploy','deploy']);
  fs.mkdirSync('DangAnh');
  fs.writeFileSync('DangAnh/index.html',plain);
  assert.throws(() => main(['DangAnh'],mock),/Trùng mã/);
  console.log('OK');
} finally {
  process.chdir(root);
  fs.rmSync(tmp,{recursive:true,force:true});
}
