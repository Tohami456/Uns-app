#!/usr/bin/env python3
"""Seljuk gecme strapwork, polygons-in-contact, on exact dodecagon tilings.
usage: gen.py out.svg [tiling sq|hex] [theta] [n12] [halfwidth] [gap] [stroke] [cellpx] [boss outer] [boss inner ratio] [second boss outer]"""
import sys, math
from math import cos,sin,tan,radians,pi,sqrt,hypot
a=sys.argv[1:]+[None]*12
OUT=a[0] or 'tile.svg'; TIL=a[1] or 'sq'; TH=float(a[2] or 60); N12=int(a[3] or 2)
HW=float(a[4] or 3.2); GAP=float(a[5] or 1.6); SW=float(a[6] or 1.1); W=float(a[7] or 130)
E=W/(2+sqrt(3)); RC=E/(2*sin(pi/12))
def ngon(cx,cy,n,rot,e=E):
    r=e/(2*sin(pi/n)); return [(cx+r*cos(rot+2*pi*k/n),cy+r*sin(rot+2*pi*k/n)) for k in range(n)]
polys=[]
if TIL=='sq':
    H=W; polys.append(ngon(W/2,H/2,12,pi/12))
    polys.append(ngon(0,0,4,pi/4))
    d=E/2+E/(2*sqrt(3))
    for k in range(4): t=k*pi/2; polys.append(ngon(d*cos(t),d*sin(t),3,t))
else:
    H=W*sqrt(3); r=E/sqrt(3)
    for ox,oy in((W/2,H/4),(0,3*H/4)):
        polys.append(ngon(ox,oy,12,pi/12))
        # triangle gaps above/below, at circumradius distance W/sqrt3 from centre
        polys.append(ngon(ox,oy+W/sqrt(3),3,pi/2)); polys.append(ngon(ox,oy-W/sqrt(3),3,-pi/2))
def key(p): 
    x=round((p[0]%W)*1e4)%round(W*1e4); y=round((p[1]%H)*1e4)%round(H*1e4); return (x//10 if 0 else round(x/20),round(y/20))
def inter(p,d,q,e):
    det=d[0]*e[1]-d[1]*e[0]
    if abs(det)<1e-9: return None
    return ((q[0]-p[0])*e[1]-(q[1]-p[1])*e[0])/det
pieces=[] # (points, polyIndex)
for pi_,P in enumerate(polys):
    n=len(P); step=N12 if n==12 else 1; th=radians(TH)
    M=[];T=[]
    for i in range(n):
        A,B=P[i],P[(i+1)%n]; M.append(((A[0]+B[0])/2,(A[1]+B[1])/2)); T.append(math.atan2(B[1]-A[1],B[0]-A[0]))
    for i in range(n):
        j=(i+step)%n; d=(cos(T[i]+th),sin(T[i]+th)); e=(cos(T[j]+pi-th),sin(T[j]+pi-th))
        t=inter(M[i],d,M[j],e)
        if t is None: pieces.append(([M[i],M[j]],pi_)); continue
        assert t>0
        pieces.append(([M[i],(M[i][0]+t*d[0],M[i][1]+t*d[1]),M[j]],pi_))
# crossings: per piece list of (arc position, segIndex, crossingkey, strand-class, other line)
cr=[[] for _ in pieces]
def segs(p):
    s=0;o=[]
    for k in range(len(p)-1):
        L=hypot(p[k+1][0]-p[k][0],p[k+1][1]-p[k][1]); o.append((k,p[k],((p[k+1][0]-p[k][0])/L,(p[k+1][1]-p[k][1])/L),L,s)); s+=L
    return o
def cls(d): return round((math.degrees(math.atan2(d[1],d[0]))%180)*10)%1800
X={}
for i,(p,g) in enumerate(pieces):
    for k,A,d,L,s in segs(p):
        for j,(q,h) in enumerate(pieces):
            if h!=g or j==i: continue
            for _,C,e,L2,_ in segs(q):
                t=inter(A,d,C,e)
                if t is None: continue
                u=inter(C,e,A,d); 
                if 1e-6<t<L-1e-6 and 1e-6<u<L2-1e-6:
                    pt=(A[0]+t*d[0],A[1]+t*d[1]); cr[i].append((s+t,k,key(pt),cls(d),pt,e)); X.setdefault(key(pt),set()).update((cls(d),cls(e)))
    ss=segs(p); tot=ss[-1][3]+ss[-1][4]
    for pos,(k,A,d,L,s),pt in((0,ss[0],p[0]),(tot,ss[-1],p[-1])):
        X.setdefault(key(pt),set()).add(cls(d)); cr[i].append((pos,k,key(pt),cls(d),pt,None))
    cr[i].sort(key=lambda c:c[0])
bad=[v for v in X.values() if len(v)!=2]; assert not bad,('not 2-strand crossings',len(bad),bad[:3])
# alternate: over-class per crossing
cons={}
for c in cr:
    for u,v in zip(c,c[1:]):
        # strand over at u <=> under at v ; bit = class is the smaller one
        su=u[3]==min(X[u[2]]); sv=v[3]==min(X[v[2]])
        rel=(su!=sv) ^ True   # val(u)==val(v)^rel
        cons.setdefault(u[2],[]).append((v[2],rel)); cons.setdefault(v[2],[]).append((u[2],rel))
val={}
for r0 in X:
    if r0 in val: continue
    val[r0]=False; st=[r0]
    while st:
        u=st.pop()
        for v,r in cons[u]:
            w=val[u]^r
            if v in val: assert val[v]==w,'weave inconsistent'
            else: val[v]=w; st.append(v)
def over(c): return (c[3]==min(X[c[2]]))==val[c[2]]
out=[]; mind=1e9
for i,(p,g) in enumerate(pieces):
    S=segs(p)
    for a_,b_ in zip(cr[i],cr[i][1:]): mind=min(mind,b_[0]-a_[0])
    for side in(-1,1):
        w=side*HW; pts=[]
        for k,A,d,L,s in S:
            n=(-d[1],d[0])
            pts.append([(A[0]+w*n[0],A[1]+w*n[1]),d,L])
        if len(S)==2:
            t=inter(pts[0][0],pts[0][1],pts[1][0],pts[1][1]); B=(pts[0][0][0]+t*pts[0][1][0],pts[0][0][1]+t*pts[0][1][1])
            e0=(p[-1][0]-w*S[1][2][1],p[-1][1]+w*S[1][2][0])
            sg=[(pts[0][0],B),(B,e0)]
        else: 
            n=S[0][2]; sg=[(pts[0][0],(p[-1][0]-w*n[1],p[-1][1]+w*n[0]))]
        for k,(A,B) in enumerate(sg):
            L=hypot(B[0]-A[0],B[1]-A[1]); d=((B[0]-A[0])/L,(B[1]-A[1])/L); cuts=[]
            for c in cr[i]:
                if c[1]!=k or over(c): continue
                oc=[x for x in X[c[2]] if x!=c[3]][0]/10; e=(cos(radians(oc)),sin(radians(oc)))
                sn=abs(d[0]*e[1]-d[1]*e[0]); t=inter(A,d,c[4],e); r=(HW+GAP)/sn
                cuts.append((t-r,t+r))
                if t+r>L+1e-6 and c[5] : print('warn: cut runs past bend',round(t+r-L,2))
            cuts.sort(); x=0; iv=[]
            for lo,hi in cuts:
                if lo>x: iv.append((x,min(lo,L)))
                x=max(x,hi)
            if x<L: iv.append((x,L))
            for lo,hi in iv:
                if hi-lo>1e-3: out.append(((A[0]+lo*d[0],A[1]+lo*d[1]),(A[0]+hi*d[0],A[1]+hi*d[1])))
# normalise into the tile then stitch to polylines (mod lattice)
ends={}
for i,(A,B) in enumerate(out):
    ends.setdefault(key(A),[]).append((i,0)); ends.setdefault(key(B),[]).append((i,1))
used=set(); lines=[]
def walk(i,e):   # leave seg i through end e
    pts=[out[i][1-e],out[i][e]]; used.add(i)
    while 1:
        nx=[(j,f) for j,f in ends[key(pts[-1])] if j not in used]
        if len(nx)!=1: return pts
        j,f=nx[0]; used.add(j); q,r=out[j][f],out[j][1-f]
        pts.append((pts[-1][0]+r[0]-q[0],pts[-1][1]+r[1]-q[1]))
for i,s in enumerate(out):
    for e in(0,1):
        if i not in used and len(ends[key(s[1-e])])==1: lines.append(walk(i,e))
for i in range(len(out)):
    if i not in used: lines.append(walk(i,1))
def simp(p):
    r=[p[0]]
    for k in range(1,len(p)-1):
        u=(p[k][0]-r[-1][0],p[k][1]-r[-1][1]);v=(p[k+1][0]-p[k][0],p[k+1][1]-p[k][1])
        if abs(u[0]*v[1]-u[1]*v[0])>1e-3*hypot(*u)*hypot(*v): r.append(p[k])
    return r+[p[-1]]
# central 12-point boss, tips aligned with the points of the woven star opening
BO=float(a[8] or 26); BI=float(a[9] or .75)
if BO:
    cs=[(W/2,H/2)] if TIL=='sq' else [(W/2,H/4),(0,3*H/4)]
    for cx,cy,BO in [(x,y,r) for x,y in cs for r in (BO,float(a[10] or 14)) if r]:
        b=[(cx+(BO if k%2==0 else BO*BI)*cos(k*pi/12+(N12%2)*pi/12),cy+(BO if k%2==0 else BO*BI)*sin(k*pi/12+(N12%2)*pi/12)) for k in range(24)]
        lines.append(b+[b[0]])
K=4; D=[]
for l in map(simp,lines):
    xs=[q[0] for q in l]; ys=[q[1] for q in l]; m=2*SW
    for ox in range(-3,4):
        for oy in range(-3,4):
            if max(xs)+ox*W<-m or min(xs)+ox*W>W+m or max(ys)+oy*H<-m or min(ys)+oy*H>H+m: continue
            D.append('M'+'L'.join('%.2f %.2f'%((x+ox*W)*K,(y+oy*H)*K) for x,y in l)+('' if hypot(l[0][0]-l[-1][0],l[0][1]-l[-1][1])>1e-3 else 'Z'))
f=lambda v:('%.3f'%v).rstrip('0').rstrip('.')
svg='<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %s %s" width="%s" height="%s"><path fill="none" stroke="#FFE08A" stroke-width="%s" stroke-linejoin="miter" stroke-miterlimit="6" d="%s"/></svg>'%(f(W*K),f(H*K),f(W*K),f(H*K),f(SW*K),''.join(D))
open(OUT,'w').write(svg); print(OUT,'crossings',len(X),'min crossing spacing',round(mind,2),'bytes',len(svg))
