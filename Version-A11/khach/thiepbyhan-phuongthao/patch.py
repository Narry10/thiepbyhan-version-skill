import sys,re
p=sys.argv[1]; b=open(p,'rb').read().decode('utf8')
cd='''<section class="tw-rsvp" id="rsvp" data-target="2027-03-14T10:00:00+07:00"><div class="h"><h2>Đếm ngược</h2></div>
<div class="f" style="text-align:center"><p style="margin-bottom:14px">đến buổi chụp kỷ yếu của Thảo</p>
<div id="cd" style="display:grid;grid-template-columns:repeat(4,1fr);gap:8px"><div class="o" style="display:block;min-height:0;padding:12px 4px;margin:0"><b style="display:block;font:400 34px/1.1 'Playfair Display',serif;color:var(--r)" data-u="d">0</b><span style="font-size:14px">ngày</span></div><div class="o" style="display:block;min-height:0;padding:12px 4px;margin:0"><b style="display:block;font:400 34px/1.1 'Playfair Display',serif;color:var(--r)" data-u="h">0</b><span style="font-size:14px">giờ</span></div><div class="o" style="display:block;min-height:0;padding:12px 4px;margin:0"><b style="display:block;font:400 34px/1.1 'Playfair Display',serif;color:var(--r)" data-u="m">0</b><span style="font-size:14px">phút</span></div><div class="o" style="display:block;min-height:0;padding:12px 4px;margin:0"><b style="display:block;font:400 34px/1.1 'Playfair Display',serif;color:var(--r)" data-u="s">0</b><span style="font-size:14px">giây</span></div></div>
<p style="margin-top:16px">Hẹn gặp bạn nhé!</p></div>
<script>{const s=document.currentScript.closest('.tw-rsvp'),t=new Date(s.dataset.target).getTime(),q=u=>s.querySelector('[data-u='+u+']');
const f=()=>{let d=Math.max(0,t-Date.now())/1000|0;q('d').textContent=d/86400|0;q('h').textContent=d%86400/3600|0;q('m').textContent=d%3600/60|0;q('s').textContent=d%60};f();setInterval(f,1000)}</script></section>'''
b,n1=re.subn(r'<section class="tw-rsvp" id="rsvp".*?</section>',lambda m:cd,b,count=1,flags=re.S)
b,n2=re.subn(r'trong lễ tốt nghiệp của','trong buổi chụp kỷ yếu của',b)
assert n1==1 and n2>=1,(n1,n2)
open(p,'wb').write(b.encode('utf8')); print('patch phuongthao OK')
