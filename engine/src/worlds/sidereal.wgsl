// Forty-eight lights arc around a moving pole. The body of each trail
// remembers the pitch energy at that point, with an instantaneous head.
fn siderealPole()->vec2f{
    let v=edition(81.)*2.132;
    return vec2f(0.431*cos(0.219*s.orbit.x+v)+0.137*s.diction.w,
                 0.211*sin(0.273*s.orbit.x+v)-0.071);
}
fn nightTilt()->f32{
    return 0.357*sin(0.273*s.orbit.x+edition(81.)*1.719)+0.117*s.pose.x;
}
fn timeLapse(angle:f32,r:f32,flat:f32)->vec2f {
    return turn(vec2f(cos(angle),flat*sin(angle))*r,nightTilt());
}
fn siderealTrace(u:f32,track:u32)->Stroke{
    let t=s.orbit.x;
    let z=f32(track);
    let seed=fract(z*0.381966+0.174*edition(81.));
    let k=fract(z*0.716837+0.091);
    let band=mix(0.054,0.953,k);
    let age=u*(84.+119.*seed);
    let m=sampleHistory(band,age);
    let note=pitchLight(z);
    let flat=0.733+0.107*cos(t*0.173+edition(81.))+0.071*seed;
    let speed=0.313+0.361*k;
    let head=t*speed+TAU*seed+0.117*s.poise.x;
    let angle=head-u*(0.853+3.139*k);
    let radius=0.119+1.361*(z/48.)+0.093*cos(t*0.389+z*0.319);
    let ray=timeLapse(angle,radius,flat);
    let slope=timeLapse(angle+PI*0.5,1.,flat);
    let white=vec3f(1.393,1.287,1.017);
    let solar=mix(vec3f(1.711,0.167,0.013),vec3f(1.5,0.873,0.197),seed);
    let night=mix(vec3f(0.217,0.081,1.711),vec3f(0.127,1.211,1.419),seed);
    let dye=mix(night,solar,smoothstep(0.33,0.63,k+0.227*cos(z*0.317)));
    let core=pin(u*radius,0.003+0.003*note);
    let heat=0.259+1.091*m+0.511*note;
    let color=(dye*heat+white*core)*(1.-smoothstep(0.,1.,u))*(1.-0.591*u);
    return Stroke(siderealPole()+ray,slope,color,1.219+1.611*m+core*(1.737+2.719*note));
}
fn siderealWire(a:f32,z:f32,note:f32)->vec2f{
    let angle=a+0.251*s.orbit.x+0.761*z;
    let orbit=0.487+0.373*z+note+0.173*cos(2.*angle+1.93*z-0.173*s.orbit.x);
    return siderealPole()+timeLapse(angle,orbit,0.799);
}
fn siderealFold(x:f32,z:f32,note:f32)->Fold{
    let a=PI*x;
    return Fold(siderealWire(a,z,note),0.491+0.271*sin(a),a+1.77*z);
}
fn siderealOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return siderealWire(TAU*u,0.71*k,0.171*note+scatter);
}
@fragment fn sidereal(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,76u);
    if q.gain<=0.{return vec4f(0.);}
    let t=s.orbit.x;
    let p=q.p-siderealPole();
    let d=length(p);
    let uv=turn(p,-0.0331*t+1.17*d);
    let f=weaveCloud(2.419*uv+0.019*t);
    let n=weaveCloud(7.39*uv+0.91*f+0.037*t);
    let stars=dust(29.671*uv,t)+0.511*dust(17.331*uv,t);
    let nebula=vec3f(0.447,0.169,0.591)*sq(sq(f+0.171*n));
    let spark=pin(d,0.017)+pin(p.x,0.003)*pin(p.y,0.071)+pin(p.y,0.003)*pin(p.x,0.137);
    let core=vec3f(1.29,1.131,0.817)*(spark+0.311*pin(d,0.087))*(0.497+0.671*s.lead.y);
    let base=vec3f(0.011,0.017,0.071)+nebula+stars*(0.39+0.711*f);
    return expose(q,base+core+recordedLight(q.p,76u));
}
