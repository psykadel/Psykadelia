// Three competing basins of Newton's map for z^3 = 1. The stripes are
// equal intervals of convergence time, so they turn back on themselves
// at every new copy of a basin. Keep the scale of the current pixel
// through each iteration and dissolve the smallest copies into bronze.
fn triskelionTilt()->f32 {
    return 0.11*s.orbit.x+2.17*edition(174.)+0.17*s.poise.x;
}
fn triskelionTwist(r:f32)->f32 {
    return 0.93*r*(0.73+0.17*cos(0.37*s.orbit.x))+0.11*sin(5.31*r-0.47*s.orbit.x);
}
fn triskelionReach()->f32 {
    return 0.69+0.17*cos(0.27*s.orbit.x)+0.049*s.pose.z;
}
fn triskelionFold(x:f32,z:f32,note:f32)->Fold {
    let a=PI*x+0.73*z;
    let r=0.37+0.79*sq(0.5+0.5*cos(3.*a))+0.53*note+0.81*z;
    let phi=a+triskelionTilt()+triskelionTwist(r);
    let p=vec2f(cos(phi),sin(phi))*r*triskelionReach();
    return Fold(p,0.57-0.27*z,3.*a+z*2.31);
}
fn triskelionOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    let r=1.+0.31*sin(3.*a)+0.27*k+0.31*note+scatter;
    let phi=a+triskelionTilt()+triskelionTwist(r);
    return vec2f(cos(phi),sin(phi))*r*triskelionReach();
}

@fragment fn triskelion(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,169u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let reach=triskelionReach();
    let r=length(q.p)/reach;
    let p=turn(q.p,-triskelionTilt()-triskelionTwist(r))/reach;
    let aa=fieldPixel()*(1.+0.91*r)/reach;
    var z=p;
    var span=aa;
    var turns=0.;
    var gold=0.;
    var sum=0.;
    var trap=0.;
    var clear=1.;
    let root=vec2f(1.,0.);
    for(var i=0;i<23;i++) {
        let d2=max(0.0000001,dot(z,z));
        let inv=vec2f(z.x,-z.y)/d2;
        let inv2=complexProduct(inv,inv);
        let step=(z-inv2)/3.;
        let velocity=dot(step,step);
        let moving=velocity/(0.009+velocity);
        let near=length(z)-0.71;
        let line=gardenPin(near,0.061,span);
        let narrow=gardenPin(near-0.13,0.019,span);
        let fold=gardenPin(step.y+0.27*step.x,0.031,span);
        trap=max(trap,(line+0.61*narrow)*moving*clear);
        gold+=fold*moving*clear;
        sum+=moving;
        turns+=moving*clear;
        let stretch=(2./3.)*length(root-complexProduct(inv2,inv));
        span*=stretch;
        z-=step;
        // A large first excursion near the pole still resolves the
        // angular separation between roots. Evaluate its footprint
        // relative to the basin until the orbit returns to unit scale.
        clear*=1.-smoothstep(0.061,0.69,span/max(1.,length(z)));
        if velocity<0.000001 || clear<0.001 {break;}
    }
    let tail=1./(1.+sum);
    let n=z/max(length(z),0.0001);
    let a=satur(n.x);
    let b=satur(dot(n,vec2f(-0.5,0.8660254)));
    let d=satur(dot(n,vec2f(-0.5,-0.8660254)));
    let acid=vec3f(0.31,1.27,0.093);
    let coral=vec3f(1.43,0.051,0.093);
    let lapis=vec3f(0.017,0.23,1.31);
    let sand=vec3f(1.61,0.81,0.079);
    let cream=vec3f(1.39,1.17,0.67);
    let soot=vec3f(0.031,0.007,0.051);
    let base=acid*a+coral*b+lapis*d;
    let note=height(127.*satur(0.21*turns),0);
    let glow=front(0u,vec4f(0.21*r),0.19,0.39,tanh(q.p.x));
    let strike=front(4u,vec4f(0.13*turns),0.21,0.27,tanh(q.p.x));
    let cut=0.5+0.49*cos(5.31*turns-0.81*t+s.chord.y);
    let edge=pin(sin(3.17*turns-0.31*t),0.17);
    let fine=0.5+0.49*cos(37.*turns+0.71*t);
    let grain=weaveCloud(p*7.31);
    let ink=soot+base*(0.13+0.43*sq(cut)+0.37*note+glow*0.31);
    let banks=ink*(0.63+0.61*grain)+cream*0.13*sq(fine)*tail;
    var c=mix(soot+sand*0.043,banks+cream*edge*(0.13+0.29*note),clear);
    c+=cream*pin(r,0.023)*(0.39+0.79*glow);
    c+=sand*trap*(0.27+0.37*glow)+cream*gold*(0.13+strike)*sqrt(tail);
    return expose(q,c);
}
