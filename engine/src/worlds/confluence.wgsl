// Two wave sources. A fixed phase difference traces hyperbolas and a
// fixed sum traces ellipses. Their crossings form an invisible moving grid.
fn meetingTilt()->f32 {
    return 0.473*sin(0.189*s.orbit.x+edition(82.)*2.391)+0.141*s.pose.x;
}
fn meetingSpan()->f32 {
    return 0.529+0.089*cos(0.49*s.orbit.x+edition(82.))+0.093*s.stereo.y;
}
fn crossingLoop(angle:f32,z:f32,note:f32)->vec2f {
    let a=angle+0.183*s.orbit.x+0.71*z;
    let x=sin(a);
    let y=sin(2.*a);
    let wave=vec2f(x*(meetingSpan()*1.693+0.243*z),y*(0.341+0.177*z));
    let normal=normalize(vec2f(0.71*cos(2.*a),-cos(a)));
    return turn(wave+note*normal,meetingTilt());
}
fn confluenceFold(x:f32,z:f32,note:f32)->Fold{
    let a=x*PI;
    return Fold(crossingLoop(a,z,note),0.51+0.317*cos(a),a+z*1.719);
}
fn confluenceOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return crossingLoop(u*TAU,0.61*k,0.117*note+scatter);
}
@fragment fn confluence(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,77u);
    if q.gain<=0.{return vec4f(0.);}
    let t=s.orbit.x;
    let p=turn(q.p,-meetingTilt());
    let h=meetingSpan();
    let l=length(p-vec2f(-h,0.));
    let r=length(p-vec2f(h,0.));
    let width=fieldPixel();
    let left=front(0u,vec4f(l*0.617),0.117,0.573,-1.);
    let right=front(2u,vec4f(r*0.617),0.147,0.437,1.);
    let rate=17.31+2.19*sin(0.231*t+edition(82.));
    let shade=vec2f(0.317,-0.213)*s.diction.w;
    let phase=rate*vec2f(l,r)+shade-0.941*t;
    let braid=0.417*cos(phase)+0.197*sin(1.31*p.y+0.517*t)*vec2f(1.,-1.);
    let u=phase.x-phase.y+braid.x+braid.y+1.39*s.chord.y;
    let v=phase.x+phase.y-(braid.x-braid.y)-0.717*t-1.31*s.poise.y;
    let gap=0.191+rate*width;
    let b=sin(vec2f(u,v)*0.713);
    let rails=1./(1.+b*b/(gap*gap));
    let sparks=rails.x*rails.y;
    let intensity=0.457+0.709*left+0.687*right;
    let grit=noise2(p*91.13+0.113*t);
    let mist=weaveCloud(p*4.91-0.137*t);
    let gold=vec3f(1.417,0.717,0.119);
    let azure=vec3f(0.037,0.729,1.371);
    let coral=vec3f(1.237,0.047,0.193);
    let heat=0.5+0.5*sin(0.393*v+0.36*t+4.71*mist);
    let tint=mix(coral,gold,heat);
    let glow=pin(min(l,r),0.057);
    let accent=mix(azure,coral,smoothstep(-0.13,0.13,p.x));
    let thread=0.173*rails.x*azure+0.173*rails.y*tint;
    let bead=mix(tint,vec3f(1.21,1.17,0.761),heat)*sparks*(0.527+3.731*sq(grit));
    let area=0.177+0.691*pin(l+r-1.617,0.893);
    let veil=vec3f(0.019,0.033,0.081)*(0.417+sq(mist)*1.719);
    let light=veil+area*(thread+bead)*(intensity+0.247*mist);
    let star=glow*(accent+0.253*gold)*(0.473+0.513*intensity);
    return expose(q,light+star);
}
