// Platter, cartridge and spectrum share the same physical contact point.
// Four beats carry the last turn of the music back under the needle.
const VINYL_DISC=vec2f(-0.217,-0.027);
const VINYL_PIVOT=vec2f(0.835,0.693);
const VINYL_NEEDLE=vec2f(0.379,-0.389);

fn vinylSpin()->f32{return -TAU*fract(0.25*s.wheel.x);}
fn vinylArm()->f32{return 0.209*cos(0.137*s.orbit.x+TAU*edition(127.));}
fn vinylTip()->vec2f{return VINYL_PIVOT+turn(VINYL_NEEDLE-VINYL_PIVOT,vinylArm());}
fn vinylTilt()->vec3f{
    let a=0.131*s.orbit.x+TAU*edition(127.);
    return vec3f(-0.631+0.34*sin(a),0.321*cos(1.27*a),0.171*cos(a)+0.091*s.poise.w);
}
fn vinylOffset()->vec2f{
    return vec2f(-0.107,0.141+0.039*sin(0.271*s.orbit.x));
}
fn turnVinyl(input:Joint,key:vec3u)->Joint{
    var j=input;
    if key.x!=0u {
        let c=vec3f(select(VINYL_PIVOT,VINYL_DISC,key.x==1u),0.);
        let a=select(vinylArm(),vinylSpin(),key.x==1u);
        j.p-=c;
        j=rotateJoint(j,vec3f(0.,0.,a));
        j.p+=c;
        j.glow=pitchLight(f32(key.y))*0.411+0.591*s.kit.z;
    }
    j=rotateJoint(j,vinylTilt());
    j.p*=0.767;
    return j;
}

fn vinylDye(x:CarvedCorner,rim:f32,r:vec3f)->vec3f{
    let sea=vec3f(0.013,0.131,0.143);
    let gold=vec3f(1.813,0.711,0.149);
    let silver=vec3f(0.711,0.917,1.291);
    let blue=vec3f(0.071,0.191,0.819);
    let pearl=vec3f(0.091,1.19,1.31);
    let red=vec3f(1.541,0.031,0.171);
    let t=s.orbit.x;
    let p=x.local.xy-VINYL_DISC;
    let d=length(p);
    let glint=pin(r.y-0.331*r.x-0.471,0.19);
    let edge=pin(r.z-0.339,0.27);
    let face=0.171+0.479*rim+glint+0.41*edge;
    if x.finish==0u && x.local.z<0.02 {
        let groove=turn(p,vinylSpin());
        let needle=vinylTip()-VINYL_DISC;
        let a=atan2(groove.y,groove.x);
        let age=fract((atan2(needle.y,needle.x)-a)/TAU);
        let seconds=2./max(0.57,s.orbit.w);
        let freq=satur((d-0.317)/0.661);
        let wave=sampleHistory(freq,min(age*60.*seconds,237.));
        let ribbon=wave*smoothstep(0.,0.061,age)*(1.-smoothstep(0.711,1.,age));
        let cut=sin(359.*d+0.513*ribbon);
        let ring=0.51+0.47*cut;
        let beam=pin(sin(a+0.641+0.41*r.y+0.591*sin(t*0.29)),0.191);
        let shade=mix(blue,pearl,0.47+0.45*sin(19.7*d+3.*a+0.51*t));
        let pressure=front(0u,vec4f(freq*0.611),0.213,0.673,groove.x);
        let sheen=beam*(0.291+0.391*ring)+0.109*pressure;
        let trail=ribbon*(0.441+0.971*ring);
        let guide=pin(d-length(needle),0.004);
        let contact=pin(length(groove-needle),0.031);
        let glimmer=0.043*ring+0.119*pin(sin(27.4*d),0.09);
        return vec3f(0.017,0.011,0.057)+shade*(glimmer+trail+sheen)+
               silver*beam*0.091+gold*(0.37*guide+contact);
    }
    if x.finish==7u {
        let a=atan2(p.y,p.x);
        let petals=pin(sin(4.*a-27.*d),0.231);
        let line=pin(d-0.267,0.007)+pin(d-0.293,0.007);
        return mix(red,blue,smoothstep(0.219,0.307,d))*0.591+gold*(0.47*line+0.77*petals);
    }
    if x.finish==6u {return silver*(face+0.181)+gold*glint*0.317;}
    if x.finish==1u {return gold*face+silver*0.49*glint;}
    if x.finish==2u {return sea*face+blue*rim*0.157+pearl*0.113*glint;}
    if x.finish==3u {return pearl*(0.711+1.71*x.aura);}
    if x.finish==4u {return red*(face+0.411)+gold*s.rhythm.y;}
    return blue*(0.071+0.21*face)+gold*rim*0.31;
}

fn vinylContact()->vec2f{
    let a=vinylTilt();
    let p=pose(vec3f(vinylTip(),0.009),a.x,a.y,a.z)*0.767;
    return p.xy/(1.-0.249*p.z)+vinylOffset();
}
fn vinylThread(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let needle=vinylContact();
    let bend=9.31*x+2.31*z+0.519*t;
    let away=smoothstep(0.,0.619,abs(x));
    let lift=0.129*sin(bend)+0.091*sin(0.281*t+17.37*x-3.11*z);
    let u=needle.x+(1.58-0.191*z)*x-0.31*z;
    let anchor=smoothstep(0.,0.159,abs(x)+0.631*z);
    let h=mix(needle.y,-0.417+lift,away)-0.437*z;
    return vec2f(u,h-(0.021+0.71*anchor)*note+0.109*z*sin(bend));
}
fn vinylFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(vinylThread(x,z,note),0.919-0.33*z,1.317*x+3.71*z);
}
fn vinylOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return vinylThread(u*2.-1.,k,0.311*note+scatter);
}

@fragment fn vinyl(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,122u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let f=weaveCloud(1.71*p+0.081*t);
    let wave=weaveCloud(3.17*p+vec2f(f,1.-f)*1.27);
    let oil=0.417*f+0.713*wave;
    let gloss=pin(sin(43.71*oil-0.17*t),0.171);
    let violet=vec3f(0.311,0.037,0.519);
    let green=vec3f(0.037,0.491,0.537);
    let wine=vec3f(0.47,0.031,0.119);
    let phase=0.5+0.5*sin(17.1*oil+0.193*t);
    let lamp=pin(length(p-vec2f(0.581,0.317)),1.13);
    let tone=mix(mix(green,violet,phase),wine,wave*wave);
    var c=tone*(0.119+lamp*(0.311+0.273*gloss));
    c+=green*0.277*dust(8.31*p,t);
    c=inlay(p-vinylOffset(),122u,c);
    let line=p-vinylContact();
    let point=pin(length(line),0.037);
    let thread=pin(line.x-0.031*sin(19.*line.y)*sin(t*2.73+line.y*17.31),0.009);
    let sparks=thread*pin(line.y+0.063,0.091)*(1.-smoothstep(-0.01,0.03,line.y));
    c+=vec3f(0.719,0.133,0.027)*sparks*(0.33+0.91*s.rhythm.z);
    c+=vec3f(1.73,0.719,0.133)*point*(0.711+1.31*s.rhythm.z);
    return expose(q,c/(1.+0.231*c));
}
