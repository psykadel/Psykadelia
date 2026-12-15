// Helix • two coils carry the same frequencies in opposite stereo fields.
// All surface threads, light grains, rungs and focal depth use the same
// perspective projection. There is no previous-image accumulation.
struct Helical { roll:f32, yaw:f32, spin:f32, bend:f32, arc:f32, swell:f32 }
fn doubleSpiral()->Helical {
    let t=s.orbit.x;
    let phrase=TAU*fract(s.wheel.z/6.);
    let roll=0.183+0.491*sin(phrase+0.393)+0.23*s.poise.x;
    let yaw=0.451*sin(0.394*t)+0.133*s.stereo.x;
    let beat=TAU*fract(s.wheel.x/8.);
    let spin=beat+0.31*t+0.34*s.pose.z;
    let bend=0.313*cos(0.51*t+0.379)+0.174*s.poise.z;
    let arc=8.63+1.41*cos(2.413*edition(29.))+0.913*s.climate.y;
    let swell=0.382+0.113*s.pose.y+0.067*s.chapter.w;
    return Helical(roll,yaw,spin,bend,arc,swell);
}
fn helixPoint(x:f32,h:Helical,y:f32,z:f32)->vec3f{
    let t=s.orbit.x;
    let phase=h.arc*x+h.spin+0.413*sin(4.2*x-0.459*t);
    let coil=turn(vec2f(y,z),phase);
    let lift=h.bend*sin(4.67*x+0.31*t);
    let wave=0.223*sin(5.14*x-0.53*t);
    // The broad middle passes close to the listener. Turn both high
    // registers back into the room so a bright attack stays in sight.
    let bend=1.431*x;
    let r=1.739;
    let p=vec3f(r*sin(bend),lift+coil.x,wave+coil.y);
    let axis=pose(p,0.,h.yaw,h.roll);
    let n=vec3f(axis.xy,axis.z-1.61*(1.-cos(bend)));
    let view=3.971/max(1.91,3.971-n.z);
    return vec3f(n.xy*view,n.z);
}
fn helixFold(x:f32,z:f32,note:f32)->Fold{
    let h=doubleSpiral();
    let wave=cos(0.57*s.orbit.x+12.71*x-5.13*z);
    let front=radialWake(x);
    let y=h.swell+0.101*front+0.779*note;
    let radius=y+0.061*wave*sin(PI*z);
    let theta=2.68*z+0.341*z*wave;
    let p=helixPoint(x,h,radius*cos(theta),radius*sin(theta));
    return Fold(p.xy,0.539+0.191*p.z+0.21*front,2.17*x+0.867*wave+4.971*z);
}
fn helixOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let h=doubleSpiral();
    let x=2.*u-1.;
    let ripple=cos(x*19.11+6.*k-0.571*s.orbit.x);
    let radius=h.swell+0.19*note+0.108*radialWake(x)+0.09*k*ripple;
    return helixPoint(x,h,-radius,(k-0.5)*0.351+scatter).xy;
}
fn helixDust(v:u32,id:u32)->Gem{
    let h=doubleSpiral();
    let t=s.orbit.x;
    let a=random(id+7u);
    let b=random(id+1351u);
    let c=random(id+5114u);
    let d=random(id+19430u);
    let e=random(id+31001u);
    let f=random(id+94037u);
    let g=random(id+417251u);
    let rung=id<28672u;
    let node=id>=28672u && id<38912u;
    let strand=select(-1.,1.,id%2u==0u);
    let disk=vec2f(cos(TAU*c),sin(TAU*c));
    // Each particle stays on its own rung until the entire pair has
    // faded. 24 rungs and a quarter-step divide the beat clock exactly.
    let lane=f32((id/2u)%24u);
    let march=lane+0.25*s.wheel.y+0.31*t;
    let x0=select(a*2.-1.,2.052*(fract(march/24.)-0.5),node||rung);
    let x=x0+select(0.0053,0.031,node)*(f-0.5);
    let freq=127.*satur(abs(x));
    let level=height(freq,0);
    let detail=sampleDetail(freq,0);
    let stereo=1.+0.846*(2.*detail.x-1.)*strand;
    let power=satur((0.791*level+0.391*detail.z)*stereo);
    let wave=radialWake(x);
    let distance=h.swell+0.106*wave+0.091*power;
    let along=select(1.,b,rung);
    // Opening pairs of opals on the vibrating rungs catch the twelve
    // pitch classes. Their order wraps with the same 24-rung conveyor.
    let locus=u32(lane)%12u;
    let key=s.notes[locus/4u][locus%4u]*s.tonality.z;
    let pearl=rung && e>0.594;
    let crest=0.661+0.137*cos(TAU*fract(s.wheel.y/4.)-x*6.453);
    let neck=along+select(0.,crest-along,pearl);
    let coil=distance*neck*strand;
    let haze=pow(d,7.);
    let shell=0.037+0.16*haze+0.047*power;
    let radius=select(shell,0.013+0.028*haze,rung);
    let pillar=select(radius,0.047+0.014*power,node);
    let jitter=pillar*disk*mix(sqrt(g),0.833+0.121*g,select(0.,1.,node));
    let flutter=sin(0.74*t+TAU*b+19.*x)*haze;
    let y=coil+jitter.x+0.037*flutter;
    let z=jitter.y+0.049*flutter;
    let bud=0.012+0.029*key+0.023*power+0.018*s.kit.y;
    let r=select(0.,bud,pearl);
    let phi=6.283*g;
    let shellX=r*cos(phi);
    let shellY=r*sin(phi);
    let p=helixPoint(x+shellX*0.491,h,y+shellY*disk.x,z+shellY*disk.y);
    let tint=0.5+0.5*strand;
    let light=0.49+0.49*cos(8.*x+0.771*t+3.*e);
    let cyan=mix(vec3f(0.017,0.413,1.197),vec3f(0.017,1.63,0.671),light);
    let violet=mix(vec3f(1.123,0.031,0.71),vec3f(1.473,0.179,0.063),light);
    let hue=mix(cyan,violet,tint);
    let aqua=mix(vec3f(0.031,0.911,1.349),vec3f(0.141,1.371,0.091),light);
    let honey=mix(vec3f(1.917,0.423,0.031),vec3f(1.017,1.39,0.43),light);
    let swap=select(tint,1.-tint,lane%2.==1.);
    let ray=mix(aqua,honey,swap);
    let color=select(hue,ray,rung);
    let metal=mix(vec3f(1.819,0.761,0.123),color,0.79*along);
    let shine=pow(e,21.);
    let glitter=mix(metal,vec3f(1.431,1.107,0.627),0.181*shine+0.201*select(0.,1.,node));
    let gem=select(glitter,ray,pearl);
    let focus=pin(p.z-0.127-0.417*s.pose.z,0.761);
    let size=2.927+2.931*shine+2.137*(1.-focus)+0.394*power;
    let flash=0.41+0.58*sq(cos(7.3*c+0.571*t));
    let brightness=(0.093+0.157*power+0.084*wave+0.149*shine+0.051*detail.z)*flash;
    let fog=(0.376+0.621*focus)*(0.681+0.437*satur(0.5+0.45*p.z));
    let fade=1.-smoothstep(0.811,0.961,abs(x));
    let strength=select(select(3.143,2.171,rung),4.091+5.94*key,pearl);
    let energy=strength*brightness*fog*fade*worldWeight(29.);
    return cloudLight(v,p,gem,size,energy);
}
fn cellMist(p:vec2f,t:f32,q:f32)->vec3f{
    let id=floor(p);
    let seed=seedAt(id);
    let angle=TAU*seed+0.31*t;
    let d=fract(p)-0.5-0.093*vec2f(cos(angle),sin(angle));
    let shape=0.046+0.219*sq(seed);
    let r=length(d);
    let hollow=pin(r-shape,0.014+0.056*(1.-seed));
    let glow=pin(r,0.141)*0.49+hollow*0.311;
    let fade=1.-smoothstep(0.331,0.401,r);
    let bright=0.061+0.139*seed*seed+0.076*q;
    let color=mix(vec3f(0.037,0.211,1.341),vec3f(1.413,0.067,0.137),seed);
    return glow*color*fade*bright;
}
@fragment fn helix(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,24u);
    if q.gain<=0.{return vec4f(0.);}
    let h=doubleSpiral();
    let t=s.orbit.x;
    let p=turn(q.p,-h.roll);
    let cloud=weaveCloud(p*vec2f(1.31,2.73)+vec2f(0.147*t,0.617*sin(p.x*2.73+0.41*t)));
    let fog=vec3f(0.031,0.057,0.214)*sq(cloud+0.076);
    let bokeh=cellMist(p*1.971+vec2f(0.091*t,0.117*t),t,q.band);
    let ice=cellMist(p*4.111+vec2f(-0.13*t,0.11*t),t,q.band);
    let field=vec3f(0.011,0.007,0.041)+0.63*fog+(bokeh+0.83*ice)*sq(p.y*0.617+0.371);
    let haze=0.019+0.11*cloud;
    let color=mix(vec3f(0.267,0.031,1.316),vec3f(1.19,0.011,0.193),0.53+0.47*sin(2.791*p.x-0.31*t));
    let tide=pin(p.y-h.bend*sin(p.x*1.91+0.31*t),0.516);
    return expose(q,field+color*tide*haze);
}
