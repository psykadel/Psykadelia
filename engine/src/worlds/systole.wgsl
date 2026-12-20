// Two counter-rotating levels, with a rapid systolic squeeze and a slow
// unwinding. All attached vessels deform in the very same coordinates.
fn systoleClench()->f32{
    let age=s.marks[0];
    let rise=smoothstep(vec4f(0.),vec4f(0.103),age);
    let fall=1.-smoothstep(vec4f(0.113),vec4f(0.379),age);
    let clampWave=rise*fall*s.marks[1];
    let low=max(max(clampWave.x,clampWave.y),max(clampWave.z,clampWave.w));
    return s.transport.w*satur(0.207*s.rhythm.y+1.31*low);
}

fn heartTurn(input:Joint,key:vec3u)->Joint{
    var j=input;
    let p=j.p;
    let t=s.orbit.x;
    let k=systoleClench();
    let u=smoothstep(-0.29,0.84,-p.y);
    let a=(-0.127+0.35*u)*k;
    let r=1.-(0.023+0.111*u)*k;
    let mid=vec2f(0.167*u,0.);
    let l=mid+turn(p.xz-mid,a)*r;
    j.p=vec3f(l.x,p.y+0.097*k*u,l.y);
    let n=turn(j.n.xz,a);
    j.n=vec3f(n.x,j.n.y,n.y);
    let pitch=f32(key.y)+3.*satur(1.-p.y);
    let light=pitchLight(pitch);
    let side=1.29*p.x;
    let course=select(0.331+0.497*u,0.119+0.571*p.y,key.x==1u || key.x==2u);
    let ripple=front(0u,vec4f(abs(course)),0.249,0.573,side);
    let glint=front(4u,vec4f(0.511*u),0.191,0.341,side);
    j.glow=0.437*light+0.673*ripple+0.193*k;
    if key.x==3u {j.glow+=0.531*glint+0.337*light;}
    let swing=0.279*t+4.713*edition(122.);
    let yaw=0.77*sin(swing)+0.171*s.poise.x;
    let roll=0.23*sin(0.71*swing)+0.081*k-0.093*s.poise.w;
    j=rotateJoint(j,vec3f(-0.171+0.173*cos(1.71*swing),yaw,roll));
    j.p*=0.731+0.039*cos(0.773*swing)+0.019*k;
    return j;
}
fn systoleGlass(x:CarvedCorner,rim:f32,r:vec3f)->vec3f{
    let t=s.orbit.x;
    let p=x.local;
    let ruby=vec3f(1.53,0.021,0.093);
    let violet=vec3f(0.331,0.037,0.831);
    let red=vec3f(0.629,0.003,0.043);
    let gold=vec3f(1.971,0.901,0.189);
    let pearl=vec3f(1.297,1.791,1.971);
    let cyan=vec3f(0.017,1.171,1.573);
    let blue=vec3f(0.031,0.129,0.731);
    let wave=0.5+0.5*sin(17.41*p.x-19.1*p.y+7.71*p.z+2.31*x.aura-0.739*t);
    let strand=pin(sin(39.*p.x+13.31*p.y+7.*p.z+3.17*wave),0.111);
    let glaze=pin(r.y-0.611*r.x-0.439,0.119);
    let sharp=pin(r.x+0.731*r.z+0.319,0.067);
    let wash=pin(r.x-0.41*r.y-0.3,0.273);
    let beam=pin(dot(r,vec3f(-0.519,0.719,0.459))-1.,0.037);
    let spot=pearl*(0.479*beam+0.331*sq(glaze)+0.217*sq(sharp));
    let glow=satur(0.89*x.aura);
    if x.finish==7u {
        let current=pin(p.y+0.291+0.197*cos(t*0.479),0.211);
        let inner=wave*sq(wash)+0.59*current;
        let stripe=satur(0.5+0.57*sin(4.731*p.x+7.117*p.y+2.1*r.x+0.431*t));
        let wall=mix(red,violet,0.79*stripe);
        let heat=mix(wall,ruby,current*wave);
        let tissue=0.141+0.37*inner+0.131*strand+0.571*glow;
        let gleam=0.27*rim+0.091*wash+0.107*sharp;
        let crystal=pin(sin(11.79*r.y+2.13*wave+0.39*t),0.273);
        let caustic=0.5+0.5*sin(13.17*r.x+15.31*r.z-9.73*p.y+0.93*t);
        let shine=crystal*(0.113+0.37*sq(caustic))*(0.37+0.71*stripe);
        let molten=gold*(sq(glow)*wave+0.113*sq(wave)*current);
        return heat*tissue+spot+cyan*gleam+molten+shine*mix(violet,pearl,0.579);
    }
    if x.finish==5u {return mix(violet,ruby,sharp)*(0.179+0.917*wash+glow)+spot+gold*rim*0.417;}
    if x.finish==1u {return gold*(0.471+0.291*wave+0.771*glow)+spot;}
    if x.finish==3u {return cyan*(0.517+glow)+pearl*(0.191*wash+glow*glow);}
    let vein=x.finish==2u || x.finish==8u;
    let deep=select(red,blue,vein);
    let fire=select(ruby,cyan,vein);
    let tissue=mix(deep,fire,0.107+0.41*wash);
    let inner=0.141+0.39*wave+0.379*glow;
    return tissue*(inner+0.211*rim)+spot+fire*(0.153*sharp+0.371*glow)+violet*rim*0.291;
}

// Pull a trace out on either side where the middle notes lie.
fn systoleTracePoint(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let side=abs(x);
    let a=side-0.57-0.091*z+0.037*sin(t*0.231);
    let spike=pin(a,0.037)-0.417*pin(a+0.059,0.031)-0.53*pin(a-0.071,0.021);
    let swing=0.051*sin(8.*x+0.317*t-7.1*z);
    let baseline=-0.671+0.411*side*side+swing+0.191*z;
    return vec2f(1.49*x,baseline+0.431*spike+note*(0.59+0.311*spike));
}
fn systoleFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(systoleTracePoint(x,z,note),0.931-0.259*z,1.711*x+3.731*z);
}
fn systoleOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return systoleTracePoint(2.*u-1.,0.539*k,0.413*note+scatter);
}

@fragment fn systole(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,117u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let phase=0.39*t+3.141*edition(122.);
    let center=vec2f(0.079*sin(phase)+0.079*s.poise.x,0.019+0.031*cos(phase*0.71));
    let p=q.p-center;
    let d=length(p);
    let a=atan2(p.y,p.x);
    let noise=weaveCloud(2.17*p+0.173*t);
    let cloud=weaveCloud(5.31*p-1.217*noise+vec2f(0.39*phase,0.17*t));
    let wine=vec3f(0.317,0.003,0.093);
    let dark=vec3f(0.041,0.007,0.19);
    let gold=vec3f(1.319,0.739,0.117);
    let blue=vec3f(0.021,0.279,0.971);
    let ruby=vec3f(1.137,0.011,0.137);
    let pulse=front(0u,vec4f(max(0.,d-0.391)*0.719),0.213,0.517,p.x*0.47);
    let air=pin(d-0.637,0.197);
    let petal=cos(11.*a+3.73*d-0.417*t);
    let shell=pin(d-0.763+0.097*petal+0.17*noise,0.013);
    let filaments=pin(sin(43.*a+0.171*t+1.39*petal),0.129);
    let lamp=(0.21+0.79*cloud)*(0.511+1.39*pulse);
    let glow=gold*(filaments+0.71*shell)*lamp*air;
    var c=mix(dark,wine,cloud)*sq(0.093+noise)+glow;
    c+=mix(blue,ruby,noise)*cloud*air*(0.33+0.73*pulse);
    c+=gold*dust(13.7*p+vec2f(phase,t*0.139),t);
    c=inlay(p,117u,c);
    c+=ruby*dust(p*6.79-vec2f(0.031,0.27)*t,t+3.7)*0.479;
    return expose(q,c/(1.+0.31*c));
}
