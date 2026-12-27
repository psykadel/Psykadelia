// Hexagonal dendrites. Each primary has two ranks of side branches at
// sixty degrees. Measure in an oblique lattice so a point needs only the
// nearest rib, even when the tip projects well past the next attachment.
fn rimeSpin()->f32 {
    return 0.11*s.orbit.x+0.15*s.poise.x+0.21*sin(0.31*s.orbit.x)+2.41*edition(148.);
}
fn rimeSpan()->f32 {
    return 0.87+0.071*sin(0.37*s.orbit.x)+0.061*s.poise.z;
}
fn rimeFold(x:f32,z:f32,note:f32)->Fold {
    let a=PI*x;
    let r=(0.51+0.41*pow(0.5+0.5*cos(6.*a),4.)+0.61*note-0.27*z)*rimeSpan();
    let b=a+rimeSpin()+0.43*z;
    return Fold(r*vec2f(cos(b),sin(b)),0.49-0.21*z,6.1*x+z);
}
fn rimeOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    let r=(0.21+0.11*k+0.031*cos(6.*a)+0.17*note+scatter)*rimeSpan();
    return r*vec2f(cos(a+rimeSpin()),sin(a+rimeSpin()));
}

fn rimeArm(p:vec2f)->vec2f {
    let a=atan2(p.y,p.x)*6./TAU;
    let phi=abs(fract(a+0.5)-0.5)*TAU/6.;
    return length(p)*vec2f(cos(phi),sin(phi));
}
fn rimeHex(p:vec2f)->f32 {
    let v=abs(p);
    return max(v.y,0.8660254*v.x+0.5*v.y);
}
fn rimeBranch(p:vec2f,seed:f32)->f32 {
    let axis=vec2f(0.5,0.8660254);
    let normal=vec2f(0.8660254,-0.5);
    let joint=dot(normal,p)/normal.x;
    let root=clamp(round(joint*11.),2.,10.)/11.;
    let d=p-vec2f(root,0.);
    let v=vec2f(dot(axis,d),abs(dot(normal,d)));
    let rhythm=height(127.*root,0);
    let reach=(1.-root)*(0.29+0.149*sin(53.*root+seed)+0.11*rhythm);
    let wide=0.009+0.007*sin(PI*root);
    let vane=max(v.y-wide,max(-v.x,v.x-reach));
    // Smaller needles turn away from each branch, towards the tip.
    let knot=clamp(round((v.x-0.57735*v.y)*29.)/29.,0.041,max(0.041,reach));
    let leaf=v-vec2f(knot,0.);
    let twig=max(abs(dot(normal,leaf))-0.004,dot(axis,leaf)-0.031);
    let cut=max(twig,max(0.039-v.x,v.x-reach));
    return min(vane,cut);
}
@fragment fn rime(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,143u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=q.p/rimeSpan();
    let arm=rimeArm(turn(p,-rimeSpin()));
    let r=length(p);
    let w=fieldPixel()/rimeSpan();
    let ice=vec3f(0.079,0.69,1.37);
    let pearl=vec3f(1.13,1.49,1.67);
    let violet=vec3f(0.37,0.061,0.91);
    let indigo=vec3f(0.021,0.011,0.11);
    let rose=vec3f(1.43,0.21,0.49);
    let fog=weaveCloud(q.p*2.31+vec2f(0.071,-0.19)*t);
    var c=indigo+mix(rose,violet,smoothstep(-0.91,0.37,p.y))*sq(fog)*0.29;
    let flurry=p+vec2f(0.13*t+0.11*sin(p.y*4.1+t),0.19*t);
    let cloud=fract(flurry*2.)-0.5;
    let key=seedAt(floor(flurry*2.));
    let small=rimeArm(turn(cloud+(key-0.5)*0.41,0.47*t+key*17.));
    let snow=pin(small.y,0.017)*(1.-smoothstep(0.031,0.23*key+0.037,small.x));
    c+=ice*snow*key*(0.13+0.39*fog);
    c+=pearl*(dust(flurry*11.,t)+0.47*dust(p*27.+0.31*t,t));
    // A parhelic halo refracted through the six terminal plates. The
    // furthest ray is broad and dim. Fine glints stay on the facets.
    let ray=pin(arm.y,0.051)*pin(arm.x-0.91,0.41);
    let halo=pin(r-1.13,0.031)+0.23*pin(r-1.21,0.009);
    let pillar=pin(arm.x-0.91,0.013)*pin(arm.y,0.17);
    let fringe=mix(ice,rose,smoothstep(1.07,1.19,r));
    let aura=0.13+0.37*sq(fog)+0.19*q.band;
    c+=fringe*halo*aura*(0.19+0.47*ray);
    c+=ice*(ray+0.47*pillar)*aura;
    if r>1.29 {return expose(q,c);}
    let tone=height(127.*satur(arm.x),0);
    let strike=front(4u,abs(s.glint-vec4f(arm.x)),0.17,0.231,0.);
    let bass=front(0u,vec4f(0.61*r),0.21,0.47,0.);
    let vein=max(arm.y-0.019-0.011*(1.-arm.x),arm.x-0.93);
    let plate=rimeHex(arm-vec2f(0.91,0.))-0.053-0.019*tone;
    let crystal=rimeHex(arm);
    let heart=abs(crystal-0.219)-0.019;
    let flake=rimeBranch(arm,0.51*t+1.73*edition(148.));
    let d=min(min(plate,vein),min(flake,heart));
    let facets=pin(d+0.011,0.004+0.37*w);
    let core=pin(arm.y,0.011);
    let line=pin(d,0.003+0.43*w);
    let stria=0.5+0.5*cos(177.*arm.x+43.*arm.y);
    let color=mix(ice,violet,0.5+0.47*sin(13.*r-t*0.71));
    let glare=0.11+0.61*sq(0.5+0.49*sin(21.*r+11.*arm.y-1.73*t));
    let frost=color*(0.081+0.13*stria+0.19*facets)+ice*0.19*core;
    c=mix(c,frost,1.-smoothstep(-w,w,d));
    let light=(0.31+0.53*arm.x)*(0.13+glare+0.51*tone+0.47*strike);
    c+=pearl*(0.23*facets+line)*light;
    c+=ice*pin(d,0.019)*(0.061+0.16*bass);
    c+=ice*(0.19*pillar+0.21*ray)*(glare+strike);
    c+=rose*pin(plate+0.023,0.004)*(0.47+strike+glare);
    c+=pearl*pin(r,0.049)*(1.+bass);
    return expose(q,c);
}
