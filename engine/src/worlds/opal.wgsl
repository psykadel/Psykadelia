// Opaline • a slowly folding, six-sided, three-dimensional crystal.
// Four contractions turn the same moving octahedron into nested pearls.
// The angular gap between its families changes with the melodic register.
struct Lapis {
    axes:mat3x3f, turnA:mat3x3f, spin:f32, size:f32, ratio:f32, reach:f32
}
fn opalView()->Lapis{
    let t=s.orbit.x;
    let alt=2.39996*edition(42.);
    let spin=TAU*fract(s.wheel.z/16.)+0.081*t+alt;
    let pitch=0.471*sin(0.231*t+1.91)+0.13*s.poise.y-0.31;
    let yaw=0.361*cos(0.29*t)+0.063*s.pose.x+0.081*t;
    let turntable=mat3x3f(
        pose(vec3f(1.,0.,0.),pitch,yaw,spin),
        pose(vec3f(0.,1.,0.),pitch,yaw,spin),
        pose(vec3f(0.,0.,1.),pitch,yaw,spin));
    let theta=0.071+0.583*sin(0.171*t+alt)+0.063*s.poise.y;
    let beta=0.37+0.143*cos(0.181*t+0.71)+0.031*s.tone.x;
    let helix=0.251*cos(0.211*t+0.71)+0.17;
    let axis=mat3x3f(
        pose(vec3f(1.,0.,0.),helix,beta,theta),
        pose(vec3f(0.,1.,0.),helix,beta,theta),
        pose(vec3f(0.,0.,1.),helix,beta,theta));
    let radius=1.017+0.071*s.chapter.w+0.041*s.pose.w;
    let ratio=1.931+0.139*cos(0.217*t+alt)-0.047*s.poise.z;
    let reach=ratio-1.;
    return Lapis(turntable,axis,spin,radius,ratio,reach);
}
fn opalOrbit3(h:Lapis,a:f32,z:f32,note:f32)->vec3f{
    let t=s.orbit.x;
    let phi=a+0.317*z+0.071*t;
    let edge=0.171*sin(4.*a+1.71*z+0.317*t);
    let pulse=0.073*cos(12.*a+0.213*t-2.71*z);
    let r=(0.913+edge+0.213*note+pulse)*(1.-0.33*z);
    let d=0.39*sin(3.*a-0.33*t)-0.17*z+0.079*note;
    let pos=h.axes*vec3f(r*cos(phi),d,r*sin(phi));
    return pos*h.size*(3.71/(3.71-pos.z));
}
fn opalFold(x:f32,z:f32,note:f32)->Fold{
    let h=opalView();
    let a=PI*x;
    let jewel=opalOrbit3(h,a,z,note);
    let light=0.119+0.61*smoothstep(-0.41,0.79,jewel.z);
    return Fold(jewel.xy,light,4.91*x+0.13*s.orbit.x+z);
}
fn opalOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let h=opalView();
    let p=opalOrbit3(h,TAU*(u-0.5),k,note);
    return p.xy*(1.017+scatter);
}
fn crystalPoint(v:vec3f)->vec3f{
    let p=abs(v);
    let hi=max(p.x,p.y);
    let lo=min(p.x,p.y);
    return vec3f(max(hi,p.z),max(lo,min(hi,p.z)),min(lo,p.z));
}
fn pearlField(h:Lapis,p:vec3f)->f32{
    var q=p;
    for(var i=0;i<4;i++){
        let x=crystalPoint(q);
        q=h.turnA*(x*h.ratio-vec3f(h.reach,0.,0.));
    }
    let power=sq(h.ratio*h.ratio);
    return (length(q)-1.071)/power;
}
fn pearlNormal(h:Lapis,p:vec3f,eps:f32)->vec3f{
    let a=vec3f(1.,-1.,-1.);
    let b=vec3f(-1.,1.,-1.);
    let c=vec3f(-1.,-1.,1.);
    let d=vec3f(1.);
    let n=a*pearlField(h,p+a*eps)+b*pearlField(h,p+b*eps)
        +c*pearlField(h,p+c*eps)+d*pearlField(h,p+d*eps);
    return normalize(n+vec3f(0.000001));
}
fn pearlSky(ray:vec3f,t:f32)->vec3f{
    let a=ray.y+0.23*sin(4.137*ray.x-0.17*t)+0.071*ray.z;
    let hue=0.5+0.49*sin(5.91*ray.x+3.641*ray.z+0.17*t);
    let fire=mix(vec3f(1.93,0.573,0.051),vec3f(1.171,0.031,0.319),hue);
    let lake=mix(vec3f(0.117,0.019,1.173),vec3f(0.041,1.417,1.639),hue);
    let color=mix(lake,fire,smoothstep(-0.217,0.739,a));
    let ring=0.731*pin(a-0.419,0.093)+0.391*pin(a+0.317,0.139);
    let slot=0.831*pin(ray.x+0.61,0.111)+0.47*pin(ray.x-0.479,0.099);
    let key=0.481*ring+0.19*slot+0.13*sq(hue);
    let flare=vec3f(1.37,1.51,1.79)*ring*(0.27+0.91*slot);
    return color*(0.17+key)+flare;
}
fn opalShell(h:Lapis,p:vec3f,dir:vec3f,pixel:f32,amp:f32)->vec3f{
    let t=s.orbit.x;
    let n=pearlNormal(h,p,0.0031+pixel*2.71);
    let facing=satur(-dot(n,dir));
    let rim=sq(1.-facing);
    let light=normalize(vec3f(-0.419,0.731,0.491));
    let normal=h.axes*n;
    let view=h.axes*dir;
    let key=satur(dot(normal,light));
    let sky=pearlSky(reflect(view,normal),t);
    let cavity1=satur(14.137*pearlField(h,p+0.071*n));
    let cavity2=satur(4.871*pearlField(h,p+0.211*n));
    let occlusion=(0.157+0.841*cavity1)*(0.307+0.693*cavity2);
    let q=crystalPoint(p);
    let a=atan2(q.z,q.y+0.013);
    let grain=noise3(p*4.13+0.073*t);
    let flow=8.731*length(p)-0.341*amp+3.19*grain+2.71*a+0.191*t;
    let shell=0.5+0.49*cos(vec3f(1.71,3.91,6.12)+flow+4.171*rim);
    let pitch=0.5+0.49*cos(flow);
    let jade=mix(vec3f(0.021,0.71,0.973),vec3f(0.113,1.391,0.461),pitch);
    let ruby=mix(vec3f(1.717,0.061,0.193),vec3f(1.391,0.671,0.037),1.-pitch);
    let torch=smoothstep(0.419,0.86,q.x+0.24*sin(0.223*t));
    let tint=mix(mix(jade,ruby,torch),shell*shell,0.31);
    let bright=height(127.*satur(0.31*q.x+0.731*q.y+0.097*sin(4.*a)),0);
    let cut=0.061+0.117*sin(21.*q.x+1.317*flow)+0.061*amp;
    let vein=streakAt(q.z-cut,0.0073,2.31*pixel);
    let ink=vec3f(1.73,0.731,0.097)*vein*(0.137+0.271*bright);
    let lamp=vec3f(1.297,1.161,1.041)*pow(key,21.);
    let rose=vec3f(0.33,0.019,0.137)+vec3f(0.19,0.057,1.193)*rim;
    let glaze=(0.137+0.893*tint)*sky*(0.73+0.631*rim);
    let glow=rose*0.061+ink+0.021*tint+0.137*rim*shell;
    return (glaze+lamp+glow+0.373*tint*key*key)*(0.711+0.417*bright)*occlusion;
}
@fragment fn opal(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,37u);
    if q.gain<=0.{return vec4f(0.);}
    let h=opalView();
    let plane=q.p/h.size;
    let camera=vec3f(0.,0.,3.71);
    let direction=normalize(vec3f(plane,-3.71));
    let view=transpose(h.axes);
    let origin=view*camera;
    let dir=view*direction;
    let centre=-dot(camera,direction);
    let ray=length(plane);
    let r2=dot(camera,camera)-centre*centre;
    let delta=1.031-r2;
    let t=s.orbit.x;
    let cloud=weaveCloud(q.p*2.137-vec2f(0.079*t,-0.071*t));
    let lavender=vec3f(0.089,0.017,0.283);
    let deep=vec3f(0.007,0.003,0.019);
    let stars=dust(q.p*9.71-vec2f(t*0.191,0.),t);
    let blue=vec3f(0.041,0.471,1.317);
    let aura=pin(ray-0.713,0.371);
    let sky=deep+lavender*(0.21+0.579*aura)*sq(cloud)+blue*stars;
    var color=sky;
    if delta>0.{
        let halfWidth=sqrt(delta);
        let px=fieldPixel()/h.size;
        let start=centre-halfWidth;
        let limit=centre+halfWidth;
        var z=start;
        var d=0.;
        var mist=0.;
        for(var i=0;i<34;i++){
            d=pearlField(h,origin+dir*z);
            if d<0.371*px || z>limit {break;}
            mist+=0.00129/(0.011+d);
            z+=d;
        }
        if d<max(0.007,px*3.61) && z<limit{
            let p=origin+dir*z;
            let crystal=opalShell(h,p,dir,px,q.band);
            let edge=1.-smoothstep(0.371*px,max(0.007,px*3.61),d);
            color=mix(sky,crystal,edge);
        }
        color+=vec3f(0.061,0.037,0.217)*mist*smoothstep(0.,0.17,delta);
    }
    return expose(q,color);
}
