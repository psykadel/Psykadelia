// Orrery • 32 teeth on the sun, 16 on each planet, 64 on the fixed
// internal ring. The pinions advance with the pulse, regardless of fps.
// Every period divides 384 beats so a long performance wraps invisibly.
fn astrolabe()->vec4f{
    let year=TAU*fract(s.wheel.z/8.);
    let tilt=0.689+0.356*cos(year+0.39)+0.058*s.pose.z;
    let roll=0.443*sin(year-0.84)+0.057*s.pose.x;
    let breath=0.887+0.067*s.pose.w+0.064*s.chapter.w;
    return vec4f(cos(tilt),0.181*sin(tilt),roll,breath);
}
fn dialProject(p:vec2f,f:vec4f)->vec2f{
    let aspect=vec2f(1.,f.x);
    return turn(p*aspect,f.z)*f.w/max(0.32,1.+f.y*p.y);
}
fn dialInverse(p:vec2f,f:vec4f)->vec2f{
    let v=turn(p,-f.z)/f.w;
    return vec2f(v.x*f.x,v.y)/max(0.064,f.x-f.y*v.y);
}
fn toothTime()->f32{
    let wheel=s.wheel;
    let beat=mix(wheel.x,wheel.y,0.36);
    // A short dwell between arrivals. An unmetered passage releases
    // the escapement so the same mechanism becomes a smooth glide.
    let shift=0.109*wheel.w*sin(TAU*fract(beat));
    return beat+shift;
}
fn orreryFold(x:f32,z:f32,note:f32)->Fold {
    let f=astrolabe();
    let time=toothTime();
    let pitch=-0.5*PI+TAU*fract(time/24.);
    let a=PI*x+pitch+2.61*z;
    let wave=sin(6.*a-TAU*fract(time/4.)-2.84*z);
    let radius=0.954+0.047*wave+0.779*note+0.275*z;
    let face=dialProject(vec2f(cos(a),sin(a))*radius,f);
    let orbit=vec2f(1.31*cos(a),0.78*sin(a))*radius;
    let axis=0.628*sin(TAU*fract(s.wheel.z/8.));
    let ring=turn(orbit,-f.z+axis*z);
    let inside=0.821*smoothstep(0.04,1.,z);
    let xy=mix(face,ring,inside);
    let canted=sin(a-0.84*z);
    let depth=0.674-0.323*canted+0.151*wave;
    return Fold(xy,depth,1.71+3.61*abs(x)+0.22*wave+1.74*z);
}
fn orreryOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let a=u*TAU+0.971*k;
    let ring=0.964+0.493*k+0.227*note+0.18*scatter;
    let f=astrolabe();
    let nod=0.428*cos(2.19*k+TAU*fract(s.wheel.z/4.));
    let p=vec2f(cos(a),sin(a)*nod);
    let angle=TAU*fract(s.wheel.z/12.)+1.631*k;
    return turn(p*ring,angle+0.15*f.z);
}

// A cut metal edge has two reflections. Its warm bevel faces the sun,
// while its near side reflects the cool light of the star field.
fn bronze(p:vec2f,n:vec2f,t:f32,seed:f32)->vec3f {
    let pos=turn(p,t);
    let spec=dot(n,vec2f(-0.592,0.806));
    let glint=satur(0.5+0.5*spec);
    let light=0.53+0.46*cos(7.41*pos.x+3.11*pos.y+1.64*sin(4.3*pos.y+seed));
    let heat=0.157+0.82*sq(light);
    let dark=vec3f(0.074,0.017,0.011);
    let gold=vec3f(1.279,0.52,0.113);
    let mirror=vec3f(1.91,1.183,0.429);
    let cold=vec3f(0.063,0.47,0.563);
    let aged=mix(dark,gold,heat*(0.173+0.51*glint));
    let reflection=mirror*(0.43*pow(glint,7.)+0.18*pow(light,21.));
    return aged+reflection+cold*sq(1.-glint)*(1.-light);
}
fn enamelSphere(p:vec2f,a:f32,sun:f32,kind:f32,note:f32)->vec3f{
    let r=length(p);
    let z=sqrt(max(0.001,1.-r*r));
    let n=vec3f(p,z);
    let normal=vec3f(turn(p,a),z);
    let uv=vec3f(turn(normal.xz,a).x,normal.y,turn(normal.xz,a).y);
    let f=0.731*noise3(uv*3.11+kind)+0.269*noise3(uv*6.43+kind);
    let bands=sin(26.41*uv.y+9.31*f+1.73*sin(6.76*uv.x+2.11*uv.z));
    let veins=noise3(12.7*uv+f*1.98);
    let dotCloud=noise3(uv*33.14+vec3f(1.41*f));
    let flow=satur(0.017+0.364*f+0.34*veins+0.151*bands+0.29*dotCloud);
    let acid=mix(vec3f(0.019,0.939,0.777),vec3f(0.739,0.036,0.671),0.5+0.5*cos(2.573*kind));
    let ice=mix(vec3f(0.005,0.053,0.239),acid,sq(flow));
    let lava=mix(vec3f(0.46,0.014,0.027),vec3f(2.67,1.432,0.183),sq(flow));
    let paint=mix(ice,lava,sun);
    let l=normalize(vec3f(-0.41,0.48,0.554));
    let d=satur(dot(n,l));
    let spec=pow(satur(dot(n,normalize(l+vec3f(0.,0.,1.)))),64.);
    let attenuation=0.083+0.846*sq(d)+0.27*sun;
    let edge=(0.48+0.68*note)*pow(1.-z,2.13);
    let relief=pin(veins-0.64-0.161*bands,0.027);
    let jewelry=paint*attenuation*(0.724+1.049*note+0.69*relief);
    let rim=mix(acid,vec3f(2.117,0.949,0.067),sun);
    let sparks=vec3f(1.47,1.19,1.05)*spec*(1.-0.82*sun);
    let halo=pin(r-0.982,0.014)*rim;
    return jewelry+rim*edge+sparks+halo;
}

fn cog(under:vec3f,p:vec2f,c:vec2f,a:f32,radius:f32,teeth:f32,kind:f32,aa:f32)->vec3f{
    let v=p-c;
    let r=length(v);
    if r>radius+0.049{return under;}
    let d=v/max(0.002,r);
    let theta=atan2(v.y,v.x);
    let phi=theta-a;
    let n=r/radius;
    let drive=teeth*phi;
    let tooth=clamp(cos(drive)*2.71,-1.,1.);
    let edge=radius+0.0148*tooth-r;
    let hollow=r-0.777*radius;
    let spoke=cos(8.*phi);
    let shaft=(spoke-0.446)*0.071;
    let core=0.576*radius-r;
    let blade=max(max(core,shaft),hollow);
    let d0=min(edge,blade);
    let bevel=pin(d0,0.0045);
    let radial=cos(drive);
    let tangent=vec2f(-d.y,d.x);
    let gradient=d-tangent*sin(drive)*1.7*(1.-smoothstep(0.3,0.59,abs(radial)));
    let direction=normalize(mix(-d,gradient,smoothstep(0.81,0.964,n))+vec2f(0.001,0.001));
    let hour=TAU*fract(s.wheel.z/8.);
    let alloy=bronze(p,direction,0.34*sin(hour),kind);
    let key=cos(5.*phi+0.241*kind);
    let dotRing=pin((n-0.877)*radius,0.0031);
    let hoop=pin((n-0.535)*radius,0.0039)+0.38*pin((n-0.458)*radius,0.0037);
    let fleck=pin(r-0.854*radius,0.011)*smoothstep(0.67,0.98,-radial);
    let pearl=vec3f(1.12,0.814,0.26);
    let cold=mix(vec3f(0.051,0.42,0.571),vec3f(0.79,0.031,0.243),0.52+0.41*key);
    let line=pearl*(0.31*dotRing+0.36*hoop+0.091*spoke*spoke);
    let brooch=alloy*(0.44+0.64*bevel)+line+cold*fleck;
    let shade=(1.-0.631*pin(d0,0.021))*under;
    let wheel=mix(shade,brooch,smoothstep(-aa,aa,d0));
    let rotateLine=pin(sin(8.*phi+0.017),0.096)*smoothstep(0.17,0.72,n)*(1.-smoothstep(0.839,0.876,n));
    let keyhole=pin(length(vec2f((n-0.683)*11.,sin(4.*phi)*5.1))-0.386,0.163);
    return wheel*(1.-0.683*smoothstep(0.217,0.543,1.-n))
        +rotateLine*pearl*0.284+keyhole*vec3f(0.133,0.711,0.83);
}
// A sphere is projected about its own centre, above the gear plane.
// It stays round even when its moving seat goes almost edge-on.
fn planet(base:vec3f,xy:vec2f,dial:vec4f,seat:vec2f,spin:f32,kind:f32,bass:f32)->vec3f{
    let sun=select(0.,1.,kind<0.5);
    let radius=0.071+(0.123+0.017*s.tone.x+0.016*bass)*sun;
    let depth=1.+dial.y*seat.y;
    let size=radius*dial.w/depth;
    let orb=dialProject(seat,dial);
    let axis=turn(vec2f(0.,1.),dial.z);
    let centre=orb+axis*(0.72*size*dial.y/0.181);
    let p=(xy-centre)/size;
    let r=length(p);
    if r>1.71{return base;}
    let a=atan2(p.y,p.x);
    let chord=satur(0.037+0.157*kind+0.016*sin(2.*a+spin));
    let note=height(127.*chord,0);
    let atmosphere=mix(vec3f(0.046,0.39,0.689),vec3f(1.543,0.421,0.074),sun);
    let flare=0.51+0.29*sin(18.*a+2.71*r+0.91*s.orbit.x)+0.127*sin(53.*a-0.391*s.orbit.x);
    let halo=0.71*pin(r-1.02,0.05)+0.317*pin(r-1.071,0.127);
    let fog=atmosphere*halo*(0.27+note+sun*flare)*(1.-smoothstep(1.17,1.68,r));
    let shadow=base*(1.-0.69*pin(length((xy-orb)/size),1.061));
    let aa=fieldPixel()/size;
    let body=enamelSphere(p,spin,sun,kind,note);
    let plate=mix(shadow,base,smoothstep(1.24,1.65,r));
    return mix(body,plate,smoothstep(1.-aa,1.+aa,r))+fog;
}
fn dialTrim(under:vec3f,p:vec2f,r:f32,phi:f32,note:f32,aa:f32)->vec3f{
    let c=cos(64.*phi);
    let edge=r-0.7+0.0148*clamp(2.71*c,-1.,1.);
    let outside=0.951-r;
    if min(edge,outside)< -0.03{return under;}
    let radial=p/max(0.01,r);
    let bezel=0.035-abs(r-0.748);
    let body=0.129-abs(r-0.825);
    let groove=pin(r-0.787,0.0043)+0.81*pin(r-0.808,0.0021);
    let teal=vec3f(0.024,0.616,0.651);
    let edgeD=min(edge,outside);
    let dial=bronze(p,radial,0.374,2.05);
    let rim=pin(edgeD,0.0044);
    let join=pin(bezel,0.0041)+0.74*pin(body,0.0051);
    let edgeLight=dial*(0.51+0.97*rim+0.68*join);
    let tick=pin(cos(48.*phi),0.211)*smoothstep(0.863,0.911,r);
    let mark=smoothstep(0.77,0.97,cos(24.*phi));
    let seal=pin(r-0.869,0.036)*mark;
    let glow=pin(r-0.884,0.053);
    let spots=pin(r-0.854,0.0073)*smoothstep(0.77,0.979,-cos(24.*phi));
    let gold=vec3f(1.47,0.697,0.264);
    let enamel=vec3f(0.008,0.02,0.074)+glow*(0.51*tick+0.29*mark)*gold;
    let ring=mix(edgeLight,enamel,smoothstep(0.801,0.826,r)*(1.-smoothstep(0.91,0.924,r)));
    let flowers=0.867+0.032*cos(24.*phi);
    let garland=pin(r-flowers,0.0027)+0.75*pin(r+flowers-1.728,0.0027);
    let emerald=pin(r-0.855,0.017)*sq(satur(cos(12.*phi)));
    let blaze=pin(r-0.84,0.0043)*sq(satur(-cos(12.*phi)));
    let etch=pin(r-0.769,0.0091)*sq(0.5+0.5*cos(132.*phi));
    let ornate=gold*(0.38*garland+0.41*blaze+0.29*etch);
    let colour=ring+ornate+teal*(0.456*groove+(0.281+1.77*note)*(seal+spots+emerald));
    return mix(under,colour,smoothstep(-aa,aa,edgeD));
}

fn armillarySpace(p:vec2f,t:f32,note:f32)->vec3f {
    let r=length(p);
    let a=atan2(p.y,p.x);
    let whirl=turn(p,0.731*r-0.106*t);
    let ring=TAU*fract(s.wheel.z/12.);
    let k=noise3(vec3f(whirl*2.37,t*0.081));
    let w=whirl+0.139*vec2f(cos(a*3.+k*5.13),sin(4.*r+k*7.23));
    let cloud=weaveCloud(w*4.13+vec2f(-1.41*t*0.11,0.));
    let blue=vec3f(0.061,0.229,0.571);
    let scarlet=vec3f(0.413,0.011,0.114);
    let stars=dust(p*16.1,t)+0.327*dust(whirl*28.9,t);
    let ink=mix(blue,scarlet,0.52+0.41*cos(3.*a+ring+0.92*r));
    let veil=ink*sq(cloud)*(0.571+0.76*note);
    let rays=pin(cos(17.*a+5.71*r+0.42*t+1.72*k),0.164);
    return vec3f(0.003,0.003,0.023)+veil+ink*0.162*rays*sq(cloud)+vec3f(0.86,0.491,0.153)*stars;
}
// Turned case seen from the lower side of the instrument. In the space
// of the inclined plane, trace the row from its front to its far edge.
fn dialCase(base:vec3f,p:vec2f,dial:vec4f,r:f32,aa:f32)->vec3f{
    let h=0.171*dial.y/(0.181*dial.x);
    if r<0.933 || r>1.43 || p.y>0.1 {return base;}
    let x=p.x;
    let y=sqrt(max(0.,0.952*0.952-x*x));
    let d=p.y+y;
    let edge=min(0.951-abs(x),min(h+d,-d+0.021));
    let theta=atan2(-y,x);
    let depth=clamp(-d/max(0.011,h),0.,1.);
    let spec=cos(8.3*theta+0.43*s.orbit.x);
    let shade=0.481+0.381*spec;
    let metal=bronze(p,vec2f(x,y),0.44,2.3)*shade;
    let ridge=pin(depth-0.15,0.061)+0.511*pin(depth-0.823,0.049);
    let row=pin(depth-0.42,0.147);
    let grooves=0.33+0.66*sq(cos(36.*theta));
    let ruby=vec3f(0.021,0.614,0.643);
    let brass=vec3f(1.24,0.53,0.137);
    let hardware=metal*(0.69-0.27*depth)+brass*ridge*(0.14+0.61*shade);
    let glow=ruby*row*grooves*(0.169+0.36*shade);
    return mix(base,hardware+glow,smoothstep(-aa,aa,edge));
}
// One slow arm sweeps behind the dial and returns across the near side.
struct Transit { depth:f32, rgb:vec3f }
fn armillaryBand(xy:vec2f,turns:f32,u:f32)->Transit{
    let period=TAU*fract(turns/8.);
    let time=TAU*fract(s.wheel.x/48.);
    let y=0.321+0.227*sin(period+u*1.64);
    let angle=0.731*sin(period)+u;
    let op=turn(xy,-angle);
    let span=1.34+0.081*cos(time+u);
    let q=op/vec2f(1.,y);
    let r=length(q);
    let a=atan2(q.y,q.x);
    let width=y/max(0.071,length(vec2f(y*cos(a),sin(a))));
    let d=(r-span)*width;
    let dotRing=sin(29.*a+5.*time);
    let gap=pin(d,0.0037)+0.37*pin(d-0.014,0.0021);
    let markers=pin(d,0.014)*sq(satur(dotRing));
    let pearl=0.431+0.43*cos(3.*a+time);
    let bronze=mix(vec3f(0.071,0.617,0.973),vec3f(1.486,0.652,0.193),pearl);
    let haze=0.103*pin(d,0.017);
    let side=smoothstep(-0.38,0.38,-q.y);
    let glow=bronze*(0.73*gap+0.61*markers+haze)*(0.41+0.68*pearl);
    return Transit(side,glow*(0.37+0.64*side));
}
@fragment fn orrery(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,13u);
    if q.gain<=0.{return vec4f(0.);}
    let t=s.orbit.x;
    let dial=astrolabe();
    let p=dialInverse(q.p,dial);
    let r=length(p);
    let a=atan2(p.y,p.x);
    let note=height(127.*satur(0.5+0.5*cos(3.*a+0.21*t)),0);
    let aa=fieldPixel()*0.821;
    let arm=armillaryBand(q.p,s.wheel.z,0.27);
    let crossing=armillaryBand(q.p,s.wheel.z,2.27);
    let starfield=armillarySpace(q.p,t,q.band);
    let sky=starfield+arm.rgb*(1.-arm.depth)+crossing.rgb*(1.-crossing.depth);
    var rgb=dialCase(sky,p,dial,r,aa);
    if r<1.14{
        let time=toothTime();
        let phase=TAU*fract(time/32.);
        let hubs=TAU*fract(time/96.);
        let shaft=a-hubs;
        let slot=floor(shaft*6./TAU+0.5);
        let theta=slot*(TAU/6.)+hubs;
        let centre=0.525*vec2f(cos(theta),sin(theta));
        let web=0.5+0.5*cos(24.*shaft+0.53*sin(16.63*r));
        let shell=pin(r-0.535,0.193)*sq(web);
        let under=vec3f(0.004,0.007,0.033)+vec3f(0.117,0.059,0.061)*shell;
        let tracer=pin(r-0.354,0.0031)+pin(r-0.524,0.0034)+pin(r-0.694,0.0044);
        let plate=under+tracer*vec3f(0.111,0.288,0.347);
        rgb=mix(rgb,plate,1.-smoothstep(0.69,0.735,r));
        rgb=cog(rgb,p,vec2f(0.),phase,0.35,32.,0.,aa);
        let kind=1.+slot-6.*floor(slot/6.);
        rgb=cog(rgb,p,centre,-phase-PI/16.,0.175,16.,kind,aa);
        rgb=dialTrim(rgb,p,r,a,note,aa);
        let lift=turn(vec2f(0.,0.051*dial.y*dial.w/0.181),dial.z);
        let bearing=dialInverse(q.p-lift,dial);
        let planetA=atan2(bearing.y,bearing.x);
        let orbit=floor((planetA-hubs)*6./TAU+0.5);
        let azimuth=orbit*(TAU/6.)+hubs;
        let moon=0.525*vec2f(cos(azimuth),sin(azimuth));
        let glass=1.+orbit-6.*floor(orbit/6.);
        rgb=planet(rgb,q.p,dial,moon,-phase,glass,0.);
        rgb=planet(rgb,q.p,dial,vec2f(0.),phase,0.,s.chapter.w);
    }
    rgb+=arm.rgb*arm.depth+crossing.rgb*crossing.depth;
    return expose(q,rgb);
}
