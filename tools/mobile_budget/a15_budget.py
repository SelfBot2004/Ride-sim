#!/usr/bin/env python3
"""Validate explicit measured selections, never estimate unknown costs as zero."""
import argparse, json, sys
from pathlib import Path

COUNTS = ("triangles", "draw_calls", "collision_shapes", "nodes")
RES = ("texture_bytes", "mesh_bytes")
ALL = COUNTS + RES
def integer(v):
    return type(v) is int and v >= 0
def analyze(policy, manifest):
    problems = []
    results = []
    def err(msg): problems.append(msg)
    if policy.get("schema") != 1 or manifest.get("schema") != 1:
        return {"ok":False,"errors":["unsupported schema"],"samples":[]}
    try:
        s = policy["streaming"]
        if not (0<s["collision_enter_m"]<s["collision_exit_m"]<=s["near_enter_m"]<s["near_exit_m"]<s["far_enter_m"]<s["far_exit_m"]<=s["preload_m"]):
            err("invalid distance ordering/hysteresis")
        if not all(integer(policy[mode][k]) for mode in ("steady","transient") for k in ALL):
            err("invalid budget values")
        if not all(policy["steady"][k]<=policy["transient"][k] for k in ALL):
            err("transient budget lower than steady")
        for k in ("requests_in_flight","instantiate_ms_per_frame","min_residency_s"):
            if not isinstance(s[k], (int,float)) or s[k]<=0: err("invalid streaming limit "+k)
    except (KeyError,TypeError,ValueError):
        return {"ok":False,"errors":["invalid policy"],"samples":[]}
    resources = {}
    zones = {}
    try:
        for row in manifest["resources"]:
            rid=row["id"]
            if rid in resources: err("duplicate resource "+rid)
            if row["kind"] not in RES or not integer(row["bytes"]):
                err("unknown or invalid resource cost "+rid)
                continue
            resources[rid] = row
        for row in manifest["zones"]:
            zid=row["id"]
            if zid in zones: err("duplicate zone "+zid)
            zones[zid]=row
            variants=row["variants"]
            if "near" not in variants: err("missing near model "+zid)
            for name, variant in variants.items():
                p=f"{zid}/{name}"
                if not all(integer(variant.get(k)) for k in COUNTS):
                    err("unknown or invalid metric "+p)
                rr=variant["resources"]
                if len(rr)!=len(set(rr)): err("duplicate resource reference "+p)
                for rid in rr:
                    if rid not in resources: err("unknown resource "+rid+" in "+p)
                if name!="near":
                    if variant.get("reviewed") is not True: err("unreviewed alternate "+p)
                    if variant["collision_shapes"]!=0: err("far collision enabled "+p)
                    near=variants.get("near",{})
                    if integer(near.get("triangles")) and integer(variant.get("triangles")) and variant["triangles"]>near["triangles"]:
                        err("alternate more expensive than near "+p)
        if not manifest["samples"]: err("no active-set samples")
        for sample in manifest["samples"]:
            label=sample["id"]; mode=sample["mode"]
            if mode not in ("steady","transient"):
                err("invalid sample mode "+label); continue
            tally={k:0 for k in ALL}
            seen=set(); rr=set()
            for pick in sample["active"]:
                zid=pick["zone"]; lod=pick["variant"]
                if zid in seen: err("multiple active variants "+zid+" in "+label); continue
                seen.add(zid)
                if zid not in zones or lod not in zones[zid]["variants"]:
                    err(f"unknown selection {zid}/{lod} in {label}"); continue
                v=zones[zid]["variants"][lod]
                for k in COUNTS:
                    if integer(v.get(k)): tally[k]+=v[k]
                rr.update(v["resources"])
            # Resident-but-not-visible resources (preloaded/transition assets).
            rr.update(sample.get("resident_resources",[]))
            for rid in rr:
                if rid not in resources: err("unknown resident resource "+rid+" in "+label)
                else:
                    r=resources[rid]; tally[r["kind"]]+=r["bytes"]
            for k in ALL:
                if tally[k]>policy[mode][k]:
                    err(f"{label}: {k} {tally[k]} > {policy[mode][k]}")
            results.append({"id":label,"mode":mode,"totals":tally,"active_zones":len(seen),"unique_resident_resources":len(rr)})
    except (KeyError,TypeError,ValueError,AttributeError) as e:
        err("malformed manifest: "+str(e))
    return {"ok":not problems,"errors":problems,"samples":results,"scope":"explicit active/resident selections only; not on-device performance proof"}
def main():
    ap=argparse.ArgumentParser()
    ap.add_argument("manifest",type=Path)
    ap.add_argument("--policy",type=Path,default=Path(__file__).with_name("a15-policy.json"))
    a=ap.parse_args()
    try:
        result=analyze(json.loads(a.policy.read_text()),json.loads(a.manifest.read_text()))
    except (OSError,ValueError,TypeError) as e:
        result={"ok":False,"errors":[str(e)],"samples":[]}
    print(json.dumps(result,indent=2))
    return 0 if result["ok"] else 1
if __name__=="__main__":
    sys.exit(main())
