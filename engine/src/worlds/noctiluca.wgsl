// Night plankton under a moving microscope. Two sizes of swimmers drift
// past a much nearer colony. Each individual listens to a stable band,
// brightening its pores and sending a wave around the cell membrane.
fn noctilucaCentre()->vec2f {
    let t=s.orbit.x;
    return vec2f(0.39*sin(0.27*t+2.41*edition(145.)),0.13*cos(0.39*t)+0.057*s.poise.y);
}
fn noctilucaRim(a:f32)->f32 {
    let t=s.orbit.x;
    return 0.61+0.17*sin(3.*a-0.57*t)+0.071*cos(5.*a+0.41*t)+0.067*s.tone.x;
}
fn noctilucaFold(x:f32,z:f32,note:f32)->Fold {
    let a=PI*x+0.79*z;
    let r=noctilucaRim(a)+0.43*note+0.43*z;
    return Fold(noctilucaCentre()+r*vec2f(cos(a),sin(a)),0.51-0.27*z,3.7*x+1.81*z);
}
fn noctilucaOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    let r=noctilucaRim(a)*(0.41+0.37*k)+0.19*note+scatter;
    return noctilucaCentre()+r*vec2f(cos(a),sin(a));
}
fn noctilucaCell(p:vec2f,key:f32,band:f32,aa:f32,t:f32)->vec3f {
    let a=atan2(p.y,p.x);
    let r=length(p);
    let sectors=9.+floor(key*13.);
    let drift=cos(a*3.+t*0.77+key*11.);
    let size=0.79+0.051*drift+0.071*band;
    let d=r-size;
    let edge=pin(d,0.027+aa);
    let shell=pin(d+0.087,0.031+aa);
    let green=vec3f(0.049,1.39,0.67);
    let blue=vec3f(0.021,0.61,1.61);
    let pearl=vec3f(0.79,1.31,1.16);
    let tint=mix(blue,green,0.5+0.47*cos(a+key*31.+0.41*t));
    let zone=satur(r/size);
    let cilia=a*sectors+1.7*drift+0.31*sin(3.*a-1.71*t);
    let fringe=pin(sin(cilia+4.*r),0.13+aa*sectors)*pin(d-0.051,0.091);
    let pores=length(vec2f(0.19*sin(0.5*cilia),d+0.19));
    let iris=pin(pores-0.037,0.017+aa);
    let vacuole=vec2f(0.17*sin(t*0.79+4.*key),0.21*cos(t*0.61+key*17.));
    let centre=length(p-vacuole);
    let granules=noise2(p*14.+0.47*drift+key*173.);
    let gold=vec3f(1.61,0.51,0.069);
    let nucleus=gold*(pin(centre-0.13,0.017)+0.47*pin(centre,0.14))*(0.3+granules+band);
    let fire=sq(0.51+0.49*sin(4.*a+11.*key-2.37*t+7.3*r));
    let body=(1.-zone*zone)*(0.11+0.19*sq(granules));
    let milk=body+0.19*edge+0.17*shell+0.29*fringe+0.31*iris;
    let glints=pow(granules,5.)*sq(zone)*(1.-smoothstep(0.71,0.81,r));
    let scintilla=(0.21+band)*fire*(edge+glints+0.61*iris);
    return nucleus+tint*milk*(0.67+band+fire)+pearl*scintilla;
}
fn noctilucaShoal(p:vec2f,t:f32,pixel:f32)->vec3f {
    let cell=floor(p);
    let key=seedAt(cell);
    let offset=(fract(key*vec2f(3.71,27.19))-0.5)*0.37;
    let v=fract(p)-0.5-offset;
    let r=0.091+0.21*key;
    if dot(v,v)>1.49*r*r {return vec3f(0.);}
    let phase=key*53.+(key-0.57)*t;
    let pos=turn(v,phase)*vec2f(1.,1.21+0.51*sin(phase)*sin(phase))/r;
    let band=height(127.*fract(17.17*key),0);
    return noctilucaCell(pos,key,band,pixel/r,t)*(1.-smoothstep(0.89,1.03,length(pos)));
}
@fragment fn noctiluca(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,140u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let aa=fieldPixel();
    let water=q.p+0.117*vec2f(cos(q.p.y*3.7+0.47*t),sin(q.p.x*2.1+0.67*t));
    let bed=weaveCloud(water*2.71-0.17*t);
    var c=vec3f(0.011,0.057,0.19)*sq(bed);
    c+=vec3f(0.23,0.71,1.39)*dust(water*13.+vec2f(0.61*t,-0.19*t),t);
    c+=0.39*noctilucaShoal(water*5.3+vec2f(0.31,-0.13)*t,t,5.3*aa);
    c+=0.79*noctilucaShoal(water*1.79+vec2f(-0.24,0.13)*t,t,1.79*aa);
    let p=q.p-noctilucaCentre();
    let a=atan2(p.y,p.x);
    let r=length(p)/noctilucaRim(a);
    let swell=front(0u,vec4f(0.57*r),0.21,0.47,0.);
    let u=0.5-0.49*cos(2.*a+0.21*t);
    let note=height(u*127.,0);
    if r<1.39 {
        let cell=turn(p,0.24*t)*1.23/noctilucaRim(a);
        let glint=front(4u,abs(vec4f(u)-s.glint),0.21,0.23,0.);
        let shine=noctilucaCell(cell,0.51,note+0.37*glint,aa*1.71,t);
        let veil=1.-smoothstep(0.91,1.37,r);
        c=mix(c,0.19*c+shine*(1.13+swell),veil);
    }
    return expose(q,c);
}
