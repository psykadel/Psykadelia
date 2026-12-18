// Labyrinth • follow Ariadne's thread out of a moving spiral.
struct Tunnel { eye:vec2f, spin:f32, drive:f32, count:f32, facet:f32, lean:f32, swell:f32 }
fn tunnel()->Tunnel{
    let t=s.orbit.x;
    let alt=edition(34.);
    let count=5.+floor(1.731+1.531*sin(alt*1.81));
    let drift=TAU*fract(s.wheel.z/6.);
    let eye=vec2f(0.203*sin(drift+0.16*t)+0.093*s.poise.w,0.081*cos(0.411*t)+0.217*s.melody.x);
    let spin=TAU*fract(s.wheel.x/48.)+0.027*t+0.041*s.tone.y;
    let drive=0.125*s.wheel.x+0.058*t;
    let facet=0.071+0.031*sin(0.49*t)+0.063*s.chord.y;
    let lean=0.257*sin(0.218*t+alt)+0.117*s.melody.y+0.157*s.tone.x;
    let swell=0.061*s.chapter.w+0.049*s.pose.z;
    return Tunnel(eye,spin,drive,count,facet,lean,swell);
}
fn tunnelShape(a:f32,h:Tunnel,r:f32)->f32{
    let theta=a-h.spin+h.lean*log(r+0.12);
    let flute=cos(theta*h.count)+0.24*cos(theta*2.*h.count+0.31*s.orbit.x);
    return 1.+h.facet*flute+0.04*cos(2.*theta+0.531*s.orbit.x);
}
fn labyrinthFold(x:f32,z:f32,note:f32)->Fold{
    let h=tunnel();
    let a=PI*x+h.spin+1.491*z;
    let f=0.5+0.5*cos(4.*a+4.731*z+0.52*s.orbit.x);
    let r=0.571+0.164*f+0.537*note+h.swell;
    let w=r*(1.-0.893*z);
    let radius=w*tunnelShape(a,h,w);
    let p=h.eye+vec2f(cos(a),sin(a))*radius;
    return Fold(p,0.547+0.31*f,a+0.97*f+2.17*z);
}
fn labyrinthOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let h=tunnel();
    let a=TAU*u+h.spin+k*0.79;
    let w=0.16+0.691*k+0.121*note;
    let radius=w*tunnelShape(a,h,w)+scatter;
    return h.eye+vec2f(cos(a),sin(a))*radius;
}

// Each flight returns the closest point offset and distance along
// Ariadne's thread. Its length is measured before the knots loosen.
fn mazeFlight(p:vec2f,start:vec2f,axis:vec2f,len:f32,at:f32,arch:f32)->vec3f{
    let q=p-start;
    let u=clamp(dot(q,axis),0.,len);
    return vec3f((q-u*axis)*vec2f(1.,arch),at+u);
}
fn closerKey(v:vec3f,w:vec3f)->vec3f{
    return select(v,w,dot(w.xy,w.xy)<dot(v.xy,v.xy));
}
fn keyway(uv:vec2f,arch:f32)->vec3f{
    let p=vec2f(uv.x,(uv.y-0.5)/arch+0.5);
    let x=vec2f(1.,0.);
    let y=x.yx;
    var k=mazeFlight(p,vec2f(0.,0.875),x,0.125,0.,arch);
    k=closerKey(k,mazeFlight(p,vec2f(0.125,0.875),-y,0.75,0.125,arch));
    k=closerKey(k,mazeFlight(p,vec2f(0.125,0.125),x,0.75,0.875,arch));
    k=closerKey(k,mazeFlight(p,vec2f(0.875,0.125),y,0.5,1.625,arch));
    k=closerKey(k,mazeFlight(p,vec2f(0.875,0.625),-x,0.25,2.125,arch));
    k=closerKey(k,mazeFlight(p,vec2f(0.625,0.625),-y,0.25,2.375,arch));
    k=closerKey(k,mazeFlight(p,vec2f(0.625,0.375),-x,0.25,2.625,arch));
    k=closerKey(k,mazeFlight(p,vec2f(0.375,0.375),y,0.5,2.875,arch));
    return closerKey(k,mazeFlight(p,vec2f(0.375,0.875),x,0.625,3.375,arch));
}

@fragment fn labyrinth(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,29u);
    if q.gain<=0.{return vec4f(0.);}
    let h=tunnel();
    let p=q.p-h.eye;
    let t=s.orbit.x;
    // Let the live spectrum surge closer than the distant masonry.
    // Otherwise the same kick pulls every course forward by a full groove.
    let r=max(0.009,length(p))/(1.-0.65*BASS_PUSH*s.pressure[1].w);
    let a=atan2(p.y,p.x);
    let theta=a-h.spin+h.lean*log(r+0.12);
    let sector=theta*h.count/TAU;
    let wall=fract(sector+0.5)-0.5;
    let ridge=cos(wall*TAU/h.count);
    let radial=-1.38*log(r*ridge);
    let z=radial+h.drive;
    // Crossing the angular seam advances by one full course. Both
    // coordinates remain periodic for either handedness of the stair.
    let hand=select(1.,-1.,sin(edition(34.)*2.39)<0.);
    let uv=fract(vec2f(sector,z-hand*theta/TAU));
    let pixelSpan=fieldPixel()*1.69/r;
    let flow=0.5+0.5*cos(2.*theta-0.71*t+2.1*radial);
    let pitch=0.5+0.49*cos(theta*h.count+0.77*r);
    let response=0.31*q.band+0.69*height(127.*pitch,0);
    // The melodic contour moves the vanishing point. Harmonic tension
    // raises the walls, leaving a wider open passage as the chord settles.
    let arch=clamp(0.511+0.96*s.chord.y-0.19*s.melody.w,0.379,1.);
    let k=keyway(uv,arch);
    let dist=length(k.xy);
    let normal=k.xy/max(dist,0.001);
    let light=turn(vec2f(0.911,0.41),theta-0.319*t);
    let face=dot(normal,light);
    let relief=0.5+0.49*cos(5.*a-0.63*t+0.87*wall+radial);
    let marble=noise2(19.*p+0.23*t);
    let wallColor=mix(vec3f(0.013,0.171,0.58),vec3f(0.511,0.021,0.371),flow);
    let stone=wallColor*(0.043+0.139*relief)*(0.49+0.67*marble);
    let brass=vec3f(1.41,0.379,0.037);
    let jade=vec3f(0.014,0.691,1.431);
    let flame=mix(brass,jade,0.5+0.5*cos(1.13*radial+2.*a+0.43*t));
    let width=0.3+0.7*arch;
    let d=dist/width;
    let px=pixelSpan/width;
    let lip=thread(d-0.061,0.005,px);
    let edge=thread(d-0.091,0.003,px);
    let rim=pin(d-0.071,0.021);
    let gleam=(0.39+0.76*relief+0.49*response)*sq(0.69+0.63*face);
    let bevel=0.491*lip+0.291*edge+0.119*rim;
    let cornice=min(uv.y,1.-uv.y);
    let wallLight=thread(cornice-0.027,0.004,pixelSpan);
    let angle=fract(uv.x*12.)-0.5;
    let gilt=thread(abs(angle)*0.05+cornice-0.017,0.005,pixelSpan);
    let carving=(0.107*wallLight+0.27*gilt)*(0.29+relief+0.371*s.kit.z);
    let surface=stone+flame*((0.113+gleam)*bevel+carving);
    let path=floor(sector)+0.25*k.z;
    // One bright bead per revolution advances on the swung beat.
    let trail=fract(path/h.count-s.wheel.y/8.+0.5)-0.5;
    let gem=pin(trail,0.006);
    let stream=pin(trail,0.053);
    let run=0.5+0.5*cos(theta+1.47*radial+0.51*t);
    let ring=radialWake(r*ridge-0.09);
    let shine=0.107+0.23*sq(run)+0.21*response+0.17*s.melody.z+1.31*s.chord.w+0.89*ring;
    let braid=thread(dist,0.005,pixelSpan)+0.077*pin(dist,0.021);
    let wire=braid*(shine+0.93*stream+2.71*gem);
    let bead=thread(length(vec2f(dist,trail*h.count*1.961)),0.024,pixelSpan);
    let silk=mix(flame,brass,0.39+0.39*s.melody.z);
    let line=wire*(0.39*vec3f(1.41,0.81,0.47)+silk)+vec3f(2.1,1.41,0.79)*bead;
    let iris=0.119+0.023*s.pose.z+0.019*s.chord.y-0.033*s.tone.x;
    let opening=r*ridge-iris;
    let halo=pin(opening,0.043);
    let border=thread(opening,0.003,fieldPixel());
    let inset=thread(opening-0.021,0.0017,fieldPixel());
    let crown=0.54+0.45*cos(TAU*sector);
    let core=brass*(0.073*halo+0.471*border+0.31*inset*crown)*(1.+0.93*ring);
    let visible=smoothstep(0.,0.239,opening);
    return expose(q,(surface+line)*visible+core);
}
