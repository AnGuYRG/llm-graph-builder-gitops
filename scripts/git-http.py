from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlsplit
import os, subprocess
class Handler(BaseHTTPRequestHandler):
    def do_GET(self): self.git()
    def do_POST(self): self.git()
    def git(self):
        url=urlsplit(self.path)
        if not url.path.startswith('/graph.git/') or 'git-receive-pack' in self.path:
            self.send_error(403); return
        body=self.rfile.read(int(self.headers.get('Content-Length',0)))
        env=os.environ|dict(GIT_PROJECT_ROOT='/repo',GIT_HTTP_EXPORT_ALL='1',PATH_INFO=url.path,QUERY_STRING=url.query,REQUEST_METHOD=self.command,CONTENT_TYPE=self.headers.get('Content-Type',''),CONTENT_LENGTH=str(len(body)),HTTP_GIT_PROTOCOL=self.headers.get('Git-Protocol',''))
        result=subprocess.run(['git','http-backend'],input=body,stdout=subprocess.PIPE,stderr=subprocess.PIPE,env=env,timeout=30)
        head,sep,data=result.stdout.partition(b'\r\n\r\n')
        if not sep: self.send_error(502); return
        headers=[line.decode().split(':',1) for line in head.split(b'\r\n') if b':' in line]
        status=next((int(v.strip().split()[0]) for k,v in headers if k.lower()=='status'),200)
        self.send_response(status)
        for k,v in headers:
            if k.lower() not in ('status','content-length'): self.send_header(k,v.strip())
        self.send_header('Content-Length',str(len(data)));self.end_headers();self.wfile.write(data)
ThreadingHTTPServer(('0.0.0.0',8000),Handler).serve_forever()
