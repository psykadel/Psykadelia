// Look across the curved limb from above the weather. Vertical discharges
// blossom into slow, branching veils instead of strobing the entire sky.
fn thunderBank()->f32 {
    return 0.197*sin(s.orbit.x*0.189+edition(89.)*1.73)+0.053*s.poise.x;
}
fn thunderLimb(x:f32)->f32 {
    return -0.131-0.133*x*x+0.107*sin(0.271*s.orbit.x+edition(89.));
}
fn thunderFront(x:f32,z:f32,note:f32)->vec2f {
    let t=s.orbit.x;
    let tow=0.211*z*sin(4.13*x+0.43*t);
    let run=x*(1.537+0.261*z)+tow;
    let height=thunderLimb(run)-0.131-0.391*z;
    let wind=0.081*sin(5.41*x-0.619*t+4.71*z)+0.051*cos(13.*x+0.21*t);
    let updraft=0.31*z*sin(3.31*x+0.57*t+0.99*z);
    return turn(vec2f(run,height+wind+updraft+note*1.29),thunderBank());
}
fn thunderheadFold(x:f32,z:f32,note:f32)->Fold {
    return Fold(thunderFront(x,z,note),0.83+0.147*cos(7.*x-3.*z),4.1*x+z);
}
fn thunderheadOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    return thunderFront(u*2.-1.,0.191+0.217*k,0.137*note+scatter);
}

fn thunderVeil(p:vec2f,t:f32)->vec3f {
    if p.y < -0.173 || p.y>1.69 {return vec3f(0.);}
    let drift=0.233*sin(0.151*t)+0.73*edition(89.)+0.057*s.poise.w;
    let span=1.39+0.177*sin(t*0.193+edition(89.));
    let u=(p.x-0.107*p.y*sin(0.573*t))*span+drift;
    let i=floor(u);
    let seed=seedAt(vec2f(i,3.07));
    let x=fract(u)-0.5;
    let y=(p.y+0.069)/(0.831+0.34*seed+0.147*s.poise.y);
    let height=pin(y-0.57,0.331);
    let knot=0.51+0.097*cos(1.31*t+i*9.17);
    let d=y-knot;
    let splitAt=0.571+0.23*seed;
    let crown=pin(y-splitAt,0.131);
    let width=0.121+0.771*abs(d)+0.037*sin(4.33*y+t*0.319+i)+0.13*crown;
    let shear=noise2(vec2f(5.79*y+11.79*i,0.187*t));
    let noise=noise2(vec2f(41.3*y+11.79*i,0.149*t+0.571*seed));
    let flame=noise2(vec2f(15.9*x+7.671*i,11.37*y-0.331*t));
    let curl=0.161*abs(d)*sin(11.*y+6.71*seed+0.371*t);
    let walk=0.113*(shear-0.5)+0.021*(noise-0.5)+curl;
    let v=(x+walk+0.131*(flame-0.5)*d)/max(width,0.073);
    let filigree=v*15.1+0.77*sin(13.1*y+t*0.651+i)+1.31*noise;
    let wire=pin(sin(filigree),0.363);
    let split=pin(cos(1.671*filigree+3.171*flame+13.37*d),0.179);
    let current=0.297+0.547*sq(0.5+0.5*cos(5.19*v+0.371*t));
    let band=0.11+0.79*seedAt(vec2f(i,11.17));
    let old=sampleHistory(band,abs(y)*33.);
    let chord=pitchLight(floor(11.97*band));
    let flare=front(2u,vec4f(0.67*abs(y)),0.29,0.497,clamp(p.x,-0.91,0.91));
    let light=0.237+0.97*old+0.39*chord+0.87*flare+0.091*s.lead.y;
    let crest=smoothstep(-0.01,0.21,y)*(1.-smoothstep(0.81,1.117,y));
    let envelope=pin(v,0.623)*(1.-smoothstep(0.339,0.491,abs(x)))*crest;
    let white=pin(d,0.071)*pin(v,0.419)*(0.391+1.141*flame);
    let ray=0.231+2.417*wire+1.19*split+1.97*pin(v,0.231);
    let charge=0.163+0.831*sq(0.5+0.5*sin(t*0.937+i*1.57+seed*2.91));
    let pink=vec3f(1.317,0.271,0.611);
    let blue=vec3f(0.117,1.371,1.671);
    let dye=mix(blue,pink,smoothstep(0.073,0.423,y));
    let sparks=vec3f(1.73,0.617,0.381)*white*(0.531+current*wire*1.43);
    // A spoked, translucent cap catches a delayed echo of the strike.
    let cap=length(vec2f((x+walk*0.31)*1.713,(y-0.818+sq(x)*0.57)*6.37));
    let bell=pin(cap-0.473,0.079)+0.31*pin(cap-0.371,0.051);
    let above=front(0u,vec4f(0.29+abs(x)*0.79),0.21,0.53,0.);
    let cloud=pin(y-0.779+sq(x)*0.67,0.057)*pin(x,0.27);
    let lamp=(0.31*bell+cloud*0.79)*(0.34+0.811*flame)*(1.-smoothstep(0.31,0.471,abs(x)));
    let airglow=lamp*(0.791*blue+pink*0.51)*(0.43+above+0.37*chord);
    return ((dye*ray*height*current+sparks)*envelope*light+airglow)*charge;
}

// Three banks cross the foreground at different speeds. The broad
// silhouette is independent of the finer folds catching light from above.
fn thunderCloud(p:vec2f,depth:f32,t:f32,below:vec3f)->vec3f{
    let y=p.y+0.267+depth*0.417;
    if y>0.821 {return below;}
    let lane=p.x+(0.031+0.063*depth)*t+3.131*depth;
    let seed=noise2(vec2f(lane*1.37,depth));
    let x=fract(lane)-0.5;
    let broad=0.23+0.161*cos(3.11*lane+2.13*depth);
    let peak=pin(x,0.249)*(0.13+0.29*seed)+0.19*broad;
    let pitch=vec2f(lane*1.79,p.y*3.331+depth*5.071);
    let drift=vec3f(pitch,t*0.037);
    let base=noise3(drift);
    let lump=noise3(2.59*drift+vec3f(7.1,11.3,1.3));
    let fold=noise3(6.37*drift+base*0.91);
    let grit=noise2(pitch*16.31+0.671*fold);
    let density=0.57*base+0.27*lump+0.131*fold+0.067*grit;
    let surfaceD=y-0.69*(density-0.49)-peak;
    // The flecks are pigment. Keeping them out of the slope avoids
    // changing the light direction when they cross a pixel.
    let relief=0.537*base+0.179*lump+0.039*fold+0.23*peak;
    let slope=vec2f(-dpdx(relief),dpdy(relief))/max(0.0001,fieldPixel());
    let normal=normalize(vec3f(slope,1.931));
    let lit=satur(dot(normal,vec3f(-0.517,0.71,0.47)));
    let silver=pin(surfaceD,0.047)*sq(lit+0.217);
    let rim=pin(surfaceD,0.021)*(0.237+0.641*fold);
    let shade=0.113+sq(lit)*0.681+0.13*grit;
    let warm=vec3f(1.37,0.319,0.171);
    let twilight=vec3f(0.237,0.131,0.417);
    let storm=vec3f(0.019,0.019,0.067);
    let frost=vec3f(0.237,0.771,1.89);
    let hue=mix(twilight,warm,(0.371+0.479*base)*(1.-0.61*depth));
    let cloud=storm+hue*shade*sq(density+0.173);
    let charge=radialWake(p.x+0.283*sin(t*0.271+depth));
    let spark=pin(surfaceD+0.119,0.103)*sq(0.31+fold)*sq(peak*3.87);
    let core=pin(x+0.19*lump-0.09,0.19)*pin(surfaceD+0.137,0.103);
    let glow=mix(warm,frost,0.67+0.291*sin(11.71*lane+t*0.187));
    let bolt=glow*(0.461*core+spark*0.57)*(0.131+1.19*charge+0.179*s.kit.y);
    let edge=mix(warm,frost,smoothstep(0.09,0.781,depth));
    let coverage=1.-smoothstep(-0.057,0.037,surfaceD);
    let ambient=0.391+0.37*noise2(pitch*9.13);
    let litCloud=mix(below,cloud+bolt,coverage);
    let bank=litCloud+edge*(silver+0.417*rim)*ambient*(1.-0.39*depth);
    return mix(bank,below,smoothstep(0.591,0.797,y));
}

@fragment fn thunderhead(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,84u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let world=turn(q.p,-thunderBank());
    let height=world.y-thunderLimb(world.x);
    let p=vec2f(world.x,height-0.191);
    let lift=0.193+0.081*s.poise.z;
    let navy=vec3f(0.011,0.007,0.043);
    let blue=vec3f(0.071,0.171,1.07);
    let solar=vec3f(1.77,0.273,0.053);
    let green=vec3f(0.027,0.891,0.673);
    let whorl=weaveCloud(p*vec2f(1.71,5.171)+0.037*t);
    let far=pin(p.y-0.051,0.141)*sq(whorl+0.41);
    let sunrise=p.x-1.219*cos(t*0.193+1.79*edition(89.));
    let spark=pin(p.y-0.113,0.031)*pin(sunrise,0.571);
    let core=pin(length(vec2f(sunrise,p.y-0.113)),0.039);
    let band=pin(p.y-lift+0.071*whorl,0.017);
    var c=navy+blue*pin(p.y,0.271)*(0.17+0.37*whorl);
    c+=solar*(far*0.439+spark)+green*band*sq(whorl);
    c+=vec3f(1.711,0.831,0.241)*(1.87*core+0.471*spark);
    c+=vec3f(0.41,0.513,1.13)*dust(world*23.+0.031*t,t);
    // High, wind-swept arcs of airglow sit well behind the filaments.
    let h=p.y-0.671-0.171*cos(2.71*p.x+0.237*t)-0.137*whorl;
    let arc=pin(h,0.119)+0.17*pin(h+0.091,0.017);
    let rays=noise2(vec2f(16.1*world.x+3.91*h,0.119*t));
    c+=mix(blue,green,whorl)*arc*sq(rays)*(0.073+0.173*s.chord.w);
    c+=thunderVeil(p,t);
    c=thunderCloud(p,0.,t,c);
    c=thunderCloud(p,0.51,t,c);
    c=thunderCloud(p,1.,t,c);
    // A bank of unlit air between the distant rim and the storm.
    // Keep a dark band behind the shifting spectrum.
    let cleft=pin(height+0.047,0.219);
    c*=1.-0.69*cleft;
    return expose(q,c/(1.+0.273*c));
}
