// A shallow bowl, seen from above. The music pours gold into the
// fractures, tracing one unbroken path from the foot to the uneven lip.
// Mineral green pools in the low spots of the fired glaze.
fn kintsugiAngle()->f32 {
    return 0.37*cos(0.197*s.orbit.x+1.37*edition(183.))+0.13*s.poise.x;
}
fn kintsugiLip(a:f32)->f32 {
    return 1.031+0.023*sin(5.*a)+0.019*cos(3.*a)+0.011*sin(11.*a);
}
fn kintsugiAspect()->f32 {
    return 0.83+0.091*cos(0.31*s.orbit.x)+0.031*s.pose.z;
}
fn kintsugiFold(x:f32,z:f32,note:f32)->Fold {
    let a=PI*x+0.31*z;
    let r=kintsugiLip(a)+0.43*note-0.81*z;
    let p=vec2f(cos(a),kintsugiAspect()*sin(a))*r;
    return Fold(turn(p,kintsugiAngle()),0.47-0.27*z,3.*a+2.71*z);
}
fn kintsugiOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    let r=0.47+0.17*k+0.31*note+scatter;
    return turn(vec2f(cos(a),kintsugiAspect()*sin(a))*r,kintsugiAngle());
}

fn kintsugiFault(p:vec2f)->vec3f {
    let index=floor(p);
    let region=fract(p);
    var nearest=9.;
    var second=9.;
    var key=0.;
    for(var j=-1;j<=1;j++) {
        for(var i=-1;i<=1;i++) {
            let v=vec2f(f32(i),f32(j));
            let cell=index+v;
            let seed=vec2f(seedAt(cell+vec2f(3.,7.)),seedAt(cell+vec2f(7.,3.)));
            let u=v+0.071+0.857*seed-region;
            let d=dot(u,u);
            second=min(second,max(nearest,d));
            if d<nearest {nearest=d;key=seed.x;}
        }
    }
    return vec3f(sqrt(second)-sqrt(nearest),key,sqrt(nearest));
}
fn kintsugiReeds(p:vec2f,aa:f32)->f32 {
    let t=s.orbit.x;
    let y=p.y+0.69;
    let x=p.x+0.37-0.73*y+0.51*y*y;
    let stem=pin(x,0.009)*smoothstep(0.,0.23,y)*(1.-smoothstep(1.13,1.41,y));
    let row=floor(y*7.31);
    let dir=select(-1.,1.,i32(row)%2==0);
    let u=x*dir;
    let leaf=(fract(y*7.31)-0.5)*0.137;
    let reach=0.19+0.21*seedAt(vec2f(row,11.7));
    let along=satur(u/reach);
    let length=sin(PI*along);
    let bend=0.029*cos(2.31*row+0.51*t);
    let h=leaf-0.11*along+0.119*along*along-bend*length;
    let d=max(abs(h)-0.037*length,max(-u,u-reach));
    let blade=(1.-smoothstep(-aa,aa,d))*(1.-0.67*pin(h,0.004));
    return max(stem,blade*smoothstep(0.,0.21,y)*(1.-smoothstep(1.27,1.41,y)));
}
@fragment fn kintsugi(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,178u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let aa=fieldPixel();
    let p=turn(q.p,-kintsugiAngle())/vec2f(1.,kintsugiAspect());
    let a=atan2(p.y,p.x);
    let r=length(p);
    let ink=vec3f(0.013,0.009,0.063);
    let plum=vec3f(0.21,0.013,0.079);
    let cobalt=vec3f(0.007,0.071,0.21);
    let moss=vec3f(0.013,0.39,0.29);
    let celadon=vec3f(0.41,0.97,0.73);
    let ivory=vec3f(1.27,1.13,0.87);
    let gold=vec3f(1.43,0.61,0.043);
    let ember=vec3f(0.97,0.13,0.011);
    let surface=weaveCloud(p*3.71);
    let grit=weaveCloud(p*47.+1.31*surface);
    let lip=kintsugiLip(a);
    let d=r-lip;
    let warp=weaveCloud(vec2f(3.71*q.p.x,21.*q.p.y));
    var c=ink+plum*sq(warp)*(0.73+0.53*surface);
    c*=1.-0.61*pin(d-0.037,0.091);
    let incident=dot(p,turn(vec2f(0.71,0.71),0.21*t));
    c+=gold*pin(d-0.043,0.031)*sq(satur(incident))*0.31;
    if d>0.053 {return expose(q,c);}
    let fired=turn(p,2.31*edition(183.));
    let noise=weaveCloud(fired*13.11+0.63*surface);
    let grain=0.093*(grit-0.5)+0.17*(noise-0.5)+0.29*(surface-0.5);
    let seams=kintsugiFault(fired*1.83+vec2f(grain,0.039*cos(31.*p.x)+0.31*grain));
    let gap=seams.x;
    let spot=seams.y;
    let glaze=0.47+0.17*cos(23.*r-0.31*t)+0.27*noise;
    let ring=pin(d+0.17,0.071)*0.37+pin(r-0.53,0.31);
    let wash=mix(cobalt,celadon,satur(sq(glaze)*ring+0.19*spot));
    let herb=kintsugiReeds(fired,aa);
    let wheel=pin(sin(113.*r+3.11*grain),0.27);
    let clay=mix(wash,moss,sq(surface))*sq(0.57+0.69*grit)+ivory*0.073*wheel;
    let lead=height(127.*spot,0);
    let key=front(0u,vec4f(0.67*r),0.23,0.51,tanh(p.x));
    let spark=front(4u,vec4f(0.53*abs(1.-r)),0.23,0.27,tanh(p.x));
    let flood=0.51+0.47*cos(5.91*r-1.31*t+1.31*surface);
    let spread=0.013+0.029*grit+0.031*key;
    let goldline=1.-smoothstep(spread-aa*3.,spread+aa*3.,gap);
    let fire=mix(ember,gold,satur(flood+key))*(0.41+0.61*grit+0.43*lead);
    var bowl=mix(clay,cobalt*0.29,herb*0.91);
    bowl+=ivory*pin(d+0.021,0.013)*(0.37+0.31*grit);
    bowl*=1.-0.69*pin(gap,0.093);
    bowl=mix(bowl,fire,goldline)+ivory*pin(gap,0.017)*(0.37+spark+key);
    let sheen=pin(d+0.093,0.047)+pin(r-0.53,0.051)*0.31;
    bowl+=ivory*sheen*sq(satur(incident))*(0.61+0.39*grit);
    c=mix(bowl,c,smoothstep(-aa,aa,d))+gold*pin(d,0.007)*(0.43+spark);
    return expose(q,c);
}
