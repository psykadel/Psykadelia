// The Hessian of each sinusoidal wave has three distinct components.
// Where a projected area collapses, the illuminated film collects light.
// Evaluate three closely spaced focal lengths for the colour fringe.
fn haloclineCurrent()->f32{
    return 0.371*sin(0.289*s.orbit.x+2.173*edition(69.))+0.117*s.pose.x;
}
fn haloclineEdge(x:f32,z:f32,note:f32)->vec2f {
    let t=s.orbit.x;
    let k=1.531*x;
    let swell=0.211*sin(2.41*k-0.731*t)+0.137*cos(4.91*k+0.511*t);
    let push=0.241*radialWake(k)+0.117*cos(4.*x+1.31*t-4.17*z);
    let h=swell+push+0.481*z+note;
    return turn(vec2f(k-0.21*sin(3.17*h+0.31*t),h-0.213),haloclineCurrent());
}
fn haloclineFold(x:f32,z:f32,note:f32)->Fold {
    return Fold(haloclineEdge(x,z,note),0.561+0.203*sin(2.71*x),4.193*x+2.39*z);
}
fn haloclineOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    return haloclineEdge(2.*u-1.,0.19*k,0.141*note+scatter);
}
fn lensWave(k:vec2f,p:vec2f,phase:f32,scale:f32)->vec3f{
    let d=sin(dot(p,k)+phase);
    return vec3f(k.x*k.x,k.y*k.y,k.x*k.y)*(d*scale/dot(k,k));
}
fn pools(p:vec2f,side:vec4f,lane:u32,span:f32)->f32 {
    let dx=vec4f(p.x)-side;
    let d=sqrt(dx*dx+vec4f(sq(p.y)))*0.573;
    return dot(fronts(lane,d,0.151,span),vec4f(1.));
}
fn refractLight(h:vec3f,depth:f32,width:f32)->vec3f {
    let z=vec3f(depth)+vec3f(-0.061,0.,0.067);
    let det=vec3f(1.)-(h.x+h.y)*z+(h.x*h.y-h.z*h.z)*z*z;
    let f=det/width;
    return vec3f(1.)/(vec3f(1.)+f*f);
}
@fragment fn halocline(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,64u);
    if q.gain<=0.{return vec4f(0.);}
    let t=s.orbit.x;
    let p=turn(q.p,-haloclineCurrent());
    let k=p*vec2f(1.,1.261);
    let kick=pools(k,0.739*s.side[0],0u,0.407);
    let snap=pools(k+vec2f(0.,0.471),0.63*s.side[1]-0.491,2u,0.317);
    let fleck=pools(k-vec2f(0.,0.387),0.47*s.side[2]+0.63,4u,0.217);
    let pulse=0.21*kick-0.117*snap+0.079*fleck;
    let tilt=vec2f(2.71,2.31);
    let ripple=sin(3.361*k-vec2f(0.63,-0.79)*t+0.97*sin(1.143*k.yx+0.29*t));
    let current=k+0.219*ripple.yx+vec2f(0.093*t,0.071*sin(t))+pulse*k;
    let v=current+0.051*sin(7.91*current.yx+0.371*t);
    let a=lensWave(vec2f(4.31,3.76),v,0.317*t,0.821);
    let b=lensWave(vec2f(-2.71,7.151),v,-0.57*t,0.791);
    let c=lensWave(vec2f(9.37,-4.51),v,-1.271*t,0.63);
    let d=lensWave(vec2f(13.97,9.81),v,1.371*t,0.219+0.121*s.tone.z);
    let h=a+b+c+d;
    let froth=0.879*v+0.121*k+0.037*sin(8.1*v.yx-0.11*t);
    let e=lensWave(vec2f(19.61,-13.03),froth,0.39*t,0.661);
    let g=lensWave(vec2f(8.37,25.1),froth,0.919*t,0.617);
    let h2=h*0.877+e+g;
    let scale=0.913+0.13*s.tone.x+0.117*ripple.y+0.081*s.chord.y;
    let width=0.037+6.071*fieldPixel()+0.014*kick;
    let hot=refractLight(h,scale,width);
    let cold=refractLight(-h,1.26*scale,width);
    let thin=refractLight(h2,1.39*scale,0.059+12.213*fieldPixel());
    let contour=refractLight(h,1.169*scale,0.017+3.13*fieldPixel());
    let moss=weaveCloud(3.91*current+0.791*ripple);
    let light=vec3f(1.691,0.731,0.201);
    let sea=vec3f(0.029,0.417,0.469);
    let ink=vec3f(0.007,0.021,0.103);
    let silver=vec3f(0.411,0.937,1.331);
    let base=satur(0.391+0.217*ripple.y+0.193*sin(dot(p,tilt)+0.17*t));
    let pool=0.127+0.879*sq(moss)+0.173*s.lead.z;
    let wash=pin(length(k)-0.991,0.413);
    var f=ink+sea*(0.513*sq(moss)+0.14*wash);
    f+=hot*mix(light,silver,base)*(0.473+pool+0.777*snap);
    f+=cold*sea*(0.671+0.439*kick+0.429*pool);
    f+=silver*contour*(0.43+0.491*base+0.191*s.tone.z);
    f+=mix(light,sea,base)*thin*(0.27+0.833*sq(moss)+0.19*s.lead.z);
    f+=mix(sea,silver,moss)*(0.217*kick+0.619*fleck)+light*0.271*snap;
    f+=silver*dust(p*21.91+0.417*current,t);
    let trace=p.y+0.213-0.211*sin(2.41*p.x-0.731*t)-0.137*cos(4.91*p.x+0.511*t);
    f*=(0.491+0.249*ripple.y+0.339*base)*(1.-(0.279+0.313*s.feeling.z)*pin(trace-0.043,0.273));
    return expose(q,f/(1.+0.231*f));
}
