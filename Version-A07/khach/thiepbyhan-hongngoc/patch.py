# Thêm section "Trân trọng kính mời" (khung ren) của mẫu A11 vào thiệp A07 của khách này.
# Chạy sau khi build:  python patch.py <output/.../public/index.html>
import sys, re, json, os
here = os.path.dirname(os.path.abspath(__file__))
root = os.path.abspath(os.path.join(here, '..', '..', '..'))
p = sys.argv[1]
b = open(p, 'rb').read().decode('utf8')
cfg = json.load(open(os.path.join(here, 'config.json'), encoding='utf-8-sig'))
a11 = open(os.path.join(root, 'Version-A11', 'index.html'), 'rb').read().decode('utf8')
sec = re.search(r'<section class="lace rv" id="loi-moi">.*?</section>', a11, re.S).group(0)
d, m, y = cfg['NGAY'].split('/')
thu = ['Thứ Hai','Thứ Ba','Thứ Tư','Thứ Năm','Thứ Sáu','Thứ Bảy','Chủ Nhật'][__import__('datetime').date(int(y), int(m), int(d)).weekday()]
val = {'TEN_GOI': cfg['TEN_GOI'], 'HO_TEN': cfg['HO_TEN'], 'THU': cfg.get('THU') or thu, 'NGAY_2SO': d.zfill(2),
       'THANG': str(int(m)), 'NAM': y, 'TRUONG': cfg['TRUONG'], 'GIO': '<span data-gio>%s</span>' % cfg['GIO']}
sec = sec.replace(' của {{TEN_GOI}}', '').replace('<div class="bf"></div>', '').replace('lace rv', 'kmx').replace('class="in"', 'class="kmx-in"').replace('id="net"', 'id="kmxnet"').replace('url(#net)', 'url(#kmxnet)')
sec = re.sub(r'\{\{(\w+)\}\}', lambda k: val[k.group(1)], sec)
assert '{{' not in sec and 'kmxnet' in sec
css = '''<style>
.kmx{position:relative;width:min(94%,500px);margin:34px auto 40px;container-type:inline-size;filter:drop-shadow(0 12px 18px #43573a40);--r:#834652}
.kmx>svg{display:block;width:100%;height:auto;overflow:visible}
.kmx .dr{stroke-dasharray:1;stroke-dashoffset:0}.kmx .lf{transform-box:fill-box;transform-origin:center}
.kmx-in{position:absolute;inset:17% 20%;display:flex;flex-direction:column;align-items:center;justify-content:center;text-align:center;font-size:4.5cqw;line-height:1.42}
.kmx-in>*{margin:0;text-wrap:balance}
.kmx-in h2{font:400 5.2cqw/1.3 "Playfair Display",Georgia,serif;color:var(--r)}
.kmx-in p{color:var(--r)}
.kmx-in .nm{font:400 8.2cqw/1.3 "Pinyon Script",cursive;color:var(--r);margin:2.5cqw 0 3cqw;white-space:nowrap}
.kmx-in .dt{display:flex;align-items:center;gap:3cqw;font:400 4.3cqw/1.3 "Playfair Display",Georgia,serif;color:var(--r);margin:4cqw 0}
.kmx-in .dt b{font:400 11cqw/1 "Playfair Display",Georgia,serif;font-variant-numeric:lining-nums;padding:0 3cqw;border:solid #83465266;border-width:0 1px}
.kmx-in .tm{font:400 5.6cqw/1.3 "Playfair Display",Georgia,serif;font-variant-numeric:lining-nums;color:var(--r)}
</style>
'''
anchor = '<section class="loc" id="location">'
assert b.count(anchor) == 1 and 'id="loi-moi"' not in b
b = b.replace(anchor, css + sec + '\n ' + anchor)
open(p, 'wb').write(b.encode('utf8')); print('patch hongngoc OK')
