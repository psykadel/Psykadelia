// A phase portrait of convection. Each pen slides over a different
// section of the orbit. The ages of its notes increase towards the tail.
@group(0) @binding(15) var<storage,read> convection:array<vec4f,4096>;

fn attractorTilt()->f32{
    return 0.241*sin(0.273*s.orbit.x+1.13*edition(105.))+0.107*s.pose.x;
}
fn attractorView(p:vec3f,yaw:f32,bend:f32)->vec3f{
    let side=turn(p.xy,yaw);
    let h=turn(vec2f(p.z-24.,side.y),bend);
    return vec3f(side.x*0.047,h.x*0.041,h.y*0.073);
}

fn attractorTrace(u:f32,track:u32)->Stroke{
    let t=s.orbit.x;
    let v=edition(105.);
    let i=f32(track);
    let strand=fract(0.61803399*i+0.47);
    let hue=fract(0.413*i+0.791*v);
    let bin=0.051+0.891*strand;
    let seed=1.71*v+17.*hue;
    let cursor=81.*i+27.*sin(0.213*t+seed)+29.+173.*u;
    // Keep a sample on each side of every pen for its tangent.
    let j=u32(cursor);
    let f=fract(cursor);
    let a=convection[j-1u];
    let b=convection[j];
    let c=convection[j+1u];
    let d=convection[j+2u];
    let state=mix(b,c,f);
    let yaw=-0.721+0.557*sin(0.241*t+0.47*v)+0.093*s.poise.x;
    let bend=0.519*sin(0.423*t+v)+0.131*s.poise.y;
    let p=attractorView(state.xyz,yaw,bend);
    let next=attractorView(mix(c.xyz,d.xyz,f),yaw,bend);
    let prior=attractorView(mix(a.xyz,b.xyz,f),yaw,bend);
    let lag=143.*u;
    let signal=sampleHistory(bin,lag);
    let edge=max(0.,signal-sampleHistory(bin,lag+2.91));
    let pressure=front(0u,vec4f(u*3.7),0.19,0.571,sign(p.x));
    let sparkle=front(4u,vec4f(1.71*u),0.17,0.391,sign(p.x));
    let dist=1./(1.-0.173*p.z);
    let tilt=attractorTilt();
    let scale=dist*(0.911+0.139*hue+0.071*s.feeling.z);
    let point=turn(p.xy*scale,tilt);
    let slope=turn(next.xy-prior.xy+0.173*(next.z-prior.z)*dist*p.xy,tilt);
    let warm=vec3f(1.241,0.271,0.019);
    let cold=vec3f(0.037,0.631,1.073);
    let pool=mix(cold,warm,smoothstep(-0.271,0.271,p.x+0.337*(hue-0.53)));
    let lit=mix(pool,vec3f(1.09,0.919,0.811),satur(2.31*edge+pressure));
    let ember=pin(u,0.023)+0.29*pin(sin(17.*u-1.731*t+seed),0.131);
    let shade=0.149+0.819*satur(state.w);
    let strength=0.131+0.337*signal+1.079*edge+0.413*pressure+0.219*ember;
    let fade=(1.-smoothstep(0.611,1.,u))*shade;
    let size=1.251+0.93*signal+2.31*edge+1.37*ember+0.91*sparkle;
    return Stroke(point,slope,lit*(strength+0.27*sparkle)*fade,size);
}

// Trace the embrace of the two lobes. The centre crossing is nearer
// on one pass and falls behind the orbit on the return.
fn attractorKnot(x:f32,z:f32,note:f32)->vec3f{
    let t=s.orbit.x;
    let v=edition(105.);
    let a=PI*x+0.313*sin(0.377*t+1.173*v)+0.479*z;
    let u=sin(a);
    let yaw=-0.721+0.557*sin(0.241*t+0.47*v)+0.093*s.poise.x;
    let bend=0.519*sin(0.423*t+v)+0.131*s.poise.y;
    let core=attractorView(vec3f(8.49,8.49,24.),yaw,bend);
    let rx=1.71*core.x+0.139+0.121*cos(0.613*t-1.97*z);
    let ry=0.49*cos(bend)+0.071*sin(0.379*t+4.71*z);
    let shift=sin(3.*a+2.71*z-0.617*t);
    let d=1.-0.391*z+0.081*shift;
    let depth=0.691*cos(a)+0.29*core.z*u;
    let body=vec2f(rx*u,ry*sin(2.*a)+u*core.y*1.619)*d;
    let push=vec2f(u,sin(2.*a)+0.641*cos(a));
    let pitch=vec2f(0.071*depth,0.071+0.071*shift-0.139*z);
    let p=turn((body+note*push+pitch)*(1.+0.137*depth),attractorTilt());
    return vec3f(p,depth);
}
fn attractorFold(x:f32,z:f32,note:f32)->Fold{
    let curve=attractorKnot(x,z,note);
    return Fold(curve.xy,0.791+0.21*curve.z-0.197*z,3.1*x+z*2.13);
}
fn attractorOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return attractorKnot(2.*u-1.,k*0.71,0.237*note+scatter).xy;
}

@fragment fn attractor(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,100u);
    if q.gain<=0. {return vec4f(0.);}
    let p=turn(q.p,-attractorTilt());
    let t=s.orbit.x;
    let d=vec2f(abs(p.x)-0.537,p.y-0.079);
    let r=length(d);
    let a=atan2(d.y,d.x);
    let swirl=turn(d,0.53*pin(r,0.431)+0.103*t);
    let cloud=weaveCloud(4.11*swirl+0.081*t);
    let storm=weaveCloud(7.1*swirl+0.839*cloud-0.061*t);
    let rim=pin(r-0.361-0.079*sin(a*3.+0.41*t),0.193);
    let warm=vec3f(0.961,0.131,0.019);
    let cold=vec3f(0.029,0.331,0.771);
    let ion=mix(cold,warm,smoothstep(-0.311,0.311,p.x));
    let arc=pin(storm+0.391*cloud-0.719,0.073);
    let fire=(0.131+0.147*arc+0.19*s.lead.y)*rim*sq(cloud);
    let dusting=dust(swirl*29.,t)*0.281+dust(p*19.+0.047*t,t+2.1)*0.167;
    let charge=recordedLight(q.p,100u);
    let c=charge+ion*(fire+0.097*sq(storm))+vec3f(0.011,0.009,0.037)+dusting;
    return expose(q,c/(1.+0.317*c));
}
