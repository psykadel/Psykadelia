// Bipolar coordinates turn the two ends of an infinite tiled ribbon
// into pupils. They roll apart with the stereo field and trade places
// on a return. No previous-frame buffer or recursive texture sampling.
fn counterAngle()->f32 {
    let hand=select(-1.,1.,u32(edition(51.))%2u==0u);
    return hand*(0.326+0.237*cos(0.314*s.orbit.x)+0.16*s.pose.x);
}
fn counterSpan()->f32 {
    return 0.62+0.12*s.stereo.y+0.074*sin(0.46*s.orbit.x)+0.09*s.tone.x;
}
fn counterTrack(a:f32,z:f32,rise:f32)->vec2f{
    let span=counterSpan();
    let flap=sin(a);
    let d=0.37*z+0.081*sin(0.63*s.orbit.x-4.9*z);
    let v=vec2f((span+0.393)*flap,(0.49+d)*sin(2.*a+0.84*d));
    let tangent=vec2f((span+0.393)*cos(a),2.*(0.49+d)*cos(2.*a+0.84*d));
    let normal=normalize(vec2f(-tangent.y,tangent.x));
    return turn(v+normal*(rise+0.36*z),counterAngle());
}
fn counterflowFold(x:f32,z:f32,note:f32)->Fold{
    let a=PI*x+0.41*sin(0.62*s.orbit.x)+z*0.53;
    return Fold(counterTrack(a,z,note),0.43+0.285*cos(a),3.51*x-2.43*z+0.61*sin(a));
}
fn counterflowOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return counterTrack(TAU*u,0.21*k,0.157*note+scatter);
}
@fragment fn counterflow(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,46u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=turn(q.p,-counterAngle());
    let sep=counterSpan();
    let a=p-vec2f(sep,0.);
    let b=p+vec2f(sep,0.);
    let ra=max(0.00001,dot(a,a));
    let rb=max(0.00001,dot(b,b));
    let along=0.5*log(ra/rb);
    let across=atan2(a.y*b.x-a.x*b.y,dot(a,b));
    let slope=2.*sep*inverseSqrt(ra*rb);
    let footprint=fieldPixel()*slope;
    // Integral angular harmonics keep the back seam continuous. The slow
    // carrier leans one way and the narrow inlay runs against it.
    let lilt=0.51*sin(0.57*t)+0.51*s.pose.z;
    let wave=sin(across*3.+along*2.1-0.63*t+lilt);
    let twist=across+0.48*along+0.12*wave;
    let strips=twist*9.+1.86*t+0.81*s.poise.x;
    let seams=along*14.1+2.71*sin(2.*twist+0.47*t)-2.33*t+0.62*wave;
    let fade=1.-smoothstep(0.031,0.121,footprint);
    let width=clamp(0.046+footprint*13.,0.052,0.97);
    let u=cos(strips);
    let v=sin(seams);
    let tile=smoothstep(-width,width,u)*2.-1.;
    let pocket=smoothstep(-width,width,v)*2.-1.;
    let arc=0.5+0.5*cos(3.*twist+along+0.38*t);
    let ruby=vec3f(1.42,0.032,0.269);
    let ultramarine=vec3f(0.132,0.011,0.631);
    let cream=vec3f(1.81,1.27,0.63);
    let mint=vec3f(0.027,1.09,0.836);
    let side=smoothstep(-0.49,0.49,along+0.23*sin(2.*twist));
    let ray=0.5+0.5*cos(6.*twist-3.8*along+1.03*t);
    let warm=mix(ruby,cream,0.876*ray);
    let cool=mix(ultramarine,mint,arc);
    let dye=mix(cool,warm,side);
    let enamel=mix(ultramarine,ruby,0.5+0.5*sin(across+0.4*t));
    let block=0.5+0.5*tile*pocket;
    let belly=sqrt(abs(u*v));
    let glint=pin(cos(strips+0.51),0.16+width*0.29);
    let soft=0.17+0.83*belly;
    let bright=mix(dye*0.38,dye,arc)+0.22*glint*cream;
    var f=mix(enamel*0.119,bright,block)*soft;
    let runner=sin(seams*0.5+along*6.3+3.9*t+sin(twist)*5.);
    let thread=pin(u,0.095+0.52*width);
    let snap=0.37*s.kit.y+0.29*s.rhythm2.y+0.15*q.band;
    let hot=pin(runner,0.31)*(0.54+snap);
    f+=thread*(0.081+hot)*mix(mint,cream,1.-side);
    let well=smoothstep(0.039,0.247,min(ra,rb));
    let deep=mix(dye*0.17,f,fade);
    let rim=pin(min(ra,rb)-0.052,0.013);
    let shadow=mix(0.14,0.89,well)*(0.63+0.33*cos(2.*twist+0.27*t));
    return expose(q,deep*shadow+0.132*dye*rim);
}
