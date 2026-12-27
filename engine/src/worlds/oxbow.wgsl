// A phosphorescent estuary seen from above. Traces of old channels are
// left as terraces on the banks. The centreline is parameterised by
// distance downstream so the entire spectrum can drift along its bends.
fn oxbowBank()->f32 {
    return 0.39+0.23*sin(0.21*s.orbit.x+edition(141.)*2.3)+0.11*s.pose.z;
}
fn oxbowBend(x:f32)->f32 {
    let t=s.orbit.x;
    let phase=3.97*x-0.43*t+2.4*edition(141.);
    let eddy=sin(0.39*t+1.87*x);
    return (0.39+0.09*s.poise.z)*sin(phase+0.57*eddy)+0.081*sin(2.17*phase-0.37*t)+0.09*s.poise.y;
}
fn oxbowMap(x:f32,y:f32)->vec2f {
    return turn(vec2f(x,oxbowBend(x)+y),oxbowBank());
}
fn oxbowFold(x:f32,z:f32,note:f32)->Fold {
    let t=s.orbit.x;
    let u=1.68*x+0.13*z*sin(4.*x-0.41*t);
    let y=0.48*note+0.49*z*sin(5.71*u-0.73*t-1.41*z);
    return Fold(oxbowMap(u,y),0.73-0.31*z,3.4*x+2.1*z);
}
fn oxbowOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    let x=1.84*cos(a);
    let y=(0.11+0.12*k+0.16*note)*sin(a)+scatter;
    return oxbowMap(x,y);
}
@fragment fn oxbow(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,136u);
    if q.gain<=0. {return vec4f(0.);}
    let p=turn(q.p,-oxbowBank());
    let t=s.orbit.x;
    let x=p.x;
    let y=p.y-oxbowBend(x);
    let floorUV=vec2f(x-0.12*t,p.y);
    let plain=weaveCloud(2.7*floorUV);
    let basalt=weaveCloud(8.7*floorUV+1.36*plain);
    let grit=noise2(177.*floorUV+5.1*basalt);
    let band=height(127.*satur(abs(x)*0.59),0);
    let water=0.153+0.051*cos(6.1*x-0.81*t)+0.077*band;
    let off=0.073*sin(6.1*x-0.93*t+2.71*p.y);
    let bank=abs(y+0.12*(plain-0.5)+off)-water;
    // An abandoned loop intersects the active course and fills again.
    let branch=p.y+0.61*oxbowBend(x+0.57)+0.43*sin(2.73*x-0.31*t);
    let bypass=abs(branch+0.17*(basalt-0.5))-0.061-0.061*s.chord.w;
    let d=roundJoin(bank,bypass,0.12)+0.051*(basalt-0.5);
    let terraces=d+0.63*(plain-0.5)*smoothstep(0.,0.53,d)+0.021*grit;
    let layer=fract(terraces*7.3);
    let contour=pin(layer-0.89,0.061)+0.31*pin(layer-0.71,0.057);
    let scar=pin(terraces-0.11,0.037)+0.47*pin(terraces-0.19,0.071);
    let jade=vec3f(0.011,0.87,0.49);
    let surf=vec3f(0.057,1.14,1.47);
    let malachite=vec3f(0.013,0.187,0.19);
    let copper=vec3f(1.41,0.39,0.059);
    let salt=vec3f(1.63,1.39,0.71);
    let soil=vec3f(0.063,0.016,0.071);
    let dune=0.19+0.71*sq(basalt)+0.17*grit;
    let glaze=smoothstep(0.31,0.73,plain+0.18*sin(11.*terraces));
    let slope=mix(soil,malachite,glaze);
    let oxide=mix(copper,vec3f(0.43,0.103,0.36),glaze);
    let pressure=front(0u,vec4f(0.47*abs(x)+0.16*abs(y)),0.18,0.56,0.43*x);
    var c=slope*dune+oxide*(0.093+0.39*scar+0.27*contour)*dune*layer;
    c+=salt*sq(scar)*contour*(0.17+0.33*pressure);
    let stream=vec2f(3.7*x-1.39*t,y*21.+3.79*plain);
    let thread=weaveCloud(stream+vec2f(0.53*grit,0.43*basalt));
    let foam=pin(thread-0.63,0.059);
    let tidal=0.57+0.31*sin(8.*x-1.57*t+7.9*thread)+0.27*band;
    let channel=mix(jade,surf,tidal)*(0.081+0.63*sq(thread)+0.21*foam+0.27*pressure);
    let light=front(4u,abs(s.glint-vec4f(0.58*abs(x))),0.21,0.23,0.);
    let edge=pin(d,0.013);
    let sand=smoothstep(0.57,0.79,basalt+0.19*grit)*pin(d+0.039,0.059);
    let bar=mix(channel,copper*sq(grit)+salt*thread,sand);
    c=mix(bar,c,smoothstep(-0.004,0.007,d));
    c+=surf*pin(d,0.071)*(0.13+0.21*pressure);
    c+=salt*(0.23+0.47*grit+light)*edge;
    c+=salt*dust(stream*vec2f(3.7,1.1),t)*pin(d,0.29)*(0.79+light);
    return expose(q,c);
}
