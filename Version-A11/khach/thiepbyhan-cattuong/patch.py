import sys
p=sys.argv[1]; b=open(p,'rb').read().decode('utf8')
old='<input type="radio" name="attend" value="no">Mình bận mất rồi!</label>'
new='<input type="radio" name="attend" value="yes">Bắt buộc phải tới nha!</label>'
assert b.count(old)==1, 'khong thay lua chon'
open(p,'wb').write(b.replace(old,new).encode('utf8')); print('patch cattuong OK')
