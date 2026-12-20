// A dipole without a star. Bend and twist successive shells away from
// r = L sin²(theta) while both ends remain fixed to their moving poles.
fn fieldTip()->vec2f{
    let t=s.orbit.x;
    let v=edition(115.)*1.779;
    return vec2f(0.309+0.833*sin(t*0.317+v)+0.093*s.poise.z,
                 0.427*sin(t*0.221+v)+0.141*s.poise.w);
}
fn faradayPoint(p:vec3f)->vec2f{
    let tip=fieldTip();
    let v=pose(p,tip.x,0.,tip.y);
    return vec2f(1.111,1.)*v.xy/(1.-0.171*v.z);
}
fn faradayGap()->f32{
    return 0.179+0.079*s.rhythm.x+0.031*s.chord.w;
}
fn faradayTrace(v:f32,track:u32)->Stroke{
    // Four contiguous journeys. They all meet at the poles so no
    // connecting segment ever bridges two different filaments.
    let strand=min(3.,floor(4.*v));
    let u=1.-abs(1.-(v*4.)%2.);
    let k=f32(track);
    let t=s.orbit.x;
    let shell=f32(track/16u);
    let sign=select(1.,-1.,shell==1.);
    let phase=TAU*f32(track%16u)/16.+shell*0.211;
    let az=phase+sign*(0.279*t+0.71*edition(115.));
    let wind=sin(3.*phase+0.713*t);
    let note=pitchLight(k);
    let breath=0.071*s.chord.y+0.079*s.poise.y;
    let reach=0.549+0.261*shell+breath+0.111*note+0.097*wind;
    let theta=PI*u;
    let a=sin(theta);
    let b=cos(theta);
    let twist=0.791*sin(0.41*t+phase*2.)+0.39*sign+s.poise.x*0.21;
    let phi=az+twist*b+select((strand-1.)*0.031,0.,strand==3.);
    let arm=vec3f(cos(phi),0.,sin(phi));
    let vertical=vec3f(0.,1.,0.);
    let wave=0.109*sign+0.217*sin(t*1.711+4.*theta+phase);
    let offset=(strand-1.)*select(0.027,0.,strand==3.);
    let radius=(reach+offset*(1.+wave))*a*a;
    let gap=faradayGap();
    let p=radius*a*arm+(1.417*radius+gap)*b*vertical;
    let dr=3.*radius*b;
    let da=-a*twist;
    let dy=a*(1.417*reach*(2.*b*b-a*a)-gap);
    let dp=dr*arm+radius*a*da*vec3f(-arm.z,0.,arm.x)+dy*vertical;
    let first=faradayPoint(p);
    let tangent=faradayPoint(p+0.037*dp)-first;
    let pitch=0.027+0.931*fract(k*0.40817);
    let age=select(u,1.-u,track%2u==0u);
    let speed=41.+29.*shell;
    let level=sampleHistory(pitch,age*speed);
    let attack=detailHistory(pitch,age*speed).z;
    let release=front(0u,vec4f(age*1.93),0.113,0.79,cos(phase));
    let light=0.61*level+1.17*attack+0.41*release;
    let beads=pin(sin(11.1*age-5.7*t+0.731*phase+shell),0.163);
    let fire=0.081+0.117*note+0.51*light+beads*(0.171+1.31*light);
    let near=smoothstep(-0.731,0.739,p.z);
    let fade=smoothstep(0.047,0.431,a);
    let cyan=vec3f(0.003,1.317,0.469);
    let coral=vec3f(1.417,0.031,0.477);
    let wing=mix(cyan,coral,smoothstep(0.39,0.61,u+0.127*wind));
    let hot=vec3f(1.17,0.979,0.337);
    let pigment=mix(wing,hot,satur(0.007+0.247*light+0.147*beads));
    let depth=0.271+0.79*near;
    let main=strand==1.;
    let glow=strand==3.;
    let dots=sin(31.7*u-1.43*t+phase);
    let power=select(0.39+0.17*dots,1.21,main);
    let energy=fire*fade*depth*select(power,0.143,glow);
    let size=1.131+1.17*level+0.931*beads+1.71*attack;
    let halo=select(select(0.77,1.13,main),4.19,glow);
    return Stroke(first,tangent,pigment*energy,size*halo*fade);
}

fn faradayBelt(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let h=0.63*note-0.091*z+0.119*sin(3.*x+0.417*t+2.41*z);
    let pull=0.491*sin(2.71*x+0.237*t+0.79*s.chord.y);
    return faradayPoint(vec3f(1.113*x,h,pull*(1.-0.37*z)));
}
fn faradayFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(faradayBelt(x,z,note),0.831-0.271*z+0.09*x,2.49*x+2.113*z);
}
fn faradayOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return faradayBelt(2.*u-1.,k*0.471,0.31*note+scatter);
}

fn faradayAurora(p:vec2f,k:f32,glow:vec3f)->vec3f{
    let pole=faradayPoint(vec3f(0.,faradayGap()*k,0.));
    let v=p-pole;
    let d=length(v);
    let a=atan2(v.y,v.x);
    let rays=sin(9.*a+k*0.913*s.orbit.x+sin(4.*a+5.91*d));
    let beam=pin(rays,0.131)*(0.411+0.417*s.kit.z);
    let light=pin(d,0.057)+0.273*pin(d,0.161)+0.17*pin(d-0.067,0.061);
    let haze=pin(d-0.33,0.31);
    let spears=0.311*haze*beam;
    return glow*(spears+light*(1.17+beam))+vec3f(2.93)*pin(d,0.021);
}
@fragment fn faraday(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,110u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let r=length(p);
    let a=atan2(p.y,p.x);
    let space=turn(p,1.39*sin(2.41*r+0.31*t)-0.053*t)*vec2f(2.31,5.77);
    let gas=weaveCloud(space+0.119*t);
    let ripple=sin(17.3*r+3.17*gas+3.11*sin(6.*a+0.173*t));
    let wash=pin(ripple,0.317)*pin(r-0.671,0.339);
    let green=vec3f(0.037,0.791,0.419);
    let pink=vec3f(1.071,0.019,0.169);
    let halo=0.139+0.191*radialWake(r);
    var c=vec3f(0.006,0.017,0.041)+green*gas*gas*(halo+wash*0.159);
    c+=vec3f(0.29,0.171,0.031)*dust(11.71*p,t);
    c+=faradayAurora(p,1.,green)+faradayAurora(p,-1.,pink);
    c+=recordedLight(p,110u);
    return expose(q,c/(1.+0.391*c));
}
