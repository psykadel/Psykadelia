// Cyclide. Write two spirals of pigment on a Clifford torus, then
// exchange its inside and outside by turning it through the fourth
// dimension. Project the colour, the relief and their tangent frame
// through the same moving pole.
const CY_VIOLET=vec3f(0.251,0.013,0.619);
const CY_LILAC=vec3f(0.731,0.19,1.71);
const CY_INK=vec3f(0.007,0.003,0.023);
const CY_MOSS=vec3f(0.007,0.133,0.139);
const CY_LIME=vec3f(0.977,1.679,0.081);
const CY_MINT=vec3f(0.071,1.519,0.913);
const CY_PEARL=vec3f(1.497,1.773,1.579);

struct CyShell {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) light:vec4f,
    @location(1) @interpolate(perspective,centroid) normal:vec3f,
    @location(2) @interpolate(perspective,centroid) view:vec3f,
    @location(3) @interpolate(perspective,centroid) detail:vec4f,
    @location(4) @interpolate(perspective,centroid) uv:vec2f,
}

fn cyDye(xy:vec2u)->vec4f {
    let p=xy&vec2u(127u,63u);
    return unpack4x8unorm(bands.relief[p.y*128u+p.x]);
}

fn cyCoat(q:vec2f)->vec4f {
    let p=fract(q)*vec2f(128.,64.);
    let k=vec2u(p);
    let v=fract(p);
    let a=mix(cyDye(k),cyDye(k+vec2u(1u,0u)),v.x);
    let b=mix(cyDye(k+vec2u(0u,1u)),cyDye(k+vec2u(1u)),v.x);
    return mix(a,b,v.y);
}

fn cyFlash(age:vec4f,gain:vec4f,lag:f32)->f32 {
    let x=(age-lag)*11.;
    return dot(gain,vec4f(1.)/(1.+x*x));
}

fn cyTwist(p:vec4f,arc:vec2f)->vec4f {
    let a=p.x*arc.x-p.w*arc.y;
    let b=p.z*arc.x-p.y*arc.y;
    let c=p.z*arc.y+p.y*arc.x;
    let d=p.x*arc.y+p.w*arc.x;
    return vec4f(a,c,b,d);
}

fn cyCamera(p:vec3f,lean:f32,spin:f32)->vec3f {
    let u=turn(p.yz,lean);
    return vec3f(turn(vec2f(p.x,u.x),spin),u.y);
}

@vertex fn cyLoop(@builtin(vertex_index) i:u32,@builtin(instance_index) j:u32)->CyShell {
    let t=s.special.y;
    let phase=0.37*s.special.z;
    let unfold=smoothstep(3.913,21.391,t);
    let yaw=0.5*PI*unfold;
    let arc=vec2f(cos(yaw),sin(yaw));
    let q=vec2f(f32(i/2u)/192.,f32(j+i%2u)/96.);
    let a=TAU*fract(q.x);
    let b=TAU*fract(q.y);
    let ab=vec4f(cos(a),sin(a),cos(b),sin(b))*0.7071067812;
    let p=cyTwist(ab,arc);
    let tangent=cyTwist(vec4f(-sin(a),cos(a),0.,0.),arc);
    let binormal=cyTwist(vec4f(0.,0.,-sin(b),cos(b)),arc);
    // Ease the pole just outside the unit three-sphere during
    // the crossing. The returning sheet folds over instead of
    // extending infinitely far through the camera.
    let crossing=sin(PI*unfold);
    let w=1.019+0.071*crossing*crossing-p.w;
    let lean=0.853*(1.-2.*unfold)+0.231*sin(0.411*t+phase)+0.091*s.pose.x;
    let spin=0.483*sin(0.29*t+phase)+0.051*t;
    let pos=cyCamera(p.xyz,lean,spin);
    let ratio=s.view.x/s.view.y;
    let wide=smoothstep(-1.17,4.871,t)*(1.-smoothstep(19.179,26.07,t));
    let scale=mix(0.919,2.447,wide);
    let lens=scale*vec2f(ratio,1.)/min(1.,ratio);
    let key=satur(0.5+0.499*pos.x/(w*lens.x));
    let now=sampleHistory(key,0.);
    let detail=sampleDetail(127.*key,0);
    let lag=17.+51.*(1.-cos(a-2.*b));
    let old=sampleHistory(key,lag);
    let kick=cyFlash(s.marks[0],s.marks[1],0.19*(1.-key));
    let roll=cyFlash(s.marks[2],s.marks[3],0.19*key);
    let hat=cyFlash(s.marks[4],s.marks[5],0.231*abs(pos.y));
    let beat=TAU*fract(s.wheel.y/16.);
    let swirl=sin(3.*a-2.*b+beat+0.491*t);
    let drift=vec2f(0.031*t+0.019*swirl,0.057*t-0.041*swirl);
    let inkPoint=q*vec2f(2.,3.)+drift;
    let fuel=cyCoat(inkPoint);
    let groove=2.*(fuel.zw-0.5);
    let du=tangent.xyz+tangent.w*p.xyz/w;
    let dv=binormal.xyz+binormal.w*p.xyz/w;
    let axis=cross(du,dv);
    let lift=axis*inverseSqrt(max(0.00001,dot(axis,axis)));
    let n=lift-0.417*(du*groove.x+dv*groove.y);
    let aim=cyCamera(n,lean,spin);
    let light=vec4f(now,old,kick,hat);
    let mixdown=vec4f(detail.z,detail.x-0.5,detail.y,roll);
    let sway=sin(5.*a-2.*b+beat+t*0.63);
    let ripple=0.957+0.051*now+0.041*old+0.047*kick+0.071*fuel.y+0.031*sway;
    let xy=pos.xy*ripple/lens;
    let z=0.49*w-0.031*pos.z*ripple;
    return CyShell(vec4f(xy,z,w),light,aim,pos/w,mixdown,inkPoint);
}

@fragment fn cyFire(p:CyShell)->@location(0) vec4f {
    let t=s.special.y;
    let xy=p.uv;
    let rough=cyCoat(xy);
    let live=p.light.x;
    let memory=p.light.y;
    let impact=p.detail.x+0.611*p.detail.w+0.47*p.light.w;
    let ring=0.39*p.light.z+0.49*p.detail.z;
    let power=0.63*live+0.57*memory+0.37*impact;
    let n=p.normal*inverseSqrt(max(dot(p.normal,p.normal),0.0001));
    let eye=vec3f(0.,0.,1.);
    let r=reflect(-eye,n);
    let rim=sq(1.-abs(n.z));
    let glass=pin(r.y-0.43,0.043)+0.57*pin(r.x+0.317,0.029);
    let sheen=pin(length(r.xy-vec2f(0.379,-0.337)),0.063);
    let back=0.5+0.5*dot(r,vec3f(0.539,0.471,0.679));
    let tissue=0.61*(1.-rough.x)+1.13*rough.y;
    let gradient=length(rough.zw-0.5);
    let depth=smoothstep(0.17,0.771,tissue);
    let slit=pin(tissue-0.539,0.027);
    // A thin film over the enamel. Suppress interference fringes
    // where a pixel contains several different optical path lengths.
    let thickness=0.337+0.371*rough.y+0.251*gradient+0.131*live;
    let path=2.*thickness*sqrt(0.961+n.z*n.z);
    let phases=TAU*path*vec3f(1.563,1.843,2.201);
    let rainbow=0.5+0.5*cos(phases)*exp2(-0.23*sq(fwidth(path)*13.));
    let ripple=0.5+0.5*sin(TAU*(xy.x-xy.y)+1.37*t+3.*tissue);
    let tint=satur(0.071+0.791*ripple+0.391*p.detail.y);
    let glow=smoothstep(10.313,15.171,t);
    let pool=mix(CY_VIOLET,vec3f(0.039,0.011,0.179),depth);
    let hot=mix(vec3f(1.819,0.103,0.041),vec3f(1.917,1.237,0.019),tint);
    let cold=mix(CY_MINT,CY_LIME,tint);
    let skin=mix(cold,hot,glow);
    let edge=smoothstep(0.031,0.291,gradient);
    let paint=pool*(1.-depth)+0.113*CY_MOSS+skin*edge*depth;
    let white=mix(CY_PEARL,rainbow,0.491)*(0.731*glass+1.91*sheen)*(0.191+0.531*power);
    let line=mix(CY_LILAC,skin,tint)*(0.311+0.991*power)*slit;
    let marks=6.71*tissue;
    let etch=pin(fract(marks)-0.5,0.053);
    let glitter=mix(etch,0.153,smoothstep(0.137,0.75,fwidth(marks)));
    let fringe=rainbow*(0.113+0.611*ring)*glitter;
    let gild=skin*pin(tissue-0.73,0.039)*(0.093+0.651*power+ring);
    let soft=0.027+0.781*back*back+0.43*rim+0.139*ring;
    let hue=paint*soft*(0.63+power);
    let fog=pin(length(p.view),7.);
    let border=(0.391*rainbow+0.19*skin)*rim;
    return vec4f(CY_INK+(hue+line+white+fringe+gild+border)*fog,1.);
}

@fragment fn cySpace(p:Pixel)->@location(0) vec4f {
    let t=s.special.y;
    let ratio=s.view.x/s.view.y;
    let q=(p.uv-0.5)*2.*vec2f(ratio,1.);
    let r=length(q);
    let warp=turn(q,0.117*t-0.739*r);
    let dusting=dust(warp*19.,t);
    let power=sampleHistory(p.uv.x,0.);
    let old=sampleHistory(p.uv.x,7.13+91.*p.uv.y);
    let glow=pin(r-0.91,0.137+0.173*old);
    let fog=noise2(warp*2.91-0.117*t)+0.391*noise2(warp*7.71+0.079*t);
    let cloud=mix(CY_VIOLET,CY_MOSS,satur(fog));
    let light=pin(r,1.31)*(0.093+glow*0.191+0.39*power+0.19*old);
    return vec4f(CY_INK+cloud*light*fog+CY_PEARL*dusting,1.);
}
