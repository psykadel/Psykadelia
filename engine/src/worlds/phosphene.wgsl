// A triangular lattice in bipolar coordinates. One pole is a source,
// the other a sink. The logarithm of the distance ratio runs along a
// stream, and the angle subtended by the poles picks out the stream.
// Three standing waves change from rolls to a moving honeycomb.
fn phospheneSplit()->f32 {
    return 0.69+0.17*sin(0.29*s.orbit.x+1.13*edition(185.))+0.057*s.pose.z;
}
fn phospheneBank()->f32 {
    return 0.47*cos(0.21*s.orbit.x+1.31*edition(185.))+0.13*s.poise.x;
}
fn phospheneMap(u:f32,v:f32)->vec2f {
    let e=exp(u);
    let x=e-1./e;
    let d=e+1./e-2.*cos(v);
    let q=vec2f(x,2.*sin(v))*phospheneSplit()/d;
    return turn(q,phospheneBank());
}
fn phospheneFold(x:f32,z:f32,note:f32)->Fold {
    let u=x*4.71;
    let v=PI+0.31*sin(3.73*x-0.47*s.orbit.x)+0.89*z-1.31*note;
    return Fold(phospheneMap(u,v),0.57-0.31*z,u*1.31-3.71*z);
}
fn phospheneOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let v=1.79+0.37*k+0.41*note+scatter;
    return phospheneMap(7.31*(u-0.5),v);
}

@fragment fn phosphene(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,180u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=turn(q.p,-phospheneBank());
    let half=phospheneSplit();
    let a=p+vec2f(half,0.);
    let b=p-vec2f(half,0.);
    let l=max(0.0001,length(a));
    let r=max(0.0001,length(b));
    let x=log(l/r);
    let y=atan2(2.*half*p.y,dot(a,b));
    let px=fieldPixel()*2.*half/(l*r);
    let distortion=0.47*sin(0.27*t)+0.19*s.chord.x;
    let curl=0.47*sin(3.*y+0.39*t)+1.31*distortion*cos(2.*y-0.53*t);
    let u=8.660254*x-0.79*t+curl;
    let v=5.*y+1.71*distortion*x+0.39*sin(3.31*x-0.31*t);
    let bias=0.51+0.41*cos(0.31*t+0.61*x+s.chord.y);
    let beat=front(0u,vec4f(0.21*abs(x)),0.27,0.47,tanh(p.x));
    let chime=front(4u,vec4f(0.19*abs(x)),0.23,0.27,tanh(p.x));
    let tone=height(127.*(0.5+0.47*cos(y+0.39*t)),0);
    let rolls=cos(u+v);
    let honey=0.5*(cos(u-v)+cos(2.*v));
    let field=rolls+2.*bias*honey;
    let threshold=0.31*cos(0.61*t+0.37*x)+0.23*beat;
    let d=field-threshold;
    let aa=px*13.;
    let fade=1.-smoothstep(0.47,2.31,aa);
    let glass=1.-smoothstep(-0.13-aa,0.13+aa,d);
    let ink=vec3f(0.013,0.003,0.051);
    let violet=vec3f(0.27,0.011,0.79);
    let coral=vec3f(1.31,0.027,0.31);
    let peach=vec3f(1.43,0.53,0.071);
    let mint=vec3f(0.071,1.43,0.73);
    let blue=vec3f(0.013,0.31,1.39);
    let pearl=vec3f(1.47,1.19,0.91);
    let tint=0.5+0.47*sin(1.31*x-0.27*t+2.*y);
    let left=mix(blue,mint,tint);
    let right=mix(coral,peach,0.5+0.47*cos(2.*y+0.17*t));
    let edge=gardenPin(d,0.13,aa);
    let glow=gardenPin(d-0.39,0.19,aa);
    let key=gardenPin(d+0.47,0.093,aa);
    let crease=pin(sin(7.3*field-0.79*t),0.19)*(1.-smoothstep(0.13,0.53,aa));
    let sheen=0.5+0.47*cos(v)*sin(u);
    let panel=mix(right,left,glass)*(0.21+0.49*sheen+0.27*tone);
    let lining=mix(violet,left,glow)+pearl*key*(0.31+tone);
    let cloth=ink+panel*(0.51+0.49*beat)+0.29*lining+pearl*0.17*crease;
    var c=mix(ink,cloth,fade)+pearl*edge*(0.41+0.57*chime);
    c+=mix(coral,mint,smoothstep(-0.31,0.31,x))*pin(min(l,r),0.071)*(0.43+beat);
    return expose(q,c);
}
