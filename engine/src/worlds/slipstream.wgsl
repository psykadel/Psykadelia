// Accelerating light runs along a helical path. Each pitch illuminates
// a continuous set of rays shared by both returns of the spectrum.
fn slipOrigin()->vec2f {
    let t=s.orbit.x;
    return vec2f(0.19*sin(0.416*t)+0.133*s.pose.x,0.121+0.051*s.poise.y);
}
fn slipBank()->f32 {
    return 0.296*sin(0.531*s.orbit.x+2.39*edition(63.))+0.091*s.pose.z;
}
fn slipWake(a:f32,z:f32,note:f32)->vec2f {
    let offset=0.241*cos(3.*a-0.83*s.orbit.x);
    let r=0.869-0.581*z+0.343*offset+note;
    let shape=vec2f(1.37*cos(a),0.936*sin(a)+offset*0.197);
    return slipOrigin()+turn(shape*r,-0.373*slipBank()+0.241*z);
}
fn slipstreamFold(x:f32,z:f32,note:f32)->Fold{
    let a=x*PI+0.5*PI+0.36*sin(0.49*s.orbit.x);
    return Fold(slipWake(a,z,note),0.487+0.21*cos(a-0.39*s.orbit.x),3.14*x+3.47*z);
}
fn slipstreamOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    return slipWake(u*TAU,0.17*k,note*0.137+scatter);
}
@fragment fn slipstream(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,58u);
    if q.gain<=0.{return vec4f(0.);}
    let t=s.orbit.x;
    let origin=slipOrigin();
    let aa=fieldPixel();
    let p=turn(q.p-origin,-0.31*slipBank());
    let r=length(p);
    let d=max(0.054,r);
    let a=atan2(p.y,p.x);
    let z=1./d;
    let key=0.5+0.5*cos(a*2.+0.69*t);
    let plasma=vec3f(0.151,0.413,1.716);
    let flare=vec3f(1.78,0.081,0.311);
    let cyan=vec3f(0.191,1.283,1.431);
    var f=vec3f(0.011,0.003,0.031)+plasma*0.36*pin(r,0.279);
    let fog=smoothstep(0.064,0.431,r);
    let path=z*1.916+0.5*s.wheel.x;
    let swell=0.31*sin(0.413*t+z);
    let ring=abs(fract(path)-0.5);
    let braid=a+0.413*swell+0.067*t;
    let tilt=0.37+0.631*key;
    let gate=0.441+0.351*sq(sin(3.*braid+(PI/6.)*path));
    let pixelDepth=aa*z*z;
    let rail=neonTube(ring,0.017,1.916*pixelDepth);
    let slit=abs(fract(braid*12./TAU+0.5)-0.5);
    let shade=pin(slit,0.072)+0.21*pin(slit-0.179,0.027);
    let trim=mix(flare,cyan,tilt);
    let panel=0.011+0.036*smoothstep(0.18,0.233,slit);
    let fins=0.147+0.189*cos(6.*a+0.37*t);
    let spikes=0.461+0.683*s.kit.z+0.37*s.tone.z;
    let filament=neonTube(ring-0.11,0.021,2.*pixelDepth);
    let stripes=trim*gate*(0.53*rail+0.213*filament+shade*(0.87+0.23*spikes));
    f+=fog*(stripes+panel*plasma+trim*(0.174*pin(ring-fins,0.028)));
    // Persistent angular lanes, with the spoke at ±pi meeting exactly.
    for(var i=0;i<2;i++){
        let k=f32(i);
        let count=93.+41.*k;
        let lane=a*count/TAU+0.31*k+0.213*sin(t*0.197+k);
        let id=floor(lane);
        let seed=seedAt(vec2f(id-count*floor(id/count),k));
        let beam=neonTube(fract(lane)-0.5,0.053,aa*count*z/TAU);
        let stride=z*(0.336+0.41*seed)+t*(0.73+0.29*k)+seed*13.;
        let streak=neonTube(abs(fract(stride)-0.5),0.069+0.097*seed,pixelDepth);
        let voice=pitchLight(floor(12.*seed));
        let light=mix(flare,cyan,seed);
        f+=fog*light*streak*beam*(0.31+0.36*k+0.93*voice+0.73*s.rhythm.z);
    }
    let core=vec3f(0.831,0.874,1.691);
    f+=core*(0.83*pin(r,0.041)+0.31*pin(p.y,0.007)*pin(p.x,0.373));
    f=f/(1.+0.421*f);
    let void=pin(r,0.113);
    let wind=0.63+0.37*sin(5.*a+4.67*log(d)+0.37*t+0.191*s.poise.y);
    let braidGlow=0.5+0.49*cos(13.*a+2.71*log(d)+4.31*wind+0.31*t);
    let tidal=pin(r-0.273-0.081*wind-0.033*s.kit.x,0.129);
    let lace=pin(wind-0.547,0.107)*braidGlow;
    f=mix(f,f.brg*0.827,0.496*wind*fog);
    f+=mix(plasma,cyan,wind)*tidal*(0.637*lace+0.29*wind)*(0.47+0.91*s.kit.y);
    f+=flare*pin(r-0.134,0.012+0.011*wind)*0.417;
    f*=1.-0.981*void;
    return expose(q,f);
}
