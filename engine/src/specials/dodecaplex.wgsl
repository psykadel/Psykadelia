// Dodecaplex. First string twelve necklaces of ten gems. Then lift
// them into a tiling of the 3-sphere and turn it through our space.
const DP_BLACK=vec3f(0.0091,0.0013,0.0113);
const DP_NIGHT=vec3f(0.019,0.007,0.047);
const DP_GOLD=vec3f(1.691,0.893,0.19);
const DP_SUN=vec3f(1.731,1.513,0.91);
const DP_RUBY=vec3f(1.731,0.031,0.161);
const DP_OPAL=vec3f(0.021,1.213,1.371);
const DP_IRIS=vec3f(0.517,0.041,1.931);

struct DpAct {
    scale:vec2f,
    roll:f32,
    open:f32,
    circle:f32,
    sphere:f32,
    back:f32,
    twist:f32,
    zoom:f32,
    turn:f32,
}

fn dpAct()->DpAct {
    let t=s.special.y;
    let ratio=s.view.x/s.view.y;
    let scale=vec2f(min(1.,1./ratio),min(1.,ratio));
    let roll=0.077*sin(0.71*t+0.031*s.special.z)+0.037*s.stereo.x;
    let open=smoothstep(0.41,4.619,t);
    let circle=smoothstep(3.53,7.317,t);
    let sphere=smoothstep(10.571,15.413,t);
    let back=smoothstep(21.137,25.271,t);
    let phase=TAU*fract(s.wheel.y/32.);
    let twist=0.339*t+phase+0.361*s.special.z;
    let zoom=0.679+0.091*sin(0.693*t);
    let angle=0.273*t+0.713*s.special.z;
    return DpAct(scale,roll,open,circle,sphere,back,twist,zoom,angle);
}

// The two packed seed bytes are pairs of base-nine digits.
fn dpPair(n:u32)->vec2f {
    const a=0.809016994;
    const c=0.309016994;
    var table=array<f32,9>(-1.,-a,-0.5,-c,0.,c,0.5,a,1.);
    return vec2f(table[n/9u],table[n%9u]);
}

fn dpMul(p:vec4f,q:vec4f)->vec4f {
    return vec4f(p.w*q.xyz+q.w*p.xyz+cross(p.xyz,q.xyz),p.w*q.w-dot(p.xyz,q.xyz));
}

fn dpSpin(q:vec4f,act:DpAct)->vec4f {
    let a=turn(q.xw,act.twist);
    let b=turn(q.yz,act.turn);
    let c=turn(vec2f(b.y,a.y),act.turn*2.);
    return vec4f(a.x,b.x,c);
}

// Use the same stereographic map for every point on a gem, including
// the bevel. Retract the last row into the thread before the pole.
fn dpBall(q:vec4f,v:vec3f,act:DpAct)->vec3f {
    let a=dpSpin(q,act);
    let extent=smoothstep(-0.539,-0.053,a.w);
    let b=dpSpin(dpMul(q,normalize(vec4f(v*extent,1.))),act);
    return act.zoom*b.xyz/max(0.131,1.+b.w);
}

fn dpAccent(band:u32,delay:f32)->f32 {
    let k=9.31*(s.marks[2u*band]-delay);
    return dot(s.marks[2u*band+1u],1./(1.+k*k));
}

fn dpRot(p:vec3f,a:f32,b:f32)->vec3f {
    let k=turn(p.yz,a);
    let m=turn(vec2f(p.x,k.y),b);
    return vec3f(m.x,k.x,m.y);
}

struct DpGem {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) local:vec3f,
    @location(1) @interpolate(perspective,centroid) xyz:vec3f,
    @location(2) @interpolate(flat) music:vec4f,
    @location(3) @interpolate(flat) light:vec2f,
    @location(4) @interpolate(flat) path:vec3f,
}

@vertex fn dpLift(@location(0) point:vec4i,@location(2) code:vec4u,
                 @builtin(instance_index) number:u32)->DpGem {
    let ring=code.y;
    let wire=code.x==0u;
    let r=f32(ring);
    let origin=vec2f(f32(ring%4u)-1.5,f32(ring/4u)-1.)*0.875;
    let p=vec3f(point.xyz)*(2./32767.)-vec3f(origin,0.);
    let u=select(0.,satur(p.x/0.625+0.5),wire);
    let j=f32(number)+u;
    let t=s.special.y;
    let act=dpAct();
    let lead=ring==0u && number==0u && !wire;
    // Match both strings to the same sample at the common seam.
    let cell=select(j,9.*(10.-j),j>9.);
    let k=mix((cell+0.5)/10.,(10.*r+cell+0.5)/120.,act.circle);
    let power=sampleHistory(k,0.);
    let detail=sampleDetail(k*127.,0);
    let past=sampleHistory(k,13.+cell*9.31);
    let hit=dpAccent(ring/4u,cell*0.041);
    let pan=power*(2.*detail.x-1.);
    let voice=power+0.37*detail.z+0.53*power*detail.y;
    let current=vec4f(voice,past,pan,hit);
    let tone=0.373+0.17*voice+0.147*past+0.083*hit;
    let index=TAU*(r+0.5)/12.;
    let theta=TAU*j/10.;
    let step=vec4f(vec3f(0.,0.850650808,0.525731112)*sin(theta),cos(theta));
    let root=vec4f(dpPair(code.z),dpPair(code.w));
    let q=dpMul(root,step);
    let alone=dpRot(p,0.73*t,act.twist);
    let show=select(0.,1.,lead);
    let start=alone*(1.719+0.47*tone)*show;
    let appear=smoothstep(0.073+0.017*cell,0.613+0.037*cell,act.circle);
    let placement=select(appear,act.circle,ring==0u);
    let reveal=select(appear,1.,ring==0u);
    let walk=theta+act.twist+index*2.;
    let lane=mix(0.713,0.237,placement);
    let reach=(0.061*voice+0.037*hit+0.941)*lane;
    let arc=select(vec2f(reach,0.),vec2f(reach,0.)+p.yz*(lane*1.793),wire);
    let link=vec3f(arc.x*sin(walk),arc.x*cos(walk),arc.y);
    let swing=0.519*sin(0.57*t+index)+0.337*pan;
    let hinge=0.19+0.47*sin(0.69*t)+0.17*pan;
    let radial=0.637+0.037*past;
    let chain=vec3f(0.,radial,0.)*placement+dpRot(link,hinge,swing);
    let bead=select(0.441*lane*(0.61+1.21*tone),0.,wire);
    let crown=chain+bead*dpRot(p,theta+act.turn,index+act.twist);
    let wheel=vec3f(turn(crown.xy,-index*placement),crown.z);
    let chart=select(p*(0.231+0.571*tone),vec3f(p.y,p.z*0.52573,-p.z*0.85065),wire);
    let ball=dpBall(q,chart,act);
    // Send one ring at a time across the projection. Its neighbours
    // stay broad while the slender bevel is crossing the line of sight.
    let lift=smoothstep(10.29+0.171*r,13.617+0.193*r,t);
    let group=mix(start,wheel*reveal,act.open);
    let fold=mix(group,ball,lift);
    let other=select(vec3f(0.),alone*(1.731+0.37*tone),ring==11u && number==9u && !wire);
    let last=mix(fold,other,act.back);
    let glass=vec3f(turn(last.xy,act.roll),last.z);
    let d=1.-0.163*glass.z;
    let pos=vec4f(glass.xy*act.scale,0.789*d-0.417,d);
    let tint=(0.43+0.417*cos(index+0.073*s.special.z+0.19*t));
    let directions=vec3f(tint,r/11.,cell/9.);
    return DpGem(pos,p,glass,current,vec2f(f32(wire),act.back),directions);
}

// Fold the twelve pentagons into a common tangent chart. A positive y
// coordinate points at a vertex, so the five grooves have a shared phase.
fn dpPanel(p:vec3f)->vec2f {
    let a=abs(p);
    let w=a*0.5+a.yzx*0.309016994;
    let side=select(p.xyz,p.yzx,w.z>w.y);
    let q=select(side,p.zxy,w.x>max(w.y,w.z));
    return vec2f(q.x,dot(abs(q.yz),vec2f(-0.525731112,0.850650808)))/0.248217;
}

fn dpLine(d:f32,w:f32,aa:f32)->f32 {
    let span=aa*aa+w*w;
    return w*sqrt(span)/(span+d*d);
}

@fragment fn dpCut(h:DpGem)->@location(0) vec4f {
    let t=s.special.y;
    let q=dpPanel(h.local);
    let a=atan2(q.x,q.y+1e-7);
    let r=length(q);
    let corners=cos(5.*a);
    let music=h.music;
    let gold=mix(DP_GOLD,DP_SUN,0.113+0.39*music.w);
    let open=smoothstep(0.413,4.817,t)*(1.-h.light.y);
    let hue=0.319*h.path.x;
    let pitch=h.path.y;
    let stone=mix(mix(DP_RUBY,DP_IRIS,smoothstep(0.13,0.49,pitch)),
        DP_OPAL,smoothstep(0.531,0.741,pitch));
    let wave=sin(t*0.53+2.73*h.path.y+6.27*h.path.z);
    let along=0.47+0.413*wave+0.071*music.z;
    let rim=mix(gold,stone,satur(along*0.71+hue));
    let normal=cross(dpdy(h.xyz),dpdx(h.xyz));
    let n=normal*inverseSqrt(max(1e-19,dot(normal,normal)));
    let z=satur(abs(n.z));
    let side=dot(n,vec3f(-0.413,0.781,0.469));
    let fire=pin(1.-abs(dot(n,vec3f(-0.391,0.419,0.821))),0.029);
    let shade=0.009+0.231*satur(0.37+0.63*side);
    let thin=1.-z;
    let aa=min(1.,0.43*length(fwidth(q)));
    let angle=a-TAU/10.;
    let edge=r*cos(angle-round(angle*5./TAU)*TAU/5.);
    let arch=cos(5.*a+0.631*t+0.71*music.z);
    let trim=dpLine(edge-0.721,0.017,aa)+0.571*dpLine(edge-0.621,0.013,aa);
    let lace=dpLine(r-0.461-0.139*corners,0.011,aa);
    let pearl=dpLine(r-0.231+0.091*arch,0.021,aa);
    let key=dpLine(r,0.093,aa);
    let fret=trim+lace+pearl;
    let facets=0.167+0.83*smoothstep(0.71,0.77,edge);
    let bright=0.271+0.49*music.x+0.63*music.y+0.33*music.w;
    let presence=0.097+0.31*open;
    let gleam=pin(0.21*sin(0.631*t)-dot(n,vec3f(0.17,0.281,0.53)),0.051);
    let sweep=abs(dot(n,vec3f(0.619,-0.377,0.677)));
    let glass=pin(sweep-0.713,0.043);
    let flash=0.43*glass+0.23*fire;
    let surface=stone*(shade+0.061*bright)+rim*(0.097*thin+0.37*fire);
    let border=gold*facets*(0.061+0.21*bright*thin+0.43*gleam);
    let window=0.913-0.621*smoothstep(0.11,0.41,aa);
    let inlay=(0.83*gold+0.317*stone)*(0.471*bright+0.093)*fret*window;
    let lamp=0.079+0.79*bright;
    let vein=stone*(0.71+0.47*gleam)*pin(edge-0.591,0.071);
    let lens=DP_SUN*key*(0.61+1.31*bright)+lamp*vein*window
        +stone*(presence*bright+0.39*music.w)*thin*thin;
    let back=satur(0.673+0.521*h.xyz.z);
    let color=surface+border+inlay+lens+(0.193*fire+0.31*flash*bright)*DP_SUN;
    let thread=mix(stone,gold,0.619)*(0.59+0.51*bright+0.571*gleam);
    return vec4f(mix(DP_NIGHT,select(color,thread,h.light.x>0.),back),1.);
}

struct DpHalo {
    @builtin(position) pos:vec4f,
    @location(0) ray:vec2f,
    @location(1) phase:vec3f,
    @location(2) audio:vec4f,
}

@vertex fn dpLamp(@builtin(vertex_index) v:u32)->DpHalo {
    let k=f32(v/2u)/240.;
    let act=dpAct();
    let angle=-TAU*k+act.roll;
    let size=select(0.,2./min(act.scale.x,act.scale.y),(v&1u)==1u);
    let ray=turn(vec2f(0.,size),angle);
    let tone=sampleHistory(k,0.);
    let d=sampleDetail(127.*k,0);
    let old=sampleHistory(k,47.+31.*k);
    let pan=tone*(2.*d.x-1.);
    let strike=dpAccent(min(2u,u32(3.*k)),0.071);
    // At the top, meet at the same mean on both edges of the spectrum.
    let audio=vec4f(tone+0.73*d.z+0.63*tone*d.y,pan,old,strike);
    let seam=0.5*(sampleHistory(0.,0.)+sampleHistory(1.,0.));
    let join=smoothstep(0.,0.013,min(k,1.-k));
    let blend=mix(vec4f(seam,0.,seam,0.21),audio,join);
    let stage=vec3f(k,act.open*(1.-act.sphere),act.sphere);
    return DpHalo(vec4f(ray*act.scale,1.,1.),ray,stage,blend);
}

@fragment fn dpVoid(h:DpHalo)->@location(0) vec4f {
    let f=h.audio;
    let r=length(h.ray);
    let k=h.phase.x;
    let t=s.special.y;
    let a=TAU*k;
    let rays=pin(sin(60.*a),0.317);
    let edge=smoothstep(0.031,0.231,r);
    let arc=0.691+0.137*sin(12.*a+0.917*t)+0.071*f.y;
    let shadow=0.11+0.171*f.x+0.147*f.z;
    let ink=mix(DP_IRIS,DP_OPAL,0.5+0.41*cos(2.*a+0.373*t));
    let thread=pin(r-arc,0.0091)+0.47*pin(r-arc-0.031,0.013);
    let wake=pin(r-0.693,0.241);
    let halo=ink*f.x*0.087+wake*(ink*shadow+DP_GOLD*0.073*f.w);
    let smoke=mix(DP_BLACK,DP_NIGHT,0.5+0.47*cos(8.713*r-0.319*t));
    let etched=0.337*thread*shadow*(1.-h.phase.z);
    let star=pin(r-0.517,0.731)*rays*(0.19+0.43*f.x+0.39*f.z);
    // The flowers cut into the facets meet again at the heart of the
    // necklace. A held note leaves a second, inward-moving trace.
    let sight=pin(sin(5.*a-0.79*t),0.179);
    let petals=cos(5.*a+0.69*t);
    let outer=0.251+0.079*petals+0.061*f.x;
    let inner=0.171+0.069*sin(5.*a-0.713*t)+0.043*f.z;
    let lobe=pin(r-outer,0.0073)+0.71*pin(r-inner,0.0061);
    let ray=pin(r-0.177,0.137)*sight*(0.37+f.w);
    let heart=pin(r,0.063)*(DP_RUBY*0.517+DP_SUN*0.719);
    let pulse=0.119+0.317*f.x+0.237*f.z;
    let gilt=DP_GOLD*lobe*pulse+ink*ray*0.31+ink*pin(r-0.379,0.031)*0.19*f.x;
    let jewel=h.phase.y*(heart+edge*gilt);
    let sun=0.511*halo+DP_GOLD*etched+ink*star*0.167;
    return vec4f(smoke+jewel+edge*sun,1.);
}
