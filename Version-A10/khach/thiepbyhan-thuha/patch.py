import sys,re
p=sys.argv[1]; b=open(p,'rb').read().decode('utf8')
R=[('Graduation Invitation: Nguyễn Thu Hà','Birthday Invitation: Nguyễn Thu Hà'),
('<small>Graduation Invitation</small>','<small>Birthday Invitation</small>'),
('<h1>Graduation Invitation</h1>','<h1>Birthday Invitation</h1>'),
('trân trọng kính mời</p>','rất vui được mời</p>'),
('<h2>Ngày mình tốt nghiệp</h2>','<h2>Sinh nhật tuổi 18 của mình</h2>'),
('Cảm ơn bạn đã là một phần trong những năm tháng rực rỡ nhất của mình.','Cảm ơn bạn đã luôn ở bên mình suốt những năm tháng vừa qua.'),
('Ngày mình khoác lên áo tốt nghiệp, mình rất mong có bạn ở đó: cùng chụp một tấm hình, ôm nhau một cái, và giữ khoảnh khắc này thật lâu.','Tròn 18 tuổi, mình muốn có bạn ở đó: cùng nâng ly, cùng cười thật to, và giữ lại một buổi tối thật đáng nhớ.'),
('một chặng đường khép lại, một mùa hoa mở ra','tuổi 18 bắt đầu, một mùa hoa mới mở ra'),
('mong được gặp bạn giữa một ngày nhiều hoa và nắng','mong được gặp bạn trong buổi tiệc nhỏ của mình'),
('Hẹn gặp bạn nhé!</p>','Hẹn gặp bạn nhé!</p>')]
for a,c in R:
    assert a in b,a; b=b.replace(a,c)
b=re.sub(r'<section class="tw-con" id="contact">.*?</section>','',b,flags=re.S)
b=b.replace('</head>','<style>.im.cap{display:none!important}</style></head>',1)
assert 'tel:' not in b
open(p,'wb').write(b.encode('utf8'))
