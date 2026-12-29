// CONFOCAL. Every mirror is tangent to the same ellipsoid.
// The two reflected legs always add to 2a, even as the chamber
// opens. Left and right can send separate waves at the same time.
const CF_A=1.4;
const CF_B=0.84;
const CF_F=1.12;
const CF_TIME=1.13;
const CF_WHITE=vec3f(1.41,1.69,1.39);
const CF_BRASS=vec3f(1.791,0.741,0.093);
const CF_LASER=vec3f(1.841,0.061,0.169);
const CF_JADE=vec3f(0.011,1.14,0.61);
const CF_BLUE=vec3f(0.041,0.39,1.61);

struct CfCamera {
    tilt:f32, yaw:f32, bank:f32, open:f32, size:f32, span:vec2f,
}

fn cfView()->CfCamera {
    let t=s.special.y;
    let open=smoothstep(9.41,20.73,t);
    let dawn=1.-smoothstep(0.,5.89,t);
    let zenith=smoothstep(15.31,23.41,t);
    let wide=s.view.x/s.view.y;
    let portrait=1.-smoothstep(0.671,1.23,wide);
    let bank=(0.079+0.16*open)*sin(t*0.71)+(1.-zenith)*portrait*1.571;
    let yaw=0.091+0.14*sin(t*0.49)+0.51*open+0.98*zenith;
    let tilt=0.89*dawn+0.16*cos(t*0.93+0.41)+0.093*s.stereo.x;
    let span=s.view.xy/min(s.view.x,s.view.y);
    let zoom=0.537+0.331*smoothstep(1.,1.61,max(wide,1./wide));
    let size=mix(zoom,0.65,open)+0.219*zenith;
    return CfCamera(tilt,yaw,bank,open,size,span);
}

fn cfRotate(p:vec3f,c:CfCamera)->vec3f {
    let q=turn(p.yz,c.tilt);
    let r=turn(vec2f(p.x,q.y),c.yaw);
    return vec3f(turn(vec2f(r.x,q.x),c.bank),r.y);
}

fn cfClip(p:vec3f,c:CfCamera)->vec4f {
    let q=cfRotate(p,c);
    let w=1.-0.119*q.z;
    return vec4f(q.xy*c.size/c.span,0.5-0.169*q.z,w);
}

fn cfLamp(k:f32)->vec3f {
    let red=mix(CF_BRASS,CF_LASER,smoothstep(0.11,0.36,k));
    let blue=mix(CF_BLUE,CF_JADE,smoothstep(0.543,0.91,k));
    return mix(red,blue,smoothstep(0.419,0.513,k));
}

struct CfMirror {
    point:vec3f, angle:f32, fraction:f32, k:f32, live:vec4f,
}

fn cfMirror(i:u32,c:CfCamera)->CfMirror {
    let k=f32(i)/127.;
    let angle=TAU*(f32(i)+0.5)/128.;
    let note=sampleDetail(k*127.,0);
    let live=sampleHistory(k,0.);
    let echo=sampleHistory(k,17.);
    let rise=TAU*fract(s.wheel.y/8.);
    let phase=sin(5.*angle+rise+0.17*s.special.z);
    let swing=0.253*live+0.221*echo+0.193*note.y;
    let spiral=(angle-PI)*3.+0.61*phase+0.39*(s.special.y-15.);
    let roll=0.017*phase+swing*(note.x-0.5)+c.open*spiral;
    let p=vec3f(CF_A*cos(angle),turn(vec2f(CF_B*sin(angle),0.),roll));
    return CfMirror(p,roll,0.5+0.5*CF_F*cos(angle)/CF_A,k,
                    vec4f(live,echo,note.z,note.y));
}

fn cfSource(side:f32)->vec3f {
    return vec3f(CF_F*side,0.,0.);
}

fn cfRing(t:f32)->f32 {
    return pin(t-0.021,0.081)*smoothstep(-0.01,0.017,t);
}

fn cfImpulse(side:f32,t:f32)->f32 {
    let both=s.marks[3]*(1.+side*0.871*s.side[1]);
    let x=s.marks[2]-t;
    let glow=vec4f(cfRing(x.x),cfRing(x.y),cfRing(x.z),cfRing(x.w));
    return dot(glow,both);
}

struct CfReflector {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) n:vec3f,
    @location(1) @interpolate(flat) color:vec3f,
    @location(2) @interpolate(flat) power:vec3f,
    @location(3) @interpolate(flat) material:u32,
}

@vertex fn cfReflect(@location(0) point:vec4i,@location(1) normal:vec4f,
                     @location(2) code:vec4u)->CfReflector {
    let c=cfView();
    var p=vec3f(point.xyz)*(2./32767.);
    var n=normal.xyz;
    var color=CF_WHITE;
    var power=vec3f(0.);
    if code.y<3u {
        let m=cfMirror(code.z,c);
        p=vec3f(p.x,turn(p.yz,m.angle));
        n=vec3f(n.x,turn(n.yz,m.angle));
        color=cfLamp(m.k);
        let hit=cfImpulse(-1.,CF_TIME*m.fraction)+cfImpulse(1.,CF_TIME*(1.-m.fraction));
        power=vec3f(dot(m.live,vec4f(0.83,0.39,0.839,0.31)),hit,0.);
        if code.y!=0u {
            let gradient=normalize(vec3f(m.point.x*sq(CF_B/CF_A),m.point.yz));
            let tip=select(satur((dot(gradient,p-m.point)-0.063)/0.062),1.,code.y==2u);
            p+=gradient*tip*(0.089*power.x+0.043*hit);
        }
    } else {
        let side=2.*f32(code.z)-1.;
        let hit=cfImpulse(side,0.);
        let echo=cfImpulse(-side,CF_TIME);
        color=mix(CF_BRASS,CF_JADE,f32(code.z));
        power=vec3f(hit,echo,1.);
        if code.y==3u {p.x+=0.069*side*(hit-echo);}
    }
    return CfReflector(cfClip(p,c),cfRotate(n,c),color,power,code.x);
}

@fragment fn cfSilver(a:CfReflector)->@location(0) vec4f {
    let n=normalize(a.n);
    let r=reflect(vec3f(0.,0.,-1.),n);
    let d=pin(r.x*0.71+r.y-0.391,0.123)+pin(r.y+0.57,0.053);
    let gold=a.material==1u;
    let matte=select(1.,0.21,a.material==0u);
    let tint=select(vec3f(0.57,0.81,1.),CF_BRASS,gold);
    let glow=dot(a.power.xy,vec2f(0.81,0.69));
    var col=tint*(0.13+0.71*d+0.31*abs(n.y))*matte;
    col+=a.color*(0.073+0.39*glow);
    if a.material==3u {col+=a.color*(0.511+1.47*glow)+CF_WHITE*d*0.319;}
    if a.material==7u {col*=a.color*0.41;}
    return vec4f(col,1.);
}

struct CfLight {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) uv:vec2f,
    @location(1) color:vec3f,
}

fn cfSide(p:vec4f,q:vec4f,c:CfCamera)->vec2f {
    let d=(p.xy/p.w-q.xy/q.w)*c.span;
    return vec2f(-d.y,d.x)*inverseSqrt(max(0.000001,dot(d,d)))/c.span;
}

@vertex fn cfRoute(@builtin(vertex_index) n:u32,@builtin(instance_index) i:u32)->CfLight {
    let c=cfView();
    let m=cfMirror(i%128u,c);
    let side=select(-1.,1.,i>=128u);
    let f=cfSource(side);
    let u=f32(n/2u)/21.;
    let across=2.*f32(n%2u)-1.;
    let t=select(u*m.fraction,1.-u*(1.-m.fraction),side>0.);
    let a=sampleHistory(m.k,CF_TIME*60.*t);
    let b=sampleHistory(m.k,CF_TIME*60.*(1.-t));
    let pan=sampleDetail(m.k*127.,0).x*2.-1.;
    let now=dot(m.live,vec4f(0.34,0.239,0.479,0.151));
    let level=(0.71*a+0.71*b+now)*(0.881+0.93*m.k);
    let left=1.-smoothstep(-0.59,0.59,pan);
    let beam=mix(CF_JADE,CF_BRASS,satur(0.51+0.59*(a-b)+0.49*(left-0.5)));
    let lamp=mix(cfLamp(m.k),beam,0.39);
    let shine=mix(0.117,0.341,pin(sin(m.k*18.+1.671*s.special.y),0.311));
    let lit=lamp*(shine+0.873*level+0.31*u);
    let edge=cfSide(cfClip(m.point,c),cfClip(f,c),c);
    let width=(0.001617+0.0039*level+0.0019*m.k)*smoothstep(-0.071,0.37,u);
    var p=cfClip(mix(f,m.point,u),c);
    let delta=edge*width*across;
    p=vec4f(p.xy+delta*p.w,p.zw);
    return CfLight(p,vec2f(across,u),lit);
}

@fragment fn cfWire(a:CfLight)->@location(0) vec4f {
    let x=clamp(a.uv.x,-1.,1.);
    return vec4f(a.color*(0.34+0.71*pin(x,0.47)),1.);
}

// A pressure front. Travelling the same distance along every broken
// ray makes each hit contract to a point at exactly the same instant.
@vertex fn cfShot(@builtin(vertex_index) n:u32,@builtin(instance_index) i:u32)->CfLight {
    let c=cfView();
    let m=cfMirror(i%128u,c);
    let side=select(-1.,1.,i%256u>=128u);
    let j=i/256u;
    let t=s.marks[2][j]/CF_TIME;
    let loud=s.marks[3][j]*(0.61+side*0.54*s.side[1][j]);
    let end=select(m.fraction,1.-m.fraction,side>0.);
    let f=cfSource(side);
    let a=mix(f,m.point,satur(t/end));
    let b=mix(m.point,-f,satur((t-end)/(1.-end)));
    let p=cfClip(select(a,b,t>end),c);
    let spark=pin(t-end,0.073);
    let width=0.015*smoothstep(0.,0.16,t)*(1.-smoothstep(0.87,1.,t))*sqrt(max(loud,0.));
    let uv=2.*vec2f(f32(n%2u),f32(n/2u))-1.;
    let spot=vec4f(p.xy+uv*width/c.span,p.z-0.004,p.w);
    let color=mix(cfLamp(m.k),CF_WHITE,0.37+0.53*spark);
    return CfLight(spot,uv,color*(0.59+1.36*loud+0.43*m.live.x));
}

@fragment fn cfPearl(a:CfLight)->@location(0) vec4f {
    let d=dot(a.uv,a.uv);
    if d>1. {discard;}
    return vec4f(a.color*(1.831-1.11*d),1.);
}

@fragment fn cfAurora(a:Pixel)->@location(0) vec4f {
    let c=cfView();
    let p=(a.uv-0.5)*vec2f(2.,-2.)*c.span;
    let d=turn(p,-c.bank);
    let light=pin(length(d*vec2f(0.53+0.51*c.open,1.)),0.83);
    let shadow=mix(vec3f(0.051,0.019,0.007),vec3f(0.01,0.018,0.061),satur(0.5+0.57*d.x));
    let chroma=mix(CF_LASER,CF_BLUE,satur(0.5+0.61*d.x));
    let texture=noise2(d*3.7-vec2f(0.,0.059*s.special.y));
    var col=shadow*(0.69+texture)+0.029*chroma*light;
    for(var j=0u;j<2u;j++){
        let side=2.*f32(j)-1.;
        let at=cfClip(cfSource(side),c);
        let r=distance(p,at.xy*c.span/at.w);
        let hit=cfImpulse(side,0.)+cfImpulse(-side,CF_TIME);
        let wave=pin(r,0.29)*(0.063+hit*0.171);
        col+=mix(CF_BRASS,CF_JADE,f32(j))*wave;
    }
    return vec4f(col,1.);
}
