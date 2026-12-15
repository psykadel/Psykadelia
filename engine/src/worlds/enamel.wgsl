fn cabochon(p:vec2f,t:f32,shade:vec3f,k:f32)->vec3f{
    let r=length(p)*(1.-0.11*s.chapter.w);
    let a=atan2(p.y,p.x);
    let n=vec3f(p,sqrt(max(0.,1.-r*r)));
    let w=sin(29.*a+7.*r+1.19*sin(16.*a+2.*r)+0.28*t);
    let iris=0.71+0.29*w+0.11*sin(a*79.+w*1.11-13.*r);
    let shell=smoothstep(0.36,0.49,r)*(1.-smoothstep(0.61,0.92,r));
    let highlight=satur(dot(n,normalize(vec3f(-0.41,0.36,0.93))));
    let glow=sq(sq(sq(highlight)));
    let sun=vec3f(1.4,1.,0.54);
    let jewel=shade*iris*shell*(1.5+n.y*0.72+0.4*k);
    let rim=shade*(pin(r-0.93,0.034)+0.78*pin(r-0.37,0.019));
    let fire=(0.06*glow+1.96*pow(glow,23.)+pin(length(p-vec2f(0.235,-0.63)),0.131)*0.32);
    return jewel+rim+sun*(fire+0.49*pin(r-1.,0.021));
}

fn lacquer(shift:f32)->vec3f{
    let f=0.5+0.5*sin(shift+s.style.y);
    let warm=0.5+0.5*sin(0.267*s.orbit.y);
    let emerald=mix(vec3f(0.006,0.22,1.12),vec3f(0.008,0.86,0.73),warm);
    let mauve=mix(vec3f(0.51,0.015,0.65),vec3f(0.114,0.016,0.58),warm);
    let garnet=mix(vec3f(1.27,0.062,0.22),vec3f(1.33,0.035,0.42),warm);
    let amber=vec3f(1.58,0.62,0.112);
    return mix(mix(emerald,mauve,smoothstep(0.1,0.51,f)),mix(garnet,amber,smoothstep(0.77,1.,f)),smoothstep(0.48,0.73,f));
}

fn feather(angle:f32,r:f32,t:f32,i:f32,band:f32,aspect:f32)->vec4f{
    let arch=cos(7.*angle);
    let co=cos(7.*angle+PI);
    let u=fract(angle*(7./TAU)+0.5)*2.-1.;
    let wave=sin(0.37*t+i);
    let v=r*(1.13+0.245*wave);
    let inner=vec2f((u+0.07*sin(5.3*r+0.56*t))*(0.94+0.16*cos(r*6.4)),v);
    // Tapered ogive. A thick convex lobe with a serrated inner seam.
    let p=inner*vec2f(1.24,1.14);
    let x=abs(p.x);
    let y=p.y;
    let horn=y+0.32*x*x;
    let e=vec2f(p.x*(1.07+0.2*y),horn);
    let d=length(e);
    let gempos=vec2f(e.x,e.y-0.28);
    let d2=length(gempos*vec2f(1.13,0.92));
    let ribs=6.42*y+3.2*x+1.84*cos(d2*4.36+0.83*y);
    let ridge=0.5+0.5*cos(ribs*2.8+0.29*t+0.36*wave);
    let tangent=sin(ribs*8.2+1.21*wave);
    let flute=0.5+0.5*cos(d2*36.+0.77*t);
    let texture=ridge*ridge*ridge*(0.8+0.21*tangent);
    let h=sqrt(max(0.0001,1.-d*d))*(0.94+0.06*ridge)+0.16*pin(d-0.83,0.066)+0.39*pin(d2-0.4,0.11);
    let grad=vec2f(dpdx(h),dpdy(h))*min(92.,s.view.y*0.067);
    let normal=normalize(vec3f(grad,1.));
    let lit=satur(dot(normal,vec3f(-0.37,-0.67,0.64)));
    let spot=satur(dot(normal,vec3f(0.29,0.66,0.691)));
    let reflectance=pow(lit,10.)+0.7*pow(spot,14.);
    let field=0.74*cos(0.22*t)+2.08*d2+2.45*y-1.02*x+0.52*ridge+1.17*i+0.02*band;
    let color=lacquer(field+0.18*t+1.12*normal.y+0.39*s.feeling.y);
    let gold=vec3f(1.7,0.695,0.172);
    let light=vec3f(0.71,0.95,1.29);
    let brush=0.23+0.26*flute+0.72*texture;
    let gilt=pin(d-0.91,0.011)+pin(d2-0.462,0.009)+0.41*pin(d-0.81,0.005);
    let quill=pin(x,0.017)*(1.-smoothstep(-0.4,-0.08,y));
    let peacock=0.5+0.5*cos(12.*atan2(gempos.y,gempos.x)+d2*6.+t*0.16);
    let leaf=pow(peacock,6.)*pin(d2-0.58,0.114);
    let reflect=reflectance*mix(color,light,0.48);
    let detail=(0.18+0.82*lit)*(0.081+0.52*brush)+0.34*leaf;
    var c=color*detail+reflect*(0.39+0.36*texture)+gold*(0.57*gilt+0.72*quill);
    c*=0.22+0.78*smoothstep(0.315,0.49,d2);
    let gemcolor=lacquer(field+2.06+t*0.18-2.*d2);
    let gem=cabochon(gempos*vec2f(3.67,3.02),t,gemcolor,band);
    c=mix(gem,c,smoothstep(0.27,0.355,d2));
    let mask=(1.-smoothstep(0.944,1.,d))*(1.-smoothstep(0.92,1.,abs(u)))*(1.-smoothstep(1.19,1.4,abs(r)));
    let ao=smoothstep(-1.05,-0.19,y);
    return vec4f(c*(0.18+0.82*ao),mask);
}

fn paradise(xy:vec2f,time:f32,band:f32)->vec3f{
    let radius=length(xy)+0.0001;
    let r=log(radius);
    let a=atan2(xy.y,xy.x);
    let depth=r*0.81-0.093*time;
    let twist=0.32*r+0.18*sin(1.35*r+0.24*time);
    let theta=a+twist+0.086*time;
    var c=vec3f(0.005,0.006,0.041);
    for(var k=0;k<3;k++){
        let i=f32(k);
        let z=fract(depth+0.33*i)*2.-1.;
        let quill=feather(theta+i*1.93,z*1.43,time,i,band,1.);
        let alpha=quill.a;
        c=mix(c,quill.rgb,alpha);
    }
    let bloom=(0.86+0.41*s.rhythm.z)*vec3f(0.35,0.83,1.67)*pin(radius,0.046);
    let gate=0.18+0.037*sin(theta*7.+0.27*time)+0.046*s.chapter.w;
    let beams=pin(radius-gate,0.004)+0.24*pin(radius-gate*0.89,0.016);
    return c*(0.19+0.7*smoothstep(0.04,0.51,radius))+bloom+beams*vec3f(0.49,0.61,0.96);
}
