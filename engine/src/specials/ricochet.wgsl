// Ricochet. A rack of brass pegs curls up into a revolving lantern.
// Unroll a point to the same (x, y) coordinates as the throw integrator.
// Positive z is a standoff measured above the lacquered surface.
const RC_INK=vec3f(0.011,0.017,0.041);
const RC_BRASS=vec3f(0.937,0.39,0.079);
const RC_ROSE=vec3f(1.73,0.031,0.193);
const RC_BLUE=vec3f(0.071,0.39,1.297);
const RC_JADE=vec3f(0.013,0.73,0.651);
const RC_MILK=vec3f(1.79,1.571,1.073);

fn rcDye(key:f32)->vec3f {
    let f=satur(key);
    let warm=mix(RC_ROSE,vec3f(1.837,0.793,0.061),smoothstep(0.,0.39,f));
    let cool=mix(RC_JADE,vec3f(0.731,0.133,1.513),smoothstep(0.651,0.97,f));
    return mix(warm,cool,smoothstep(0.37,0.67,f));
}

struct Ricochet {
    bend:f32, spin:f32, tilt:f32, yaw:f32, roll:f32,
    height:f32, distance:f32, aim:vec2f, aspect:f32,
}

fn rcLens()->Ricochet {
    let t=s.special.y;
    let id=s.special.z*0.231;
    let a=s.view.x/s.view.y;
    let turnOut=smoothstep(1.73,8.377,t);
    let drum=smoothstep(9.611,16.93,t);
    let crown=smoothstep(10.97,18.57,t);
    let enter=smoothstep(18.317,25.93,t);
    let phase=t*0.473+id;
    let h=1.813;
    let close=5.1+h*max(1.381,1.971/a);
    let far=1.819+h*max(6.337,10.027/a);
    let full=3.31+h*max(5.893,3.871/a);
    let top=5.619+h*max(3.671,3.871/a)-5.23*enter;
    let d=mix(mix(mix(close,far,turnOut),full,drum),top,crown);
    let aim=(1.-turnOut)*vec2f(1.31*sin(id),1.641-0.291*t);
    let yaw=sin(phase*0.719)*mix(0.41,0.093,turnOut)*(1.-drum);
    let tilt=mix(0.109+0.193*cos(phase*0.531),0.331,drum)+1.217*crown;
    let arc=0.079*sin(phase+1.71);
    let spin=0.113*drum+0.47*(t-14.)*smoothstep(13.97,17.97,t);
    return Ricochet(0.031+0.969*drum,spin,tilt,yaw,arc,h,d,aim,a);
}

fn rcOrient(v:vec3f,l:Ricochet)->vec3f {
    let u=turn(v.xz,l.yaw);
    let b=turn(vec2f(v.y,u.y),l.tilt);
    return vec3f(turn(vec2f(u.x,b.x),l.roll),b.y);
}

fn rcAngle(x:f32,l:Ricochet)->f32 {
    return (x*l.bend)*(TAU/18.71)+l.spin;
}

// Place a rigid object relative to a tangent plane. The centers can
// move around the drum, while the pin shafts retain a circular section.
fn rcWarp(center:vec3f,offset:vec3f,l:Ricochet)->vec3f {
    let r=18.71/TAU;
    let radius=r/l.bend;
    let v=turn(vec2f(offset.x,radius-center.z-offset.z),-rcAngle(center.x,l));
    let z=radius-v.y-l.bend*r;
    return rcOrient(vec3f(v.x-l.aim.x,center.y+offset.y-l.aim.y,z),l);
}
fn rcNormal(n:vec3f,x:f32,l:Ricochet)->vec3f {
    let v=turn(n.xz,rcAngle(x,l));
    return rcOrient(vec3f(v.x,n.y,v.y),l);
}
fn rcClip(v:vec3f,l:Ricochet)->vec4f {
    let z=l.distance-v.z;
    return vec4f(l.height*v.xy/vec2f(l.aspect,1.),z-0.773,z);
}

struct RicochetPost {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) point:vec3f,
    @location(1) @interpolate(perspective,centroid) normal:vec3f,
    @location(2) @interpolate(flat) stamp:vec4f,
    @location(3) @interpolate(flat) detail:vec4f,
    @location(4) @interpolate(perspective,centroid) local:vec3f,
}

fn rcPos(id:u32)->vec2f {
    let row=id/19u;
    let x=f32(id%19u)-8.5-0.5*f32(row%2u);
    return vec2f(x,4.-f32(row));
}

@vertex fn rcPost(@location(0) point:vec4i,@location(1) normal:vec4f,@location(2) info:vec4u,
                  @builtin(instance_index) i:u32)->RicochetPost {
    let center=rcPos(i);
    var out:RicochetPost;
    if center.x>9. {
        out.pos=vec4f(0.,0.,-1.,1.);
        return out;
    }
    let l=rcLens();
    let stamp=bands.contacts[i];
    let key=satur(0.5+center.x/18.);
    let ring=sampleHistory(key,15.+(4.-center.y)*14.);
    let band=satur(key-0.0059*center.y);
    let hit=sampleDetail(band*127.,0);
    let tap=sampleHistory(band,0.);
    let kick=0.61*tap+0.931*hit.z;
    var q=vec3f(point.xyz)*(2./32767.);
    if info.y>=4u {q.z+=0.097*kick;}
    if info.y==3u {q.z+=0.097*kick*smoothstep(0.091,0.391,q.z);}
    let p=rcWarp(vec3f(center,0.),q,l);
    let n=rcNormal(normal.xyz,center.x,l);
    let detail=vec4f(f32(info.y),kick,ring,l.distance);
    return RicochetPost(rcClip(p,l),p,n,stamp,detail,q);
}

fn rcPolish(eye:vec3f,n:vec3f,alloy:vec3f)->vec3f {
    let d=satur(dot(eye,n));
    let fres=sq(1.-d);
    let r=reflect(-eye,n);
    let rim=pin(r.x+0.513*r.y+0.637,0.117);
    let key=pin(r.y-0.479,0.159);
    let bounce=pin(r.x+0.151,0.31);
    let strip=pin(r.x+0.91*r.y-0.77,0.057);
    let light=0.197+0.191*d+0.197*n.y+0.91*rim+0.331*key;
    let glare=RC_MILK*(0.837*strip+1.13*key*bounce);
    let fill=mix(RC_BLUE,RC_ROSE,0.5-0.49*r.x);
    return alloy*light+glare+fill*(0.317*fres+0.13*rim);
}

@fragment fn rcStrike(p:RicochetPost)->@location(0) vec4f {
    let kind=p.detail.x;
    let k=p.stamp;
    let eye=normalize(vec3f(0.,0.,p.detail.w)-p.point);
    let n=normalize(p.normal);
    let silver=vec3f(0.573,0.631,0.731);
    var alloy=select(RC_BRASS,silver,kind==3.);
    if kind==2. {alloy=RC_INK;}
    let base=rcPolish(eye,n,alloy);
    let hit=rcDye(k.y)*k.x;
    let dim=0.037+1.31*p.detail.y+0.113*p.detail.z;
    var col=base*0.77+hit*(0.31+0.61*satur(n.z));
    if kind==5. {
        let uv=p.local.xy/0.113;
        let r=length(uv);
        let window=pin(r-0.671,0.131);
        let gem=mix(RC_BLUE,RC_JADE,satur(0.51+0.49*uv.y));
        col=base*0.19+gem*dim+hit*2.51+RC_MILK*window*(0.091+0.91*k.x);
    }
    return vec4f(col,1.);
}


// A tangent disk bounds each glass sphere. Intersect the view ray with
// the glass to put the front surface at the right depth against the pins.
struct RicochetBall {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) ray:vec3f,
    @location(1) @interpolate(flat) sphere:vec4f,
    @location(2) @interpolate(flat) sound:vec2f,
}

@vertex fn rcDrop(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->RicochetBall {
    let drop=bands.beads[i];
    var out:RicochetBall;
    if drop.w<=0. {
        out.pos=vec4f(0.,0.,-1.,1.);
        return out;
    }
    let l=rcLens();
    let center=rcWarp(vec3f(drop.xy,0.251),vec3f(0.),l);
    // Traverse the two halves of the projected rim as one strip.
    let angle=(TAU/20.)*f32(v/2u);
    let uv=vec2f(cos(angle),sin(angle)*select(-1.,1.,v%2u==0u));
    let size=0.161*smoothstep(0.,0.123,drop.w);
    let eye=vec3f(0.,0.,l.distance);
    let to=eye-center;
    let u=normalize(vec3f(to.z,0.,-to.x));
    let b=cross(normalize(to),u);
    let d=dot(to,to);
    let rim=size*sqrt(d/max(0.041,d-size*size));
    let p=center+(uv.x*u+uv.y*b)*rim;
    return RicochetBall(rcClip(p,l),p-eye,vec4f(center-eye,size),drop.zw);
}

struct RicochetGem {
    @location(0) color:vec4f,
    @builtin(frag_depth) depth:f32,
}

@fragment fn rcGlass(f:RicochetBall)->RicochetGem {
    let dir=normalize(f.ray);
    let c=f.sphere.xyz;
    let radius=f.sphere.w;
    let closest=dot(c,dir)*dir;
    let delta=closest-c;
    let inset=sqrt(max(0.,radius*radius-dot(delta,delta)));
    let v=closest-inset*dir;
    let n=(delta-inset*dir)/max(0.0001,radius);
    let q=n.xy;
    let z=satur(-dot(n,dir));
    let r=reflect(dir,n);
    let body=rcDye(f.sound.x);
    let power=f.sound.y;
    let hot=pin(length(q+vec2f(0.337,-0.391)),0.139);
    let arc=pin(r.y-0.613,0.117);
    let edge=pin(z-0.361,0.197);
    let iris=1.-smoothstep(0.13,0.871,z);
    let caustic=pin(length(q-vec2f(0.119,-0.331))-0.37,0.151);
    let jewel=body*(0.043+0.27*z+iris*0.53+1.19*caustic);
    let spec=RC_MILK*(arc*0.371+edge*0.31+hot*2.377);
    let depth=1.-0.773/max(0.773,-v.z);
    return RicochetGem(vec4f(spec+jewel*(0.691+1.32*power),1.),depth);
}

@vertex fn rcGate(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->RicochetPost {
    let l=rcLens();
    let face=v/6u;
    let n=face/2u;
    let side=select(-1.,1.,face%2u==0u);
    let u=array<u32,6>(0u,1u,2u,2u,1u,3u)[v%6u];
    let uv=vec2f(f32(u%2u),f32(u/2u))*2.-1.;
    var q=vec3f(0.);
    q[n]=side;
    let normal=q;
    q[(n+1u)%3u]=uv.x;
    q[(n+2u)%3u]=uv.y;
    let rail=select(-1.,1.,i<18u);
    let x=f32(i%18u)-8.5;
    let band=(x+9.)/18.;
    let input=sampleHistory(band,0.);
    let accent=sampleDetail(band*127.,0);
    let echo=sampleHistory(band,67.);
    let tap=select(echo,input,rail>0.);
    let y=rail*(5.369+0.417*tap);
    let high=0.241+0.371*tap;
    let center=vec3f(x,y,0.319);
    let p=rcWarp(center+q*vec3f(0.477,high,0.31),vec3f(0.),l);
    let nn=rcNormal(normal,x,l);
    let state=vec4f(band,tap,input,accent.z);
    return RicochetPost(rcClip(p,l),p,nn,state,vec4f(rail,accent.x,accent.y,l.distance),q);
}

@fragment fn rcMetal(p:RicochetPost)->@location(0) vec4f {
    let eye=normalize(vec3f(0.,0.,p.detail.w)-p.point);
    let n=normalize(p.normal);
    let q=p.local;
    let tap=p.stamp.y;
    let ink=rcDye(p.stamp.x);
    let front=smoothstep(0.971,1.,q.z);
    let arc=pin(length(q.xy*vec2f(0.83,1.13))-0.47,0.071);
    let band=smoothstep(0.733,0.819,abs(q.x));
    let cap=rcPolish(eye,n,mix(RC_INK,RC_BRASS,band))*0.43;
    let light=ink*(0.091+0.59*tap+1.731*p.stamp.w);
    let lens=p.detail.x*q.y;
    let rim=pin(lens+0.871,0.067);
    let bar=0.37+0.11*cos(27.*q.x);
    let flame=RC_MILK*arc*(0.131+0.671*tap);
    let gleam=ink*rim*(1.13+0.57*tap);
    let top=0.891*smoothstep(0.971,1.,abs(q.y));
    let tile=abs(q.xz);
    let edge=pin(max(tile.x,tile.y)-0.797,0.091);
    let metal=RC_BRASS*edge*(0.671+p.detail.z*0.57);
    let gem=pin(length(q.xz)-0.431,0.13);
    let dial=metal+ink*(0.083+(0.37+1.13*tap)*gem);
    let line=pin(q.x-0.913*(p.detail.y-0.5),0.11);
    let snap=ink*p.detail.z*line*p.stamp.z;
    return vec4f(cap+gleam+front*(light*bar+flame+snap)+top*dial,1.);
}

struct RicochetBelt {
    @builtin(position) pos:vec4f,
    @location(0) local:vec2f,
    @location(1) point:vec3f,
    @location(2) normal:vec3f,
    @location(3) distance:f32,
}
@vertex fn rcBelt(@builtin(vertex_index) v:u32)->RicochetBelt {
    let l=rcLens();
    let p=vec2f((f32(v/2u)/144.-0.5)*18.671,(2.*f32(v%2u)-1.)*5.661);
    let point=rcWarp(vec3f(p,0.),vec3f(0.),l);
    let n=rcNormal(vec3f(0.,0.,1.),p.x,l);
    return RicochetBelt(rcClip(point,l),p,point,n,l.distance);
}

@fragment fn rcBrocade(p:RicochetBelt)->@location(0) vec4f {
    let q=p.local;
    let eye=normalize(vec3f(0.,0.,p.distance)-p.point);
    let n=normalize(p.normal);
    let row=u32(clamp(floor(4.5-q.y),0.,8.));
    let col=u32(clamp(floor(q.x+9.+0.5*f32(row%2u)),0.,f32(17u+row%2u)));
    let id=row*19u+col;
    let uv=q-rcPos(id);
    let d=length(uv);
    let hit=bands.contacts[id];
    let light=rcDye(hit.y);
    let gold=rcPolish(eye,n,RC_BRASS);
    let r=reflect(-eye,n);
    let sheen=pin(r.x+0.431*r.y-0.17,0.391);
    let patina=noise2(q*vec2f(77.,17.));
    let key=satur(0.5+q.x/18.);
    let now=sampleHistory(key,0.);
    let past=sampleHistory(key,5.+abs(q.y-4.)*17.);
    let path=0.5+0.5*cos(2.*TAU*(q.x+0.5*q.y))*cos(2.*TAU*(q.x-0.5*q.y));
    let face=abs(uv.x)+0.5*abs(uv.y);
    let fillet=pin(face-0.461,0.019)*(1.-smoothstep(0.397,0.491,d));
    let night=RC_INK*(1.31+1.17*patina+0.37*path)+RC_BRASS*0.191*fillet;
    let tide=rcDye(key)*(0.031*sheen+0.051*past+0.057*now);
    let brass=pin(d-0.291,0.017)*0.571+pin(d-0.381,0.011)*0.29;
    let echo=pin(d-0.17-0.33*hit.z,0.081);
    let taper=1.-smoothstep(0.379,0.519,d);
    let spread=light*(2.13*echo+0.391)*hit.x*taper;
    let watch=pin(9.173-abs(q.x),0.041)+pin(4.733-abs(q.y),0.037);
    let rim=smoothstep(9.21,9.31,abs(q.x));
    let band=gold*(watch*0.79+rim)+tide*watch;
    let color=night+tide+brass*gold+spread+band;
    return vec4f(color,1.);
}

@fragment fn rcLight(p:Pixel)->@location(0) vec4f {
    let q=p.uv*2.-1.;
    let t=s.special.y;
    let haze=weaveCloud(3.1*q+vec2f(0.11*t,0.07*t));
    let veil=pin(q.y+0.13,0.39);
    let dye=mix(RC_BLUE,RC_ROSE,0.5+0.5*q.x);
    var bg=0.47*RC_INK+dye*haze*(0.041+0.201*veil);
    // The view through the far end of the drum. Keep the aperture
    // aligned with the axis as the camera rises above it.
    let appear=smoothstep(15.071,18.911,t);
    if appear>0. {
        let l=rcLens();
        let bottom=rcOrient(vec3f(0.,-5.67,0.),l);
        let scale=(l.distance-bottom.z)/l.height;
        let path=q*vec2f(l.aspect,-1.)*scale-bottom.xy;
        let r=length(path)/(18.71/TAU);
        let phase=atan2(path.y,path.x+0.00001);
        let key=0.5+0.49*cos(phase-l.spin);
        let echo=sampleHistory(key,97.*satur(1.-r));
        let hue=rcDye(key);
        let pitch=sin(9.*(phase-l.spin)+r*5.);
        let k=log2(0.071+r);
        let pulse=sin(13.1*k+1.43*t+0.319*pitch+1.731*echo);
        let rings=pin(pulse,0.19);
        let gems=smoothstep(0.31,0.87,pitch);
        let iris=pin(r-0.69,0.43)*smoothstep(0.143,0.297,r);
        let light=hue*(0.271+0.719*gems)*rings*(0.27+1.51*echo);
        let fly=pin(r-0.813+0.031*pitch,0.019);
        let glow=pin(r-0.337-0.213*echo,0.039);
        bg+=appear*iris*(light+RC_MILK*0.67*fly+hue*glow);
    }
    return vec4f(bg,1.);
}
