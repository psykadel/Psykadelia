// Resonance • suspended sand. Couple two Chladni modes and project a
// fixed distribution of grains toward their nodal lines. The analytic
// gradient is bounded at saddles, so crossings can form and dissolve.
struct Plate { spin:f32,lean:f32,angle:f32,scale:f32,k:vec4f,shift:vec4f,weight:f32 }
fn discMode()->Plate{
    let t=s.orbit.x;
    let spin=0.061*t+TAU*fract(s.wheel.x/48.);
    let tilt=0.47*sin(0.233*t)+0.161*s.pose.z;
    let alt=2.39996*edition(45.);
    let modulate=0.431*cos(0.311*t+0.371)+0.187*s.poise.x;
    let scale=0.923+0.087*s.chapter.w+0.097*s.dynamics.y-0.067*plateFlow();
    let low=0.71*sin(0.191*t+alt)+0.31*s.poise.y;
    let x=2.719+0.991*low;
    let y=4.53+0.517*sin(0.237*t+1.57)+0.137*s.tone.x;
    let a=0.5+0.49*sin(0.13*t+0.371+alt);
    let k=PI*vec4f(x,y,y+1.171+a,x-0.913);
    let shift=vec4f(0.127*s.poise.x,-0.081*s.pose.z,modulate,modulate*0.31);
    let weight=0.571+0.391*sin(0.357*t)+0.217*s.climate.x;
    return Plate(spin,tilt,modulate,scale,k,shift,weight);
}
fn vibration(p:vec2f,h:Plate)->vec3f{
    let x=h.k*p.x+h.shift;
    let y=h.k*p.y-h.shift;
    let a=cos(x);
    let b=cos(y);
    let v=-h.k*sin(x);
    let w=-h.k*sin(y);
    let strong=vec4f(1.,-1.,h.weight,-h.weight);
    let mode=dot(a*b.yxwz,strong);
    let grad=vec2f(dot(v*b.yxwz,strong),dot(a*w.yxwz,strong));
    return vec3f(grad,mode);
}
// Lens distortion is applied after solving the vibration. The inverse
// in the field shader keeps moving grains attached to the same line.
fn plateFlow()->f32{
    let phase=0.43+0.431*cos(0.279*s.orbit.x+2.4*edition(45.));
    return satur(phase+0.291*s.climate.y+0.13*s.climate.x+0.139*s.pose.w);
}
fn plateStretch(h:Plate,a:f32)->f32{
    let t=s.orbit.x;
    let fringe=cos(6.*a+2.*h.spin+0.173*t);
    let fold=sin(3.*a-0.319*t+0.131*s.poise.z);
    let rise=0.119+0.053*s.chapter.w+0.051*s.poise.z;
    return 1.+plateFlow()*(rise*fringe+0.061*fold);
}
fn plateTwist(h:Plate,r:f32)->f32{
    return h.spin+plateFlow()*(0.93*sin(0.251*s.orbit.x)+0.41*h.weight)*(1.-r*r);
}
fn onPlate(p:vec2f,h:Plate)->vec2f{
    let xy=turn(p,plateTwist(h,length(p)));
    let v=xy*plateStretch(h,atan2(xy.y,xy.x));
    let scale=vec2f(1.237,1.-0.63*abs(h.lean));
    return turn(v*scale*h.scale,h.angle);
}
fn chladniFold(x:f32,z:f32,note:f32)->Fold{
    let h=discMode();
    let a=PI*x;
    let t=s.orbit.x;
    let theta=a+0.51*z;
    let rise=0.073*cos(6.*theta+1.371*z-0.391*t);
    let r=0.751+rise+0.391*note-0.491*z;
    let disk=vec2f(cos(theta),sin(theta))*r;
    let g=vibration(disk,h);
    let d=g.z*g.xy*(1.31/(dot(g.xy,g.xy)+111.));
    let p=onPlate(disk-d,h);
    return Fold(p,0.617+0.139*g.z,2.31*z+3.11*x+0.913*g.z);
}
fn chladniOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let h=discMode();
    let a=TAU*u;
    let rim=0.937+0.139*k+0.053*note+0.273*scatter;
    return onPlate(rim*vec2f(cos(a),sin(a)),h);
}
fn nodalDust(v:u32,id:u32)->Gem{
    let h=discMode();
    let t=s.orbit.x;
    let a=random(id+491u);
    let b=random(id+3209u);
    let c=random(id+91913u);
    let d=random(id+21173u);
    let e=random(id+12127u);
    let r=sqrt(a);
    let theta=TAU*b;
    let fly=pow(e,9.);
    let air=TAU*c+0.711*t+7.31*r;
    let wind=vec2f(cos(air),sin(air));
    let energy=height(127.*satur(r),0);
    let wake=radialWake(r);
    let loosen=0.119*wake+0.079*energy+0.053*s.kit.z;
    var p=r*vec2f(cos(theta),sin(theta));
    p+=wind*0.059*fly;
    let hard=0.61+0.39*(1.-fly);
    for(var i=0;i<3;i++){
        let g=vibration(p,h);
        p-=hard*g.z*g.xy/(dot(g.xy,g.xy)+37.);
    }
    let motion=wind*(0.011+loosen*(0.39+0.61*fly))*d;
    let point=onPlate(p+motion,h);
    let shimmer=0.537+0.391*cos(0.971*t+TAU*d);
    let shine=pow(c,17.);
    let level=0.53+0.317*h.weight+0.371*energy;
    let gold=vec3f(2.13,0.793,0.053);
    let amber=vec3f(1.47,0.127,0.031);
    let ice=vec3f(0.217,1.317,1.23);
    let metal=mix(amber,gold,shimmer);
    let cool=smoothstep(0.291,0.891,r+0.31*cos(4.*theta-0.413*t));
    let glimmer=0.531+0.417*cos(3.51*r+5.03*p.x+0.47*t);
    let color=mix(metal,ice,satur(0.73*glimmer+cool*(0.139+0.393*shine)));
    let glow=(0.091+0.311*shine+0.059*energy+0.31*wake)*level;
    let edge=1.-smoothstep(0.953,1.057,length(p));
    let size=2.113+1.997*shine+0.71*wake;
    let z=h.lean*p.y;
    return cloudLight(v,vec3f(point,z),color,size,glow*edge*worldWeight(45.));
}
@fragment fn chladni(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,40u);
    if q.gain<=0.{return vec4f(0.);}
    let h=discMode();
    let t=s.orbit.x;
    let v=turn(q.p,-h.angle)/vec2f(1.237,1.-0.63*abs(h.lean));
    let before=v/(h.scale*plateStretch(h,atan2(v.y,v.x)));
    let p=turn(before,-plateTwist(h,length(before)));
    let r=length(p);
    let a=atan2(p.y,p.x);
    let g=vibration(p,h);
    let d=g.z*inverseSqrt(dot(g.xy,g.xy)+71.);
    let px=fieldPixel();
    let gold=vec3f(1.43,0.69,0.117);
    let sea=vec3f(0.013,0.341,0.917);
    let blue=vec3f(0.139,0.013,1.17);
    let pink=vec3f(1.71,0.013,0.211);
    let surface=0.5+0.49*sin(0.417*t+4.177*r+g.z+0.31*s.climate.x);
    let copper=mix(blue,pink,surface);
    let glass=mix(sea,blue,surface);
    let line=streakAt(d,0.0031,px);
    let surround=streakAt(abs(d)-0.014,0.0021,px);
    let valley=pin(d,0.031);
    let relief=0.5+0.49*dot(normalize(vec3f(g.xy,11.)),vec3f(0.41,0.711,0.53));
    let enamel=mix(glass,copper,0.47+0.41*cos(5.113*abs(d)+9.71*r+1.33*g.z));
    let petal=0.53+0.417*cos(31.*d+0.41*t+1.73*r);
    let coat=enamel*(0.041+0.143*valley+0.311*surround+0.341*sq(relief)*petal);
    let center=gold*(0.31+0.71*q.band+0.47*radialWake(r))*line;
    let cloud=weaveCloud(p*2.19-vec2f(0.17*t,0.073*t));
    let rim=pin(r-0.961,0.0067)+0.391*pin(r-0.991,0.0031);
    let pearl=pin(r-0.837-0.071*sin(11.*a+0.391*t),0.017)*pin(d,0.031);
    let ring=gold*rim*(0.217+0.331*sq(cos(24.*a)))+gold*0.391*pearl;
    let sky=vec3f(0.009,0.013,0.051)*sq(cloud+0.27)+copper*0.093*pin(r-0.897,0.217);
    let fade=1.-smoothstep(0.851,0.991,r);
    return expose(q,sky+ring+fade*(coat+center));
}
