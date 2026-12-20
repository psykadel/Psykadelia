// A family of linked circles on a torus. Two opposing rings carry each
// pitch class. Raising a pair moves it onto the surface of a wider torus.
struct Fibre {
    center:vec3f,
    ray:vec3f,
    plane:vec3f,
}
fn linkedCircle(u:f32,phase:f32,eta:f32)->Fibre{
    let a=vec3f(sin(phase),cos(phase),0.);
    let b=vec3f(a.y*cos(eta),-a.x*cos(eta),sin(eta));
    let radial=a*cos(u)+b*sin(u);
    return Fibre((a*sin(eta)+radial)/cos(eta),radial,cross(a,b));
}
fn turnFibre(p:vec3f,rest:Fibre,targetFrame:Fibre)->vec3f{
    let r=dot(p,rest.ray);
    let n=dot(p,rest.plane);
    let l=dot(p,cross(rest.plane,rest.ray));
    return targetFrame.ray*r+targetFrame.plane*n+cross(targetFrame.plane,targetFrame.ray)*l;
}
fn villarceauTilt()->vec3f{
    let t=s.orbit.x;
    let v=1.311*edition(101.);
    return vec3f(0.651+0.64*sin(t*0.339+v)+0.171*s.poise.y,
                 0.391*sin(0.281*t+0.79*v)+0.197*s.poise.x,
                 0.391*cos(t*0.213+v)+0.219*s.poise.w);
}
fn villarceauSpin()->f32{
    return s.orbit.x*0.241+edition(101.)*1.79;
}
fn linkOrbits(input:Joint,key:vec3u)->Joint {
    let id=f32(key.y);
    let u=TAU*f32(key.z)/256.;
    let theta=TAU*id/24.;
    let spin=villarceauSpin();
    let angle=theta+spin;
    let t=s.orbit.x;
    let ripple=cos(3.*theta+0.731*t+0.57*s.poise.x);
    let note=pitchLight(id);
    let drive=0.31*s.chord.x+0.67*s.chord.y;
    let shape=0.557+(0.137+0.043*drive)*ripple+0.121*note+0.047*s.poise.z;
    let baseFrame=linkedCircle(u,theta,0.56);
    let newFrame=linkedCircle(u,angle,clamp(shape,0.391,0.817));
    let bead=pin(sin(1.5*u-1.417*t+theta),0.219);
    let energy=sampleHistory(abs(cos(0.5*theta)),27.*(1.+sin(u)));
    let heat=front(2u,vec4f(0.41*(1.+cos(u))),0.241,0.391,sin(angle));
    let slide=0.531*note+0.931*energy+0.411*heat;
    var j=input;
    j.p=newFrame.center+turnFibre(input.p-baseFrame.center,baseFrame,newFrame);
    j.n=turnFibre(input.n,baseFrame,newFrame);
    j.glow=0.047+0.179*bead+slide*(0.251+1.93*bead);
    j=rotateJoint(j,villarceauTilt());
    j.p*=0.423;
    return j;
}

fn villarceauGilt(x:CarvedCorner,c:vec3f,rim:f32,r:vec3f)->vec3f{
    let t=s.orbit.x;
    let p=x.local;
    let depth=smoothstep(-0.697,0.417,x.pos.z);
    let edge=pin(r.x*0.31+r.z*0.71-0.17,0.079);
    let crosslight=pin(r.y-0.437,0.17);
    let sheen=0.39*crosslight+0.31*edge;
    let hue=0.5+0.5*sin(3.71*p.z+1.731*p.y+0.431*t);
    let copper=vec3f(1.941,0.573,0.063);
    let sun=vec3f(1.391,0.993,0.273);
    let aqua=vec3f(0.041,0.97,0.971);
    let rose=vec3f(1.33,0.031,0.217);
    let cobalt=vec3f(0.131,0.191,1.091);
    let along=0.5+0.5*cos(21.*p.z+11.*p.y+sin(7.*p.x)+1.831*t);
    let jewel=pin(sin(11.7*p.y+4.73*p.x+0.417*t),0.131);
    let shade=0.117+0.913*depth*depth;
    var dye=mix(aqua,cobalt,hue);
    if x.finish==1u {dye=mix(copper,sun,hue);}
    if x.finish==8u {dye=mix(cobalt,rose,hue);}
    let wire=dye*(0.123+1.37*rim+0.417*sheen+0.673*along*along);
    let spark=0.273*jewel+0.193*edge+0.739*sq(x.aura);
    let shine=mix(sun,vec3f(1.31,1.71,2.03),depth)*spark;
    let streak=2.31*pin(r.y+0.471*r.x-0.39,0.091)*vec3f(0.753,0.931,1.173);
    return (wire+shine+streak+0.139*c)*shade+(0.17+1.391*depth)*dye*x.aura;
}

fn villarceauBelt(x:f32,z:f32,note:f32)->vec3f{
    let tilt=villarceauTilt();
    let a=x*PI;
    let twist=villarceauSpin()+0.67*s.poise.z;
    let lobe=sin(3.*a+twist+2.31*z);
    let r=0.919+0.103*lobe+0.731*note-0.273*z;
    let w=0.19*cos(2.*a-twist+2.27*z)+0.239*z;
    let point=vec3f(r*sin(a),-r*cos(a),w);
    let v=pose(point,tilt.x*0.47,tilt.y*0.69,tilt.z);
    return vec3f(v.xy*vec2f(1.43,0.929),v.z);
}
fn villarceauFold(x:f32,z:f32,note:f32)->Fold{
    let p=villarceauBelt(x,z,note);
    return Fold(p.xy,0.771+0.14*p.z-0.214*z,2.99*x+2.71*z);
}
fn villarceauOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return villarceauBelt(2.*u-1.,0.419*k,0.31*note+scatter).xy;
}

@fragment fn villarceau(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,96u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=q.p/vec2f(1.27,1.);
    let r=length(p);
    let turntable=villarceauSpin();
    let a=atan2(p.y,p.x);
    let ellipse=turn(p,turntable*0.27);
    let field=weaveCloud(ellipse*2.517+0.09*t);
    let voids=vec3f(0.031,0.023,0.131);
    let ruby=vec3f(0.471,0.031,0.131);
    let glass=vec3f(0.019,0.447,0.633);
    let warm=vec3f(1.731,0.437,0.037);
    let wave=sin(17.31*r-0.171*t+2.31*field+2.731*sin(5.*a+turntable));
    let halo=pin(wave,0.131)*pin(r-0.89,0.319);
    let inner=pin(r,0.271);
    let heat=radialWake(r);
    var c=voids*(0.21+0.719*field)+ruby*sq(field)*pin(r,0.941);
    c+=warm*(0.039*halo+0.081*heat+0.137*inner);
    c+=glass*(halo*field*0.21+inner*inner*0.219);
    c+=dust(13.*ellipse,t)*glass*0.717;
    c=inlay(p,96u,c);
    return expose(q,c/(1.+0.271*c));
}
