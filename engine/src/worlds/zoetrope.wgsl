// A strip of twelve painted poses turns below a continuous image of
// the stride. The gates admit warm light without switching the lamp.
fn zoetropeLip(x:f32)->f32 {
    return -0.451+0.097*x*x;
}
fn zoetropeFold(x:f32,z:f32,note:f32)->Fold {
    let u=x*1.61;
    let p=vec2f(u,zoetropeLip(u)+0.31*note+0.53*z+0.037*sin(7.1*x+s.orbit.x));
    return Fold(p,0.51-0.29*z,7.31*x+0.47*z);
}
fn zoetropeOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let x=3.21*(u-0.5);
    let lift=0.71-0.071*x*x+0.11*k+0.17*note+scatter;
    return vec2f(x,lift);
}

// Back and front feet reach opposite ends of their loops together.
// The long rear paws turn under as the feet pass beneath the breast.
// First and second harmonics interpolate the four drawings with
// continuous velocity (flight, fore strike, gathered, hind strike).
fn zoetropeArc(w:vec4f,a:vec2f,b:vec2f,c:vec2f,d:vec2f)->vec2f {
    return a*w.x+b*w.y+c*w.z+d*w.w;
}
fn zoetropeFeet(p:vec2f,hip:vec2f,shoulder:vec2f,a:f32)->f32 {
    let f=cos(a);
    let h=sin(a);
    let w=0.5*vec4f(f*f+f,h*h+h,f*f-f,h*h-h);
    let stifle=zoetropeArc(w,vec2f(-0.387,-0.011),vec2f(-0.137,-0.039),vec2f(0.013,-0.089),vec2f(-0.069,-0.169));
    let heel=zoetropeArc(w,vec2f(-0.601,-0.069),vec2f(-0.377,-0.147),vec2f(0.011,-0.281),vec2f(-0.309,-0.229));
    // Rotate the long foot around the hock through recovery. Blending
    // the end points directly shortens the paw halfway through a turn.
    let toeAngle=dot(w,vec4f(-3.09,-1.03,-0.137,-0.91));
    let toe=heel+0.207*vec2f(cos(toeAngle),sin(toeAngle));
    let thigh=taperedStroke(p,hip,stifle,0.143,0.073);
    let shank=taperedStroke(p,stifle,heel,0.061,0.023);
    let foot=taperedStroke(p,heel,toe,0.023,0.029);
    let rear=roundJoin(thigh,min(shank,foot),0.049);

    let wrist=zoetropeArc(w,vec2f(0.531,-0.027),vec2f(0.299,-0.351),vec2f(-0.039,-0.151),vec2f(0.371,-0.043));
    let roll=dot(w,vec4f(-0.217,-0.27,-2.431,-1.773));
    let paw=wrist+0.109*vec2f(cos(roll),sin(roll));
    let elbow=zoetropeArc(w,vec2f(0.349,-0.043),vec2f(0.171,-0.183),vec2f(0.137,-0.123),vec2f(0.161,-0.113));
    let upper=taperedStroke(p,shoulder,elbow,0.091,0.039);
    let lower=taperedStroke(p,elbow,wrist,0.037,0.021);
    let fore=taperedStroke(p,wrist,paw,0.017,0.021);
    return min(rear,roundJoin(upper,min(lower,fore),0.031));
}

fn zoetropeHare(p:vec2f,a:f32)->vec4f {
    let extended=0.5+0.5*cos(a);
    let height=0.051+0.017*cos(2.*a);
    let hip=vec2f(-0.167-0.119*extended,height+0.069*sin(a));
    let shoulder=vec2f(0.171+0.073*extended,height-0.061*sin(a));
    let head=shoulder+vec2f(0.117+0.079*extended,0.143-0.053*extended);
    let haunch=oval(turn(p-hip,-0.29),vec2f(0.181,0.149));
    let barrel=turn(p-0.5*(hip+shoulder)-vec2f(0.,0.047-0.057*extended),0.29*sin(a));
    let rib=oval(barrel,vec2f(0.239+0.113*extended,0.157-0.051*extended));
    let tail=oval(turn(p-hip+vec2f(0.161,-0.043),0.47),vec2f(0.091,0.053));
    let body=roundJoin(min(tail,haunch),rib,0.053);
    let neck=taperedStroke(p,shoulder,head,0.127,0.083);
    let face=turn(p-head,0.139+0.17*sin(a));
    let skull=oval(face,vec2f(0.113,0.091));
    let muzzle=taperedStroke(face,vec2f(0.071,0.019),vec2f(0.147,-0.031),0.061,0.031);
    let nose=length(face-vec2f(0.163,-0.009))-0.013;
    let eye=oval(turn(face-vec2f(0.047,0.029),0.37),vec2f(0.017,0.013));
    let earA=turn(p-head-vec2f(-0.039,0.047),-0.61-0.61*extended-0.111*sin(a));
    let earB=turn(p-head-vec2f(0.019,0.057),-0.31-0.71*extended+0.081*cos(a));
    let outside=oval(earA-vec2f(0.,0.159),vec2f(0.041,0.191));
    let far=oval(earB-vec2f(0.,0.139),vec2f(0.033,0.169));
    let inside=oval(earA-vec2f(0.,0.171),vec2f(0.019,0.119));
    let ear=min(outside,far);
    let chin=roundJoin(skull,min(muzzle,nose),0.023);
    let crown=roundJoin(chin,ear,0.029);
    let trunk=roundJoin(body,neck,0.067);
    let d=roundJoin(trunk,crown,0.031);
    let nearLeg=zoetropeFeet(p,hip,shoulder,a+0.071);
    let farLeg=zoetropeFeet(p,hip,shoulder,a-0.293);
    let edge=roundJoin(d,nearLeg,0.023);
    return vec4f(min(edge,farLeg),edge,min(eye,inside),haunch);
}

@fragment fn zoetrope(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,197u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let aa=fieldPixel();
    let p=q.p;
    let x=p.x;
    let pan=tanh(x);
    let ink=vec3f(0.003,0.007,0.017);
    let deep=vec3f(0.019,0.043,0.137);
    let blue=vec3f(0.011,0.33,0.57);
    let jade=vec3f(0.013,0.91,0.71);
    let copper=vec3f(0.51,0.13,0.011);
    let amber=vec3f(1.31,0.51,0.039);
    let silk=vec3f(1.69,1.27,0.59);

    let phase=TAU*fract(0.5*s.wheel.y+0.013*edition(202.));
    let roll=0.5*s.wheel.y+0.13*edition(202.);
    let lip=p.y-zoetropeLip(x);
    let u=3.31*atan(0.677*x)+roll;
    let panel=fract(u)-0.5;
    let r=length(p-vec2f(0.,0.133));
    let theta=atan2(p.y-0.133,p.x);
    let drum=front(0u,vec4f(0.69*abs(lip)),0.29,0.47,pan);
    let knock=front(2u,vec4f(0.51*r),0.31,0.39,pan);
    let glint=front(4u,vec4f(0.57*abs(p.x)),0.21,0.31,pan);
    let note=height(127.*satur(0.51+0.39*p.x),0);
    let weather=weaveCloud(5.71*p+vec2f(0.23*t,0.));
    let paper=weaveCloud(53.71*p);
    let light=sq(0.53+0.31*weather+0.31*paper);
    let beam=sin(theta*17.+0.31*t+0.57*r);
    let rays=0.53+0.47*beam;
    let moon=pin(r,0.531);
    var c=ink+blue*sq(weather)*(0.53+0.23*rays);
    c+=mix(amber,silk,weather)*moon*moon*(0.61+0.53*knock+0.29*note)*light;
    c+=silk*dust(9.71*p+vec2f(0.71*t,0.),t)*(0.57+glint);
    let fillet=pin(r-0.537,0.005)+0.67*pin(r-0.557,0.003);
    let laurel=abs(fract(theta*48./TAU+0.13*t)-0.5);
    let petal=abs(r-0.599)+0.119*laurel;
    c+=amber*(fillet+pin(petal-0.061,0.004))*(0.31+0.31*glint);
    let gate=p.y-0.767+0.071*x*x;
    let slit=abs(panel)*0.43-0.017;
    let frame=ink+mix(blue,copper,weather)*sq(paper);
    let back=amber*pin(panel,0.17)+silk*pin(panel,0.029)*(0.47+knock);
    let shutter=mix(back,frame,smoothstep(-aa,aa,slit));
    c=mix(c,shutter,smoothstep(-aa,aa,gate));
    c+=amber*pin(gate,0.009)*(0.53+note);

    let cut=lip<0.;
    let strip=vec2f(2.071*panel,(lip+0.219)*4.27);
    let mainPose=vec2f(x,p.y-0.057)*0.91;
    let gait=select(phase,TAU*fract((floor(u)+0.5)/12.),cut);
    let v=select(mainPose,strip,cut);
    let sampleWidth=select(aa,aa*4.43,cut);
    if cut {
        let edge=max(abs(panel)-0.463,abs(lip+0.193)-0.153);
        let paint=mix(amber,silk,weather)*(0.41+0.57*paper+0.47*drum);
        c=mix(paint,frame,smoothstep(-aa,aa,edge));
        c+=amber*pin(edge,0.007)+silk*pin(lip+0.393,0.009);
    }
    if abs(v.x)<1. && abs(v.y)<0.79 {
        let hare=zoetropeHare(v,gait);
        let inside=1.-smoothstep(-sampleWidth,sampleWidth,hare.y);
        let shade=1.-smoothstep(-sampleWidth,sampleWidth,hare.z);
        let tick=pin(hare.w+0.051,0.006)*pin(v.y+0.061,0.079);
        let sheen=0.47+0.37*cos(9.7*v.x+phase);
        let inset=pin(hare.y+0.023,0.007);
        let fur=weaveCloud(v*vec2f(9.71,41.31)+1.73*weather);
        var coat=mix(blue*0.53,ink+deep*sq(fur+0.17),inside);
        coat+=jade*(tick+0.37*inset)*sheen;
        coat+=silk*shade*(0.53+note);
        coat+=jade*pin(hare.z-0.006,0.003)*(0.13+glint);
        coat+=amber*pin(hare.y+0.047,0.007)*fur*(0.17+0.27*note);
        coat+=amber*dust(17.71*v,t)*inside*(0.31+glint);
        let lace=pin(hare.x,0.006)*(0.37+0.53*knock);
        c=mix(select(coat,ink,cut),c,smoothstep(-sampleWidth,sampleWidth,hare.x));
        if !cut {c+=silk*lace;}
    }
    c+=amber*(pin(lip,0.009)+pin(lip+0.019,0.003))*(0.53+drum);
    return expose(q,c);
}
