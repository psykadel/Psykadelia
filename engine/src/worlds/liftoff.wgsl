// Space race silkscreen. Seen from the chase plane, the two strap-on
// motors frame the shock diamonds at the throat of the main exhaust.
fn liftoffTilt()->f32 {
    return -0.49-0.27*sin(0.23*s.orbit.x+edition(188.)*2.31)+0.093*s.pose.x;
}
fn liftoffCentre()->vec2f {
    return vec2f(0.13+0.17*cos(0.31*s.orbit.x),0.11+0.097*sin(0.61*s.orbit.x)+0.057*s.pose.y);
}
fn liftoffFold(x:f32,z:f32,note:f32)->Fold {
    let u=abs(x);
    let w=x*(0.41+0.39*z)+0.071*sin(7.*u-1.39*s.orbit.x)*u;
    let y=-0.37-1.09*u+0.53*note+0.41*z;
    let v=liftoffCentre()+turn(vec2f(w,y),liftoffTilt());
    return Fold(v,0.51-0.29*z,3.91*u-2.31*z);
}
fn liftoffOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let h=-1.47+u*2.61;
    let v=vec2f(0.51+0.19*k+0.31*note+scatter+0.17*h,h);
    return liftoffCentre()+turn(v,liftoffTilt());
}
fn liftoffCumulus(v:vec2f,light:f32,ink:vec3f)->vec3f {
    let p=vec2f(1.71*v.x,v.y*(1.53+0.21*sign(v.x))+0.31*sign(v.x));
    let row=floor(p.y);
    let u=fract(p.y)-0.5;
    let id=seedAt(vec2f(row,sign(p.x)));
    let x=abs(p.x)-2.47+1.41*id;
    let d1=length(vec2f(min(0.,x),u))-0.211-0.197*id;
    let d2=length(vec2f(x+0.39*id,u-0.079))-0.213;
    let d3=length(vec2f(x-0.23,u+0.21))-0.263;
    let grain=weaveCloud(p*9.);
    let cap=min(d1,min(d2,d3))+0.063*(grain-0.5);
    let shadow=pin(cap+0.13,0.037);
    let edge=(1.-smoothstep(0.43,0.499,abs(u)))*smoothstep(0.19,0.61,id);
    let hot=vec3f(1.13,0.43,0.21);
    let cool=vec3f(0.27,0.31,0.61);
    let cloud=mix(cool,hot,light)*sq(0.41+0.53*grain+0.21*u);
    let sun=hot*pin(cap,0.027)*(0.51+light);
    return mix(ink,cloud*(1.-0.61*shadow)+sun,edge*(1.-smoothstep(-0.047,0.071,cap)));
}

@fragment fn liftoff(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,183u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let aa=fieldPixel();
    let p=turn(q.p-liftoffCentre(),-liftoffTilt());
    let black=vec3f(0.003,0.013,0.037);
    let navy=vec3f(0.011,0.073,0.213);
    let sky=vec3f(0.029,0.29,0.49);
    let blue=vec3f(0.071,0.83,1.61);
    let frost=vec3f(0.89,1.33,1.61);
    let red=vec3f(1.19,0.063,0.019);
    let flame=vec3f(1.61,0.39,0.037);
    let gold=vec3f(1.73,0.97,0.23);
    let bone=vec3f(1.29,1.19,0.87);
    let x=abs(p.x);
    let y=p.y;
    let z=-y-0.367;
    let side=tanh(q.p.x);
    let boost=front(0u,vec4f(abs(z)*0.53),0.31,0.41,side);
    let high=front(4u,vec4f(x*0.53),0.23,0.29,side);
    let snap=front(2u,vec4f(0.47*abs(y)),0.31,0.37,side);
    let voice=height(123.*satur(x*0.91),0);
    let speed=0.81+0.19*sin(t*0.19);
    let space=0.5+0.49*sin(0.197*t+1.71*edition(188.));
    let far=vec2f(p.x,p.y+0.137*t);
    let haze=weaveCloud(far*vec2f(3.73,1.13));
    let paper=weaveCloud(73.*p);
    let dawn=pin(y+0.91,0.71);
    var c=mix(navy,sky,satur(0.43-0.41*y+0.29*haze))*(0.97-0.83*space);
    c+=red*sq(dawn)*haze*0.71+frost*dust(far*11.,t)*(0.31+space+high);
    let trail=vec2f(21.*p.x,2.71*(y+t));
    let tails=pin(fract(trail.x)-0.5,0.057)*pin(fract(trail.y)-0.5,0.17);
    c+=frost*tails*smoothstep(0.79,0.97,seedAt(floor(trail)))*(speed+high);
    let layer=liftoffCumulus(p+vec2f(0.,0.47*t),dawn,c);
    c=mix(layer,c,0.11+0.81*space);
    let near=liftoffCumulus(p*0.73+vec2f(0.,0.93*t),dawn+0.27*voice,c);
    c=mix(near,c,0.23+0.71*space);
    let cloud=weaveCloud(vec2f(11.*p.x,4.71*(z-1.39*t)));
    let plume=max(0.,z);
    let amp=0.71+0.53*boost+0.39*voice;
    let width=0.089+plume*(0.21+0.11*cloud+0.11*amp);
    let fire=x/width+0.39*(cloud-0.5);
    let hot=pin(fire,0.71)*smoothstep(-0.11,0.03,z);
    let tail=pin(plume,0.41+0.17*amp);
    let billow=weaveCloud(p*7.31+vec2f(0.,3.91*t));
    let smoke=pin(fire-1.03,0.63)*sq(billow)*smoothstep(0.,0.53,z);
    c+=flame*hot*amp*0.69+bone*smoke*amp*0.81;
    c+=gold*hot*amp*tail*sq(0.39+cloud);
    let throat=abs(fract(z*5.31)-0.5)*1.61+x/(0.073+0.031*plume);
    let shock=pin(throat-0.91,0.17);
    let diamond=(1.-smoothstep(0.83,1.17,throat))+shock;
    let burn=pin(z-0.13,0.17)*smoothstep(-0.01,0.031,z);
    let flue=pin(x,0.091);
    c=mix(c,blue*(0.37+0.31*cloud)+frost*diamond*(0.71+boost),flue*burn);
    c+=frost*diamond*burn*(0.31+high);
    let finSide=0.169-0.93*(y+0.19);
    let fin=max(max(x-0.231,x-finSide),-y-0.33+0.11*(0.237-x));
    let dark=0.39+0.39*paper;
    let line=pin(x-0.219,0.005);
    let rib=red*(0.37*dark+0.21*snap)+bone*line;
    c=mix(rib,c,smoothstep(-aa,aa,fin));
    let pod=x-0.141;
    let housing=abs(pod)-0.041+0.91*sq(max(0.,y+0.071));
    let booster=max(housing,-y-0.329);
    let grille=pin(sin(119.*y),0.43+aa*71.)*pin(y+0.211,0.073);
    let alloy=mix(navy,bone,0.11+0.57*pin(pod+sign(p.x)*0.013,0.011));
    let gas=pin(pod,0.029+0.053*plume)*pin(z,0.21)*smoothstep(-0.053,-0.01,z);
    c+=blue*gas*(0.79+boost+cloud);
    c=mix(alloy*(0.81-0.47*grille)+flame*pin(y+0.29,0.009),c,smoothstep(-aa,aa,booster));
    let bell=max(x-0.093-0.31*z,abs(z+0.041)-0.041);
    c=mix(black+blue*pin(z,0.009)*amp,c,smoothstep(-aa,aa,bell));
    let cone=x-0.103+0.29*smoothstep(0.091,0.19,y)*0.103+0.97*sq(max(y-0.371,0.));
    let hull=max(cone,-0.301-y);
    let reflection=0.041+0.63*pin(p.x+0.041,0.053)+0.13*paper;
    let band=abs(y+0.147)-0.047;
    let stripe=abs(fract(17.71*p.x+0.5)-0.5)-0.213;
    let mark=min(max(band,stripe*0.053),abs(y-0.091)-0.019);
    let paint=mix(red,bone,smoothstep(-aa,aa,0.433-y));
    var shell=mix(black,paint,smoothstep(-aa,aa,mark))*reflection;
    shell*=1.-0.43*pin(sin(143.*y),0.31+71.*aa)*pin(y-0.161,0.051);
    shell+=blue*pin(p.x-0.057,0.007)*pin(y+0.073,0.21)*0.17;
    shell+=gold*pin(y+0.251,0.007)*(0.79+boost);
    shell+=blue*pin(hull,0.003)*(0.13+0.71*high);
    let port=length(p-vec2f(0.,0.337));
    shell=mix(navy*(0.59+0.31*reflection)+blue*pin(port-0.017,0.003),shell,smoothstep(0.023-aa,0.023+aa,port));
    shell+=gold*pin(port-0.027,0.005);
    shell+=frost*pin(length(p-vec2f(-0.009,0.343)),0.005);
    let seam=pin(x,0.017)*smoothstep(-0.071,0.31,-y);
    c=mix(mix(shell,navy*dark,seam),c,smoothstep(-aa,aa,hull));
    c+=gold*dust(p*vec2f(17.,7.)+vec2f(0.,11.71*t),t)*hot;
    c+=flame*pin(length(p+vec2f(0.,0.39)),0.13)*amp*0.31;
    return expose(q,c);
}
