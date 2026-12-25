import sys
p=sys.argv[1]; b=open(p,'rb').read().decode('utf8')
js="""<script>/* giờ hẹn theo link: ?query=A01 -> 10h, ?query=A02 -> 12h */
{const S={A01:'10h',A02:'12h'},k=(new URLSearchParams(location.search).get('query')||'').trim().toUpperCase(),g=S[k];
if(g){const w=document.createTreeWalker(document.body,NodeFilter.SHOW_TEXT);let n;while(n=w.nextNode())if(n.nodeValue.includes('10h - 12h'))n.nodeValue=n.nodeValue.replace(/10h - 12h/g,g)}}</script>"""
assert b.count('</body>')==1 and '10h - 12h' in b
open(p,'wb').write(b.replace('</body>',js+'</body>').encode('utf8')); print('patch thutrang OK')
