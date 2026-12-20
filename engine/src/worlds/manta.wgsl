// Seen through water from above. A stroke starts at the shoulders and
// travels outwards. Trace, membrane and markings all use its moving frame.
struct MantaPose { centre:vec2f, roll:f32, scale:f32, wave:f32, bank:f32 }
fn mantaPose()->MantaPose {
    let t=s.orbit.x;
    let alt=2.397*edition(57.);
    let turner=0.49*sin(0.38*t+alt)+0.127*s.pose.x;
    let centre=vec2f(0.141*cos(0.37*t+alt),0.064+0.113*sin(0.71*t)+0.067*s.poise.y);
    let stroke=1.77*s.orbit.y+0.31*sin(PI*s.wheel.y*0.5);
    let span=1.21+0.098*cos(stroke)-0.093*s.tone.x;
    return MantaPose(centre,turner,span,stroke,0.073*sin(0.93*t)+0.069*s.tone.w);
}
fn raySpine(x:f32,m:MantaPose)->f32{
    let u=abs(x);
    let rise=0.426*sin(m.wave-2.41*u)+0.161*s.pose.z;
    return (rise-0.136)*u*u+x*m.bank;
}
fn rayFront(u:f32)->f32{
    return 0.301-0.274*u+0.107*pin(u-0.151,0.124)-0.036*u*u;
}
fn rayBack(u:f32)->f32{
    return -0.043-0.211*(1.-u)-0.237*pin(u,0.241)+0.027*sin(2.9*PI*u);
}
fn mantaLine(x:f32,z:f32,note:f32,m:MantaPose)->vec2f{
    let u=abs(x);
    let edge=rayBack(u);
    let wake=0.093*sin(9.3*x+0.71*s.orbit.x-9.1*z);
    let tail=edge+(wake-0.37+0.51*u)*z-note;
    let fin=vec2f(x*(m.scale+0.21*z),tail+raySpine(x,m));
    return m.centre+turn(fin,m.roll);
}
fn mantaFold(x:f32,z:f32,note:f32)->Fold{
    let m=mantaPose();
    let tip=sin(m.wave-2.41*abs(x));
    return Fold(mantaLine(x,z,note,m),0.56+0.21*tip,2.13+3.17*x+0.917*z+0.38*tip);
}
fn mantaOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let m=mantaPose();
    let a=u*TAU;
    let x=cos(a);
    let rise=0.5+0.5*sin(a);
    let y=mix(rayBack(abs(x)),rayFront(abs(x)),rise)+raySpine(x,m);
    let v=vec2f(m.scale*x,y)+vec2f(x,sin(a))*(0.076*k+0.166*note+scatter);
    return m.centre+turn(v,m.roll);
}

fn mantaPaint(p:vec2f,m:MantaPose,incoming:vec3f)->vec3f {
    let u=p.x/m.scale;
    let x=abs(u);
    let y=p.y-raySpine(u,m);
    let q=vec2f(x,y);
    let distanceAlong=satur((-p.y-0.341)*1.3);
    let t=s.orbit.x;
    let curl=distanceAlong*(0.124*sin(0.879*t+4.72*p.y)+0.211*m.roll);
    let tail=max(abs(p.x-curl)-0.024*(1.-distanceAlong),max(p.y+0.29,-p.y-1.11));
    let aa=fieldPixel();
    let amber=vec3f(1.79,0.637,0.089);
    let sea=vec3f(0.071,1.161,1.32);
    let ink=vec3f(0.009,0.016,0.057);
    var f=mix(incoming,ink+sea*0.711*pin(tail,0.006),1.-smoothstep(-aa,aa,tail));
    if x>1.07 || y< -0.59 || y>0.79 {return f;}
    let crest=rayFront(x);
    let lip=rayBack(x);
    let disc=max(x-1.,max(y-crest,lip-y));
    let lobe=vec2f(x-0.123-0.033*sin(14.1*y+0.931*t),y);
    let horn=taperedStroke(lobe,vec2f(0.,0.348),vec2f(0.039,0.558+0.039*s.lead.w),0.053,0.018);
    let d=roundJoin(disc,horn,0.043);
    let eye=length(q-vec2f(0.201,0.329));
    let outline=pin(d,0.007);
    let curve=0.5+0.5*cos(2.11*x-m.wave+0.75);
    let edgeLight=0.47+0.41*curve+0.51*s.kit.y;
    f+=sea*pin(d,0.037)*0.29;
    if d>aa {return f;}
    let span=satur((y-lip)/max(0.03,crest-lip));
    let diamond=abs(y+0.153*x-0.27+0.231*sq(x-0.213));
    let flash=pin(diamond,0.033+0.029*curve)*smoothstep(0.03,0.26,x);
    let fold=sin(23.*x+7.*span+2.3*curve);
    let fin=pin(span-0.168,0.198)+0.39*pin(span-0.89,0.074);
    let jewel=0.5+0.5*sin(4.*x-0.27*t+4.8*span);
    let iris=mix(vec3f(0.191,0.026,0.511),sea,jewel);
    let rays=pin(sin(53.*x+7.71*y-0.57*cos(6.*y)),0.217);
    let sheet=ink+iris*(0.069+0.261*fin+0.138*fold*fold+0.129*rays)*curve;
    let row=vec2f(x*16.1,(y+0.37*x*x)*16.);
    let seed=seedAt(floor(row));
    let speck=length(fract(row)-0.5+0.36*(fract(seed*vec2f(76.,37.))-0.5));
    let spot=(1.-smoothstep(0.034,0.181,speck))*smoothstep(0.25,0.81,seed);
    let note=height(4.+116.*x,0);
    let pearl=vec3f(1.611,1.657,1.52);
    var c=sheet+pearl*flash+pearl*spot*(0.59+0.91*note);
    c+=sea*outline*edgeLight+iris*0.19*radialWake(u);
    c+=amber*(pin(eye-0.021,0.005)+0.33*pin(horn,0.006));
    c=mix(c,ink,1.-smoothstep(0.01,0.018,eye));
    let glint=length(q-vec2f(0.193,0.333));
    c+=pearl*pin(glint,0.004);
    return mix(f,c,1.-smoothstep(-aa,aa,d));
}

@fragment fn manta(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,52u);
    if q.gain<=0.{return vec4f(0.);}
    let t=s.orbit.x;
    let p=q.p;
    let m=mantaPose();
    let uv=p*vec2f(2.7,3.61)+vec2f(0.19*sin(t*0.46),0.571*t);
    let bed=weaveCloud(uv);
    let eddy=vec2f(noise2(uv+0.09*t),noise2(uv.yx-0.21*t+9.));
    let wave=uv+0.89*eddy;
    let w=sin(wave.x*3.+wave.y)+cos(3.19*wave.y-1.17*wave.x)+0.37*cos(3.*wave.x+4.*wave.y);
    let water=vec3f(0.017,0.362,0.507);
    let sand=mix(vec3f(0.019,0.043,0.133),water,bed*bed);
    let caustic=vec3f(0.21,0.881,0.719)*pin(w,0.119)*(0.07+0.31*bed);
    let local=turn(p-m.centre,-m.roll);
    let shadow=oval(local+vec2f(-0.13,0.23),vec2f(0.962,0.424));
    let shade=0.37+0.63*smoothstep(-0.19,0.211,shadow);
    let ground=(sand+caustic)*shade;
    let animal=mantaPaint(local,m,ground);
    let motes=dust(uv*4.7,t)+dust(uv*11.,t*0.717);
    return expose(q,animal+vec3f(0.36,0.89,1.37)*motes*(0.23+s.rhythm2.x));
}
