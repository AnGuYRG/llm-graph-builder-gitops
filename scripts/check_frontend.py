from pathlib import Path
import json,re,hashlib,base64
p=Path('site'); cfg=json.loads(Path('firebase.json').read_text())
assert cfg['hosting']['public']=='site'
assert 'LLM Graph Builder' in (p/'index.html').read_text()
html=Path('app/index.html').read_text()
for url,sri in re.findall(r'src="(https://graph-builder-9000e.web.app/[^" ]+)"[^>]*integrity="sha384-([^" ]+)"',html):
    local=p/url.split('.web.app/',1)[1]
    assert local.is_file(),local
    assert base64.b64encode(hashlib.sha384(local.read_bytes()).digest()).decode()==sri,local
print('Frontend hosting configuration verified')
