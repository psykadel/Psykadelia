// The bank, rather than a burst of speed, sends a band of darkness
// through the flock. Every instance follows a continuous closed path.
fn roostWind()->f32{
    return 0.163*sin(0.317*s.orbit.x+1.739*edition(94.))+0.053*s.poise.x;
}
fn roostPitch()->f32{
    return 0.193+0.111*s.poise.y+0.091*cos(0.417*s.orbit.x+edition(94.));
}
fn soar(input:Joint,key:vec3u,id:u32)->Joint {
    var j=input;
    let t=s.orbit.x;
    let i=f32(id);
    let view=edition(94.);
    // The nine nearest birds keep their spacing at the front of a
    // bend. Smaller, more distant layers overtake one another freely.
    let near=id<9u;
    let k=select(fract(i*0.61803399+0.331),i/9.,near);
    let ra=seedAt(vec2f(13.19,i));
    let rb=seedAt(vec2f(i,3.51));
    let rc=seedAt(vec2f(i,9.217));
    let seed=view*1.593;
    let a=TAU*k+t*select(0.571+0.151*rb,0.713,near)+seed;
    let swing=0.473*sin(a-0.31*t)+0.127*cos(2.*a+0.713*t);
    let phase=a+select(swing,0.173*swing,near);
    let splay=0.317+0.127*sin(t*0.291+seed)+0.079*s.poise.z;
    let twist=0.287*sin(t*0.391+seed)+0.137*s.poise.x;
    let u=cos(phase);
    let v=sin(phase);
    let z=sin(2.*phase);
    let curl=splay*(0.39+0.47*cos(t*0.237+seed));
    let center=vec2f(1.167*u+0.109*z,splay*v+twist*u+curl*z);
    let tangent=vec2f(-1.167*v+0.218*cos(2.*phase),
                       splay*u-twist*v+2.*curl*cos(2.*phase));
    let lane=0.111+0.147*sq(sin(phase+0.473*t))+0.079*s.tone.y;
    let offset=vec2f(0.071*cos(t*0.713+ra*TAU)+0.147*(rb-0.5),
                     lane*(rc-0.5)+0.051*cos(t*1.193+rb*19.));
    let altitude=select(offset,offset*1.27+vec2f(0.061*u,-0.097*v),near);
    let path=turn(center+altitude,roostWind())+vec2f(0.,roostPitch());
    let heading=atan2(-tangent.x,tangent.y)+roostWind();
    let dist=(0.5+0.5*u)*0.681;
    let peel=front(0u,vec4f(dist),0.291,0.541,u);
    let tip=front(4u,vec4f(0.69-dist),0.29,0.513,u);
    let bank=cos(2.*phase+0.571*t)+0.491*(rb-0.5)-0.991*peel;
    let angle=select(bank,bank*0.57+0.747,near);
    let cycle=0.5+0.5*cos(t*1.39+31.*ra);
    let flutter=sin(t*(11.3+4.13*ra)+37.*rc);
    let flap=0.921*flutter*(0.41+0.571*cycle);
    if key.x==1u {
        let side=select(-1.,1.,key.z==1u);
        let root=vec3f(side*0.057,0.013,0.);
        let lift=flap+0.211*tip-0.139*smoothstep(0.331,0.973,abs(j.p.x));
        j.p-=root;
        j=rotateJoint(j,vec3f(0.,side*lift,0.));
        j.p+=root;
    }
    let close=select(0.147*sq(rb),0.251+0.71*sq(0.5+0.5*v),near);
    let height=0.37*(ra-0.5)+0.641*close;
    let size=0.013+0.009*ra+0.091*close;
    j=rotateJoint(j,vec3f(0.571*cos(phase+0.711),angle,heading));
    j.p=j.p*size+vec3f(path*(1.-0.249*height),height);
    j.glow=0.113*tip+0.41*peel+0.071*pitchLight(i);
    return j;
}
fn starlingInk(x:CarvedCorner,r:vec3f)->vec3f{
    if x.finish==1u {return vec3f(0.693,0.301,0.091);}
    let light=vec3f(0.041,0.439,0.619);
    let c=vec3f(0.007,0.017,0.061);
    let barb=pin(0.911*r.x-0.38*r.y-0.31,0.117);
    let sheen=0.043*max(r.z,0.)+0.123*barb;
    return c+light*(sheen+0.057*x.aura)+vec3f(0.631,0.131,0.091)*x.aura*barb;
}

fn starlingWing(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let line=0.319+0.091*sin(t*0.317+edition(94.));
    let wave=0.231*cos(3.517*x+0.471*t+z*3.41)+0.073*sin(7.31*x-0.717*t);
    let flight=vec2f(x*(1.411+0.29*z),-line+wave+note*0.879-0.37*z);
    return turn(flight,roostWind())+vec2f(0.,0.411*roostPitch());
}
fn starlingFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(starlingWing(x,z,note),0.837-0.231*z+0.101*x,2.71*x+1.731*z);
}
fn starlingOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return starlingWing(2.*u-1.,k*0.531,0.417*note+scatter);
}

@fragment fn starling(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,89u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let path=edition(94.)*1.731;
    let height=p.y+0.621;
    let sea=1.-smoothstep(-0.007,0.,height);
    let wind=noise2(p*vec2f(2.31,139.)+vec2f(t*0.57,1.139*t));
    let air=abs(height)+sea*((wind-0.5)*0.119-1.121*height);
    let v=vec2f(p.x,air-0.621);
    let violet=vec3f(0.051,0.041,0.171);
    let rose=vec3f(1.143,0.087,0.173);
    let melon=vec3f(1.37,0.631,0.213);
    let fire=vec3f(1.87,1.147,0.379);
    let direction=sin(t*0.137+path);
    let uv=v-vec2f(0.739*direction,0.067);
    let cirrus=weaveCloud(v*vec2f(1.37,8.391)+vec2f(t*0.091,path));
    let haze=weaveCloud(v*vec2f(1.971,3.719)-vec2f(0.031*t+path,cirrus));
    let r=length(uv);
    let ring=pin(r-0.371-0.039*s.poise.z,0.031);
    let corona=1.-smoothstep(0.299,0.317,r);
    let light=satur(0.571*cirrus+0.341*haze);
    let arc=atan2(uv.y,uv.x);
    let rays=pin(sin(17.*arc+1.37*haze+0.217*t),0.31);
    let slant=pin(air-0.913,0.497);
    let crown=0.441*sin(3.*arc-0.291*t)+0.171*sin(7.*arc+0.131*t);
    let wisp=pin(sin(9.31*r+2.71*crown+3.11*cirrus-0.391*t),0.311);
    let crest=smoothstep(0.53,1.49,r);
    let duskBlue=vec3f(0.079,0.431,0.991);
    let gleam=0.571+0.19*sin(4.*v.x+0.391*t+3.71*haze);
    var sunset=mix(violet,rose,slant*(0.413+0.57*haze));
    sunset=mix(sunset,melon,light*slant);
    sunset=mix(sunset,duskBlue*(0.419+0.671*light+0.317*wisp),gleam*crest);
    sunset+=rose*pin(air-0.739,0.17)*0.533;
    sunset+=fire*pin(r,0.619)*(0.263+0.231*s.tone.y+0.349*light);
    sunset+=fire*(corona*0.771+0.219*ring+rays*pin(r-0.317,0.379)*0.163);
    let dusk=smoothstep(0.517,0.871,haze+0.293*cirrus);
    sunset=mix(sunset,violet*0.47,dusk*(1.-0.79*slant));
    let peak=0.139+0.379*noise2(vec2f(1.63*v.x-0.053*t,path));
    let stone=weaveCloud(vec2f(3.81*v.x-0.127*t,1.731));
    let ridge=air-peak+0.23*(stone-0.371);
    let valley=pin(ridge,0.057);
    let coast=violet*(0.19+0.47*stone)+rose*valley*0.17;
    sunset=mix(coast,sunset,smoothstep(-0.011,0.011,ridge));
    let foam=pin(wind-0.631,0.041)*pin(uv.x,0.439);
    sunset=mix(sunset,sunset*0.473+foam*fire*0.271,sea);
    let shade=inlay(v,89u,sunset);
    let c=mix(shade,sunset,sea*0.531);
    return expose(q,c/(1.+0.29*c));
}
