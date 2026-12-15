// Diviner • a scrying glass held between a pair of filigree palms.
// The open fifth finger on each side moves independently with its channel.
// Voice elevation suspends the globe higher. A bass ripple lifts the wrists.
struct Crystal { center:vec2f, tilt:f32, size:f32, wave:f32, swell:f32 }
fn crystalDance()->Crystal{
    let t=s.orbit.x;
    let swing=TAU*fract(s.wheel.z/4.);
    let lift=0.171+0.129*s.poise.y+0.047*cos(swing);
    let p=vec2f(0.067*sin(0.317*t)+0.039*s.poise.w,lift);
    let tilt=0.086*sin(0.327*t)+0.036*s.pose.x;
    let size=0.497+0.047*s.chapter.w+0.053*s.poise.z;
    let wave=0.061*sin(swing-1.27)+0.051*s.pose.y;
    let swell=0.031*s.pose.z+0.033*sin(0.518*t);
    return Crystal(p,tilt,size,wave,swell);
}
fn divinerFold(x:f32,z:f32,note:f32)->Fold{
    let h=crystalDance();
    let t=s.orbit.x;
    let phi=PI*x+0.307*t;
    let ripple=cos(4.*phi+0.487*t+6.131*z);
    let fluted=0.075*ripple+0.038*cos(11.*phi+0.41*t+2.1*z);
    let radius=(h.size+fluted+0.419*note)*(1.-0.823*z);
    let wind=phi-1.347*z+0.19*ripple*z;
    let p=h.center+radius*vec2f(cos(wind),sin(wind));
    return Fold(turn(p,h.tilt),0.821+0.161*ripple,phi+4.153*z+ripple);
}
fn divinerOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let h=crystalDance();
    let theta=TAU*u;
    let r=h.size+0.091*k+0.067*note;
    let knot=vec2f(cos(theta),sin(theta))*r*vec2f(1.,0.351+k*0.411);
    let axis=turn(knot,0.417*s.orbit.x+TAU*k+scatter);
    return turn(h.center+axis,h.tilt);
}
struct Finger { d:f32, ring:f32, glow:f32, stone:f32 }
fn carpal(p:vec2f,base:vec2f,span:f32,w:f32,bend:f32,light:f32)->Finger{
    let mid=base+vec2f(0.027,span*0.417);
    let last=base+vec2f(0.006-bend*0.43,span*0.76);
    let tip=base+vec2f(-0.057-bend,span);
    let d0=taperedStroke(p,base,mid,w,0.847*w);
    let d1=taperedStroke(p,mid,last,0.851*w,0.759*w);
    let d2=taperedStroke(p,last,tip,0.791*w,0.637*w);
    let d=roundJoin(roundJoin(d0,d1,0.017),d2,0.013);
    let below=p-mid;
    let y=below.y+0.514*w+0.181*below.x+1.931*sq(below.x);
    let fillet=pin(abs(y)-0.013,0.0031)*(1.-smoothstep(-0.019,0.,d0));
    let wrap=pin(abs(y-span*0.29)-0.014,0.0026)*(1.-smoothstep(-0.019,0.,d1));
    let ring=0.84*fillet+0.31*wrap;
    let gem=pin(length(below+vec2f(0.011,0.537*w)),0.018);
    let shine=pin(length(p-tip),0.029)*light;
    return Finger(d,ring,shine,gem*light);
}
fn palmJewels(q:vec2f,t:f32)->vec3f{
    let p=q*vec2f(1.,0.937);
    let r=length(p);
    let theta=atan2(p.y,p.x);
    let oct=cos(8.*theta+0.37*t);
    let shape=0.169+0.027*oct+0.013*cos(16.*theta+0.51*t);
    let curl=0.39*sin(8.*theta+2.21*cos(21.*r));
    let petal=pin(r-shape,0.003)+0.63*pin(r-shape-0.014,0.004);
    let diamond=pin(abs(cos(theta*8.+curl+0.21*t))-3.93*abs(r-0.093)-0.37,0.076);
    let center=pin(r-0.084,0.004)+0.71*pin(r-0.069,0.004);
    let ruby=sq(pin(r,0.041));
    let border=1.-smoothstep(0.101,0.193,r);
    let stone=vec3f(0.017,1.367,1.713)*ruby*(1.247+0.81*s.kit.x);
    let lace=diamond*smoothstep(0.057,0.109,r)*border;
    let polish=vec3f(1.32,0.591,0.093)*(0.391*petal+0.719*center+0.46*lace);
    return stone+polish;
}
fn oracleHands(xy:vec2f,crystal:Crystal,bg:vec3f)->vec3f{
    let t=s.orbit.x;
    let side=sign(xy.x);
    let position=vec2f(abs(xy.x),xy.y);
    let anchor=vec2f(crystal.swell+0.019,crystal.wave+0.063*side*s.pose.x);
    let curl=0.059*cos(0.61*t+0.719*side)+0.071*side*s.pose.x;
    let pivot=vec2f(0.711,-0.657);
    let p=turn(position-anchor-pivot,curl)+pivot;
    if p.x>2.251 || p.y>0.762{return bg;}
    let palm=p-vec2f(0.789,-0.412);
    let body=oval(turn(palm,0.14),vec2f(0.283,0.337));
    let wrist=taperedStroke(p,vec2f(0.693,-0.627),vec2f(1.298,-4.948),0.163,0.719);
    let gap=0.083+0.041*s.poise.z;
    let pan=side*s.stereo.x;
    let spread=0.018*sin(0.967*t+side*1.21)+0.023*pan;
    let i=carpal(p,vec2f(0.601,-0.231),0.629,0.079,gap+spread,0.21+height(37.,0));
    let m=carpal(p,vec2f(0.763,-0.199),0.704,0.081,gap+spread,0.26+height(63.,0));
    let r=carpal(p,vec2f(0.931,-0.217),0.657,0.073,gap*0.429+spread,0.23+height(91.,0));
    let l=carpal(p,vec2f(1.053,-0.303),0.523,0.067,-0.078+0.057*pan+spread,0.27+height(109.,0));
    let fingers=min(min(i.d,m.d),min(r.d,l.d));
    let toward=vec2f(0.443,-0.393);
    let first=taperedStroke(p,vec2f(0.619,-0.54),toward,0.147,0.103);
    let last=taperedStroke(p,toward,vec2f(0.301,-0.184+0.041*s.poise.z),0.103,0.061);
    let thumb=roundJoin(first,last,0.049);
    let hand=roundJoin(roundJoin(body,wrist,0.093),thumb,0.063);
    let d=roundJoin(hand,fingers,0.059);
    let copper=vec3f(1.473,0.671,0.119);
    let blue=vec3f(0.031,0.333,1.171);
    let aqua=vec3f(0.017,1.531,1.331);
    let ink=vec3f(0.039,0.007,0.123);
    let fire=pin(length(position-crystal.center*vec2f(side,1.))-crystal.size,0.417);
    let outside=bg+blue*0.069*pin(d,0.041);
    if d>0.007{return outside;}
    let cut=0.617*pin(d,0.0041)+0.171*pin(d+0.019,0.00261);
    let inside=0.891*pin(d+0.043,0.031)+0.271*pin(d+0.117,0.083);
    let angle=atan2(palm.y,palm.x);
    let whorl=cos(41.*length(palm)+6.*angle+0.473*t);
    let curve=0.137*pin(whorl,0.211);
    let pattern=0.093*pin(sin(77.*p.x+1.31*cos(21.*p.y)+0.29*t),0.343);
    let reflect=0.28*fire+0.199*inside;
    let knots=sin(7.*angle+11.*length(palm)+1.77*sin(43.*length(palm)-0.31*t));
    let tendril=pin(abs(knots)-0.517,0.093)*smoothstep(0.181,0.297,length(palm));
    let onHand=1.-smoothstep(-0.31,-0.089,p.y);
    let wristEdge=sin(51.*p.x+4.21*cos(17.*p.y+0.39*t));
    let helix=pin(abs(wristEdge)-0.473,0.126)*(1.-smoothstep(-0.84,-0.793,p.y));
    let scroll=0.091*tendril*onHand+0.179*helix;
    let skin=ink*(0.36+inside)+blue*reflect*(0.16+curve+pattern)+aqua*pin(d+0.039,0.017)*0.071+copper*scroll;
    let gold=copper*cut*(0.61+1.39*fire);
    let rings=i.ring+m.ring+r.ring+l.ring;
    let tips=i.glow+m.glow+r.glow+l.glow;
    let jewels=i.stone+m.stone+r.stone+l.stone;
    let y=p.y+0.751+0.131*(p.x-0.691)+0.519*sq(p.x-0.691);
    let cuff=pin(y,0.013)+0.739*pin(abs(y)-0.049,0.006);
    let band=vec3f(0.211,1.391,1.391)*pin(y-0.023,0.007)*pin(cos(67.*p.x),0.331);
    let lace=0.77*copper*rings+0.51*aqua*jewels+copper*tips+0.71*copper*cuff+0.61*band;
    let brooch=palmJewels(palm,t);
    let etch=skin+gold+lace+brooch;
    return mix(outside,etch,1.-smoothstep(-0.006,0.004,d));
}
fn crystalGlobe(p:vec2f,h:Crystal,band:f32,bg:vec3f)->vec3f{
    let t=s.orbit.x;
    let v=(p-h.center)/h.size;
    let r=length(v);
    let rim=pin(r-1.,0.127);
    let gas=vec3f(0.063,0.137,0.521);
    if r>=1.02{return bg+0.21*rim*gas;}
    let z=sqrt(max(0.,1.-r*r));
    let a=atan2(v.y,v.x);
    let pos=turn(v*(1.+0.41*z),-0.199*t+2.03*z);
    let refraction=vec3f(pos+vec2f(0.,0.13*t),z+0.071*t);
    let cloud=noise3(refraction*3.371);
    let scales=noise3(refraction*6.73+cloud);
    let folds=0.59*cloud+0.29*scales+0.12*noise3(refraction*13.73);
    let eddy=3.*a+8.4*r-0.41*t+4.39*folds;
    let nebula=pin(sin(eddy),0.391);
    let arm=pin(sin(eddy-0.419),0.071)+0.49*pin(sin(eddy+0.771),0.041);
    let dawn=vec3f(1.73,0.071,0.23);
    let dusk=vec3f(0.023,0.19,1.21);
    let fire=mix(dawn,dusk,smoothstep(0.41,0.731,folds));
    let stars=dust(pos*13.71,t);
    let core=0.113*pin(r,0.341)+0.834*pin(r,0.051);
    let dustlane=nebula*sq(folds)*(0.79+0.71*band);
    let crystal=mix(vec3f(1.471,0.376,0.069),vec3f(0.071,0.764,1.316),scales);
    let body=fire*dustlane+vec3f(1.9,0.731,0.071)*core+vec3f(1.361)*stars+crystal*arm*0.39*cloud;
    let ring=pin(r-0.969,0.019);
    let albedo=pin(length(v-vec2f(-0.517,0.621)),0.051);
    let bounce=vec3f(0.571,0.931,1.513)*(albedo+0.29*ring);
    let surface=body+bounce+gas*(0.19*rim+0.037)+bg*0.069;
    return mix(bg+0.21*rim*gas,surface,1.-smoothstep(0.989,1.01,r));
}
@fragment fn diviner(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,26u);
    if q.gain<=0.{return vec4f(0.);}
    let h=crystalDance();
    let p=turn(q.p,-h.tilt);
    let t=s.orbit.x;
    let v=p-h.center;
    let r=length(v);
    let a=atan2(v.y,v.x);
    let rays=pin(cos(27.*a+2.3*sin(9.*a+0.141*t)-3.*r),0.374);
    let haze=pin(r-0.41,0.711);
    let mist=weaveCloud(turn(p,0.247*r)*vec2f(1.83,2.41)+vec2f(0.213*t,0.));
    let fog=vec3f(0.054,0.016,0.191)*mist;
    let source=vec3f(0.571,0.103,0.037)*(0.161+0.151*rays)*haze;
    let stars=dust(v*15.11,t)*vec3f(1.19,0.511,0.131);
    let hand=oracleHands(p,h,fog+source+stars);
    let rgb=crystalGlobe(p,h,q.band,hand);
    return expose(q,rgb);
}
