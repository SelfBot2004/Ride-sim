#!/usr/bin/env python3
"""Host-run QA against *exact packaged APK assets*, never the mutable project.
Copies APK assets/ into an immutable host ZIP (Godot --main-pack), adds selected
QA-only tests/fixtures under tests/, isolates all user:// and XDG state per suite,
checks exit + fatal script/parse/assert errors, and writes reproducible evidence.

Usage:
  python run_packed_suites.py APK PROJECT --output QA --test p11_new.gd
  python run_packed_suites.py APK PROJECT --output QA --suite-file suites.json
suite JSON: [{"test":"p11_new.gd","args":[],"expect":"PASS regex",
              "timeout":180,"name":"optional-identifier"}]
Tests must be under PROJECT/tests; package entries cannot be overwritten.
Results are host headless, not physical Android/GPU QA.
"""
from pathlib import Path, PurePosixPath
import argparse, concurrent.futures, hashlib, json, os, re, shutil, stat, subprocess, sys, tempfile, time, zipfile

def digest(path):
    with path.open('rb') as f:
        return hashlib.file_digest(f,'sha256').hexdigest()

def safe_path(name):
    if not name or '\\' in name or name.startswith('/') or ':' in name:
        raise ValueError(f"Unsafe archive path: {name}")
    parts=PurePosixPath(name).parts
    if any(p in ('','.','..') for p in parts) or str(PurePosixPath(name))!=name:
        raise ValueError(f"Noncanonical archive path: {name}")
    return name

def test_rel(name):
    if name.startswith('res://'):name=name[6:]
    if not name.startswith('tests/'):name='tests/'+name
    return safe_path(name)

def build_pack(apk,tests_root,out,tests,all_fixtures=True):
    entries={}; added={}
    with zipfile.ZipFile(apk) as zin, zipfile.ZipFile(out,'x',compression=zipfile.ZIP_STORED,allowZip64=True) as zout:
        names=set()
        for info in zin.infolist():
            if not info.filename.startswith('assets/') or info.is_dir():continue
            rel=safe_path(info.filename[len('assets/'):])
            if stat.S_ISLNK((info.external_attr>>16)&0xffff) or rel in names:
                raise ValueError(f"Duplicate/symlink APK asset: {rel}")
            names.add(rel); h=hashlib.sha256()
            with zin.open(info,'r') as fi,zout.open(rel,'w',force_zip64=False) as fo:
                for b in iter(lambda:fi.read(1024*1024),b''):
                    h.update(b);fo.write(b)
            entries[rel]={'sha256':h.hexdigest(),'bytes':info.file_size}
        if 'project.binary' not in entries and 'project.godot' not in entries:
            raise ValueError("APK assets contain no packaged Godot project. Unsupported export layout.")
        # Add selected GDScript tests and *only* test fixture files, not app source.
        selected={test_rel(t['test']) for t in tests}
        root=tests_root.resolve()
        files={tests_root.parent/p for p in selected}
        if all_fixtures:
            files.update(p for p in tests_root.rglob('*') if p.is_file() and p.suffix in ('.json','.bin','.csv','.txt','.gd','.uid'))
        for f in sorted(files):
            if not f.resolve().is_relative_to(root) or not f.is_file():
                raise ValueError(f"Missing/unsafe fixture: {f}")
            rel=safe_path('tests/'+f.relative_to(tests_root).as_posix())
            if rel in names:raise ValueError(f"Test cannot override actual APK asset {rel}")
            if rel not in selected and not all_fixtures:continue
            zout.write(f,rel);names.add(rel)
            added[rel]={'sha256':digest(f),'bytes':f.stat().st_size}
    # Independent byte-level comparison of copied assets, including raw
    # collision manifests, imported scenes/texture payloads. Not APK re-signing.
    with zipfile.ZipFile(out) as z:
        if len(z.namelist()) != len(entries)+len(added):raise ValueError("Pack entry count drift")
        for rel,e in {**entries,**added}.items():
            zi=z.getinfo(rel)
            with z.open(zi) as f:
                h=hashlib.file_digest(f,'sha256').hexdigest()
            if zi.file_size!=e['bytes'] or h!=e['sha256']:
                raise ValueError("Copy drift: "+rel)
    return {'apk_assets':entries,'qa_added':added,'qa_pack_sha256':digest(out),'qa_pack_bytes':out.stat().st_size}

FATAL=re.compile(r'(?im)^\s*(SCRIPT ERROR:|Parse Error:|.*Assertion failed(?:\.|:)|ERROR: (?:Failed loading resource|Could not load script|Failed to load script|Unable to load script))')
def suite(row,pack,out,godot,default_timeout):
    rel=test_rel(row['test'])
    name=row.get('name',Path(rel).stem)
    if not re.fullmatch(r'[\w.-]+',name) or name in ('.','..'):raise ValueError("Unsafe suite name")
    d=out/'suites'/name
    d.mkdir(parents=True,exist_ok=False)
    dirs={k:d/x for k,x in [('XDG_DATA_HOME','data'),('XDG_CONFIG_HOME','config'),('XDG_CACHE_HOME','cache')]}
    for path in dirs.values():path.mkdir()
    env=os.environ.copy();env.update({k:str(v) for k,v in dirs.items()})
    cmd=[godot,'--headless','--main-pack',str(pack),'--script','res://'+rel]
    if row.get('args'):cmd+=['--',*map(str,row['args'])]
    started=time.monotonic();log=d/'console.log';timed_out=False
    with log.open('wb') as f:
        try:
            cp=subprocess.run(cmd,cwd=d,env=env,stdout=f,stderr=subprocess.STDOUT,timeout=row.get('timeout',default_timeout),check=False)
            code=cp.returncode
        except subprocess.TimeoutExpired:
            code=124;timed_out=True
    txt=log.read_text(errors='replace')
    fatals=FATAL.findall(txt)
    expected=row.get('expect')
    match=expected is None or re.search(expected,txt,re.M) is not None
    return {'name':name,'test':rel,'argv':row.get('args',[]),'exit_code':code,'timed_out':timed_out,
            'expected':expected,'expect_matched':match,'fatal_errors':fatals[:20],
            'seconds':round(time.monotonic()-started,3),'pass':code==0 and not fatals and match,
            'log':str(log.relative_to(out)),
            'user_dir':str(dirs['XDG_DATA_HOME'].relative_to(out)),
            'log_sha256':digest(log),'log_bytes':log.stat().st_size}
def main():
    p=argparse.ArgumentParser(description=__doc__,formatter_class=argparse.RawTextHelpFormatter)
    p.add_argument('apk',type=Path);p.add_argument('project',type=Path)
    p.add_argument('--output',required=True,type=Path)
    p.add_argument('--test',action='append',default=[],help='tests/ path or bare .gd name; repeatable')
    p.add_argument('--suite-file',type=Path)
    p.add_argument('--jobs',type=int,default=1)
    p.add_argument('--timeout',type=float,default=180)
    p.add_argument('--godot',default='godot')
    p.add_argument('--pack-only',action='store_true')
    args=p.parse_args()
    apk=args.apk.resolve();project=args.project.resolve();out=args.output.resolve()
    if not apk.is_file():raise FileNotFoundError(apk)
    if out.exists():raise FileExistsError(f"Output must be new; tests never overwrite old evidence: {out}")
    rows=[{'test':t} for t in args.test]
    if args.suite_file:rows+=json.loads(args.suite_file.read_text())
    if not rows:raise ValueError("Supply at least one suite or suite-file")
    names=[r.get('name',Path(r['test']).stem) for r in rows]
    if len(names)!=len(set(names)):raise ValueError("Duplicate suite identifiers")
    for r in rows:test_rel(r['test'])
    godot=shutil.which(args.godot)
    if not godot:raise FileNotFoundError("Godot executable not found")
    out.mkdir(parents=True);pack=out/'apk-assets-qa.zip'
    meta=build_pack(apk,project/'tests',pack,rows)
    info={'scope':'Exact APK asset bytes; host already packaged resources, not physical Android or actual GPU', 'apk_sha256':digest(apk),'apk_bytes':apk.stat().st_size,
          'godot':subprocess.run([godot,'--version'],check=True,capture_output=True,text=True).stdout.strip(),
          'apk_asset_count':len(meta['apk_assets']),'qa_fixture_count':len(meta['qa_added']),
          'qa_pack_bytes':meta['qa_pack_bytes'],'qa_pack_sha256':meta['qa_pack_sha256']}
    (out/'pack_manifest.json').write_text(json.dumps(meta,indent=2)+'\n')
    print(json.dumps(info),flush=True)
    if args.pack_only:results=[]
    else:
        with concurrent.futures.ThreadPoolExecutor(max_workers=max(1,min(3,args.jobs))) as pool:
            futures=[pool.submit(suite,r,pack,out,godot,args.timeout) for r in rows]
            results=[]
            for f in concurrent.futures.as_completed(futures):
                result=f.result();results.append(result);print(json.dumps(result),flush=True)
    info['results']=sorted(results,key=lambda r:r['name'])
    info['pass_count']=sum(r['pass'] for r in results);info['suite_count']=len(results)
    info['pass']=bool(results) and all(r['pass'] for r in results)
    (out/'summary.json').write_text(json.dumps(info,indent=2)+'\n')
    return 0 if args.pack_only or info['pass'] else 1
if __name__=='__main__':sys.exit(main())
