import sys
p=sys.argv[1]; b=open(p,'rb').read().decode('utf8')
for a,c in [('Gửi bạn<','Gửi gia đình/bạn<'),('trân trọng mời bạn đến','trân trọng mời gia đình/bạn đến'),('Sự hiện diện của bạn là','Sự hiện diện của gia đình/bạn là')]:
    assert a in b,a; b=b.replace(a,c)
open(p,'wb').write(b.encode('utf8'))

# ---- Lịch tháng ----
b=open(p,'rb').read().decode('utf8')
cells=''.join('<i></i>' for _ in range(4))+''.join('<b class="hl"><span>24</span></b>' if d==24 else '<b>%d</b>'%d for d in range(1,32))
css='''<style>.tw-cal{--r:#66702f;--k:#5c4a48;--h:#b4637d;box-sizing:border-box;width:min(100%,480px);margin:0 auto;padding:44px 20px 18px;font:500 18px/1.5 "Cormorant Garamond",Georgia,serif;color:var(--k);text-align:center}.tw-cal *{box-sizing:border-box}.tw-cal h2{font:400 clamp(44px,14.5vw,58px)/1.05 "Pinyon Script",cursive;color:var(--r);margin:0 0 22px}.tw-cal .cd{position:relative;padding:22px 16px 18px;background:#fffdfa;border-radius:6px;box-shadow:0 10px 18px #5c4a4822,0 1px 2px #5c4a4833;outline:1px solid #66702f55;outline-offset:-9px}.tw-cal .mo{font:600 20px "Playfair Display",Georgia,serif;color:var(--r);letter-spacing:.06em;margin-bottom:12px}.tw-cal .g{display:grid;grid-template-columns:repeat(7,1fr);row-gap:6px;justify-items:center}.tw-cal .g u{text-decoration:none;font-size:14px;color:#66702f;font-weight:700}.tw-cal .g b{font-weight:600;font-size:18px;width:34px;height:34px;display:grid;place-items:center}.tw-cal .g b.hl{position:relative;color:#fff}.tw-cal .g b.hl::before{content:"";position:absolute;inset:-2px;background:var(--h);-webkit-mask:url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 24 24'%3E%3Cpath d='M12 21s-8-5.2-8-11a4.5 4.5 0 0 1 8-2.8A4.5 4.5 0 0 1 20 10c0 5.800-8 11-8 11z'/%3E%3C/svg%3E") center/contain no-repeat;mask:url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 24 24'%3E%3Cpath d='M12 21s-8-5.2-8-11a4.5 4.5 0 0 1 8-2.8A4.5 4.5 0 0 1 20 10c0 5.800-8 11-8 11z'/%3E%3C/svg%3E") center/contain no-repeat;animation:twcal 1.6s ease-in-out infinite}.tw-cal .g b.hl span{position:relative;font-size:16px}.tw-cal .dd{margin-top:16px;font:600 19px "Playfair Display",Georgia,serif;color:var(--k)}@keyframes twcal{50%{transform:scale(1.14)}}</style>'''
html='<section class="tw-cal" id="calendar"><h2>Save the date</h2><div class="cd"><div class="mo">THÁNG 1 · 2027</div><div class="g"><u>T2</u><u>T3</u><u>T4</u><u>T5</u><u>T6</u><u>T7</u><u>CN</u>'+cells+'</div><p class="dd" style="margin:16px 0 0">Chủ Nhật, 24 tháng 1 năm 2027</p></div></section>'
k='<section class="tw-loc" id="location">'
assert k in b
b=b.replace(k,html+k,1).replace('</head>',css+'</head>',1)
open(p,'wb').write(b.encode('utf8'))
