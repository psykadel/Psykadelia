// One boundary, two readings. A shoal facing the current is cut from
// the gaps of another heading downstream. The odd part of the wave
// makes the two bodies exactly complementary under a half-turn.
fn interlockLean()->f32 {
    return 0.31*sin(0.27*s.orbit.x+1.91*edition(180.))+0.071*s.poise.x;
}
fn interlockTide(x:f32)->f32 {
    return 0.17*sin(2.31*x+0.41*s.orbit.x)+0.061*sin(5.71*x-0.27*s.orbit.x);
}
fn interlockLength()->f32 {
    return 1.13+0.17*cos(0.19*s.orbit.x)+0.053*s.pose.z;
}
fn interlockWave(u:f32)->f32 {
    let a=TAU*u;
    return 0.5+0.31*sin(a)-0.091*sin(2.*a)+0.039*sin(3.*a);
}
fn interlockFold(x:f32,z:f32,note:f32)->Fold {
    let k=interlockLength();
    let u=k*1.91*x+0.073*s.orbit.x;
    let seam=interlockWave(u);
    let w=1.91*x+0.139*cos(PI*seam)/k;
    let y=interlockTide(w)+(seam-0.5)/(2.47*k)+0.47*note-0.91*z;
    return Fold(turn(vec2f(w,y),interlockLean()),0.61-0.21*z,3.73*w-2.71*z);
}
fn interlockOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let w=3.73*(u-0.5);
    let y=interlockTide(w)+0.47+0.19*k+0.31*note+scatter;
    return turn(vec2f(w,y),interlockLean());
}
fn interlockFish(st:vec2f,y:f32,dir:f32,aa:f32,glow:f32,breath:f32)->vec3f {
    let scale=seedAt(vec2f(floor(st.x+0.5),round(st.y-dir*y)));
    let u=dir*(fract(st.x+0.5)-0.5);
    let fullness=interlockWave(u);
    let h=y/fullness;
    let v=vec2f(u,y*0.41);
    let sky=vec3f(0.007,0.063,0.29);
    let silk=vec3f(0.013,0.79,0.79);
    let fire=vec3f(1.19,0.137,0.053);
    let gold=vec3f(1.37,0.71,0.17);
    let ivory=vec3f(1.43,1.13,0.73);
    let soot=vec3f(0.013,0.007,0.023);
    let side=0.5+0.5*dir;
    let hue=mix(sky,fire,side);
    let rim=mix(silk,gold,side);
    let ink=mix(soot,ivory,0.21+0.19*dir);
    let angle=0.71*s.orbit.x+scale*TAU;
    let note=height(127.*scale,0);
    let light=0.51+0.47*cos(1.31*h+angle);
    let head=0.19+0.23*h*h-0.039*y;
    let gill=pin(u-head,0.013)+0.39*pin(u-head+0.037,0.007);
    let eye=length(v-vec2f(0.341,0.041));
    let hem=pin(abs(u)-0.5,0.023);
    let spine=pin(h+0.17,0.053)*smoothstep(-0.391,0.071,u);
    let fin=pin(sin(13.*h+3.31*u+0.27*cos(angle)),0.31);
    let tail=1.-smoothstep(-0.29,-0.21,u);
    let rows=v.y*19.;
    let tiles=vec2f(12.3*(u+0.073*h*h)+0.5*floor(rows),rows);
    let local=fract(tiles)-0.5;
    let glint=pin(local.x+0.21-1.71*sq(local.y),0.17);
    let body=(1.-tail)*(1.-smoothstep(head-0.11,head,u));
    let shadow=0.53+0.37*light+0.37*glow;
    let sheen=0.19+0.31*scale+0.31*note;
    var c=hue*shadow*(0.37+0.47*breath)+rim*light*sheen;
    c+=rim*(0.47*glint*body+0.91*tail*fin+0.29*spine)*(0.49+glow);
    let cut=pin(v.y+0.037,0.004)*smoothstep(0.39,0.49,u);
    c=mix(c,ink,satur(0.71*gill+0.39*tail));
    c=mix(c,soot,0.97*max(hem,cut));
    c=mix(soot,c,smoothstep(0.031-aa,0.031+aa,eye));
    c+=ivory*pin(eye-0.039,0.006)*(0.53+0.57*glow);
    c+=gold*pin(eye,0.011)*(0.79+note);
    return c;
}

@fragment fn interlock(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,175u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=turn(q.p,-interlockLean());
    let k=interlockLength();
    let aa=fieldPixel()*k;
    let y=(p.y-interlockTide(p.x))*2.47*k+0.5;
    let x=p.x*k+0.073*t-0.139*cos(PI*y);
    let st=vec2f(x,y);
    let level=2.*fract(0.5*y+0.5)-1.;
    let d=abs(level)-interlockWave(x);
    let dir=select(-1.,1.,d<0.);
    let v=select(sign(level)-level,level,d<0.);
    let pulse=front(0u,vec4f(0.47*abs(p.y)),0.31,0.43,0.47*dir);
    let glint=front(4u,vec4f(0.47*abs(p.x)),0.23,0.23,tanh(p.x));
    let key=0.5+0.49*dir*cos(0.41*t+s.chord.x);
    var c=interlockFish(st,v,dir,aa,pulse+glint,key);
    let join=pin(d,0.037+0.71*aa);
    let paper=weaveCloud(p*37.);
    c*=0.47+0.67*paper;
    c=mix(c,vec3f(0.029,0.007,0.039),join);
    c+=vec3f(1.37,0.79,0.31)*pin(d+0.043,0.013+aa)*(0.29+glint);
    return expose(q,c);
}
