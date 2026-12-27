// A stack of tilted plates takes a narrow incident beam apart. Each
// frequency leaves at a different angle. Sidebands strike the opposite
// edge of each plate and carry a weaker, reflected spectrum.
fn dichroicAngle()->f32 {
    return 0.31*sin(0.31*s.orbit.x+1.71*edition(167.))+0.17*s.poise.x;
}
fn dichroicFan()->f32 {
    return 0.63+0.19*cos(0.41*s.orbit.x)+0.21*s.pose.z;
}
fn dichroicFold(x:f32,z:f32,note:f32)->Fold {
    let r=abs(x);
    let lead=0.091*sin(0.59*s.orbit.x);
    let parallax=(0.63+0.37*r)*z;
    let u=1.71*r-0.29+0.27*z;
    let y=lead+x*(0.49+0.31*parallax)*dichroicFan()+sign(x)*r*note;
    return Fold(turn(vec2f(u,y),dichroicAngle()),0.63-0.41*z,x*5.1+z*1.3);
}
fn dichroicOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let x=-1.93+1.91*u;
    let y=0.091*sin(0.59*s.orbit.x)-0.21*x+scatter+0.21*note+0.17*k;
    return turn(vec2f(x,y),dichroicAngle());
}

fn dichroicFilm(phase:f32)->vec3f {
    let hue=cos(vec3f(0.,4.19,2.09)+phase);
    let value=vec3f(0.57,0.53,0.51)+vec3f(0.41,0.47,0.49)*hue;
    return 0.011+value*value*vec3f(1.39,1.37,1.43);
}
@fragment fn dichroic(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,162u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let aa=fieldPixel();
    let axis=turn(q.p,-dichroicAngle());
    let p=axis-vec2f(0.,0.091*sin(0.59*t));
    let x=p.x;
    let y=p.y;
    let ink=vec3f(0.011,0.004,0.051);
    let dye=vec3f(0.093,0.031,0.39);
    let glass=vec3f(0.73,1.39,1.71);
    let red=vec3f(1.41,0.031,0.071);
    let g=weaveCloud(p*vec2f(7.91,3.31)+vec2f(-0.19*t,0.07*t));
    let flare=front(2u,vec4f(0.49*abs(x)),0.17,0.39,tanh(x));
    let breath=front(0u,vec4f(0.41*abs(y)),0.31,0.47,tanh(x));
    var c=ink+dye*(0.17*sq(g)+0.039*pin(y,0.31));
    let ray=y+0.21*x;
    let white=pin(ray,0.009)+0.23*pin(ray,0.047);
    c+=glass*white*(0.47+0.91*s.lead.z)*(1.-smoothstep(-0.67,-0.11,x));
    // The hot lines lie on the actual sound bands. Integrate fine combs
    // near the apex where several lines fit inside a single pixel.
    let germ=max(0.,x+0.33);
    let h=0.027+germ*dichroicFan();
    let u=satur(0.51+0.51*y/h);
    let note=height(127.*u,0);
    let fade=smoothstep(0.,0.19,germ);
    let phase=6.39*u+0.27*t;
    let width=clamp(aa*17.3/h,0.043,0.39);
    let lattice=pin(fract(31.*u)-0.5,width);
    let comb=mix(lattice,0.21,smoothstep(0.13,0.39,width));
    let beam=dichroicFilm(phase)*(0.071+sq(g)+0.39*comb)*(0.51+note+flare);
    let fan=fade*(1.-smoothstep(0.79,1.01,abs(y)/h));
    c+=beam*fan+glass*0.31*pin(abs(y)-h,0.007)*fade;
    // Steep cut glass, each stave resting at a different angle.
    for(var i=0;i<5;i++) {
        let n=f32(i)-2.;
        let a=0.39*n+0.17*sin(0.37*t+1.31*n);
        let pinion=0.071*sin(0.41*t+2.1*n);
        let v=turn(p-vec2f(0.21*n+pinion,0.),a);
        let halfSpan=0.83-0.079*abs(n)+0.17*sin(2.13*n+0.47*t);
        let side=abs(v.x)-0.079-0.047*v.y;
        let d=max(side,abs(v.y+v.x)-halfSpan);
        let edge=pin(d,0.006);
        let edge2=pin(side+0.017,0.003)*pin(v.y,0.49);
        let flicker=height(123.*satur(abs(v.y)),0);
        let prism=1.-smoothstep(-aa,aa,d);
        let line=abs(0.21*v.y+v.x);
        let split=pin(line,0.013);
        let slit=pin(abs(v.x-0.37*pinion)-0.31*abs(y),0.021);
        let reflection=dichroicFilm(11.3*v.x+4.91*v.y+0.39*t+3.1*n);
        let facet=select(0.11,0.37,v.x>0.21*v.y);
        let coat=reflection*(facet+0.19*split+0.71*slit);
        let inside=coat*(0.37+0.41*g+0.79*flicker)+glass*0.11*split;
        c=mix(c,inside+c*0.37,prism*0.81);
        c+=reflection*(0.59*edge+0.31*edge2)*(0.41+breath+0.61*flicker);
        c+=red*pin(d+0.029,0.013)*split*0.43;
    }
    let core=pin(length(p),0.047);
    let prismLight=pin(y-0.37*x,0.011)*pin(x,0.31);
    c+=glass*(core+0.41*prismLight)*(0.67+flare+breath);
    c+=glass*dust(p*21.-0.29*t,t)*(0.21+0.39*fan+s.kit.z);
    return expose(q,c);
}
