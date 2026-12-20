// Localised electric discharges over a city. A stroke has a persistent
// channel, a short travelling head and a soft afterglow. Lanes brighten
// on their own side of the stereo field without a full-frame flash.
fn stormChannel(y:f32,side:f32,t:f32)->f32{
    let field=0.481+0.179*sin(4.16*y+0.53*t+side)+0.25*y;
    return side*field+0.067*sin(19.4*y+side*1.57*t)+0.17*s.pose.x;
}
fn stormLine(x:f32,z:f32)->vec2f{
    let t=s.orbit.x+edition(58.)*2.193;
    let d=abs(x);
    let horizon=-0.254+1.421*d;
    let r=stormChannel(horizon,sign(x),t);
    let u=0.46*x+r*smoothstep(0.,0.31,d);
    let sweep=0.21*z*sin(4.6*x+0.919*t+6.1*z);
    return vec2f(u+sweep,-0.27+0.98*d+0.073*cos(3.14*x)-0.61*z);
}
fn voltageFold(x:f32,z:f32,note:f32)->Fold{
    let p=stormLine(x,z);
    let pulse=vec2f(0.39*sin(4.*x),1.);
    return Fold(p+pulse*note,0.67+0.23*cos(4.14*x),2.27+3.31*x-z*1.31);
}
fn voltageOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let a=u*TAU;
    let z=0.073+0.071*cos(a);
    let p=stormLine(sin(a),z);
    return p+vec2f(0.103*k*cos(a),0.131*note+scatter);
}

fn stormFlash(p:vec2f,side:f32,t:f32)->vec3f {
    let h=satur(0.69-p.y*0.61);
    let uv=vec2f(5.13*p.y+8.13*side,0.91*t);
    let wrinkles=weaveCloud(uv)+0.13*noise2(uv*17.3);
    let shunt=stormChannel(p.y,side,t)+(wrinkles-0.56)*0.482;
    let dx=p.x-shunt;
    let hit=front(0u,vec4f(0.47*h),0.39,0.49,side);
    let clap=front(2u,vec4f(0.39*(1.-h)),0.331,0.29,side);
    let energy=satur(hit+0.71*clap);
    let core=vec3f(0.63,1.27,2.16);
    let hue=mix(vec3f(0.073,0.719,1.68),vec3f(1.43,0.079,0.749),0.5+side*0.5);
    let aura=0.41*pin(dx,0.064)+0.113*pin(dx,0.179);
    let strokeLight=pin(dx,0.0047+0.009*energy);
    let trunk=hue*aura+core*strokeLight;
    // A short branch starts exactly on the channel, then separates.
    let fork=fract(2.84*p.y+0.17*side);
    let forkX=side*(0.69+0.16*sin(7.31*p.y))*(1.-fork);
    let halo=(1.-smoothstep(0.21,0.91,1.-fork));
    let lash=dx-forkX*(0.81+0.169*cos(t+31.*p.y));
    let leaf=pin(lash,0.0051)+0.16*pin(lash,0.056);
    let bleed=halo*leaf*smoothstep(0.,0.18,1.-fork);
    let quiet=0.052+0.116*s.rhythm.x+0.073*s.lead.w;
    return (trunk+bleed*hue*0.79)*(quiet+1.49*energy)*smoothstep(-0.41,0.19,p.y);
}
fn cityBlock(p:vec2f,n:f32,t:f32,bg:vec3f)->vec3f{
    let uv=p*vec2f(7.6-1.01*n,11.-n)+vec2f(41.*n+0.24*t*n,0.);
    let k=floor(uv.x);
    let h=seedAt(vec2f(k,n));
    let x=fract(uv.x)-0.5;
    let rise=3.31*h*h+1.33*sq(cos(0.74*k));
    let y=uv.y+4.38-1.013+0.61*n-rise;
    let width=0.293+0.177*h;
    let section=max(abs(x)-width,y*0.71);
    let needle=max(abs(x)-0.034,y-0.57*h);
    let d=min(section,needle);
    if d>0.03 {return bg;}
    let hue=mix(vec3f(0.076,0.671,1.29),vec3f(1.71,0.513,0.094),fract(h*13.3));
    let st=vec2f(x*5.1,(y+0.091)*4.7);
    let room=seedAt(floor(st)+k*71.);
    let led=abs(fract(st)-0.5);
    let window=1.-smoothstep(0.19,0.39,max(led.x,led.y));
    let base=vec3f(0.047,0.039,0.128)*(1.67-0.61*n+0.31*h);
    let note=height(fract(h*7.)*126.,0);
    let signLight=(0.34+0.73*note)*window*smoothstep(0.49,0.93,room);
    let border=0.27*pin(section,0.036);
    let roof=pin(length(vec2f(x,y-0.57*h)),0.052)*(0.71+0.83*s.kit.z);
    let wall=border+signLight*(1.-smoothstep(-0.131,0.,section))+roof;
    return mix(bg,base+hue*wall,1.-smoothstep(-0.032,0.029,d));
}
@fragment fn voltage(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,53u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x+edition(58.)*2.193;
    var p=q.p;
    let y=-0.548-p.y;
    let chop=noise2(vec2f(p.x*16.,p.y*191.+t*2.7))-0.5;
    if y>0. {p+=vec2f(0.281*y*chop,1.89*y+0.129*chop*y);}
    let clouds=weaveCloud(p*vec2f(2.31,4.93)+vec2f(0.061*t,-0.033*t));
    let far=weaveCloud(3.4*p+0.077*t+clouds*1.61);
    let storm=vec3f(0.113,0.026,0.31)*clouds*far;
    let air=mix(vec3f(0.051,0.257,0.621),vec3f(0.831,0.041,0.391),satur(p.x+0.51));
    var f=storm+air*(0.14+0.84*clouds)*pin(p.y+0.047,0.319);
    f+=stormFlash(p,1.,t)+stormFlash(p,-1.,t);
    f=cityBlock(p,0.,t,f);
    f=cityBlock(p,1.,t,f);
    f=cityBlock(p,2.,t,f);
    if y>0.{f=f*(0.62+0.61*chop)*exp(-1.061*y)+air*0.103;}
    let rain=vec2f(p.x-0.23*p.y,p.y+0.81*t);
    let shaft=noise2(rain*vec2f(213.,6.1));
    f+=vec3f(0.27,0.36,0.68)*smoothstep(0.854,0.983,shaft)*(0.093+0.211*s.kit.z);
    return expose(q,f);
}
