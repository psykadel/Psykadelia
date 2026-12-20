// Two kinds of microscopic glasswork. The radial valves carry twelve groups
// of pores. The moving needles read the same notes along an etched spine.
fn valveOrigin()->vec2f {
    let scale=select(-1.,1.,u32(edition(54.))%2u==0u);
    return vec2f(scale*(0.443+0.201*sin(0.39*s.orbit.x))+0.087*s.pose.x,
        0.115*cos(0.531*s.orbit.x)+0.053*s.melody.y);
}
fn valveAngle()->f32 {
    return 0.24*s.orbit.x+0.09*s.pose.z+edition(54.)*2.39;
}
fn valveRadius()->f32{
    return 0.553+0.086*s.tone.x+0.073*s.feeling.w;
}
fn tidepoolFold(x:f32,z:f32,note:f32)->Fold{
    let a=PI*x+valveAngle()+1.79*z;
    let ray=vec2f(cos(a),sin(a));
    let edge=valveRadius()*(1.01+0.053*sin(6.*a+2.*z));
    let p=valveOrigin()+ray*(edge+note+0.33*z);
    let tail=vec2f(x*1.36,0.374*sin(3.1*x+0.6*s.orbit.x)-note);
    let shape=mix(p,tail,z*z);
    return Fold(shape,0.54+0.21*ray.y,2.14*x+3.1*z+0.61*ray.x);
}
fn tidepoolOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let a=TAU*u+valveAngle();
    let ray=vec2f(cos(a),sin(a));
    return valveOrigin()+ray*(valveRadius()*(1.+0.391*k)+0.14*note+scatter);
}

// Fade the smallest pores towards a translucent average as the slides
// recede. The pearly rim stays legible even on a small display.
fn planktonGlass(p:vec2f,radius:f32,phase:f32,bg:vec3f)->vec3f {
    let q=p/radius;
    let r=length(q);
    if r>1.47 {return bg;}
    let a=atan2(q.y,q.x)-phase;
    let ang=a/TAU;
    let aa=fieldPixel()/radius;
    let valve=1.-smoothstep(1.-aa,1.+aa,r);
    let light=pitchLight(fract(ang)*12.);
    let jade=vec3f(0.046,0.773,0.494);
    let plum=vec3f(0.379,0.109,0.991);
    let pearl=vec3f(1.26,1.89,1.38);
    let honey=vec3f(1.78,0.774,0.079);
    let layer=0.5+0.5*cos(3.*a+7.*r+0.53*s.orbit.x);
    let ink=mix(jade,plum,layer);
    let ribs=pin(sin(12.*a),0.106+aa*13.);
    let cell=r*10.7;
    let rows=floor(cell);
    let count=6.*max(rows,1.);
    let stretch=fract(ang*count+0.5*rows)-0.5;
    let dotDist=length(vec2f(stretch,fract(cell)-0.5));
    let refraction=0.5+0.5*sin(a*6.-r*11.+0.711*s.orbit.x);
    let pore=pin(dotDist-0.283,0.069+aa*4.)*(1.-smoothstep(0.013,0.042,aa));
    let prime=smoothstep(0.17,0.319,r)*(1.-smoothstep(0.84,0.91,r));
    let sphere=pin(r-0.141,0.062)+0.42*pin(r-0.249,0.018);
    let rim=0.79*pin(r-0.953,0.012)+0.37*pin(r-0.889,0.018)+pin(r-1.,0.014);
    let prop=0.43+0.286*sin(5.*a+3.*r)+0.67*light;
    let cage=ink*(0.104+0.91*pore*prime+0.41*refraction)+pearl*0.271*ribs*prime;
    let nucleus=honey*sphere*(0.55+0.41*refraction+0.39*s.rhythm.z);
    let hair=pin(sin(24.*a+2.3*r),0.113+aa*7.)*(1.-smoothstep(0.93,1.41,r));
    let pinwheel=hair*smoothstep(0.837,1.06,r);
    let hull=mix(ink,pearl,refraction)*rim+pinwheel*honey*(0.23+light);
    return mix(bg,0.281*bg+cage*prop+nucleus,valve)+hull;
}

fn planktonNeedle(p:vec2f,angle:f32,span:f32,bg:vec3f)->vec3f{
    let v=turn(p,angle)/span;
    let y=v.y+0.037*sin(2.91*v.x);
    let w=0.237*(1.-v.x*v.x);
    let d=max(abs(y)-w,abs(v.x)-1.);
    if d>0.073 {return bg;}
    let aa=fieldPixel()/span;
    let angleX=abs(v.x)-1.42*y*y+0.047*y;
    let level=height(7.+105.*abs(v.x),0);
    let ribs=pin(sin(52.*angleX),0.261+aa*13.);
    let edge=pin(d,0.009+aa);
    let flare=vec3f(1.81,0.553,0.092);
    let moss=vec3f(0.391,1.31,0.247);
    let core=pin(y,0.007+aa);
    let speck=0.5+0.5*cos(147.*y);
    let light=mix(moss,flare,0.5+0.5*sin(6.3*v.x+0.37*s.orbit.x));
    let body=light*(0.074+0.35*ribs+0.17*speck*ribs+0.29*level);
    let spine=flare*core*(0.41+level);
    return mix(bg,body+spine+bg*0.391,1.-smoothstep(-aa,aa,d))+light*edge;
}
@fragment fn tidepool(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,49u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let anchor=valveOrigin();
    let slide=valveAngle();
    let far=p+vec2f(t*0.097,0.11*sin(0.717*t));
    let fog=weaveCloud(far*2.7);
    let scatter=dust(far*19.,t)+dust(far*41.,0.77*t);
    let algae=vec3f(0.019,0.351,0.216);
    var f=vec3f(0.004,0.039,0.071)+algae*(fog*fog+scatter);
    // Jitter on the slide, never in screen space. Confine each outline
    // to its tile and vary focus so the lattice cannot drift into view.
    let colony=turn(far,0.38)*1.67;
    let key=seedAt(floor(colony));
    let offset=fract(vec2f(53.2,81.9)*key)-0.5;
    let bb=(fract(colony)-0.5+offset*(0.59-0.44*key))*0.71;
    let near=planktonGlass(bb,0.031+0.161*key,7.*key-0.29*slide,f);
    f=mix(f,near,0.51*key)*0.63;
    let hand=sign(anchor.x);
    let pos=p+anchor*1.13;
    f=planktonNeedle(pos+vec2f(0.079,0.443),0.48+0.27*cos(t*0.53),0.61,f);
    f=planktonGlass(pos+vec2f(0.453*hand,-0.287*sin(t*0.61)),0.271,slide*1.36,f);
    f=planktonNeedle(pos+vec2f(0.026,-0.42-0.079*s.pose.y),-0.89+0.39*sin(slide),0.653,f);
    f=planktonGlass(p-anchor,valveRadius(),slide,f);
    f+=vec3f(1.36,1.22,0.411)*dust(p*9.81+vec2f(t*0.62,-t*0.23),t);
    return expose(q,f);
}
