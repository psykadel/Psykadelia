// Twelve persistent discharges. Each channel carries one pitch class
// and two side branches. A bright, narrow crest runs outward on impact.
fn filamentEye()->vec2f{
    let phase=0.23*s.orbit.x+1.31*edition(136.);
    return vec2f(0.231*cos(phase)+0.051*s.poise.x,0.093*sin(phase*1.291)+0.039*s.poise.y);
}
fn filamentRadius()->f32{
    return 0.793+0.057*sin(0.39*s.orbit.x)+0.073*s.rhythm.y;
}
fn filamentTrace(u:f32,track:u32)->Stroke{
    let t=s.orbit.x;
    let rail=track/12u;
    let index=f32(track%12u);
    let note=pitchLight(index);
    let lane=0.051+0.891*index/11.;
    let tilt=0.391*sin(0.551*t+1.717*index)+0.27*sin(2.13*index-0.173*t);
    let side=select(1.,-1.,rail==2u);
    let fork=select(0.,side,rail>=2u);
    let seed=index*2.399963+0.617*edition(136.);
    let arc=index*PI/6.+0.191*t+0.253*cos(1.117*t+seed);
    let phase=0.713*t+seed;
    let lean=0.173*sin(phase)+0.079*cos(0.831*t+seed);
    let a=7.31*u+phase;
    let b=19.11*u-1.177*phase;
    let c=43.31*u+2.391*phase;
    let d=109.3*u+2.817*phase;
    let spark=0.013*sin(c)+0.0031*cos(d);
    let kink=0.077*sin(a)+0.027*cos(b)+spark;
    let change=0.56287*cos(a)-0.51597*sin(b)+0.56303*cos(c)-0.33883*sin(d);
    let start=0.391+0.147*sin(seed+side);
    let part=satur((u-start)/(1.-start));
    let branch=0.289+0.033*sin(b*1.193);
    let forkAngle=branch*fork*part;
    let bend=lean*(1.-u)+kink+forkAngle;
    let theta=arc+bend;
    let eye=vec2f(cos(theta),sin(theta));
    let slope=change-lean+select(0.,branch*fork/(1.-start)+0.75234*fork*part*cos(b*1.193),part>0.);
    let radius=filamentRadius()*cos(tilt);
    let distance=0.099+u*(radius-0.099);
    let point=filamentEye()+eye*distance;
    let tangent=eye*(radius-0.099)+vec2f(-eye.y,eye.x)*(distance*slope);
    let bass=front(0u,vec4f(0.031+0.537*u),0.23,0.591,eye.x);
    let sparks=front(4u,vec4f(0.051+0.417*u),0.219,0.389,eye.x);
    let hit=select(bass,sparks,rail>=2u);
    let band=sampleHistory(lane,27.*u);
    let pulse=0.357*band+0.617*note+0.73*hit;
    let filament=0.591+0.409*sin(1.57*phase);
    let tip=pin(1.-u,0.027);
    let cores=pin(u,0.091);
    let fire=0.207+0.337*filament+0.471*pulse+0.39*tip+0.317*cores;
    let depth=0.771+0.33*tilt;
    let halo=rail==1u;
    let opacity=select(select(0.89,0.149,halo),0.511*smoothstep(0.,0.191,part),rail>=2u);
    let spread=select(1.,4.719,halo);
    let width=select(1.791+1.219*pulse,1.317+0.91*pulse,rail>=2u);
    let size=spread*(width+5.731*tip+1.319*cores);
    let blue=vec3f(0.031,0.517,1.691);
    let pink=vec3f(1.519,0.031,0.719);
    let white=vec3f(1.739,1.171,0.71);
    let tint=mix(blue,pink,satur(cores+tip+0.731*note+0.217*filament));
    let color=mix(tint,white,satur(0.37*hit+0.193*pulse));
    return Stroke(point,tangent,color*(fire*depth*opacity),size);
}
fn filamentWrap(x:f32,z:f32,note:f32)->vec2f{
    let a=2.39*x+0.137*z+0.119*sin(0.719*s.orbit.x);
    let orient=0.457*cos(0.319*s.orbit.x+edition(136.));
    let r=filamentRadius()+0.057+0.193*z+0.431*note;
    let sweep=0.17*sin(3.*a-0.571*s.orbit.x);
    return filamentEye()+turn(vec2f(sin(a)*r,-0.971*cos(a)*r+sweep),orient);
}
fn plasmaFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(filamentWrap(x,z,note),0.911-0.471*z,2.13*x+2.51*z);
}
fn plasmaOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return filamentWrap(2.*u-1.,k,0.373*note+scatter);
}

@fragment fn plasma(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,131u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let v=p-filamentEye();
    let r=length(v);
    let d=r-filamentRadius();
    let a=atan2(v.y,v.x);
    let blue=vec3f(0.083,0.217,1.157);
    let rose=vec3f(1.231,0.023,0.391);
    let white=vec3f(1.739,0.933,1.471);
    let field=turn(v,0.371*sin(7.13*r-0.617*t)-0.117*t);
    let fog=weaveCloud(field*2.179+0.047*t);
    let gas=weaveCloud(6.13*field+vec2f(1.731,-1.11)*fog);
    let rings=pin(sin(23.17*r+3.71*gas+sin(11.*a-0.419*t)),0.27);
    let hot=sq(0.5+0.5*sin(5.*a+0.719*t+3.17*fog));
    let glow=pin(d,0.057)+pin(d,0.011)*0.413;
    let center=pin(r,0.119)+pin(r-0.113,0.027);
    let lift=radialWake(r);
    var c=vec3f(0.009,0.007,0.037)+blue*sq(gas)*(0.217+0.21*rings);
    c+=mix(rose,blue,fog)*glow*(0.119+hot*0.361+0.31*lift);
    c+=rose*center*(0.317+0.277*hot+0.193*s.rhythm.x);
    c+=white*(pin(r,0.073)+pin(r-0.111,0.009)*0.271+0.37*dust(13.7*p,t));
    c+=recordedLight(p,131u);
    return expose(q,c/(1.+0.311*c));
}
