// Separate currents braid in depth. Individuals in the same ribbon bank
// together, but their tails beat out of phase. Percussion sends a silver
// flash back through the school, against the direction of travel.
fn shoalTilt()->f32 {
    return 0.29*cos(0.21*s.orbit.x+1.73*edition(165.))+0.09*s.poise.x;
}
fn shoalCourse(x:f32,plane:f32)->f32 {
    let t=s.orbit.x;
    let angle=1.73*x-0.51*t+plane*1.41;
    return 0.39*sin(angle)+0.19*cos(3.13*x+0.37*t+plane*2.9)
        -0.21*plane+0.091*s.poise.y;
}
fn shoalFold(x:f32,z:f32,note:f32)->Fold {
    let u=x*1.79+0.23*z;
    let band=0.31*sin(4.93*u-3.37*z+0.49*s.orbit.x);
    let y=shoalCourse(u,0.)-0.17-z*(0.47+band)+0.71*note;
    return Fold(turn(vec2f(u,y),shoalTilt()),0.57-0.27*z+0.11*band,5.71*x-3.41*z);
}
fn shoalOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let x=3.81*(u-0.5);
    let y=shoalCourse(x,-1.)+0.31*k+0.17*note+scatter;
    return turn(vec2f(x,y),shoalTilt());
}

// A forked tail, gill cover, eye and two fins share the same flex.
fn shoalFish(p:vec2f,key:f32,plane:f32,t:f32,aa:f32,flash:f32)->vec4f {
    let phase=13.*key+t*(5.31+key*2.71);
    let bow=sin(phase+4.7*p.x);
    let x=p.x+0.019-0.073*(key-0.5);
    let y=p.y-0.13*sq(x-0.27)*bow-0.047*sin(phase*0.43+key*11.);
    let along=satur((x+0.237)/0.59);
    let w=0.019*(1.-along)+0.089*sin(PI*along)*(0.73+along);
    let body=max(abs(y)-w,max(-0.25-x,x-0.353));
    let fork=max(abs(y)+0.713*(x+0.21),-0.317-x-0.67*abs(y));
    let tail=max(fork,-0.39-x);
    let dorsal=max(abs(x+0.019+0.41*y)+0.61*y-0.12,0.057-y);
    let shape=min(min(tail,body),dorsal);
    let gill=length(vec2f(x-0.203,0.71*y))-0.067;
    let eye=length(vec2f(x-0.26,y-0.011));
    let flank=pin(y+0.013+0.13*sq(x),0.029);
    let speck=pin(sin(119.*x+71.*abs(y)),0.37);
    let caudal=0.41+0.37*cos(83.*y+47.*x);
    let silver=vec3f(0.79,1.07,1.39);
    let night=vec3f(0.007,0.023,0.089);
    let gold=vec3f(1.39,0.49,0.071);
    let cyan=vec3f(0.031,1.31,1.19);
    let kind=0.57*key+0.39*plane;
    let coat=mix(cyan,gold,smoothstep(0.29,0.81,kind));
    let sheen=0.53+0.39*cos(phase*0.51);
    let light=0.21+flash+0.27*sheen;
    let small=1.-smoothstep(0.013,0.061,aa);
    var scale=0.11+0.21*flank+0.17*speck*small;
    if x< -0.21 {scale=0.61*caudal;}
    var c=night+coat*light*scale;
    c+=silver*light*(0.17*pin(gill,0.007)+0.31*flank+0.43*pin(shape,0.013));
    c*=1.-0.91*pin(eye,0.017)*small;
    c+=gold*pin(eye-0.023,0.007)*small;
    return vec4f(c,1.-smoothstep(-aa,aa,shape));
}

@fragment fn shoal(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,160u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=turn(q.p,-shoalTilt());
    let ink=vec3f(0.003,0.009,0.037);
    let small=vec3f(0.011,0.047,0.143);
    let jade=vec3f(0.013,0.57,0.379);
    let foam=vec3f(0.37,1.37,1.13);
    let light=q.p.x-0.43*q.p.y+0.071*sin(q.p.y*3.11+0.31*t);
    let rays=noise2(vec2f(8.1*light,0.21*t))+0.47*noise2(vec2f(29.*light,0.47*t));
    let clear=weaveCloud(p*3.77+vec2f(-0.27*t,0.093*t));
    let sun=satur(0.39+0.49*q.p.y)*pin(light+0.11,0.91);
    let flicker=0.19*rays+0.47*sq(clear);
    var c=ink+small*sq(clear)+jade*sun*rays*flicker;
    c+=foam*sq(sun)*sq(rays)*0.21;
    c+=foam*dust(21.*p-vec2f(0.73*t,0.39*t),t)*(0.21+sun);
    let aa=fieldPixel();
    for(var i=0;i<3;i++) {
        let plane=f32(i)-1.;
        let x=p.x;
        let a=shoalCourse(x,plane);
        let scale=4.31*exp2(-1.19*plane);
        let gap=0.93+0.21*cos(3.11*x-0.49*t+plane);
        let y=(p.y-a)/gap;
        let row=y*scale*1.43;
        let lane=floor(row);
        let lag=seedAt(vec2f(lane,13.7*plane));
        let advance=t*(0.81+lag*0.47-0.11*plane);
        let col=x*scale+lag*7.31-advance;
        let key=seedAt(vec2f(floor(col),lane+17.*plane));
        let density=pin(y,0.17+0.39*key);
        let mask=smoothstep(0.11,0.49,density);
        if mask>0. {
            // Distance along a sloping course exceeds the horizontal
            // distance. Measure both axes in the local tangent frame so
            // fish keep their proportions even when the school banks.
            let slope=0.675*cos(1.73*x-0.51*t+plane*1.41)
                -0.595*sin(3.13*x+0.37*t+plane*2.9)
                -0.653*(lane+0.5)*sin(3.11*x-0.49*t+plane)/(scale*1.43);
            let stretch=sqrt(1.+slope*slope);
            let dy=(fract(row)-0.5)*gap/(1.43*stretch);
            let local=vec2f((fract(col)-0.5)*stretch+dy*slope,dy);
            let gutter=max(abs(fract(col)-0.5),abs(fract(row)-0.5));
            let fade=1.-smoothstep(0.41,0.5,gutter);
            let run=front(2u,vec4f(0.31*abs(x-0.71)+0.17*abs(y)),0.17,0.39,tanh(x));
            let flex=0.49+0.47*sin(2.7*x+0.61*t+3.51*plane+0.31*lane);
            let pitch=height(127.*(0.13+0.73*key),0);
            let flash=run+sq(flex)*(0.27+0.79*pitch);
            let fish=shoalFish(local,key,plane,t,aa*scale,flash);
            let side=0.21+0.37*satur(0.53+0.37*plane);
            let pigment=mix(fish.rgb*side,fish.rgb,0.49*sun+0.27*(1.+plane));
            c=mix(c,pigment,fish.a*mask*fade);
        }
    }
    return expose(q,c);
}
