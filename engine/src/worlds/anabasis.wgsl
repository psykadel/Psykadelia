// The double cone climbs a pair of diverging rails. A measured
// return stroke brings it back in time with the music.
fn rollerPass()->f32 {
    return -0.814*cos(TAU*(s.wheel.x/16.+0.071*edition(233.)));
}
fn anabasisFold(x:f32,z:f32,note:f32)->Fold {
    let u=x*(1.63+0.53*z);
    let line=-0.781-0.47*z+0.131*u+0.057*u*u;
    let pulse=pin(u-rollerPass(),0.313);
    let path=vec2f(u,line-0.121*pulse+0.31*note);
    return Fold(path,0.59-0.23*z,1.79*x+2.39*z);
}
fn anabasisOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let x=1.91*(2.*u-1.);
    let y=0.821-0.071*x+0.13*k+0.071*cos(4.71*x-0.71*s.orbit.x);
    return vec2f(x,y+0.31*note+scatter);
}

// See script/sculpture/anabasis.py. In the frame of the rails,
// z = ±(b + m*x). Each cone face has radius R - k*abs(z).
// The contact normal makes angle chi with the downward vertical
// in side view. The centre falls with slope tan(chi), steeper than
// the rails' rise. Account for the round cross-section of the wires.
const ROLLER_RADIUS=0.543;
const ROLLER_K=0.713;
const ROLLER_M=0.243;
const ROLLER_B=0.333;
const ROLLER_WIRE=0.021;
const ROLLER_SIN=ROLLER_K*ROLLER_M;
const ROLLER_COS=sqrt(1.-ROLLER_SIN*ROLLER_SIN);
const ROLLER_METRIC=sqrt(1.+ROLLER_K*ROLLER_K);
const ROLLER_START=(ROLLER_RADIUS+ROLLER_WIRE*ROLLER_METRIC-ROLLER_K*ROLLER_B)/ROLLER_COS;
fn rollUphill(j:Joint,key:vec3u)->Joint {
    let t=s.orbit.x;
    let x=rollerPass();
    var v=j;
    if key.x==1u {
        // No sliding. Integrate -dx/(radius*cos(chi)) as the
        // radius of rolling contact decreases towards the tips.
        let y=ROLLER_START-x*ROLLER_SIN/ROLLER_COS;
        let shift=ROLLER_WIRE*ROLLER_COS/ROLLER_METRIC;
        let roll=ROLLER_COS/ROLLER_SIN*log((y-shift)/(ROLLER_START-shift));
        v.p.y-=ROLLER_START;
        v=rotateJoint(v,vec3f(0.,0.,roll));
        v.p+=vec3f(x,y,0.);
    }
    let pan=tanh(1.39*v.p.x);
    let rank=select(satur(0.5+0.419*v.p.x),f32(key.y)/7.,key.x==0u && j.p.y< -0.059);
    let bright=front(0u,vec4f(0.43*rank),0.31,0.39,pan);
    let spark=front(4u,vec4f(0.31*(1.-rank)),0.27,0.37,pan);
    let note=height(127.*rank,0);
    let under=pin(v.p.x-x,0.27);
    v.glow=0.49*note+0.31*bright+0.39*spark+0.27*under;
    let e=edition(233.);
    let pitch=0.421+0.137*sin(0.29*t+e);
    let yaw=-0.757+0.271*cos(0.307*t+0.39*e)+0.039*s.pose.x;
    v=rotateJoint(v,vec3f(0.,0.,0.103));
    v.p.y-=0.071;
    v=rotateJoint(v,vec3f(0.,yaw,0.));
    v.p*=0.821;
    return rotateJoint(v,vec3f(pitch,0.,0.031*s.pose.z));
}

fn rollerGlaze(x:CarvedCorner,n:vec3f,r:vec3f,rim:f32)->vec3f {
    let p=x.local;
    let live=x.aura;
    let midnight=vec3f(0.007,0.009,0.031);
    let green=vec3f(0.017,0.97,0.513);
    let rose=vec3f(1.39,0.013,0.231);
    let gold=vec3f(1.49,0.639,0.071);
    let blue=vec3f(0.071,0.163,1.13);
    let diamond=vec3f(1.73,1.67,1.47);
    let key=satur(0.41+0.61*n.y+0.31*n.z-0.13*n.x);
    let top=pin(r.y-0.63-0.17*r.x,0.073);
    let lantern=pin(r.y+0.49,0.039);
    let panel=pin(r.x+0.73,0.113);
    let reflection=diamond*(0.91*top+0.41*lantern)+blue*panel;
    let polish=midnight+reflection*(0.13+0.51*rim);
    let light=0.113+0.53*sq(key)+0.29*rim+0.31*live;
    let brass=gold*light+0.71*reflection;
    if x.finish==1u {return brass;}
    if x.finish==2u {return polish+green*light*0.19;}
    if x.finish==3u {return green*(0.91+1.39*live)+diamond*(0.27+0.63*live);}
    if x.finish==6u {return 0.53*diamond*light+reflection;}
    // Cloisonné in a winding peacock feather pattern. Inlay belongs
    // to the rotating surface, while the light moves independently.
    let a=atan2(p.y-ROLLER_START,p.x);
    let depth=abs(p.z);
    let glide=3.71*depth+0.53*sin(7.13*depth);
    let arc=a+glide;
    let flank=0.5+0.49*cos(3.*arc);
    let film=mix(blue,green,flank);
    let fan=cos(9.*arc+sin(a+7.13*depth));
    let fringe=smoothstep(0.53,0.913,fan);
    let stripe=sin(29.71*depth+2.13*fan);
    let vein=pin(stripe,0.19);
    let core=pin(depth-0.31-0.11*fan,0.041);
    let cap=smoothstep(0.47,0.69,depth);
    let dye=mix(film,rose,satur(fringe*(0.31+0.53*s.lead.z)+0.51*cap));
    let plate=polish+dye*(light+0.19*core)+green*vein*live*0.47;
    let fret=pin(fan-0.37,0.17)+0.39*vein;
    let laying=satur(fret+0.53*core+cap);
    return mix(plate,brass,laying)+reflection*0.23;
}

@fragment fn anabasis(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,228u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let pan=tanh(p.x*1.39);
    let u=p-vec2f(rollerPass()*0.57,0.217+0.241*rollerPass());
    let d=length(u);
    let a=atan2(u.y,u.x);
    let kick=front(0u,vec4f(0.39*d),0.31,0.41,pan);
    let snap=front(2u,vec4f(0.31*abs(p.x)),0.29,0.39,pan);
    let hat=front(4u,vec4f(0.31*d),0.271,0.39,pan);
    let band=height(127.*(0.5+0.47*pan),0);
    let ink=vec3f(0.004,0.009,0.017);
    let ocean=vec3f(0.013,0.37,0.491);
    let magenta=vec3f(0.613,0.039,0.391);
    let gold=vec3f(1.71,0.591,0.139);
    let green=vec3f(0.029,1.17,0.679);
    let white=vec3f(1.73,1.49,1.31);
    let haze=weaveCloud(p*vec2f(1.73,3.11)+0.031*t);
    let glass=weaveCloud(p*vec2f(4.73,0.91)+1.73*haze-0.071*t);
    let tinge=mix(ocean,magenta,satur(0.39+0.53*p.y+0.19*glass));
    var c=ink+tinge*sq(haze)*(0.31+0.49*glass+0.31*s.chord.y);
    let peak=0.517+0.039*s.view.w;
    let ray=cos(47.*a+2.11*d+0.17*t);
    let lamp=pin(d-peak,0.079);
    let ring=pin(d-peak-0.019,0.007);
    let sun=gold*lamp*(0.51+0.73*kick+0.31*band);
    let line=white*ring*(0.39+0.37*snap);
    c+=sun+line+gold*pin(ray-0.91,0.13)*pin(d-peak-0.057,0.17)*0.23;
    let crowd=dust(p*vec2f(21.71,8.39)-vec2f(0.13,0.29*t),t);
    c+=mix(green,white,haze)*crowd*(0.31+0.73*hat);
    let glow=pin(p.y+0.57-0.31*p.x,0.37);
    c+=green*sq(glass)*glow*(0.19+0.27*s.lead.z);
    return expose(q,inlay(p,228u,c));
}
