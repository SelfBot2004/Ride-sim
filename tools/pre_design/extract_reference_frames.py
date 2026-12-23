#!/usr/bin/env python3
"""Extract bounded, exact-PTS game-art reference frames; dedupe byte-identical JPEGs.
Not photogrammetric verification; source videos stay unchanged. No network or dependencies."""
import argparse, hashlib, json, pathlib, re, shutil, subprocess, tempfile, math

def sha(path):
    h=hashlib.sha256()
    with path.open('rb') as f:
        for block in iter(lambda:f.read(1024*1024),b''):h.update(block)
    return h.hexdigest()

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('source',type=pathlib.Path)
    p.add_argument('output',type=pathlib.Path)
    p.add_argument('--interval',type=float,default=1.0,help='minimum seconds between selected frames')
    p.add_argument('--max-frames',type=int,default=200)
    p.add_argument('--width',type=int,default=1280)
    a=p.parse_args()
    if not a.source.is_file():p.error('source must be a local file')
    if a.output.exists():p.error('output must not exist')
    if not math.isfinite(a.interval) or a.interval<=0 or not 1<=a.max_frames<=5000 or not 160<=a.width<=4096:p.error('invalid bounds')
    ffmpeg=shutil.which('ffmpeg')
    if ffmpeg is None:p.error('ffmpeg not installed')
    a.output.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory(dir=a.output.parent,prefix='.frame-stage-') as tmp:
        d=pathlib.Path(tmp)
        filt=f"select='isnan(prev_selected_t)+gte(t-prev_selected_t,{a.interval})',scale='min(iw,{a.width})':-2,showinfo"
        cmd=[ffmpeg,'-hide_banner','-nostdin','-loglevel','info','-i',str(a.source.resolve()),'-map','0:v:0','-an','-sn','-vf',filt,'-frames:v',str(a.max_frames),'-fps_mode','passthrough','-q:v','2',str(d/'frame_%06d.jpg')]
        log=d/'ffmpeg.log'
        with log.open('wb') as f:
            r=subprocess.run(cmd,stdout=subprocess.DEVNULL,stderr=f)
        if r.returncode:raise RuntimeError(f"ffmpeg failed ({r.returncode}): "+log.read_text(errors='replace')[-2000:])
        stamp=re.compile(r"\bn:\s*(\d+)\s+pts:\s*(-?\d+)\s+pts_time:([-+eE.\d]+)")
        timings=[(int(n),int(pts),float(t)) for n,pts,t in stamp.findall(log.read_text(errors='replace'))]
        paths=sorted(d.glob('frame_*.jpg'))
        if len(paths)!=len(timings) or not paths:raise RuntimeError(f"frame/timestamp mismatch {len(paths)} versus {len(timings)}")
        seen={}; frames=[]
        for path, (index,pts,seconds) in zip(paths,timings):
            digest=sha(path)
            duplicate=seen.get(digest)
            frames.append({'index':index,'pts':pts,'seconds':seconds,'sha256':digest,'file':duplicate or path.name,'duplicate':bool(duplicate)})
            if duplicate:path.unlink()
            else:seen[digest]=path.name
        (d/'manifest.json').write_text(json.dumps({'schema':1,'source_name':a.source.name,'source_sha256':sha(a.source),'source_bytes':a.source.stat().st_size,'ffmpeg':subprocess.check_output([ffmpeg,'-version'],text=True).splitlines()[0],'interval_min_seconds':a.interval,'max_frames':a.max_frames,'width_cap':a.width,'decoded_selected':len(paths),'unique_jpegs':len(seen),'frames':frames},indent=2)+'\n')
        log.unlink()
        d.rename(a.output)
    print(f'{len(paths)} selected frames, {len(seen)} unique images → {a.output}')
if __name__=='__main__':main()
