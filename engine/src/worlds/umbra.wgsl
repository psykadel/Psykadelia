// Look down during a solar eclipse. Every little gap between moving
// leaves is a pinhole camera projecting the same crescent of the sun
// on the paving. Different heights give different solar diameters.
fn umbraPhase()->f32 {
    return 0.21*s.orbit.x+2.47*edition(187.);
}
fn umbraFold(x:f32,z:f32,note:f32)->Fold {
    let phase=umbraPhase();
    let y=0.41*sin(phase+0.71*x)+0.43*x-0.37;
    let rib=0.17*cos(3.37*x+0.69*z);
    let p=vec2f(1.83*x,y+rib-0.71*z+0.47*note);
    return Fold(p,0.51-0.37*z,2.31*x+1.79*z);
}
fn umbraOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let x=3.19*u-1.39;
    return vec2f(x,0.81-0.17*x*x+0.41*k+0.21*note+scatter);
}
fn umbraPinhole(p:vec2f,moon:vec2f,t:f32,breeze:f32)->f32 {
    let cell=floor(p);
    let id=seedAt(cell);
    let motion=vec2f(0.051,0.057)*sin(t+id*6.31)+vec2f(0.071,-0.051)*breeze;
    let off=0.311*(fract(vec2f(53.71,111.3)*id)-0.5);
    let v=fract(p)-0.5+motion+off;
    let diameter=0.411+0.179*id;
    let solar=length(v)-0.5*diameter;
    let lunar=0.43*diameter-length(v-diameter*moon);
    let aperture=0.53+0.37*cos(1.3*t+id*17.)+0.23*breeze;
    let blur=0.029+0.071*id;
    let gate=1.-smoothstep(-blur,blur,max(solar,lunar));
    let penumbra=pin(solar,0.19)*pin(lunar,0.23);
    let edge=1.-smoothstep(0.37,0.499,max(abs(v.x),abs(v.y)));
    let margin=1.-smoothstep(0.33,0.5,max(abs(fract(p).x-0.5),abs(fract(p).y-0.5)));
    return (gate+0.17*penumbra)*max(0.,aperture)*edge*margin;
}
fn umbraMaple(v:vec2f)->f32 {
    let r=length(v);
    let a=abs(atan2(v.x,v.y));
    let notch=abs(fract(a*1.31+0.5)-0.5);
    let tip=1.-1.07*notch+0.063*sin(51.*a);
    let body=max(r-tip*(1.-0.31*a),-v.y-0.13);
    let stem=taperedStroke(v,vec2f(0.,-0.57),vec2f(0.,0.11),0.017,0.033);
    return min(body,stem);
}
@fragment fn umbra(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,182u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let phase=umbraPhase();
    let aa=fieldPixel();
    let drift=vec2f(0.13*sin(phase),0.19*cos(0.61*phase));
    let p=turn(q.p,0.33)+drift;
    let night=vec3f(0.009,0.019,0.043);
    let slate=vec3f(0.071,0.17,0.29);
    let moss=vec3f(0.17,0.47,0.17);
    let rust=vec3f(0.61,0.091,0.019);
    let gold=vec3f(1.47,0.61,0.053);
    let yellow=vec3f(1.47,1.27,0.57);
    let aqua=vec3f(0.027,0.61,0.47);
    let rock=weaveCloud(p*8.31);
    let pores=weaveCloud(p*67.3+rock);
    let offsets=0.043*vec2f(rock-0.5,pores-0.5);
    let blocks=(p+offsets)*vec2f(1.31,2.91);
    let brick=vec2f(blocks.x+0.5*floor(blocks.y),blocks.y);
    let id=seedAt(floor(brick));
    let edge=0.5-abs(fract(brick)-0.5);
    let joint=min(edge.x*2.21,edge.y);
    let grove=weaveCloud(p*2.37+vec2f(0.071*t,0.13*sin(0.51*t)));
    let breeze=sin(3.71*p.x+0.69*t+2.3*grove);
    let sky=p+vec2f(0.071*breeze,0.031*cos(3.7*p.y+0.21*t));
    let moon=vec2f(0.47*sin(phase),0.073*cos(phase));
    let far=umbraPinhole(3.13*turn(sky,0.39),turn(moon,0.39),t*0.41,breeze);
    let close=umbraPinhole(1.71*sky+vec2f(3.13,1.71),moon,t*0.29,breeze);
    let small=umbraPinhole(5.31*turn(sky,-0.73)+vec2f(0.57,0.71),turn(moon,-0.73),t*0.71,breeze);
    let pan=tanh(q.p.x);
    let kick=front(0u,vec4f(0.49*length(q.p)),0.31,0.37,pan);
    let glint=front(4u,vec4f(0.39*abs(p.y)),0.27,0.23,pan);
    let pitch=height(127.*id,0);
    let patches=(far+0.71*small)*smoothstep(0.19,0.71,grove)+close*(1.41-grove);
    let lit=patches*(0.91+0.47*glint+0.31*pitch+0.59*kick);
    let seam=pin(joint,0.023);
    let mortar=pin(joint-0.051,0.017);
    let chipped=0.11+0.37*pores+0.31*rock+0.21*id;
    let flag=slate*chipped*sq(0.63+grove)+aqua*sq(rock)*sq(pores)*0.19;
    var c=night+flag+gold*sq(grove)*0.13;
    c+=mix(gold,yellow,pores)*(lit*chipped+0.13*lit);
    c*=1.-0.93*seam;
    c+=(moss*sq(rock)+yellow*(0.041+0.43*lit))*mortar*sq(pores);
    // The fallen leaves lie still under the moving projections.
    let bed=p*1.39+0.57;
    let row=seedAt(floor(bed));
    let centre=fract(bed)-0.5+0.21*(fract(vec2f(31.,91.)*row)-0.5);
    let u=turn(centre,17.31*row)/(0.21+0.17*row);
    if row>0.33 && dot(u,u)<1.73 {
        let shadow=umbraMaple(u+vec2f(0.031,0.09));
        let leaf=umbraMaple(u);
        let veins=pin(sin(4.11*atan2(u.x,u.y))*length(u),0.027);
        let skin=mix(rust,gold,0.71*row)*(0.31+0.37*pores+0.71*lit+0.11*pitch);
        let side=pin(leaf,0.039)*(0.13+glint+0.47*lit);
        let alpha=1.-smoothstep(0.33,0.47,max(abs(fract(bed).x-0.5),abs(fract(bed).y-0.5)));
        let cut=1.-smoothstep(-6.*aa,6.*aa,leaf);
        c*=1.-0.71*alpha*(1.-smoothstep(-0.037,0.13,shadow));
        c=mix(c,skin+yellow*(side+0.071*veins),alpha*cut);
    }
    c+=yellow*dust(p*7.1-drift*3.,t)*grove;
    return expose(q,c);
}
