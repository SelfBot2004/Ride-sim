"""Read-only visual QA of paired ring-sampled coaster rail meshes (game art only).

Run with Blender in background and pass an output path after --. No scene writes.
This is consistency checking, not dimensional proof or real-world ride analysis.
"""
import argparse, json, sys
import numpy as np

def normalize(v):
    norms=np.linalg.norm(v,axis=-1,keepdims=True)
    if np.any(norms < 1e-10):
        raise ValueError("degenerate vector")
    return v/norms

def summarize(values):
    a=np.asarray(values)
    return dict(min=float(a.min()),median=float(np.median(a)),p95=float(np.percentile(a,95)),max=float(a.max()))

def diagnose(left,right,spine=None,closed=True):
    l,r=np.asarray(left,float),np.asarray(right,float)
    if l.shape != r.shape or l.ndim!=2 or l.shape[1]!=3 or len(l)<4 or not np.isfinite(l).all() or not np.isfinite(r).all():
        raise ValueError("matching finite Nx3 ring-center samples required")
    c=(l+r)/2
    # Detect explicit duplicate closing sample rather than reporting false zero segment.
    duplicated=np.linalg.norm(c[0]-c[-1])<1e-7 and np.linalg.norm(l[0]-l[-1])<1e-7 and np.linalg.norm(r[0]-r[-1])<1e-7
    if duplicated:
        c,l,r=c[:-1],l[:-1],r[:-1]
        if spine is not None: spine=np.asarray(spine)[:-1]
    axis=normalize(l-r)
    v=np.diff(c,axis=0)
    if closed: v=np.vstack([v,c[0]-c[-1]])
    ds=np.linalg.norm(v,axis=1)
    t=normalize(v)
    centers_t=normalize(t+np.roll(t,1,axis=0)) if closed else normalize(np.vstack([t[0],t[:-1]+t[1:],t[-1]]))
    # Projection avoids confusing banking with yaw and pitch.
    aside=normalize(axis-np.sum(axis*centers_t,axis=1,keepdims=True)*centers_t)
    # Parallel transport each lateral unit vector to the next local tangent.
    # Rodrigues minimal rotation; roll is the angular change about the local tangent.
    i=np.arange(len(c) if closed else len(c)-1)
    j=(i+1)%len(c); ta,tb=centers_t[i],centers_t[j]; a,b=aside[i],aside[j]
    k=np.cross(ta,tb); dot=np.clip(np.sum(ta*tb,axis=1),-1,1)
    if np.any(dot<-0.999999): raise ValueError("near-reversed tangent: rendered geometry cannot be audited reliably")
    rotated=a+np.cross(k,a)+np.cross(k,np.cross(k,a))/(1+dot[:,None])
    roll=np.degrees(np.arctan2(np.sum(np.cross(rotated,b)*tb,axis=1),np.sum(rotated*b,axis=1)))
    tangent_turn=np.degrees(np.arccos(np.clip(np.sum(ta*tb,axis=1),-1,1)))
    pair_perpendicular_error=np.degrees(np.arcsin(np.abs(np.sum(centers_t*axis,axis=1))))
    gauge=np.linalg.norm(l-r,axis=1)
    out={'scope':'game-art geometric consistency only; does not establish as-built ride geometry, operational safety or reference fit', 'samples':len(c),'duplicate_closing_sample':bool(duplicated),'closed_requested':closed,'modeled_length_m':float(ds.sum()),'centerline_spacing_m':summarize(ds),'rail_pair_spacing_m':summarize(gauge),'pair_perpendicular_error_deg':summarize(pair_perpendicular_error),'local_tangent_change_deg':summarize(tangent_turn),'local_transported_roll_step_deg':summarize(np.abs(roll)),'end_center_gap_m':float(np.linalg.norm(c[0]-c[-1])),'largest_roll_steps':[{'sample':int(x),'xyz':c[x].tolist(),'signed_deg':float(roll[x])} for x in np.argsort(np.abs(roll))[-8:][::-1]]}
    if spine is not None:
        s=np.asarray(spine,float)
        if s.shape!=c.shape or not np.isfinite(s).all(): raise ValueError('spine rings must correspond to rail rings')
        out['spine_center_offset_m']=summarize(np.linalg.norm(s-c,axis=1))
        out['spine_lateral_offset_m']=summarize(np.abs(np.sum((s-c)*aside,axis=1)))
    return out

def mesh_centers(obj, ring):
    points=np.array([obj.matrix_world@v.co for v in obj.data.vertices],float)
    if len(points)%ring: raise ValueError(f'{obj.name}: vertex count not divisible by ring size')
    if tuple(obj.data.polygons[0].vertices)!=(0,1,ring+1,ring):
        raise ValueError(f'{obj.name}: first face does not match contiguous ring layout')
    a=points.reshape(-1,ring,3)
    return a.mean(axis=1)

def ring_topology(obj, ring):
    n=len(obj.data.vertices)//ring
    edges=np.array([tuple(e.vertices) for e in obj.data.edges],int)
    r=edges//ring
    delta=np.abs(r[:,0]-r[:,1])
    return {'vertex_count':len(obj.data.vertices),'ring_count':n,
        'closing_ring_edges':int(np.sum(delta==n-1)),
        'nonadjacent_nonclosing_ring_edges':int(np.sum((delta>1)&(delta!=n-1))),
        'adjacent_ring_edges':int(np.sum(delta==1)),
        'within_ring_edges':int(np.sum(delta==0))}

def crossmember_audit(obj,l,r):
    v=np.array([obj.matrix_world@x.co for x in obj.data.vertices],float)
    # Isolated mesh components; never guess stride or face order.
    parent=list(range(len(v)))
    def root(a):
        while parent[a]!=a:
            parent[a]=parent[parent[a]]
            a=parent[a]
        return a
    for edge in obj.data.edges:
        a,b=map(root,edge.vertices)
        if a!=b:parent[a]=b
    groups={}
    for i in range(len(v)):groups.setdefault(root(i),[]).append(i)
    center=(l+r)/2;side=normalize(l-r)
    count,indices,widths,vertical_dist=[],[],[],[]
    for ix in groups.values():
        pts=v[ix];mid=pts.mean(axis=0)
        ci=int(np.argmin(np.sum((center-mid)**2,axis=1)))
        indices.append(ci)
        count.append(len(ix))
        widths.append(np.ptp(pts@side[ci]))
        vertical_dist.append(float(np.linalg.norm(mid-center[ci])))
    ds=np.linalg.norm(np.roll(center,-1,axis=0)-center,axis=1)
    cumulative=np.r_[0,np.cumsum(ds)]
    ordered=np.sort(cumulative[indices]);gaps=np.diff(np.r_[ordered,ordered[0]+cumulative[-1]])
    return {'mesh_components':len(groups),'vertices_per_component':summarize(count),
        'component_lateral_span_m':summarize(widths),'nearest_center_sample_distance_m':summarize(vertical_dist),
        'spacing_along_centerline_m':summarize(gaps),
        'note':'Pure mesh grouping and spacing statistics; excludes classification of real track hardware or geometry acceptance.'}

def main():
    import bpy
    p=argparse.ArgumentParser(); p.add_argument('--left',default='Running rail L');p.add_argument('--right',default='Running rail R'); p.add_argument('--spine',default='Central tubular spine');p.add_argument('--rail-ring',type=int,default=14);p.add_argument('--spine-ring',type=int,default=16);p.add_argument('--open',action='store_true');p.add_argument('--output',required=True);p.add_argument('--crossmembers',default='Pressed trapezoid crossmember sequence')
    args=p.parse_args(sys.argv[sys.argv.index('--')+1:])
    meshes=[bpy.data.objects[n] for n in [args.left,args.right,args.spine]]
    l,r,s=[mesh_centers(obj,ring) for obj,ring in zip(meshes,[args.rail_ring,args.rail_ring,args.spine_ring])]
    data=diagnose(l,r,s,not args.open)
    data['ring_topology']={obj.name:ring_topology(obj,ring) for obj,ring in zip(meshes,[args.rail_ring,args.rail_ring,args.spine_ring])};
    if args.crossmembers: data['crossmember_visual_mesh']=crossmember_audit(bpy.data.objects[args.crossmembers],l,r)
    data['model']=bpy.data.filepath;data['mesh_objects']=[o.name for o in meshes]
    with open(args.output,'w') as f: json.dump(data,f,indent=2,allow_nan=False)
if __name__=='__main__': main()
