// Isobar. A radar return becomes a close pass over the eyewall.
// Follow its range rings back out to a mariner's compass.
const IB_JADE=vec3f(0.011,1.27,0.499);
const IB_SILT=vec3f(0.003,0.117,0.097);
const IB_ABYSS=vec3f(0.003,0.011,0.039);
const IB_WHITE=vec3f(1.711,1.641,1.329);
const IB_PINK=vec3f(1.63,0.053,0.351);
const IB_AZURE=vec3f(0.049,0.389,1.317);
const IB_BRASS=vec3f(1.461,0.617,0.091);

fn ibAttack(j:u32)->f32 {
    // Keep the direct spectrum instant. Give the much wider pressure
    // wave a short rise so coincident drums do not flash the whole sky.
    let age=s.marks[j];
    let d=10.31*(age-0.067);
    let rise=smoothstep(vec4f(-0.017),vec4f(0.063),age);
    return dot(s.marks[j+1u],rise/(1.+d*d));
}

struct IbPlate {
    @builtin(position) pos:vec4f,
    @location(0) p:vec2f,
    @location(1) rhythm:vec3f,
    @location(2) act:vec4f,
}

fn ibRose()->f32 {
    return smoothstep(15.91,22.73,s.special.y);
}

fn ibExtent()->vec2f {
    let a=s.view.x/s.view.y;
    return vec2f(a,1.)/min(1.,a);
}

@vertex fn ibScope(@builtin(vertex_index) v:u32)->IbPlate {
    let xy=vec2f(f32(v&1u),f32(v/2u))*2.-1.;
    let pulse=vec3f(ibAttack(0u),ibAttack(2u),ibAttack(4u));
    let t=s.special.y;
    let film=smoothstep(3.1,8.67,t);
    let rise=smoothstep(0.,14.19,t);
    let focus=sin(PI*smoothstep(6.11,20.51,t));
    let act=vec4f(film,rise,focus,ibRose());
    return IbPlate(vec4f(xy,0.,1.),xy*ibExtent(),pulse,act);
}

fn ibMark(d:f32,w:f32)->f32 {
    let soft=fwidth(d)*0.571;
    let den=w*w+soft*soft;
    return w*sqrt(den)/(den+d*d);
}

fn ibWind(angle:f32,step:f32)->vec2f {
    let k=TAU/step;
    let shift=fract(angle/k+0.5)-0.5;
    return vec2f(cos(shift*k),sin(shift*k));
}

// Map weak to strong echoes onto the stepped colours of a
// reflectivity plot. Keep a narrow soft border between levels.
fn ibRain(z:f32)->vec3f {
    let deep=mix(vec3f(0.019,0.137,0.733),vec3f(0.039,0.871,1.137),smoothstep(0.231,0.281,z));
    let blue=mix(deep,IB_JADE,smoothstep(0.317,0.38,z));
    let warm=mix(vec3f(1.47,1.191,0.079),vec3f(1.991,0.073,0.011),smoothstep(0.59,0.649,z));
    let hot=mix(warm,IB_PINK,smoothstep(0.717,0.77,z));
    return mix(blue,hot,smoothstep(0.46,0.513,z));
}

fn ibNotes(k:f32,a:f32)->vec4f {
    let live=sampleHistory(k,0.);
    let detail=sampleDetail(127.*k,0);
    // The last bar is bent into a pair of revolving tails.
    let lag=55.+39.*sin(a+TAU*k*0.47);
    let back=sampleHistory(k,lag);
    let mist=sampleHistory(k,lag+117.);
    return vec4f(live+0.461*detail.z,back,mist,(2.*detail.x-1.)*live);
}
fn ibBanks(q:vec2f,r:f32,wall:f32,rain:f32,clock:f32,fire:vec3f)->vec4f {
    let t=s.special.y;
    // Advection in two frames. The fast cirrus takes a shallower
    // spiral than the slow, dense cumulus. Both rotate continuously.
    let bend=log(1.+r*4.371);
    let flow=turn(q,2.71*bend-clock);
    let coarse=weaveCloud(flow*3.411);
    let swirl=turn(q,0.637*bend-0.71*clock);
    let crest=noise2(swirl*7.341-0.137*t);
    let wind=swirl+0.039*vec2f(coarse,crest);
    let bank=weaveCloud(wind*15.31+0.071*t);
    let tower=sqrt(0.031+smoothstep(0.217,0.937,bank));
    let curl=sin(3.*atan2(flow.y,flow.x+1.e-7)+4.117*coarse);
    let field=0.271+0.149*curl+0.591*(coarse-0.5)+0.25*(crest-0.51)+0.431*(tower-0.559);
    let crown=pin(r-wall-0.061,0.127);
    let fringe=smoothstep(wall-0.013,wall+0.049,r+(tower-0.51)*0.047);
    let eye=pin(r-wall-0.017,0.037);
    let sheet=field*(1.-0.57*smoothstep(0.531,1.311,r))+0.361*crown+0.151*eye;
    let density=max(0.,sheet+rain*0.237)*fringe;
    let fog=smoothstep(0.097,0.591,density);
    let relief=fringe*(0.311*sheet+0.517*crown+0.37*tower);
    let grad=vec2f(dpdx(relief),dpdy(relief))*min(s.view.x,s.view.y)*0.039;
    let slope=normalize(vec3f(-grad.x,grad.y,1.));
    let sun=satur(0.43+0.61*dot(slope,vec3f(-0.871,0.451,0.19)));
    let shade=smoothstep(0.271,0.813,density+0.33*sun-0.047);
    let backlight=vec3f(0.027,0.067,0.247);
    let night=mix(vec3f(0.011,0.037,0.091),vec3f(0.239,0.259,0.813),sun);
    let lit=mix(backlight,IB_WHITE,sun);
    let bloom=mix(night,lit,shade)*(0.53+0.717*tower);
    let light=pin(bank-0.741,0.089)+0.17*tower;
    let lights=fire*(0.079+1.171*rain)*light;
    let lightning=IB_WHITE*eye*rain*light*0.917;
    let sea=IB_ABYSS+0.317*IB_SILT*(coarse+bank)+0.041*IB_AZURE*crown+lightning;
    return vec4f(mix(sea,bloom+lights,fog),density);
}

fn ibScreen(p:vec2f,r:f32,a:f32,echo:f32,light:f32)->vec3f {
    let azimuth=a+TAU*fract(s.wheel.y/8.)+0.317*s.special.y+0.711*s.special.z;
    let line=ibMark(r*sin(azimuth),0.0041)*smoothstep(0.,0.17,cos(azimuth));
    let trail=exp(-9.31*fract(azimuth/TAU))*smoothstep(0.,0.013,fract(azimuth/TAU));
    let grid=ibMark(sin(PI*5.*p.x),0.017)+ibMark(sin(PI*5.*p.y),0.017);
    let ring=ibMark(sin(PI*5.*r),0.029);
    let axis=ibMark(p.x,0.0017)+ibMark(p.y,0.0017);
    let scale=ibMark(sin(a*8.),0.021)*smoothstep(0.,0.239,r);
    let fade=1.-smoothstep(0.903,0.927,r);
    let trim=ibMark(r-0.913,0.0031)+0.413*ibMark(r-0.961,0.0019);
    let major=ibMark(sin(a*18.),0.047);
    let minor=ibMark(sin(a*90.),0.11);
    let marks=major*smoothstep(0.899,0.909,r)+minor*smoothstep(0.927,0.933,r);
    let globe=0.071*grid+0.29*axis+(0.231*ring+0.137*scale)*fade;
    let cool=IB_SILT*(1.13+light)*pin(r-0.61,0.617);
    let beam=IB_JADE*(line*1.31+trail*0.43)*fade;
    let tick=0.719*marks*(1.-smoothstep(0.949,0.953,r));
    let rim=ibMark(r-1.137,0.0013)*0.217+ibMark(r-1.391,0.0013)*0.143;
    let meridian=ibMark(sin(12.*a),0.043)*smoothstep(1.,1.151,r);
    let body=IB_ABYSS+cool+IB_JADE*(globe+tick+0.83*trim+rim+0.071*meridian);
    let cloud=ibRain(echo)*smoothstep(0.191,0.327,echo);
    return body+beam+cloud*(0.449+0.811*trail+0.37*light)*fade;
}
fn ibCompass(p:vec2f,r:f32,a:f32,under:vec3f,light:f32,open:f32)->vec3f {
    let t=s.special.y;
    let phase=0.371*sin(t*1.173)+0.769*s.stereo.x+0.211*s.melody.y;
    // Alternating long and short points with a raised central fold.
    let angle=a-0.83*(1.-open);
    let ray=ibWind(angle,16.)*r;
    let n=round(16.*angle/TAU);
    let k=fract((n+0.5)/16.);
    let held=sampleHistory(k,31.+47.*k);
    let reach=0.351+0.131*cos(PI*n)+0.13*cos(0.5*PI*n)+0.067*held;
    let d=abs(ray.y)-0.073*(1.-ray.x/reach);
    let star=1.-smoothstep(-0.0031,0.0011,d);
    let luster=sin(angle+t*0.731+0.47*cos(a*3.));
    let fold=smoothstep(-0.0037,0.0037,ray.y);
    let bright=mix(IB_BRASS,IB_WHITE,0.43+0.33*luster);
    let dark=IB_SILT*(0.71+light)+IB_BRASS*0.119;
    let tintRay=mix(IB_PINK,IB_AZURE,k)*held*0.719;
    let leaf=mix(dark,bright,fold)*(0.713+light*0.439)+tintRay;
    let trim=IB_BRASS*ibMark(d,0.0031);
    let face=mix(IB_ABYSS,under,0.119+0.159*light);
    let inset=mix(face,leaf,star)+trim;
    let rose=mix(under,inset,1.-smoothstep(0.871,0.899,r));
    let disk=ibMark(r-0.873,0.003)+ibMark(r-0.919,0.004);
    let ring=0.71*ibMark(r-0.701,0.0019)+ibMark(r-0.737,0.0029);
    let big=ibMark(sin(angle*18.),0.079);
    let little=ibMark(sin(angle*90.),0.157);
    let tick=(big+little*smoothstep(0.853,0.861,r))*smoothstep(0.811,0.821,r);
    let edge=1.-smoothstep(0.894,0.917,r);
    let brass=mix(IB_BRASS,IB_WHITE,0.27+0.23*cos(3.*a-0.83*t));
    let rim=brass*(disk+0.39*ring+0.813*tick*edge);
    let needle=turn(p,phase);
    let plate=abs(needle.x)+0.069*abs(needle.y)-0.047;
    let tint=select(IB_WHITE,vec3f(1.811,0.047,0.011),needle.y>0.);
    let enamel=tint*(0.39+0.671*smoothstep(-0.003,0.003,needle.x));
    let shadow=smoothstep(-0.013,0.037,plate);
    let dial=mix(enamel,(rose+rim)*(0.43+0.57*shadow),smoothstep(-0.003,0.003,plate));
    let stud=brass*pin(length(p-vec2f(-0.027,0.021)),0.027)+IB_SILT;
    let cap=IB_BRASS*(ibMark(r-0.077,0.007)+ibMark(r-0.051,0.003));
    return mix(stud,dial,smoothstep(0.059,0.077,r))+cap;
}

@fragment fn ibSky(v:IbPlate)->@location(0) vec4f {
    let p=v.p;
    let t=s.special.y;
    let r=length(p);
    let a=atan2(p.y,p.x+1.e-7);
    let orbit=t*0.159+0.813*s.special.z+0.081*sin(TAU*fract(s.wheel.y/8.));
    let camera=1.217-0.417*v.act.y-0.311*v.act.z+0.119*v.act.w;
    let q=camera*p;
    let f=satur((r-0.067)/0.883);
    let notes=ibNotes(f,a-orbit)*(1.-smoothstep(0.931,1.019,r));
    let energy=notes.x+0.79*notes.y+0.337*notes.z+0.71*cos(a)*notes.w;
    let beat=v.rhythm;
    let wall=0.087+0.013*beat.x+0.037*s.stereo.y+0.039*v.act.z;
    let temper=smoothstep(0.191,0.731,f+notes.w*0.177);
    let flash=mix(IB_PINK,IB_BRASS,0.49+0.39*cos(4.*a-orbit));
    let fire=mix(flash,IB_AZURE,temper);
    let waves=pin(r-0.171,0.11)*beat.x+pin(r-0.517,0.17)*beat.y+pin(r-0.797,0.143)*beat.z;
    let lightning=pin(1.-cos(3.*a-orbit+3.71*f),0.081);
    let light=energy+waves*(0.157+0.479*lightning);
    let bank=ibBanks(q,length(q),wall,light,orbit,fire);
    var body=bank.rgb;
    if t<8.67 {
        let sweep=ibScreen(p,r,a,bank.w,light);
        let split=r-v.act.x*(length(ibExtent())+0.471)+0.151+0.061*sin(5.*a-1.317*t);
        let front=IB_JADE*ibMark(split,0.009)*v.act.x;
        body=mix(bank.rgb,sweep,smoothstep(-0.159,0.131,split))+front;
    }
    if t>15.91 {
        let rose=ibCompass(p,r,a,body,light,v.act.w);
        let iris=smoothstep(r-0.159,r+0.121,v.act.w*1.317-0.177);
        body=mix(body,rose,iris);
    }
    let flare=fire*light*0.229*(0.271+0.717*bank.w)*smoothstep(0.031,0.159,r);
    return vec4f((body+flare)*(1.-0.49*smoothstep(0.81,1.771,r)),1.);
}

struct IbDirection {
    @builtin(position) pos:vec4f,
    @location(0) p:vec2f,
    @location(1) @interpolate(flat) index:u32,
    @location(2) @interpolate(flat) open:f32,
}

@vertex fn ibPoint(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->IbDirection {
    let uv=vec2f(f32(v&1u),f32(v/2u))*2.-1.;
    let open=smoothstep(0.661,0.93,ibRose());
    let dir=turn(vec2f(0.,0.779),-0.5*PI*f32(i));
    let p=dir+uv*vec2f(0.047,0.039);
    return IbDirection(vec4f(p/ibExtent(),0.,1.),uv*1.717,i,open);
}
fn ibStroke(p:vec2f,a:vec2f,b:vec2f)->f32 {
    let d=b-a;
    return length(p-a-d*satur(dot(p-a,d)/dot(d,d)));
}

@fragment fn ibDial(v:IbDirection)->@location(0) vec4f {
    let p=v.p;
    let a=vec2f(-0.591,1.);
    let b=vec2f(0.591,1.);
    let c=-b;
    let d=-a;
    var x=ibStroke(p,a,c);
    if v.index==0u {
        x=min(x,min(ibStroke(p,a,d),ibStroke(p,b,d)));
    } else if v.index==1u {
        let bar=ibStroke(p,vec2f(-0.591,0.),vec2f(0.391,0.));
        x=min(min(x,bar),min(ibStroke(p,a,b),ibStroke(p,c,d)));
    } else if v.index==2u {
        let top=vec2f(-0.591,0.);
        let bottom=vec2f(0.591,0.);
        let sweep=min(ibStroke(p,a,top),ibStroke(p,top,bottom));
        x=min(min(sweep,ibStroke(p,bottom,d)),min(ibStroke(p,a,b),ibStroke(p,c,d)));
    } else {
        let l=vec2f(-0.491,-1.);
        let r=vec2f(0.491,-1.);
        let peak=vec2f(0.,0.171);
        let sides=min(ibStroke(p,a*vec2f(1.63,1.),l),ibStroke(p,b*vec2f(1.63,1.),r));
        x=min(sides,min(ibStroke(p,l,peak),ibStroke(p,r,peak)));
    }
    let aa=max(0.019,0.471*fwidth(x));
    let ink=v.open*(1.-smoothstep(0.117-aa,0.141+aa,x));
    return vec4f(IB_WHITE*ink,ink);
}
