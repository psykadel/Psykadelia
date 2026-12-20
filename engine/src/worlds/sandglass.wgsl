// A brass sandglass rolls through half a turn at the end of a phrase.
// Always project the level of the glitter onto the screen's gravity axis.
fn glassCycle()->f32 {
    return 2.*fract(s.wheel.y/32.+0.019*s.orbit.x+0.351*edition(77.));
}
fn glassAngles()->vec3f {
    let t=s.orbit.x;
    let phase=glassCycle();
    let turnOver=PI*(floor(phase)+smoothstep(0.691,0.987,fract(phase)));
    let tilt=turnOver+0.174*sin(0.513*t)+0.143*s.pose.x;
    let x=0.257*cos(0.267*t+edition(77.))+0.071*s.poise.y;
    let y=0.311*sin(0.437*t+1.3*edition(77.))+0.117*s.diction.w;
    return vec3f(x,y,tilt);
}
fn glassScale()->f32 {return 0.751+0.039*s.pose.z;}
fn invertGlass(q:Joint,key:vec3u)->Joint{
    var j=rotateJoint(q,glassAngles());
    j.p*=glassScale();
    j.glow=0.171*s.lead.y+0.311*s.kit.x;
    if key.x==3u {
        let note=pitchLight(f32(key.y));
        let bell=pin(sin(PI*(f32(key.y)/12.-s.wheel.y/12.)),0.141);
        j.glow=0.719*note+0.479*bell;
    }
    return j;
}
fn hourDust(x:CarvedCorner,light:vec3f,rim:f32,edge:vec3f)->vec3f {
    let phase=glassCycle();
    let u=fract(phase);
    let flow=smoothstep(0.,0.089,u)*(1.-smoothstep(0.581,0.721,u));
    let amount=smoothstep(0.013,0.683,u);
    let direct=select(1.,-1.,phase>=1.);
    let p=x.local;
    let side=sign(p.y);
    let fill=select(1.-amount,amount,side*direct<0.);
    let angle=glassAngles().z;
    // Sample an axial section of the glass. Only the reflected light is
    // painted on its near wall. The narrow stream belongs at the axis.
    let q=turn(x.pos.xy,-angle)/glassScale();
    let h=q.y-side*0.541;
    let width=0.411+0.137*side*direct;
    let surface=dot(vec2f(q.x,h),vec2f(sin(angle),cos(angle)));
    let t=s.orbit.x;
    let scatter=sin(41.*q.x+21.*h+0.311*t)*0.006;
    let ripple=0.014*sin(21.*q.x-2.13*t)*(0.371+1.71*s.kit.x);
    let mound=pin(q.x,0.119)*0.089*flow;
    let level=surface+width*(1.-sqrt(fill))+ripple+scatter-mound;
    let awake=smoothstep(0.,0.029,fill);
    let sand=(1.-smoothstep(-0.011,0.011,level))*awake;
    let crest=pin(level,0.019)*awake;
    let path=q.x-0.59*q.y*sin(angle)+0.017*q.y*sin(31.*h+4.7*t);
    let fall=pin(path,0.011+0.009*s.kit.x);
    let streak=0.641+0.349*sin(79.*p.y+direct*17.19*t);
    let neck=flow*fall*streak*(1.-smoothstep(0.62,0.783,abs(q.y)))*
        (1.-smoothstep(0.013,0.213,direct*q.y))*(1.-0.811*sand);
    let stardust=seedAt(floor(p.xy*137.));
    let blue=vec3f(0.071,0.761,1.641);
    let red=vec3f(1.711,0.317,0.063);
    let aurora=0.5+0.5*sin(3.1*p.x+5.3*p.y+0.39*t);
    let beam=mix(red,blue,aurora);
    let grain=0.21+0.093*sin(83.*p.y+2.1*stardust)+0.821*sq(sq(stardust));
    let sky=vec3f(0.041,0.027,0.149)*(0.417+light)+0.061*edge;
    let fire=beam*grain*sand+beam*(0.553*crest+0.091*pin(path,0.111)*flow);
    let body=sky+fire*(0.913+0.711*x.aura);
    return body+rim*(0.329*blue+edge*0.517)+vec3f(2.31,1.271,0.511)*neck+0.11*light;
}
fn glassString(u:f32,z:f32,note:f32)->vec2f {
    let t=s.orbit.x;
    let gap=smoothstep(0.031,0.477,abs(u));
    let a=sin(4.317*u+0.271*t);
    let w=(0.09+0.253*a)*gap;
    let y=w+gap*(note+0.531*z)*cos(3.413*u-0.731*t+3.71*z);
    let theta=glassAngles().z;
    // The end points follow the vessel partway through its turn.
    return turn(vec2f(1.39*u,y+0.291*z),0.417*sin(theta));
}
fn sandglassFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(glassString(x,z,note),0.673+0.139*sin(4.73*x),3.31*x-0.437*z);
}
fn sandglassOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    return glassString(cos(a),0.417*sin(a)+0.223*k,0.091*note+scatter);
}
@fragment fn sandglass(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,72u);
    if q.gain<=0.{return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let uv=turn(p,-0.173*t);
    let tide=weaveCloud(uv*2.77+0.071*t);
    let r=length(p);
    let a=atan2(p.y,p.x);
    let face=turn(p,-0.41*sin(glassAngles().z));
    let spiral=cos(3.*a+4.17*r-0.137*t+4.13*tide);
    let ring=pin(r-0.811,0.023);
    let dial=pin(sin(30.*a),0.231)*pin(r-0.839,0.083);
    let mark=pin(sin(6.*a),0.173)*pin(r-0.811,0.193);
    let beam=pin(length(vec2f(face.x*0.73,face.y*1.31))-0.87,0.071);
    let ink=vec3f(0.147,0.039,0.331);
    let fire=vec3f(1.71,0.391,0.079);
    let cobalt=vec3f(0.017,0.381,0.871);
    let flash=0.317*sq(spiral)+0.647*sq(tide);
    let sand=dust(21.71*p+vec2f(0.03*t,0.531*t),t);
    var f=vec3f(0.019,0.007,0.043)+ink*tide*flash+cobalt*beam*sq(tide);
    f+=fire*(0.179*ring+0.333*mark+0.173*dial)*(0.691+0.417*s.lead.y);
    f+=vec3f(1.31,0.971,0.871)*sand*(0.371+0.41*flash);
    f=inlay(p,72u,f);
    return expose(q,f+fire*pin(r,0.061)*(0.417+1.31*s.rhythm.z));
}
