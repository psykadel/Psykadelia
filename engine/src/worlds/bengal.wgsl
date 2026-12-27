// Amber eyes above a pool of black. The long cheek stripes continue
// into the bamboo behind them. Markings stay with the same individual
// through a whole performance. The next visit brings another pelt.
fn bengalTilt()->f32 {
    return 0.093*sin(0.29*s.orbit.x+1.31*edition(175.))+0.063*s.pose.x;
}
fn bengalScale()->f32 {
    return 1.11+0.091*cos(0.31*s.orbit.x)+0.037*s.pose.z;
}
fn bengalFold(x:f32,z:f32,note:f32)->Fold {
    let a=x*2.93;
    let r=0.83+0.41*note+0.27*z+0.071*cos(9.*a+0.71*s.orbit.x+2.71*z);
    let p=vec2f(1.23*sin(a),-0.91*cos(a))*r;
    return Fold(turn(p*bengalScale(),bengalTilt()),0.49-0.27*z,5.37*x+1.31*z);
}
fn bengalOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let x=(u-0.5)*3.31;
    let y=0.13+0.27*abs(x)+0.21*k+0.31*note+scatter;
    return turn(vec2f(x,y)*bengalScale(),bengalTilt());
}

fn bengalEye(p:vec2f,c:vec3f,look:f32,beat:f32,aa:f32)->vec3f {
    let shadow=vec3f(0.007,0.003,0.017);
    let honey=vec3f(1.39,0.51,0.031);
    let jade=vec3f(0.11,1.27,0.49);
    let pearl=vec3f(1.71,1.37,0.79);
    let v=turn(p-vec2f(0.291,0.119),-0.31);
    let lid=0.033+0.009*s.lead.z+0.009*cos(0.71*s.orbit.x);
    let d=max(v.y+1.39*sq(v.x)-0.79*lid,-v.y+5.73*sq(v.x)-1.13*lid);
    let u=v-vec2f(look*0.017,0.007*s.poise.y);
    let r=length(u);
    let live=height(71.+31.*s.melody.y,0);
    let pupil=0.017+0.013*live;
    let fibre=0.57+0.39*sin(31.*atan2(u.y,u.x)+47.*r);
    let amber=mix(honey,jade,0.39+0.37*sin(0.31*s.orbit.x));
    let iris=amber*(0.57+0.61*beat+0.39*fibre+0.31*live)*pin(r-0.039,0.019);
    let eye=mix(shadow,iris,smoothstep(pupil-aa,pupil+aa,r));
    let flare=pin(length(u-vec2f(-0.013,0.011)),0.007);
    var col=mix(shadow,c,smoothstep(0.013,0.071,d));
    col=mix(eye+pearl*flare,col,smoothstep(-aa,aa,d));
    col+=honey*pin(d-0.023,0.004)*(0.073+0.17*beat)*pin(v.x,0.059);
    return col;
}

@fragment fn bengal(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,170u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let aa=fieldPixel();
    let p=turn(q.p,-bengalTilt())/bengalScale();
    let ink=vec3f(0.009,0.003,0.023);
    let rust=vec3f(0.61,0.057,0.013);
    let flame=vec3f(1.31,0.43,0.053);
    let bone=vec3f(1.27,1.07,0.73);
    let pool=vec3f(0.019,0.37,0.43);
    let cobalt=vec3f(0.027,0.053,0.43);
    let breath=0.5+0.47*sin(0.69*t);
    let side=sign(p.x);
    let look=sin(0.29*t)+0.69*s.poise.x;
    let x=abs(p.x);
    let y=p.y;
    let v=vec2f(x,y);
    let range=length(v);
    let note=height(123.*satur(0.71*x+0.29*abs(y)),0);
    let beat=front(0u,vec4f(range*0.39),0.23,0.47,side*0.69);
    let snap=front(4u,vec4f(x*0.39),0.31,0.21,side*0.69);
    let scroll=vec2f(x-0.43*y+0.063*sin(6.71*y-0.41*t),y);
    let air=weaveCloud(scroll*vec2f(7.91,2.13));
    let cane=pin(sin(scroll.x*11.+air*1.91+0.29*t),0.29);
    let shaft=pin(x-0.89,0.37);
    var c=ink+cobalt*sq(air)*0.31+pool*shaft*(0.37+note+cane)*sq(air);
    let m=edition(175.)+side*0.19;
    let seed=vec2f(1.93*m,-3.71*m);
    let low=weaveCloud(9.1*v+seed);
    let locks=vec2f(v.x-0.39*y,v.y+0.39*x*x);
    let fur=weaveCloud(locks*vec2f(29.,119.)+vec2f(low,1.31*low)+seed);
    let flicker=weaveCloud(v*vec2f(13.3,41.)+seed);
    let ears=turn(v-vec2f(0.573,0.479),0.71-0.11*breath);
    let ear=oval(ears,vec2f(0.147,0.211));
    let earLight=pin(ear+0.041,0.017)*pin(ears.y-0.137,0.083);
    let felt=ink+bone*earLight*sq(fur)+rust*sq(fur)*(0.11+0.43*beat);
    c=mix(felt,c,smoothstep(-aa,aa,ear))+pool*pin(ear,0.007)*(0.41+snap);
    let head=oval(v-vec2f(0.,0.141),vec2f(0.69,0.61));
    let cheek=oval(turn(v-vec2f(0.391,-0.137),0.79),vec2f(0.47,0.33));
    let chin=oval(v-vec2f(0.,-0.51),vec2f(0.274,0.153+0.019*breath));
    let jowl=oval(v-vec2f(0.137,-0.373),vec2f(0.253,0.21));
    let skull=roundJoin(min(chin,jowl),roundJoin(head,cheek,0.093),0.081);
    let face=skull+0.11*(fur-0.5)+0.037*(flicker-0.5);
    let bridge=1.-smoothstep(0.103,0.229,x-0.069*y);
    let arch=0.071+0.53*x+0.027*sin(6.71*x);
    let brow=pin(y-arch,0.039)*pin(x-0.27,0.21);
    let beard=0.5+0.47*tanh(23.*(-y-0.039-0.11*cos(x*11.1)));
    let tuft=pin(abs(y-0.047)-0.17,0.093)*pin(x-0.61,0.21);
    let ruff=max(beard*(1.-bridge)*pin(x-0.39,0.21),tuft);
    let ember=0.23+0.37*low+0.31*fur+0.29*note;
    let base=mix(rust,flame,ember);
    let white=satur(0.57*ruff+brow+0.19*pin(face+0.073,0.053));
    var coat=mix(base,bone,white);
    let warp=0.57*low+0.21*flicker+0.17*fur;
    let crown=sin(49.1*y+2.1*cos(9.71*x+1.13*y)+5.31*warp);
    let cheekLine=sin(47.7*(y+0.83*x-0.57*x*x)+6.31*warp);
    let cut=sin(43.7*x+2.31*y+1.71*sin(11.3*y)+4.71*warp);
    let bough=mix(cheekLine,cut,smoothstep(0.079,0.39,y));
    let angle=mix(bough,crown,smoothstep(0.21,0.43,y+0.21-0.63*x));
    let nearEye=length(v-vec2f(0.29,0.12));
    let eyeLine=0.17+0.13*sin(7.31*y);
    let streak=pin(x-eyeLine,0.029)*pin(y+0.019,0.21);
    let stripes=smoothstep(-0.17,0.17,angle+warp-0.53+0.093*beat);
    let clean=smoothstep(0.071,0.19,nearEye)*(1.-bridge*(1.-smoothstep(0.17,0.41,y)));
    let light=0.37+0.61*fur+0.37*beat;
    coat=mix(coat,ink+pool*sq(fur)*0.17,max(streak,stripes*clean));
    let slit=pin(y-0.21-0.039*sin(0.63*t)-0.19*x,0.21);
    let beam=pin(p.x-0.41*sin(0.31*t)-0.47*y,0.31);
    let shade=0.11+0.43*slit+0.57*beam;
    coat*=light*shade;
    coat+=pool*pin(face+0.031,0.037)*(0.19+0.31*note);
    if nearEye<0.27 {coat=bengalEye(v,coat,look*side,beat+snap,aa);}
    let whiskers=fract(17.3*v+vec2f(y*7.,-x*3.7)+0.63*fur)-0.5;
    let pore=pin(length(whiskers),0.13);
    let pad=bone*sq(0.39+0.57*fur)*(1.-pore)*pin(jowl+0.093,0.11)*shade;
    let mouth=max(jowl,-y-0.57);
    coat=mix(pad+rust*0.049,coat,smoothstep(-0.081,0.031,mouth));
    coat*=1.-0.93*pin(jowl,0.011)*smoothstep(0.37,0.49,-y);
    let nose=-roundJoin(-y-0.203-0.69*x*x, y+0.357-0.71*x,0.039);
    let nostril=oval(turn(v-vec2f(0.109,-0.261),-0.39),vec2f(0.057,0.019));
    let velvet=mix(ink,rust*sq(fur)*(0.47+slit),smoothstep(-aa,aa,nostril));
    coat=mix(velvet,coat,smoothstep(-0.013,0.029,nose))+flame*0.13*pin(nose,0.007)*sq(fur);
    coat*=1.-0.91*pin(x,0.009)*pin(y+0.437,0.119);
    let neck=pin(y+0.89,0.67)*pin(x-0.51,0.47)*smoothstep(0.073,0.47,-y);
    c+=neck*(0.053+0.47*fur)*(pool+rust*(1.-stripes));
    c=mix(coat,c,smoothstep(-0.081,0.043,face));
    c+=pool*pin(face,0.013)*(0.11+0.43*snap);
    for(var i=0;i<6;i++){
        let n=f32(i);
        let u=x-0.21+0.057*sin(n*3.71);
        let y0=-0.317-0.023*n+0.097*sin(n*2.71)*u;
        let curve=y0+u*(0.39-0.043*n+0.053*breath)-u*u*(0.21+0.083*n);
        let line=pin(y-curve,0.0021+0.19*aa);
        let mask=smoothstep(0.,0.17,u)*(1.-smoothstep(0.17,1.01,u));
        c+=bone*line*mask*(0.21+0.69*snap);
    }
    return expose(q,c);
}
