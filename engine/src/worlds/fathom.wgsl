// The head of each fall is live. Successive points follow one pitch
// through 3.4 seconds, with the two sides listening to opposite channels.
fn gorgeTurn()->f32 {
    return 0.173*sin(0.183*s.orbit.x+1.26*edition(78.))+0.111*s.pose.x;
}
fn gorgeCenter(y:f32)->f32 {
    return 0.137*sin(2.83*y+0.361*s.orbit.x)+0.091*s.diction.w;
}
fn gorgeEdge(x:f32,z:f32,note:f32)->vec2f{
    let k=x*1.391;
    let t=s.orbit.x;
    let y=0.471*sqrt(x*x+0.037)-0.273+0.149*cos(5.13*x+0.47*t)+note+0.311*z;
    return turn(vec2f(k+gorgeCenter(y),y),gorgeTurn());
}
fn fathomFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(gorgeEdge(x,z,note),0.719-0.231*sq(x),3.71*x-1.983*z);
}
fn fathomOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return gorgeEdge(2.*u-1.,0.53*k,0.177*note+scatter);
}
fn fathomTrace(u:f32,track:u32)->Stroke{
    let side=select(-1.,1.,track>=24u);
    let z=f32(track%24u)/23.;
    let band=0.061+0.899*z;
    let age=204.*u;
    // Smooth along the trail, preserving the newest row at both inlets.
    let w=min(age*0.5,1.173);
    let sample=0.5*detailHistory(band,age)+0.25*(detailHistory(band,age-w)+detailHistory(band,age+w));
    let shoulders=sampleHistory(band,age-w)+sampleHistory(band,age+w);
    let tails=sampleHistory(band,age-2.*w)+sampleHistory(band,age+2.*w);
    let signal=0.32*sampleHistory(band,age)+0.237*shoulders+0.103*tails;
    let energy=signal*(1.+side*(sample.x-0.5)*1.39);
    let y=1.023-2.173*u+0.097*sin(6.71*z+0.397*s.orbit.x);
    let phase=6.87*u+0.511*s.orbit.x+1.33*side+3.73*z+edition(78.);
    let lip=0.153+0.991*z+0.181*cos(phase)+0.071*cos(2.4*phase);
    let x=gorgeCenter(y)+side*(lip+0.179*y*y-0.397*energy);
    let axis=gorgeTurn();
    let tone=0.5+0.5*sin(4.137*z+0.71*side-0.29*s.orbit.x);
    let dye=mix(vec3f(0.131,0.057,1.619),vec3f(0.039,1.303,1.013),tone);
    let blaze=mix(vec3f(1.33,0.047,0.153),vec3f(1.493,1.137,0.271),tone);
    let rgb=mix(dye,blaze,smoothstep(0.131,0.741,energy+0.371*sample.z));
    let heat=0.219+0.891*energy+0.391*sample.z;
    let fade=1.-smoothstep(0.837,1.,u);
    return Stroke(turn(vec2f(x,y),axis),turn(vec2f(0.,1.),axis),rgb*heat*fade,2.19+3.17*energy);
}
@fragment fn fathom(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,73u);
    if q.gain<=0.{return vec4f(0.);}
    let p=turn(q.p,-gorgeTurn());
    let t=s.orbit.x;
    let dx=abs(p.x-gorgeCenter(p.y));
    let d=(dx-0.511-0.179*p.y*p.y);
    let spray=weaveCloud(vec2f(6.11*p.x,1.913*p.y+0.517*t));
    let flecks=dust(p*23.17+vec2f(0.,2.31*t),t);
    let wall=pin(d,0.313)*(0.17+0.917*sq(spray));
    let fog=vec3f(0.057,0.23,0.331)*wall+vec3f(0.137,0.033,0.171)*sq(spray);
    let threads=recordedLight(q.p,73u);
    let color=threads*(0.737+0.173*s.tone.y+0.381*spray);
    return expose(q,vec3f(0.003,0.009,0.023)+color+fog+flecks*(0.071+wall));
}
