// TANGRAM. The square, a cat, a cutter and a swan.
// Center of the long diagonal, eighth turns and face. Checked against
// uncut tan outlines by the Blender builder before the edges are beveled.
const TG_SET=array<vec4f,28>(
    vec4f(0.,-2.,0.,0.),
    vec4f(-2.,0.,0.,0.),
    vec4f(1.,1.,0.,0.),
    vec4f(1.,0.,0.,0.),
    vec4f(-0.5,1.5,0.,0.),
    vec4f(2.,-1.,0.,0.),
    vec4f(0.,1.,0.,0.),

    vec4f(-1.,-1.25,-2.,0.),
    vec4f(1.,-3.25,2.,0.),
    vec4f(-2.,-2.25,-2.,0.),
    vec4f(-0.5,1.25,0.,0.),
    vec4f(2.5,-1.75,2.,1.),
    vec4f(-1.5,2.25,4.,0.),
    vec4f(0.5,2.25,-2.,0.),

    vec4f(-1.,-1.,4.,0.),
    vec4f(0.,1.,4.,0.),
    vec4f(1.,0.,4.,0.),
    vec4f(0.70710678,2.29289322,1.,0.),
    vec4f(0.5,-2.5,0.,1.),
    vec4f(2.,-1.,2.,0.),
    vec4f(1.,-2.,4.,0.),

    vec4f(-0.5,-1.,0.,0.),
    vec4f(-0.5,-1.,-2.,0.),
    vec4f(-1.5,0.,2.,0.),
    vec4f(1.5,2.,0.,0.),
    vec4f(1.,0.5,2.,1.),
    vec4f(2.5,1.,-2.,0.),
    vec4f(-2.5,0.,-2.,0.),
);

struct TgStone {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) normal:vec3f,
    @location(1) @interpolate(perspective,centroid) home:vec3f,
    @location(2) @interpolate(flat) code:vec3u,
    @location(3) @interpolate(flat) pulse:vec4f,
    @location(4) @interpolate(flat) voice:vec4f,
}

fn tgVoice(k:f32)->vec4f {
    let d=sampleDetail(127.*k,0);
    let a=sampleHistory(k,0.);
    return vec4f(a,d.z,a*(2.*d.x-1.),sampleHistory(k,13.));
}

fn tgState(t:f32)->vec3f {
    return vec3f((t-3.)/3.61,(t-10.53)/3.44,(t-16.79)/3.68);
}

fn tgTap(i:u32,side:f32)->f32 {
    let age=s.marks[i*2u];
    let offset=(age-0.081)*12.61;
    let rise=smoothstep(vec4f(-0.011),vec4f(0.073),age);
    let power=s.marks[i*2u+1u]*(1.+0.69*s.side[i]*side);
    return dot(power,rise/(1.+offset*offset));
}

// Rotate the object and its normal around the same hinge.
struct TgTurn { p:vec3f,n:vec3f }
fn tgRoll(a:TgTurn,r:f32,center:vec2f)->TgTurn {
    return TgTurn(vec3f(turn(a.p.xy-center,r)+center,a.p.z),
                  vec3f(turn(a.n.xy,r),a.n.z));
}

fn tgLift(a:TgTurn,r:f32)->TgTurn {
    return TgTurn(vec3f(a.p.x,turn(a.p.yz,r)),vec3f(a.n.x,turn(a.n.yz,r)));
}

fn tgFlap(a:TgTurn,r:f32,line:f32,center:vec2f)->TgTurn {
    let local=tgRoll(a,-line,center);
    var q=tgLift(TgTurn(local.p-vec3f(center,0.),local.n),r);
    q.p+=vec3f(center,0.);
    return tgRoll(q,line,center);
}

@vertex fn tgCut(@location(0) point:vec4i,@location(1) normal:vec4f,
                 @location(2) code:vec4u)->TgStone {
    let home=vec3f(point.xyz)*(2./(0.79*32767.));
    return tgPose(home,normal.xyz,code);
}

fn tgPose(home:vec3f,normal:vec3f,code:vec4u)->TgStone {
    let t=s.special.y;
    let i=code.y;
    let k=f32(i);
    let time=tgState(t);
    let pace=smoothstep(vec3f(0.021),vec3f(0.981),time);
    let phase=TAU*fract(0.25*s.wheel.y);
    let clock=TAU*fract(s.wheel.y/8.);
    let voice=tgVoice((k+0.5)/7.);
    let keys=tgVoice(f32(code.w)/127.);
    let hit=select(voice,keys,code.z==2u);
    let signal=dot(voice,vec4f(0.63,0.79,0.,0.31));
    let open=smoothstep(vec3f(0.001),vec3f(0.192),time)*
        (1.-smoothstep(vec3f(0.81),vec3f(0.999),time));
    let air=open.x+open.y+open.z;
    let cat=(1.-open.x)*pace.x*(1.-pace.y)*(1.-open.y);
    let boat=pace.y*(1.-open.y)*(1.-pace.z)*(1.-open.z);
    let swan=pace.z*(1.-open.z);
    // Raise into separate planes before crossing. The parallelogram
    // turns all the way over in its own space above the other six.
    let lag=0.018*sin(11.*k);
    let u=smoothstep(vec3f(0.19+lag),vec3f(0.81+lag),time);
    let path=mix(mix(mix(TG_SET[i],TG_SET[7u+i],u.x),
                     TG_SET[14u+i],u.y),TG_SET[21u+i],u.z);
    let arc=sin(PI*(u.x+u.y+u.z))*(1.-2.*open.y);
    let levels=array<f32,7>(-0.51,-1.08,0.12,0.74,3.89,-1.71,1.31);
    let bend=turn(vec2f(1.61+0.42*voice.x,0.),k*2.77+s.special.z*0.302);
    let impulse=tgTap(min(2u,i*3u/7u),cos(k*2.41));
    let z=levels[i]*air+0.149*signal+0.169*impulse*(1.-air);
    var a=TgTurn(home-vec3f(TG_SET[i].xy,0.),normal);
    a=tgLift(a,PI*path.w);
    a=tgRoll(a,0.25*PI*path.z+arc*(1.53*sin(k+2.)+0.21*voice.z),vec2f(0.));
    a.p+=vec3f(path.xy+arc*bend,z);
    if i>=5u {
        let sign=select(-1.,1.,i==6u);
        a=tgFlap(a,cat*min(1.23,0.093+0.81*impulse+1.36*signal+0.063*sin(phase+k)),-sign*0.25*PI,vec2f(-0.5,2.25));
    }
    if i==4u {
        a=tgRoll(a,-cat*(0.109+0.104*sin(clock)+0.137*signal+0.207*impulse),vec2f(3.,-3.25));
    }
    if i==3u {
        a=tgFlap(a,boat*(0.231+0.27*cos(phase)+signal+0.48*impulse),0.5*PI,vec2f(0.,3.));
    }
    if i==2u || i==6u {
        let wing=sampleHistory(0.936,0.);
        a=tgFlap(a,swan*(0.231+0.219*sin(phase)+0.73*wing+0.23*signal+0.47*tgTap(2u,-0.49)),
            0.25*PI,vec2f(-2.5,-1.));
    }
    if i>=3u && i<=5u {
        a=tgRoll(a,-swan*(0.026+0.037*cos(phase)+0.13*sampleHistory(0.61,0.)+0.113*tgTap(1u,0.51)),
                 vec2f(1.5,-1.));
    }
    let roll=0.043*sin(clock)+boat*(0.089*cos(1.41*t)+0.081*sampleHistory(0.08,0.)+0.071*tgTap(0u,0.));
    let yaw=0.21*sin(0.812*t)+0.12*sin(clock)+0.27*s.stereo.x;
    a=tgRoll(a,roll,vec2f(0.));
    a=tgLift(a,0.019+0.141*s.stereo.y+0.171*sin(0.59*t+0.79));
    a=TgTurn(vec3f(turn(a.p.xz,yaw),a.p.y).xzy,vec3f(turn(a.n.xz,yaw),a.n.y).xzy);
    let size=mix(0.331,0.242,pace.x)-0.023*pace.z-0.066*air;
    let drift=vec2f(0.143*sin(0.933*t)*boat+0.21*sin((t-22.)*0.87)*swan,
                    0.018*cos(clock)-0.037*boat);
    let span=s.view.xy/min(s.view.x,s.view.y);
    let w=1.-0.031*a.p.z;
    let clip=vec4f((a.p.xy*size+drift)/span,0.51-a.p.z*0.069,w);
    return TgStone(clip,a.n,home,code.yzw,vec4f(cat,boat,swan,impulse),hit);
}

const TG_GLASS=array<vec3f,7>(
    vec3f(0.031,1.079,0.939),vec3f(0.123,0.291,1.71),
    vec3f(1.73,0.093,0.151),vec3f(1.71,0.79,0.041),
    vec3f(1.09,0.067,1.469),vec3f(1.67,0.257,0.031),vec3f(0.811,1.36,0.039)
);
const TG_LIGHT=vec3f(1.461,1.199,0.73);

fn tgLine(d:f32,w:f32)->f32 {
    let aa=0.61*fwidth(d);
    let width=sqrt(w*w+aa*aa);
    return pin(d,width)*w/width;
}

fn tgEyes(home:vec2f,mask:vec2f,sound:vec4f)->vec2f {
    let q=home-vec2f(1.,0.);
    let pupil=vec2f(abs(q.x)-0.327,q.y-0.113);
    let flare=0.181+0.059*sound.x;
    let v=mix(q-vec2f(0.11,0.),pupil,mask.x);
    let r=length(v/vec2f(0.139+0.021*sound.y,flare));
    let iris=1.-smoothstep(0.81,1.124,r+0.2*mask.x*abs(v.y)/flare);
    let spot=pin(length(v-vec2f(0.051,0.023)),0.041);
    let gold=pin(r-1.05,0.1);
    return (mask.x+mask.y)*vec2f(iris,0.81*spot+0.27*gold);
}

@fragment fn tgFacet(a:TgStone)->@location(0) vec4f {
    let n=normalize(a.normal);
    let i=a.code.x;
    let j=f32(i);
    let p=a.home;
    let t=s.special.y;
    let light=normalize(vec3f(-0.43,0.62,0.81));
    let r=reflect(vec3f(0.,0.,-1.),n);
    let tint=TG_GLASS[i];
    let spec=pin(r.x+0.65*r.y-0.13+0.045*p.x,0.047)
            +pin(r.y-0.517+0.213*p.x,0.087);
    let f=a.voice.x+0.67*a.voice.y;
    if a.code.y==2u {
        return vec4f((tint+TG_LIGHT)*(0.41+0.86*spec+3.61*f+1.7*a.voice.w),1.);
    }
    if a.code.y==1u {
        return vec4f(TG_LIGHT*(0.42+0.57*abs(n.y)+1.13*spec),1.);
    }
    // A note lights a strip of glass. The back surface returns a
    // refracted echo and the trapped light sweeps across the cut.
    let x0=array<f32,7>(-2.,-2.,0.,0.,-2.,1.,-1.);
    let width=array<f32,7>(4.,2.,2.,2.,3.,1.,2.);
    let u=satur((p.x-x0[i])/width[i]);
    let k=(j+u)/7.;
    let band=tgVoice(k);
    let far=sampleHistory(k,39.+15.*p.y);
    let vibrato=TAU*fract(s.wheel.y*0.125);
    let q=p.xy+0.271*r.xy+vec2f(0.193,-0.24)*s.stereo.y+vec2f(0.23*band.z,0.163*(far-band.x));
    let facet=abs(turn(q,0.25*PI));
    let stria=facet.x+0.21*sin(5.09*q.y+vibrato)+0.167*facet.y;
    let lace=abs(fract(3.18*stria+0.712*far)-0.5);
    let caustic=tgLine(lace,0.059);
    let flame=(1.-abs(n.z))*0.79+0.29*spec+0.32*caustic;
    let inside=0.324+0.173*dot(light,n)+0.133*cos(facet.y*8.3-3.*stria+vibrato);
    let rim=TG_GLASS[(i+2u)%7u];
    let fill=mix(tint,rim,0.16+0.14*sin(3.31*stria-0.57*t));
    let resonant=band.x+0.95*band.y+0.58*band.w+0.79*far;
    var col=fill*(inside+0.273*f+0.759*resonant+flame+0.309*a.pulse.w*caustic)+TG_LIGHT*flame*(0.08+0.33*resonant);
    let glint=tgLine(p.x-0.44*p.y+1.61*r.x+0.18*sin(t),0.047);
    col+=vec3f(0.69,0.86,0.97)*(0.19*spec+0.31*glint)*(0.34+resonant+flame);
    if i==3u {
        let ink=tgEyes(p.xy,a.pulse.xz,a.voice);
        col=mix(col,vec3f(0.003,0.003,0.027),ink.x)+TG_LIGHT*ink.y;
    }
    return vec4f(col,1.);
}

@fragment fn tgNight(a:Pixel)->@location(0) vec4f {
    let p=(a.uv*2.-1.)*s.view.xy/min(s.view.x,s.view.y)*vec2f(1.,-1.);
    let t=s.special.y;
    let u=0.5+0.5*sin(2.41*p.x+1.071*p.y+0.27*t);
    let haze=pin(length(p+vec2f(0.,0.29)),0.861);
    var col=mix(vec3f(0.029,0.011,0.107),vec3f(0.017,0.11,0.19),u)*(0.27+haze);
    let stars=turn(p,0.25)*vec2f(6.2,5.39)-vec2f(0.041,0.113)*t;
    let rnd=seedAt(floor(stars));
    let d=turn(fract(stars)-vec2f(0.17+0.66*rnd,0.51+0.33*sin(17.*rnd)),-0.25);
    let bright=pin(0.5+0.5*sin(1.471*t+39.*rnd),0.091);
    let gleam=pin(d.x,0.015)*pin(d.y,0.109)+pin(d.y,0.015)*pin(d.x,0.079);
    col+=mix(vec3f(0.081,0.26,0.49),TG_LIGHT,rnd)*(0.12+bright)*(gleam+0.131*pin(length(d),0.09));
    let y=tgWave(p);
    let wave=sin(y*64.+2.1*cos(4.*p.x+0.87*t)+0.97*t);
    let shiver=0.21*wave+0.71*sin(y*191.+wave+1.7*t);
    let glass=TG_GLASS[u32(clamp(floor(3.5+2.39*p.x+0.41*wave),0.,6.))];
    let shimmer=pin(y,0.067)*(0.119+0.213*pin(shiver,0.27));
    let water=smoothstep(9.91,14.,t)*pin(p.x,0.593);
    col+=water*(glass*shimmer+0.193*TG_LIGHT*pin(y+0.014*shiver,0.004));
    return vec4f(col,1.);
}

fn tgSurface()->f32 {
    return 0.731-0.078*smoothstep(17.,21.,s.special.y);
}

fn tgWave(p:vec2f)->f32 {
    return p.y+tgSurface()-0.021*cos(4.9*p.x+1.63*s.special.y);
}

// Reflect just the seven outlines. The bevels and 256 jewels are
// smaller than one ripple on the water.
struct TgReflection {
    @builtin(position) pos:vec4f,
    @location(0) xy:vec2f,
    @location(1) @interpolate(flat) tint:vec3f,
}

@vertex fn tgUnder(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->TgReflection {
    let points=array<vec4u,7>(vec4u(0,4,12,12),vec4u(0,12,20,20),vec4u(22,14,24,24),
        vec4u(8,14,18,12),vec4u(20,22,18,16),vec4u(4,14,8,8),vec4u(16,12,18,18));
    let id=points[i][array<u32,6>(0,1,2,0,2,3)[v]];
    let corner=vec2f(f32(id%5u),f32(id/5u))-2.;
    let a=tgPose(vec3f(corner,0.),vec3f(0.,0.,1.),vec4u(0,i,0,0));
    let span=s.view.xy/min(s.view.x,s.view.y);
    let q=a.pos.xy*span/a.pos.w;
    let depth=(q.y+tgSurface())*0.39;
    let pos=vec2f(q.x,-tgSurface()-depth);
    let intensity=0.24+0.73*a.voice.x+0.21*a.voice.w;
    let clip=vec4f(pos/span,0.772+0.27*(a.pos.z-0.5),1.);
    return TgReflection(clip,pos,TG_GLASS[i]*intensity);
}

@fragment fn tgLight(a:TgReflection)->@location(0) vec4f {
    let p=a.xy;
    let t=s.special.y;
    let y=tgWave(p);
    let wave=sin(y*68.+2.1*cos(5.*p.x+0.87*t)+0.97*t);
    let shiver=0.31*wave+0.71*sin(y*163.+wave+1.7*t);
    let glint=pin(shiver,0.127)*pin(y,0.211);
    let wet=smoothstep(11.7,13.9,t)*smoothstep(-0.519,-0.061,y);
    if y>0. || wet*(glint+0.031)<0.102 {discard;}
    return vec4f(a.tint*glint*wet+vec3f(0.023,0.061,0.091),1.);
}
