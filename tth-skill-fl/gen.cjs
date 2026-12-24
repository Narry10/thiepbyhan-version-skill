'use strict';
const fs = require('node:fs');
const path = require('node:path');
const {spawnSync} = require('node:child_process');
const {prepare} = require('./Version-Normal/scripts/html.cjs');
const read = file => fs.readFileSync(file, 'utf8').replace(/^\uFEFF/, '');
const json = file => JSON.parse(read(file));
const write = (file, data) => {
  fs.mkdirSync(path.dirname(file), {recursive:true});
  fs.writeFileSync(file, typeof data === 'string' ? data : JSON.stringify(data,null,2)+'\n');
};
const fail = msg => { throw Error(msg); };
const gitSh = path.join(process.env.ProgramFiles || 'C:/Program Files','Git/bin/sh.exe');
const sh = process.platform === 'win32' && fs.existsSync(gitSh) ? gitSh : 'sh';
function exec(cwd, args, capture=false, extra={}) {
  const r = spawnSync(sh,['-c','exec "$@"','tth',...args],{
    cwd, env:{...process.env,CHI_KIEM_TRA:'',TTH_PREVIEW:'',...extra},
    encoding:'utf8', stdio:capture?['ignore','pipe','inherit']:'inherit', maxBuffer:16*1024*1024
  });
  if (r.error) throw r.error;
  if (r.status !== 0) fail('Không chạy được '+args.slice(0,2).join(' '));
  return r.stdout || '';
}
function generate(args) {
  process.chdir(__dirname);
  const [model,...tail]=args;
  const options=tail.filter(a=>a.startsWith('--'));
  const files=tail.filter(a=>!a.startsWith('--'));
  const normal=model==='Normal';
  if (!['A07','A09','A10','A11','A12','A13','A14','A15','A16','Normal'].includes(model) ||
      options.some(o=>!['--preview','--check','--deploy','--cf','--firebase'].includes(o)) ||
      files.length>1 || (normal&&!files.length) ||
      (options.includes('--firebase')&&options.includes('--cf')) ||
      (options.includes('--deploy')&&options.some(o=>['--preview','--check'].includes(o))))
    fail('Dùng node gen.cjs A11 [config.json] [--deploy] hoặc node gen.cjs Normal "Tên thư mục" [--deploy]');
  const live=options.includes('--deploy');
  const host=options.includes('--firebase')?'firebase':'cloudflare';
  const cfg={...json('settings.json'),...(fs.existsSync('settings.local.json')?json('settings.local.json'):{})};
  const root='Version-'+model;
  const input=files[0]||'config.json';
  if (normal && (/[\\/:]/.test(input)||/^\.+$|^(scripts|output|preview|khach|assets)$/i.test(input))) fail('Tên thư mục Normal không hợp lệ');
  const src=path.resolve(root,input,normal?'index.html':'');
  if (!src.startsWith(path.resolve(root)+path.sep)) fail('Đường dẫn ngoài thư mục mẫu');
  const config=normal?{}:json(src);
  if(!normal && (typeof config.SDT!=='string'||!/^0\d{9}$/.test(config.SDT.replace(/[ .-]/g,''))))fail('SDT cần là chuỗi 10 chữ số bắt đầu bằng số 0.');
  const slug=input.normalize('NFD').replace(/\p{M}/gu,'').toLowerCase().replaceAll('đ','d').replace(/[^a-z0-9-]/g,'');
  const id=normal?(slug.startsWith(cfg.normalPrefix)?slug:cfg.normalPrefix+slug):config.TEN_DU_AN;
  if(typeof id!=='string'||!/^[a-z][a-z0-9-]{4,28}[a-z0-9]$/.test(id)) fail('Mã dự án cần 6–30 ký tự a-z, số, dấu gạch ngang. Bắt đầu bằng chữ và kết thúc bằng chữ hoặc số.');
  const plan=normal?prepare(read(src)):null;
  if(plan?.needsSdk && host!=='firebase') fail('HTML yêu cầu Firebase SDK. Chọn --firebase hoặc bỏ đoạn Firebase trong file khách.');
  const preview='preview/'+id;
  const output='output/'+id;
  const source=path.relative(__dirname,src).split(path.sep).join('/');
  function build(test,url,sdk) {
    const dir=root+'/'+(test?preview:output);
    const page=dir+'/public/index.html';
    if(normal){
      write(page,plan.render(url,sdk));
      if(!test && host==='firebase')write(dir+'/firebase.json',{hosting:{public:'public'}});
    }else{
      const file=(test?preview:output)+'/config.day-du.json';
      write(root+'/'+file,{...config,HOST:test?'cloudflare':host,SHEET_URL:url,FIREBASE:sdk});
      exec(root,['sh','build.sh',file],false,{TTH_PREVIEW:test?'1':''});
    }
    if(test){
      const html=read(page).replaceAll(url,'');
      const guard='<script>document.addEventListener("submit",function(e){e.preventDefault();e.stopImmediatePropagation();alert("Bản xem thử chưa kết nối Google Sheet.")},true)</script>';
      write(page,/<head\b[^>]*>/i.test(html)?html.replace(/<head\b[^>]*>/i,h=>h+guard):guard+html);
    }else if(!read(page).includes(url))fail('Thiếu URL nhận phản hồi trong HTML.');
    return page;
  }
  const mock='https://script.google.com/macros/s/AKfyPreviewOnly/exec';
  const local=build(true,mock,plan?.needsSdk?{projectId:id}:undefined);
  if(!live){console.log('Xem thử:',local);return;}
  if(id.startsWith('demo-')||input==='demo-normal'||(!normal && config.SDT==='0000000000'))fail('Hãy thay dữ liệu ví dụ trước khi deploy.');
  const log='logs/'+id+'.json';
  const sheetFile='scripts/sheets/'+id+'/log.json';
  const old=fs.existsSync(log)?json(log):null;
  if(old && (old.model!==model || old.source!==source || old.host!==host))fail('Mã dự án đã thuộc đơn khác hoặc hosting khác. Kiểm tra '+log);
  if(old?.SHEET_URL && (!fs.existsSync(sheetFile)||old.SHEET_URL!==json(sheetFile).SHEET_URL))fail('Thiếu hoặc lệch log Sheet cũ.');
  if(!old && fs.existsSync('scripts/sheets/'+id))fail('Đã có dữ liệu Sheet nhưng thiếu log dự án. Kiểm tra trước khi tiếp tục.');
  if(!cfg.sheetEmail)fail('Điền sheetEmail trong settings.local.json trước khi deploy.');
  if(!exec('scripts',['clasp','show-authorized-user'],true).toLowerCase().includes('logged in as '+cfg.sheetEmail.toLowerCase()+'.'))fail('Đăng nhập đúng email bằng clasp login.');
  if(host==='cloudflare'){
    if(!/^[a-f0-9]{32}$/i.test(cfg.cloudflareAccountId))fail('Điền cloudflareAccountId từ wrangler whoami.');
    process.env.CLOUDFLARE_ACCOUNT_ID=cfg.cloudflareAccountId;
  }
  const state=old||{id,model,source,host,sheetEmail:cfg.sheetEmail,account:host==='cloudflare'?cfg.cloudflareAccountId:null};
  if(state.sheetEmail!==cfg.sheetEmail || (host==='cloudflare'&&state.account!==cfg.cloudflareAccountId))fail('Tài khoản khác với log đơn cũ.');
  const dir=root+'/'+output;
  fs.mkdirSync(dir,{recursive:true});
  if(fs.existsSync(dir+'/public')&&fs.readdirSync(dir+'/public').some(n=>n!=='index.html')) fail('Có tệp ngoài index.html trong public. Hãy kiểm tra lại.');
  if(!state.created){
    if(host==='cloudflare')exec(dir,['wrangler','pages','project','create',id,'--production-branch','main','--force']);
    else exec(dir,['firebase','projects:create',id,'--display-name',id,'--non-interactive']);
    state.created=true;
  }
  state.status='pending';
  write(log,state);
  let sdk;
  if(host==='firebase'){
    exec('scripts',['sh','tao-project.sh',id]);
    sdk=json('scripts/output-firebase/'+id+'.json').FIREBASE;
  }
  if(!fs.existsSync(sheetFile))exec('scripts',['sh','tao-sheet.sh',id]);
  const sheet=json(sheetFile);
  if(sheet.name!==id||!sheet.sheet||!sheet.script||!/^https:\/\/script\.google\.com\/macros\/s\/AKfy[\w-]+\/exec$/.test(sheet.SHEET_URL))fail('Kiểm tra '+sheetFile);
  Object.assign(state,sheet);
  write(log,state);
  state.file=build(false,sheet.SHEET_URL,sdk);
  if(host==='cloudflare'){
    const result=exec(root,['sh','../deploy-cf.sh',output,id],true);
    console.log(result);
    state.web=result.match(/Link thiệp:\s*(https:\/\/[a-z0-9-]+\.pages\.dev)/)?.[1];
    if(!state.web)fail('Kiểm tra tên miền Cloudflare trong Dashboard.');
  }else{
    exec(dir,['firebase','deploy','--only','hosting','--project',id,'--non-interactive']);
    state.web='https://'+id+'.web.app';
  }
  state.status='deployed';
  state.updated=new Date().toISOString();
  write(log,state);
  console.log('Thiệp:',state.web,'\nGoogle Sheet:',state.sheet,'\nApps Script:',state.script,'\nSheet mới cần chạy setup và cấp quyền một lần.');
}
function main(args){try{generate(args)}catch(e){console.error(e.message);process.exitCode=1;}}
module.exports={main};
if(require.main===module)main(process.argv.slice(2));
