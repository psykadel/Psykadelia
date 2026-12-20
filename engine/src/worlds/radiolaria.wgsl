// A dark field seen through a microscope. Three shells drift in the
// same current. The entire skeleton shears as one, even inside a pore.
fn radioSide()->f32{
    return select(1.,-1.,u32(edition(111.))%2u==1u);
}
fn radioCenter(id:u32)->vec2f{
    let t=s.orbit.x;
    let a=0.271*t+1.73*edition(111.);
    if id==1u {return vec2f(-0.913+0.091*cos(a),0.391+0.291*sin(1.11*a));}
    if id==2u {return vec2f(-0.831+0.223*cos(0.81*a),-0.491+0.119*sin(1.73*a));}
    return vec2f(0.379+0.11*cos(a)+0.041*s.pose.x,-0.041+0.151*sin(a*1.413)+0.067*s.poise.y);
}
fn driftSilica(input:Joint,key:vec3u)->Joint{
    let id=key.z;
    var j=input;
    let t=s.orbit.x;
    let seed=edition(111.)*2.399+f32(id)*1.731;
    let phase=0.573*t+seed;
    let tall=id==1u;
    let offset=vec3f(-1.441,select(-0.591,0.591,tall),0.);
    let size=select(0.179,0.241,tall);
    if id!=0u {j.p=(j.p-offset)/size;}
    let r=length(j.p);
    let root=radioCenter(id);
    let side=radioSide()*root.x;
    let wave=front(0u,vec4f(0.039+0.593*r),0.271,0.713,side);
    let breeze=0.097*sin(phase)+0.137*s.poise.x;
    let lift=0.731*j.p.y+0.391*j.p.z+phase;
    let air=0.103+0.053*wave;
    let bend=air*cos(lift);
    j.p.x+=breeze*j.p.y+air*(sin(lift)-sin(phase));
    j.n.y-=j.n.x*(breeze+0.731*bend);
    j.n.z-=j.n.x*0.391*bend;
    let stretch=1.+0.079*cos(phase*1.171)+0.113*s.chord.w;
    j.p.y*=stretch;
    j.n.y/=stretch;
    let turnAngle=0.19*t+seed;
    j=rotateJoint(j,vec3f(0.241*t+seed,turnAngle,0.43*sin(0.391*t+seed)));
    let scale=select(size,0.623+0.043*cos(phase),id==0u);
    j.p*=scale;
    j.p+=vec3f(root*(1.-0.249*j.p.z),0.);
    j.glow=0.117+0.73*wave;
    if key.x>=4u {
        let branch=pitchLight(f32(key.y));
        let tip=front(4u,vec4f(0.071+0.411*(r-0.73)),0.173,0.417,side);
        j.glow+=0.761*branch+0.613*tip;
    }
    if key.x==3u {j.glow+=s.lead.y;}
    return j;
}

fn radioGlass(x:CarvedCorner,c:vec3f,rim:f32,r:vec3f)->vec3f{
    let p=x.local;
    let radius=length(p);
    let blue=vec3f(0.051,0.197,0.591);
    let ice=vec3f(0.379,1.037,1.33);
    let milk=vec3f(1.31,0.91,0.539);
    let amber=vec3f(1.713,0.381,0.053);
    let streak=pin(r.x+0.31*r.y+0.117*r.z,0.231);
    let n=normalize(x.normal);
    let stripe=sin(19.713*p.x+29.31*p.y+12.41*p.z);
    let glow=x.aura;
    let film=0.5+0.5*cos(vec3f(0.131,2.331,4.701)+2.11*r.z+1.31*stripe+0.331*s.orbit.x);
    if x.finish==6u {
        let core=1.-smoothstep(-0.671,0.431,n.y+0.491*x.pos.z);
        let shell=mix(milk,ice,satur(0.311+0.571*rim+0.511*core));
        let light=0.123+0.517*streak+0.23*rim+0.297*smoothstep(-0.119,0.351,x.pos.z);
        let edge=pin(radius-0.811,0.003);
        return shell*light*light+film*(0.677*edge+0.57*glow)+blue*(rim+glow)+0.093*c;
    }
    if x.finish==7u || x.finish==8u {
        let pearl=mix(vec3f(1.11,0.031,0.331),blue,select(0.19,0.871,x.finish==8u));
        return pearl*(0.231+rim+0.581*glow)+film*(0.171+streak);
    }
    if x.finish==1u {return amber*(0.31+0.49*rim+0.739*glow)+milk*streak*0.613;}
    if x.finish==4u {return amber*(0.913+2.37*glow)+milk*rim;}
    return ice*(0.613+1.713*glow)+film*glow+milk*(0.271+0.63*rim);
}

// A standing shear wave up the slide. Bass opens the throat between
// the three organisms. Older notes sink to the side of the current.
fn radioThread(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let y=x*1.263+z*0.119*sin(7.5*x+0.711*t);
    let wiggle=sin(3.411*y-0.471*t+edition(111.));
    let curl=sin(8.91*x+0.593*t-3.17*z);
    let stream=-0.241+0.137*wiggle-0.357*y*y+0.177*y;
    let p=stream+(0.183*curl-0.531)*z+0.891*note;
    return vec2f(p*radioSide(),y);
}
fn radiolariaFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(radioThread(x,z,note),0.87-0.139*z,6.731*x+1.317*z);
}
fn radiolariaOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return radioThread(u*2.-1.,0.31*k,0.249*note+scatter);
}

fn radioSnow(p:vec2f,time:f32)->f32{
    let h=seedAt(floor(p));
    let xy=fract(p)-0.5+0.373*(fract(vec2f(7.13,23.713)*h)-0.5);
    let d=length(xy);
    let lens=0.19*sq(h)+0.017;
    let lit=pin(d-lens,0.031)+0.671*pin(d,0.111);
    let shade=0.451+0.431*sin(time+TAU*h);
    return lit*shade*smoothstep(0.671,0.943,h)*(1.-smoothstep(0.231,0.303,d));
}

@fragment fn radiolaria(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,106u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let seed=edition(111.);
    let p=q.p*vec2f(radioSide(),1.);
    let v=p-radioCenter(0u);
    let r=length(v);
    let ink=vec3f(0.013,0.007,0.063);
    let pink=vec3f(1.071,0.057,0.379);
    let green=vec3f(0.173,0.917,0.73);
    let blue=vec3f(0.071,0.431,1.123);
    let amber=vec3f(1.431,0.47,0.097);
    let field=vec2f(p.x+0.149*sin(1.73*p.y+0.331*t+seed),p.y-0.113*t);
    let sea=weaveCloud(field*2.31);
    let plankton=weaveCloud(field*vec2f(9.71,1.171)+0.741*sea);
    let arc=pin(plankton+0.271*sea-0.411,0.043);
    let wall=pin(length(p-radioCenter(1u))-0.211,0.131);
    let rear=pin(length(p-radioCenter(2u))-0.153,0.091);
    let edge=pin(r-0.531,0.117);
    let wave=radialWake(r);
    let col=mix(pink,blue,0.311+0.671*plankton);
    var c=ink+col*sq(sea)*(0.379+0.141*arc);
    c+=green*(wall+rear)*0.239*plankton;
    let slides=field*vec2f(2.113,1.941);
    c+=col*radioSnow(slides,t)*0.631+blue*radioSnow(slides*1.71,t)*0.319;
    c+=mix(blue,green,sea)*edge*(0.119+0.179*plankton+0.391*wave);
    c+=amber*pin(r,0.231)*sq(sea);
    c+=green*dust(field*21.319,t)*0.79;
    c=inlay(p,106u,c);
    let snow=dust(field*7.177+vec2f(0.079,0.197)*t,t);
    c+=amber*snow*(1.191+s.kit.z);
    return expose(q,c/(1.+0.241*c));
}
