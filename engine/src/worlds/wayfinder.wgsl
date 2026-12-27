// Looking past a curved sail toward the rising places of the stars.
// The ocean swells carry a second, broken image of the celestial arcs.
// The sky turns independently of the boat's slow pitch and roll.
fn wayfinderBank()->f32 {
    return 0.079*sin(0.73*s.orbit.x+1.31*edition(176.))+0.049*s.pose.x;
}
fn wayfinderSea(x:f32)->f32 {
    return -0.23+0.039*sin(0.79*s.orbit.x)+0.021*s.pose.z-0.027*x*x;
}
fn wayfinderFold(x:f32,z:f32,note:f32)->Fold {
    let w=1.83*x+0.21*z;
    let height=wayfinderSea(w)-0.87*z+0.47*note+z*0.093*sin(17.31*x+0.81*s.orbit.x);
    return Fold(turn(vec2f(w,height),wayfinderBank()),0.47+0.23*z,w*3.71+z);
}
fn wayfinderPole()->vec2f {
    return vec2f(0.37+0.093*sin(0.27*s.orbit.x),-0.073+0.047*s.poise.y);
}
fn wayfinderOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=PI*u;
    let r=0.83+0.17*k+0.39*note+scatter;
    let p=wayfinderPole()+r*vec2f(cos(a),sin(a));
    return turn(p,wayfinderBank());
}

fn wayfinderSky(p:vec2f,above:f32,t:f32,aa:f32)->vec3f {
    let v=p-wayfinderPole();
    let r=length(v);
    let az=atan2(v.y,v.x);
    let ruby=vec3f(0.91,0.063,0.173);
    let night=vec3f(0.017,0.007,0.113);
    let azure=vec3f(0.013,0.39,0.91);
    let sky=vec3f(0.23,0.79,1.41);
    let star=vec3f(1.51,1.31,0.89);
    let halo=pin(above,0.21);
    let dustLane=pin(p.x-0.113-0.79*p.y,0.39);
    let vapour=weaveCloud(3.11*p+vec2f(0.071*t,1.31));
    let grain=weaveCloud(23.*p+vapour);
    var c=night+azure*sq(vapour)*(0.13+0.51*dustLane)+ruby*halo*sq(grain);
    c+=star*(0.13*sq(halo)+dustLane*sq(grain)*sq(vapour)*0.53);
    let spin=0.093*t;
    c+=sky*dust(turn(v,-spin)*21.,t)*2.19;
    c+=star*dust(turn(v,-spin)*43.,t)*(0.79+1.71*dustLane);
    let path=r*29.31;
    let lane=floor(path);
    let id=seedAt(vec2f(lane,31.19));
    let alpha=az-TAU*id-spin;
    let along=2.*sin(0.5*alpha)*r;
    let across=(fract(path)-0.5)*0.03412+0.013*(id-0.5);
    let pitch=height(127.*id,0);
    let call=front(4u,vec4f(0.39*id),0.21,0.31,tanh(v.x));
    let span=0.079+0.29*id+0.19*pitch;
    let tail=pin(along,span)*(0.61-0.39*tanh(17.*sin(alpha)));
    let arc=pin(across,0.0013+0.31*aa)*tail;
    let lamp=pin(length(vec2f(across,along)),0.003+0.009*sq(id));
    let beam=pin(along,0.003)*pin(across,0.013)*sq(id);
    let trail=mix(azure,star,id)*(0.37+1.31*pitch+1.13*call);
    c+=trail*(0.79*arc+1.43*lamp+beam);
    let centre=pin(r,0.039);
    let cross=pin(v.x,0.003)*pin(v.y,0.19)+pin(v.y,0.003)*pin(v.x,0.19);
    c+=star*(centre+0.73*cross)*(0.47+s.lead.z+0.39*call);
    return c;
}

@fragment fn wayfinder(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,171u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let aa=fieldPixel();
    let p=turn(q.p,-wayfinderBank());
    let ink=vec3f(0.011,0.003,0.027);
    let green=vec3f(0.003,0.29,0.31);
    let aqua=vec3f(0.073,1.37,1.31);
    let copper=vec3f(0.87,0.19,0.043);
    let sun=vec3f(1.47,0.83,0.29);
    let water=wayfinderSea(p.x);
    let y=p.y-water;
    let depth=max(0.,-y);
    let drift=0.17*t;
    let face=vec2f(p.x*1.61,log(0.039+depth)*1.31-drift);
    let swell=weaveCloud(face*vec2f(2.13,4.71));
    let foam=weaveCloud(face*vec2f(9.11,29.31)+swell);
    let wave=depth*(swell-0.43+0.63*(foam-0.5));
    var sky=p;
    if y<0. {sky=vec2f(p.x+wave,water-y+wave*0.47);}
    let night=wayfinderSky(sky,abs(y),t,aa);
    let beat=front(0u,vec4f(depth*0.53),0.31,0.47,tanh(p.x));
    let ripple=pin(sin(37.*face.y+7.9*swell),0.21)*sq(foam);
    let white=smoothstep(0.63,0.87,0.47*swell+0.53*foam);
    let flash=0.23+0.31*sq(foam)+0.47*beat;
    var sea=ink+night*(0.37+0.73*foam)+green*sq(swell);
    sea+=aqua*(0.43*ripple+white)*flash*smoothstep(0.,0.11,depth);
    var c=mix(sea,night,smoothstep(-aa,aa,y));
    c+=sun*pin(y,0.007)*(0.053+0.39*beat);
    // The mast stays with the viewer. The cloth swells between
    // its spars and the lashings take the light one at a time.
    let v=q.p+vec2f(1.13,-0.31);
    let height=v.y+0.81;
    let belly=sin(2.03*height);
    let wind=0.13+0.073*sin(0.71*t)+0.039*s.poise.z;
    let sheet=v.x-0.27*height-wind*belly;
    let spar=v.x+0.17*height;
    let d=max(max(-spar,sheet),-height);
    let thread=pin(sin(59.*v.y+3.71*v.x),0.29);
    let weave=weaveCloud(v*vec2f(71.,23.));
    let rim=pin(sheet+0.031,0.017);
    let chine=pin(sin(31.*height+21.*abs(sheet+0.13)),0.27)*pin(sheet+0.13,0.091);
    let glow=height*(0.13+0.21*weave+0.071*thread);
    let cloth=ink+copper*glow*(0.43+sq(belly))+sun*(0.23*chine+0.29*rim);
    c=mix(cloth,c,smoothstep(-aa,aa,d));
    let mast=abs(spar)-0.021;
    let rope=abs(v.x+1.21-1.31*height)-0.0047;
    let stay=abs(v.x+0.69-0.83*height)-0.0031;
    let cord=min(mast,min(rope,stay));
    c=mix(ink,c,smoothstep(-aa,aa,cord));
    c+=sun*pin(cord,0.0023)*(0.17+0.19*s.kit.z);
    return expose(q,c);
}
