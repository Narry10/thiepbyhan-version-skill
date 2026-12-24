/* Chạy ngoại tuyến trong thư mục tạm. Các lệnh dịch vụ bên ngoài dùng bản giả lập. */
const fs=require('node:fs'), path=require('node:path'),os=require('node:os');
const assert=require('node:assert/strict'), cp=require('node:child_process');
const tmp=fs.mkdtempSync(path.join(os.tmpdir(),'tth test '));
const put=(f,s)=>{const dest=path.join(tmp,f);fs.mkdirSync(path.dirname(dest),{recursive:true});fs.writeFileSync(dest,s)};
const read=f=>fs.readFileSync(path.join(tmp,f),'utf8');
const src=f=>fs.readFileSync(path.join(__dirname,f));
const copy=f=>put(f,src(f));
const list=['A07','A09','A10','A11','A12','A13','A14','A15','A16'];
try{
  for(const f of ['gen.cjs','deploy-cf.sh','settings.json','scripts/Code.gs','scripts/appsscript.json','scripts/tao-sheet.sh','scripts/tao-project.sh','Version-A10/BaseMusic.mp3','Version-Normal/scripts/html.cjs','Version-Normal/scripts/rsvp.html','Version-Normal/scripts/submit.html','Version-Normal/demo-normal/index.html'])copy(f);
  for(const v of list)for(const f of ['index.html','build.sh','config.json'])copy('Version-'+v+'/'+f);
  const env={...process.env};
  const bin=path.join(tmp,'bin');
  const fake=(name,body)=>{put('bin/'+name,'#!/bin/sh\n'+body+'\n');fs.chmodSync(path.join(bin,name),0o755)};
  fake('clasp',[
    'case "$1" in',
    'show-authorized-user) echo "You are logged in as test@example.invalid.";;',
    'create-script) echo \'{"scriptId":"fake","parentId":["mock"]}\' >.clasp.json;;',
    'push) test -f Code.gs;;',
    '--json) echo AKfyTEST;;',
    '*) exit 1;; esac'
  ].join('\n'));
  fake('wrangler',[
    'case "$2" in',
    'project) if [ "$3" = list ]; then echo \'[{"name":"trial-a11","domains":["trial-a11-42.pages.dev"]}]\'; fi;;',
    'deploy) test -s public/index.html;;',
    '*) exit 1;; esac'
  ].join('\n'));
  fake('firebase',[
    'case "$1" in',
    'projects:create) exit 0;;',
    'projects:list) echo \'{"status":"success","result":[{"projectId":"trial-a10"}]}\';;',
    'apps:list) echo \'{"status":"success","result":[{"appId":"app"}]}\';;',
    'apps:sdkconfig) echo \'{"status":"success","result":{"sdkConfig":{"projectId":"trial-a10","appId":"app","storageBucket":"demo","messagingSenderId":"demo","authDomain":"demo","apiKey":"demo"}}}\';;',
    'deploy) test -s public/index.html;;',
    '*) exit 1;; esac'
  ].join('\n'));
  const win=process.platform==='win32';
  for(const k of Object.keys(env))if(k.toLowerCase()==='path')delete env[k];
  if(win)fs.copyFileSync(process.execPath,path.join(bin,'node.exe'));
  else fs.symlinkSync(process.execPath,path.join(bin,'node'));
  env.PATH=[bin,...(win?[]:['/usr/bin','/bin'])].join(path.delimiter);
  function run(...args){
    const r=cp.spawnSync(process.execPath,['gen.cjs',...args],{cwd:tmp,env,encoding:'utf8'});
    assert.equal(r.status,0,r.stderr+r.stdout);
  }
  const check=f=>{
    const s=read(f);
    assert(!/\{\{\w+\}\}/.test(s),f);
    for(const m of s.matchAll(/<script>([\s\S]*?)<\/script>/g))new Function(m[1]);
    return s;
  };
  const music=src('Version-A10/BaseMusic.mp3');
  const img=Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVQIW2P4//8/AwAI/AL+KDvqeAAAAABJRU5ErkJggg==','base64');
  for(const v of list){
    const dir='Version-'+v+'/',c=JSON.parse(read(dir+'config.json'));
    run(v);
    assert(check(dir+'preview/'+c.TEN_DU_AN+'/public/index.html').includes(c.HO_TEN));
    c.TEN_DU_AN='trial-'+v.toLowerCase();c.SDT='0000000001';c.LOI_CAM_ON='Một lời cảm ơn';
    put(dir+'test.json',JSON.stringify(c));
    const assets=dir+'khach/'+c.TEN_DU_AN+'/';
    put(assets+'nhac.mp3',music);
    for(const n of [1,2])put(assets+'anh'+n+'.png',img);
    run(v,'test.json');
    const s=check(dir+'preview/'+c.TEN_DU_AN+'/public/index.html');
    assert(s.includes(music.toString('base64')),v);
    if(v==='A07'||v==='A12')assert.equal(s.split(img.toString('base64')).length,3);
    if(v==='A11')assert(s.includes(c.LOI_CAM_ON));
    console.log(v,'OK');
  }
  run('Normal','demo-normal');
  assert(check('Version-Normal/preview/thiep-demo-normal/public/index.html').includes('tw-rsvp'));
  const {prepare}=require(path.join(tmp,'Version-Normal/scripts/html.cjs'));
  const url='https://script.google.com/macros/s/AKfyTEST/exec';
  for(const form of ['<section class="tw-rsvp" data-url=""></section>',"const FORM_URL=''",'fetch("{{SHEET_URL}}")','<form><input name="name"><input name="attend" value="yes"><input name="attend" value="no"></form>']){
    const html=prepare(form).render(url);
    assert(html.includes(url));assert.equal(prepare(html).render(url),html);
  }
  put('settings.local.json',JSON.stringify({sheetEmail:'test@example.invalid',cloudflareAccountId:'0'.repeat(32)}));
  run('A11','test.json','--deploy');
  run('A11','test.json','--deploy');
  assert.equal(JSON.parse(read('logs/trial-a11.json')).web,'https://trial-a11-42.pages.dev');
  run('A10','test.json','--firebase','--deploy');
  assert(check('Version-A10/output/trial-a10/public/index.html').includes(url));
  console.log('Normal, Cloudflare Pages, Firebase, Sheet (offline) OK');
}finally{
  fs.rmSync(tmp,{recursive:true,force:true});
}
