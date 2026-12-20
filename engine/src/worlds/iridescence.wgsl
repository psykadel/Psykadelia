// Interference in a flowing film. The lead draws a broad ribbon across
// the equator. The same peaks, inverted, skim the inside of each bubble.
fn filmCenter()->vec2f{
    let phase=0.357*s.orbit.x+2.391*edition(98.);
    return vec2f(0.297*sin(phase)+0.093*s.poise.x,0.177*cos(1.137*phase)+0.091*s.poise.y);
}
fn filmRadius()->f32{
    let breath=cos(0.371*s.orbit.x+1.31*edition(98.));
    return 0.739+0.051*breath+0.117*s.poise.z+0.067*s.rhythm.x;
}
fn filmAxis()->f32{
    return 0.317*sin(0.21*s.orbit.x+edition(98.))+0.093*s.poise.w;
}
fn filmLine(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let crest=0.113*sin(7.*x+0.571*t-2.73*z);
    let y=-0.33+0.431*x*x+crest-0.071*cos(0.493*t-2.831*x);
    let dip=0.217*sqrt(max(0.,1.-x*x));
    let span=1.41+0.117*cos(0.271*t);
    return filmCenter()+filmRadius()*turn(vec2f(span*x,y+0.931*note-dip*z),filmAxis());
}
fn iridescenceFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(filmLine(x,z,note),0.911-0.301*z+0.061*x,2.21*x+3.17*z);
}
fn iridescenceOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return filmLine(2.*u-1.,k,0.27*note+scatter);
}

fn filmSkin(p:vec2f,t:f32,px:f32,depth:f32,bg:vec3f)->vec3f{
    let radial=length(p);
    if radial>1.16 {return bg;}
    let a=atan2(p.y,p.x);
    let r=radial+radial*((0.017+0.039*s.rhythm.y)*sin(3.*a+t*1.31)
                +0.011*cos(5.*a-1.471*t)+0.013*s.lead.y*cos(7.*a+0.513*t));
    let inside=1.-smoothstep(1.-px,1.+px,r);
    let n=vec3f(p,sqrt(satur(1.-sq(r))));
    let rim=sq(1.-n.z);
    let wave=radialWake(radial);
    let pitch=satur(abs(p.x*0.717));
    let echo=sampleHistory(pitch,3.1*depth);
    let reflection=pin(p.y-0.439+0.41*p.x*p.x+0.641*echo,0.019+0.57*px);
    let drift=vec2f(0.19*sin(t*0.49),0.171*t);
    let seed=noise2(n.xy*4.173+drift);
    // Small reflections cannot resolve the many twists that fit across
    // the lead bubble. Filter before converting thickness into colour.
    let detail=1.-smoothstep(0.003,0.019,px);
    let curve=mix((1.-r),n.z,detail);
    let angle=0.17*seed+0.21*sin(curve*4.31+0.319*t);
    let curl=turn(p,angle*(1.+2.21*detail));
    let flow=curl*(2.19+2.12*detail)-1.39*drift;
    var oil=noise2(flow);
    if depth==0. {oil=weaveCloud(flow);}
    // Thin at the top, thick at the bottom. Water swirls across the
    // outer bands, leaving a still, much clearer, patch near the pole.
    let fall=satur(0.481-0.41*p.y+0.187*(oil-0.5));
    let layer=13.7+17.31*fall*fall+6.317*oil+2.139*seed+1.27*wave;
    let optical=layer*sqrt(0.437+0.563*n.z*n.z)+0.671*r*cos(t*0.39+a*2.);
    let spectral=0.49-(0.317+0.173*detail)*cos(optical*vec3f(0.847,1.077,1.31));
    let bright=vec3f(1.83,1.97,2.37);
    let blue=vec3f(0.139,0.417,1.371);
    let glaze=spectral*spectral+0.061*blue;
    let edge=pin(r-0.989,0.007+px);
    let rainbow=pin(r-0.917,0.057+px);
    let arc=pin(r-0.831+0.107*oil,0.012+px);
    let sky=turn(p,-0.181+0.151*sin(t*0.31));
    let glint=pin(length((sky-vec2f(-0.61,0.237))*vec2f(1.,0.43)),0.063);
    let softbox=pin(length(sky-vec2f(-0.281,0.249))-0.471,0.037);
    let hook=softbox*smoothstep(0.13,0.56,sky.y)*(1.-smoothstep(-0.45,0.191,sky.x));
    let caustic=pin(0.61*sky.x-0.49*sky.y-0.597,0.047)*arc;
    let back=blue*(glint+0.17*hook)+glaze*sq(glint)*1.79;
    let flare=bright*(0.69*hook+2.31*sq(glint)+0.73*caustic+0.113*edge);
    let glow=0.057+0.197*fall+0.57*rim+0.71*rainbow+0.57*arc;
    let echoLight=reflection*(0.317+1.31*echo)*(0.23+glaze+0.39*blue);
    let film=glaze*(glow+0.191*wave+0.187*echo)+back+flare+echoLight;
    let gleam=glaze*(1.39*edge+0.131*pin(r-1.,0.061))+bright*0.17*edge;
    return mix(bg,bg*(0.51-0.413*rim)+film,inside)+gleam;
}

fn filmDrift(uv:vec2f,t:f32,drift:f32,bg:vec3f)->vec3f {
    let axis=vec2f(uv.x,uv.y+0.081*t);
    let id=floor(axis.x);
    let raw=axis-vec2f(0.,0.17*t+seedAt(vec2f(id,13.))*5.79);
    let k=floor(raw);
    let rand=seedAt(k+vec2f(drift,0.));
    let q=fract(raw)-0.5;
    let size=0.071+0.299*sq(rand);
    let space=0.421-size;
    let p=q+space*vec2f(cos(43.*rand+0.63*t),sin(13.79*rand+0.51*t));
    let age=floor(23.739*rand);
    let note=pitchLight(age);
    let rad=size*(0.843+0.131*note);
    let l=1.-smoothstep(0.41,0.499,max(abs(q.x),abs(q.y)));
    if dot(p,p)>1.35*rad*rad { return bg; }
    let film=filmSkin(p/rad,0.713*t+47.*rand,fieldPixel()*drift/rad,drift,bg);
    return mix(bg,film,l*(0.31+0.413*rand+0.213*note));
}

@fragment fn iridescence(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,93u);
    if q.gain<=0. {return vec4f(0.);}
    let center=filmCenter();
    let t=s.orbit.x;
    let p=q.p;
    let v=turn((p-center)/filmRadius(),-filmAxis());
    let dark=vec3f(0.041,0.053,0.133);
    let blur=weaveCloud(p*1.731+vec2f(0.15,-0.21)*t);
    var c=dark*(0.073+0.641*blur*blur*blur);
    c+=vec3f(0.031,0.173,0.317)*pin(p.y+0.493,0.69)*sq(blur);
    // Ease the transmitted image back to the outside field at the rim.
    let lens=p-center;
    let magnified=p-0.29*lens*sq(satur(1.-dot(v,v)));
    c=filmDrift(2.93*turn(magnified,0.143)+11.031,t,2.93,c);
    c=filmDrift(1.17*turn(magnified,-0.29)+1.37,t,1.17,c);
    c=filmSkin(v,0.713*t,fieldPixel()/filmRadius(),0.,c);
    return expose(q,c/(1.+0.31*c));
}
