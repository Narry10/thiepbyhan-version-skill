import sys,re
p=sys.argv[1]; b=open(p,'rb').read().decode('utf8')
b,n1=re.subn(r'(<section class="tw-loc" id="location"><h2>)Location Guide(</h2>)',r'\1Thank you\2',b,count=1)
letter='<p class="a" style="font-style:italic;line-height:1.7;margin:12px 0 18px">Thank you for being a part of my youth.<br>This January is my year book photoshoot and I really hope you can come.</p>'
b,n2=re.subn(r'<p class="a">.*?</p>\s*<a class="btn"[^>]*>Chỉ đường</a>',lambda m:letter,b,count=1,flags=re.S)
assert n1==1 and n2==1,(n1,n2)
open(p,'wb').write(b.encode('utf8')); print('patch lytra OK')
