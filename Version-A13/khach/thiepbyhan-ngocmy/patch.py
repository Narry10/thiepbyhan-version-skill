import sys,re,base64,os
p=sys.argv[1]; b=open(p,'rb').read().decode('utf8')
here=os.path.dirname(os.path.abspath(__file__))
img=base64.b64encode(open(os.path.join(here,'anh2.webp'),'rb').read()).decode()
k=re.compile(r'(<div class="h">)<img alt="Mèo xám" src="[^"]+">')
assert k.search(b)
b=k.sub(lambda m:m.group(1)+'<img alt="Nguyễn Ngọc My" src="data:image/webp;base64,'+img+'">',b,1)
css='<style>section#rsvp .h{flex-direction:row-reverse!important;align-items:flex-end!important;justify-content:space-between;gap:0!important;margin:0 -6px 0 -10px!important}section#rsvp .h h2{flex:1;text-align:left!important;padding:0 0 70px 14px;font-size:clamp(34px,9.5vw,44px)!important;line-height:1.25!important;-webkit-text-stroke:6px #fff!important;margin:0!important}section#rsvp .h img{width:56%!important;margin-bottom:-64px!important;position:relative;z-index:1!important;filter:drop-shadow(0 4px 8px #0003)}section#rsvp .f{position:relative;z-index:2}</style>'
b=b.replace('</head>',css+'</head>',1)
open(p,'wb').write(b.encode('utf8'))
