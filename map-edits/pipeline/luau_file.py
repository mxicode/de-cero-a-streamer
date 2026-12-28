"""luau_file.py <script.luau> <out file> [place] [version]: runs a script in a throwaway copy of the place (the real one and
its latest version, unless said otherwise) and saves what it returns as a file. The script has to end with
    return { BinaryOutput = <buffer> }      -- e.g. SerializationService:SerializeInstancesAsync({ model })
Nothing changes in the place."""
import json,sys,time,urllib.request,urllib.parse,urllib.error
U='https://apis.roblox.com/cloud/v2/'
def call(url,body=None):
    r=urllib.request.Request(url,data=json.dumps(body).encode() if body is not None else None,headers={'Content-Type':'application/json'} if body is not None else {})
    return json.load(urllib.request.urlopen(r,timeout=30))
src=open(sys.argv[1],encoding='utf-8').read()
place=sys.argv[3] if len(sys.argv)>3 else '136078190015044'; version=sys.argv[4] if len(sys.argv)>4 else 'latest'
at='universes/10772182760/places/'+place+('' if version=='latest' else '/versions/'+version)
for attempt in range(12): # Roblox starts five a minute; when that is used up its answer says when the next one may start
    try: t=call(U+at+'/luau-execution-session-tasks',{'script':src,'enableBinaryOutput':True}); break
    except urllib.error.HTTPError as e:
        if e.code!=429 or attempt==11: raise
        wait=e.headers.get('x-ratelimit-reset','').split(',')[0].strip(); time.sleep((int(wait) if wait.isdigit() else 14)+1+attempt%3)
p=t['path']; t0=time.time()
while time.time()-t0<100:
    d=call(U+p)
    if d['state'] not in('PROCESSING','QUEUED'): break
    time.sleep(1.5)
print('state',d['state'],d.get('error') or '')
tok=''
while True:
    l=call(U+p+'/logs?maxPageSize=10000&pageToken='+tok)
    for x in l.get('luauExecutionSessionTaskLogs',[]):
        for m in x['messages']: print(m[:300])
    tok=l.get('nextPageToken') or ''
    if not tok: break
u=d.get('binaryOutputUri')
print({k:(v if k!='binaryOutputUri' else urllib.parse.urlparse(v).netloc) for k,v in d.items() if k not in('script','path')})
if u:
    data=urllib.request.urlopen(u,timeout=60).read(); open(sys.argv[2],'wb').write(data); print(len(data),'bytes saved')
