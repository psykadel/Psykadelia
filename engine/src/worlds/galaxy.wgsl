// Andromeda • both stereo arms share the same inclined disc. The native
// points have real depth, including above and below the plane of its gas.
struct Galaxy { theta:f32, swing:f32, tilt:f32, depth:f32, sweep:f32, pitch:f32, bow:f32 }
fn spiralGalaxy()->Galaxy{
    let t=s.orbit.x;
    let alt=edition(23.)*2.399;
    let wheel=TAU*fract(s.wheel.z/8.);
    let swing=0.473*sin(0.271*t+alt)+0.169*sin(wheel)+0.131*s.pose.z;
    // Eight revolutions of the near arm and three of the far dust
    // share one 384-beat cycle. Do not reset the far texture on each orbit.
    let spin=TAU*(s.wheel.x/48.)+0.061*t+alt;
    let tilt=0.587+0.231*cos(0.231*t-alt)+0.091*sin(wheel+0.571)+0.067*s.poise.y;
    let depth=sqrt(max(0.01,1.-tilt*tilt));
    let sweep=5.71+1.173*sin(0.183*t)+0.171*s.pose.y+0.237*s.tone.x;
    let pitch=0.698+0.081*cos(0.287*t+alt)+0.134*s.climate.y;
    let bow=0.067*sin(wheel+0.217*t)+0.031*s.melody.x;
    return Galaxy(spin,swing,tilt,depth,sweep,pitch,bow);
}
// A low strike bows the two arms. A snare picks out the same orbit
// from the outside. Preserve all four pulses if the notes overlap.
fn galacticWake(r:f32)->vec2f{
    let low=s.marks[0];
    let mid=s.marks[2];
    let one=s.marks[1]*smoothstep(vec4f(0.),vec4f(0.024),low)*(1.-smoothstep(vec4f(0.26),vec4f(0.52),low));
    let two=s.marks[3]*smoothstep(vec4f(0.),vec4f(0.029),mid)*(1.-smoothstep(vec4f(0.139),vec4f(0.344),mid));
    let front=(r-0.193-low*3.47)*4.17;
    let back=(r-1.53+mid*4.31)*5.21;
    let pulse=dot(one,vec4f(1.)/(1.+front*front));
    let answer=dot(two,vec4f(1.)/(1.+back*back));
    return min(vec2f(1.11),vec2f(pulse,answer));
}
fn stellarView(g:Galaxy,p:vec3f)->vec3f{
    let q=vec3f(p.x,p.y*g.tilt+p.z*g.depth,p.z*g.tilt-p.y*g.depth);
    let projected=turn(q.xy,g.swing)/max(0.27,1.+0.137*q.z);
    return vec3f(projected,q.z);
}
fn unwind(g:Galaxy,d:f32)->f32{
    let arm=g.sweep*d/(0.661+0.411*d);
    let k=galacticWake(d);
    return g.theta-arm-0.087*cos(11.73*d+0.41*s.orbit.x)+0.297*k.x-0.174*k.y;
}
fn starPlace(g:Galaxy,r:f32,a:f32,y:f32)->vec3f{
    let flicker=g.bow*sin(3.*a+3.41*r+0.37*s.orbit.x);
    return stellarView(g,vec3f(r*cos(a),r*sin(a),y+flicker*r));
}
fn galaxyFold(x:f32,z:f32,note:f32)->Fold{
    let g=spiralGalaxy();
    let t=s.orbit.x;
    let k=abs(x);
    let r=1.581*pow(k,g.pitch);
    let yaw=unwind(g,r);
    let angle=yaw+select(PI,0.,x>0.)-1.71*z;
    let n=sin(3.*angle+0.51*t+0.74*r+2.394*z);
    let swirl=sign(x)*smoothstep(0.,0.06,k);
    let tilt=0.047*n+0.079*cos(5.*angle+0.46*t+1.21*z);
    let current=note*(0.87+0.16*n);
    let altitude=r*tilt+swirl*current*0.437+0.11*sin(PI*z)*n;
    let across=r*(1.-0.36*z)+0.069*sin(PI*z)*sin(5.54*r+0.31*t);
    let pos=starPlace(g,across,angle,altitude);
    let normal=turn(vec2f(cos(yaw),sin(yaw)),g.swing+0.971);
    let raise=current*(0.39+0.17*sin(7.37*x+3.1*z));
    let xy=pos.xy+normal*raise;
    return Fold(xy,0.731-0.211*pos.z+0.171*n,4.13*r+swirl*1.09+2.72*z+0.131*t);
}
fn galaxyOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let g=spiralGalaxy();
    let a=TAU*u+g.theta;
    let r=0.117+0.17*k+0.061*cos(2.*a+4.61*k-2.*g.theta)+0.27*note+0.18*scatter;
    let h=0.039*sin(3.*a-0.127*s.orbit.x+3.79*k);
    return starPlace(g,r,a,h).xy;
}
fn clusterDye(temp:f32,y:f32)->vec3f{
    let rose=vec3f(1.681,0.021,0.394);
    let blue=vec3f(0.093,0.263,1.981);
    let turquoise=vec3f(0.031,1.531,1.729);
    let gold=vec3f(1.96,0.917,0.244);
    let glow=vec3f(1.421,1.311,1.492);
    let cool=mix(blue,turquoise,satur(0.617*y+0.28*temp));
    let hot=mix(rose,gold,y);
    let hue=mix(hot,cool,smoothstep(0.03,0.76,temp));
    return mix(hue,glow,0.247*sq(y));
}
// Analytic phase and a stable per-star identity let any display refresh
// rate sample the same orbit, without queuing an earlier simulation frame.
fn stardust(v:u32,id:u32)->Gem{
    let mixture=worldWeight(23.);
    if mixture<0.001{
        return Gem(vec4f(-2.,-2.,0.,1.),vec3f(0.),vec2f(0.),1.);
    }
    let g=spiralGalaxy();
    let t=s.orbit.x;
    let direction=select(-1.,1.,(id&1u)==0u);
    let a=random(id+41873u);
    let b=random(id+92791u);
    let c=random(id+8291u);
    let d=random(id+176783u);
    let f=random(id+473471u);
    let m=random(id+1997u);
    let e=random(id+389023u);
    let r=0.037+1.901*a;
    let hue=0.5+0.49*cos(0.217*t+4.61*r+TAU*d);
    let shift=0.241*sin(3.13*r+2.41*m+t*0.73);
    let lag=fract(m+0.179*t+0.017*f);
    let rotation=(b+c+d-1.5)*0.39+0.083*shift+0.079*sin(t*0.581+r*8.21);
    let field=select(0.,1.,e>0.73);
    let dustlane=select(0.,1.,m>0.71);
    let side=select(PI,0.,direction>0.);
    let offset=field*(TAU*b+0.217*t*(0.67+0.57*c));
    let theta=unwind(g,r)+side+rotation+0.63*dustlane+offset;
    let freq=127.*satur(pow(r/1.581,1./g.pitch));
    let near=height(freq,0);
    let detail=sampleDetail(freq,0);
    let when=4.+81.*d-s.transport.y;
    let memory=mix(amplitude(i32(freq),row(i32(when))),
        amplitude(i32(freq),row(i32(when)+1)),fract(when));
    let stereo=1.+0.79*(2.*detail.x-1.)*direction;
    let energy=satur((0.71*near+0.43*memory+0.21*detail.z)*stereo);
    let reaction=(0.027+0.061*energy)*sin(11.*r+0.68*t+TAU*c);
    let lift=0.511*field*(0.089+0.51*abs(e-0.877)*2.);
    let w=(f-0.5)*(0.067+lift+0.131*energy)+reaction;
    let spread=0.067*cos(7.31*r+0.53*t+3.11*b);
    let wakes=galacticWake(r);
    let pressure=wakes.x-wakes.y;
    let plane=w+(0.13+0.13*f)*pressure*direction;
    let place=starPlace(g,r+spread,theta,plane);
    let tilt=lean();
    let motion=0.18*s.gesture.z*s.poise.y*s.transport.w;
    let ratio=vec2f(s.view.y/s.view.x,1.);
    let pos=center()+ratio*lensScale()*(turn(place.xy,tilt)+vec2f(0.,motion));
    let focus=1.-smoothstep(0.65,1.91,abs(place.z+0.197));
    let pulse=0.53+0.47*sin(19.*d+0.39*t);
    let flash=pow(b,13.);
    let mist=0.31+0.47*flash+0.53*pulse+0.17*field;
    let bright=0.039+0.093*energy+0.127*detail.z+0.204*flash;
    let color=clusterDye(satur(0.61*r+0.27*(d-0.37)+0.17*direction),hue);
    let life=sq(sin(PI*lag));
    let fade=(1.-smoothstep(1.44,2.,r))*smoothstep(0.113,0.56,r);
    let blaze=pow(random(id+59431u),16.);
    let live=0.211+1.037*smoothstep(0.29,0.959,r)+0.391*blaze;
    let shine=0.49+0.67*sq(pulse)+0.67*blaze;
    let glow=(0.39+0.71*life)*(0.33+0.757*focus);
    let hit=wakes.x+wakes.y;
    let light=(0.019+1.39*bright+0.21*hit)*mist*glow*mixture*fade*s.orbit.z*live*shine;
    let uv=vec2f(f32(v&1u),f32(v>>1u))*2.-1.;
    let size=(1.431+1.374*flash+1.647*blaze+1.63*(1.-focus)+0.917*energy)*clamp(s.view.y/1200.,0.67,1.97);
    let band=0.49+0.47*smoothstep(400.,1120.,s.view.y);
    let fadeOut=1.-smoothstep(0.91,1.,max(abs(pos.x),abs(pos.y)));
    return Gem(vec4f(pos+2.*uv*size/s.view.xy,0.,1.),pigment(color)*light*band*fadeOut,uv,pointCore(sq(size)));
}

@fragment fn galaxy(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,18u);
    if q.gain<=0.{return vec4f(0.);}
    let g=spiralGalaxy();
    let t=s.orbit.x;
    let tilted=turn(q.p,-g.swing);
    let y=tilted.y/max(0.173,g.tilt+0.137*g.depth*tilted.y);
    let radius=vec2f(tilted.x*(1.-0.137*g.depth*y),y);
    let r=length(radius);
    let a=atan2(radius.y,radius.x);
    let theta=unwind(g,r);
    let far=turn(radius,-0.375*g.theta+1.341*r);
    let scatter=weaveCloud(far*4.11);
    let sweep=a-theta+0.437*(scatter-0.51);
    let flow=turn(radius,-theta+0.129*r);
    let cloud=weaveCloud(flow*8.31+far*3.);
    let vapor=weaveCloud(flow*30.1+far*9.71+3.81*cloud);
    let filament=noise2(flow*93.+4.7*cloud+3.71*vapor);
    let lane=0.54*cloud+0.33*vapor+0.13*filament;
    let ionized=pin(lane-0.683,0.026);
    let ridge=pin(lane-0.547,0.029);
    let energy=pow(smoothstep(0.19,0.79,lane),1.87);
    let light=height(127.*satur(r/1.581),0);
    let arch=sin(sweep);
    let width=0.096+0.161*lane+0.051*light;
    let halo=pin(arch,width)+0.417*pin(sin(sweep-0.64),0.15);
    let edge=pin(sin(sweep+0.231),0.031)+0.41*pin(sin(sweep-0.219),0.081);
    let nebula=0.31+0.71*smoothstep(0.33,0.767,lane);
    let gloom=1.-0.671*smoothstep(0.41,0.68,vapor)*pin(sin(sweep-0.197),0.119);
    let heat=0.5+0.5*cos(11.4*r+3.81*lane+0.217*t);
    let temp=0.61*r-0.087+0.189*cos(sweep)+0.27*cos(4.17*r+0.183*t);
    let tint=clusterDye(temp,heat);
    let rose=vec3f(1.561,0.019,0.119);
    let aqua=vec3f(0.014,1.217,1.563);
    let aquaHot=mix(rose,aqua,smoothstep(0.191,0.819,temp));
    let violet=vec3f(0.177,0.021,0.571);
    let ion=vec3f(0.413,0.074,1.217);
    let gas=mix(violet,tint,0.39+0.61*nebula);
    let wake=galacticWake(r);
    let medium=gloom*(0.091+0.671*sq(lane)+0.461*sq(vapor))*nebula;
    let wash=gas*(halo*(0.33+0.27*light)+edge*0.073)*medium;
    let lightCloud=halo*energy*sq(filament)*gloom;
    let hot=aquaHot*lightCloud*(0.681+1.07*ionized)+0.263*ridge*halo*tint*sq(energy);
    let answer=mix(vec3f(2.21,0.481,0.073),vec3f(0.319,1.517,1.794),0.57+0.43*cos(sweep));
    let tide=(wake.x+0.679*wake.y)*(0.89*halo+0.317*edge);
    let glow=(wash+hot+answer*tide*medium)*smoothstep(0.059,0.293,r);
    let sun=vec3f(1.94,0.649,0.091);
    let ice=vec3f(0.649,1.29,1.613);
    let d=length(q.p);
    let core=pin(r,0.113)*sun*0.67+pin(d,0.029)*ice*1.121;
    let center=core*(0.37+0.61*cloud+0.241*s.chapter.w);
    let cloudFront=ion*0.21*sq(scatter)*pin(r-0.76,0.719);
    let dark=vec3f(0.0003,0.0001,0.006);
    let rim=vec3f(1.7,0.47,0.29)*pin(tilted.y,0.006)*pin(tilted.x,0.331);
    let spiral=glow*(1.-smoothstep(1.12,2.21,r));
    let haze=0.023*ion*sq(weaveCloud(q.p*1.79+0.053*t));
    let stars=ice*dust(17.91*q.p-0.21*tilted.y+vec2f(0.01*t,0.),t);
    return expose(q,dark+haze+spiral+cloudFront+center+rim*0.36+stars);
}
