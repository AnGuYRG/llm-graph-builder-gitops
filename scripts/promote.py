from pathlib import Path
import re, sys
value=sys.argv[1]
if not re.fullmatch(r'sha256:[0-9a-f]{64}',value): raise SystemExit('Digest required')
p=Path('gitops/cloud/kustomization.yaml'); s=p.read_text()
s,n=re.subn(r'    (?:newTag|digest):[^\n]+','    digest: '+value,s)
if n!=1: raise SystemExit('Expected exactly one image')
s,n=re.subn(r'    count: [01]','    count: 1',s)
if n!=1: raise SystemExit('Expected exactly one replica setting')
p.write_text(s)
