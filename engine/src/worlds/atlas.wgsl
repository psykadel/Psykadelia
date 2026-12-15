// Atlas • The mountain range is read from low to high notes on each
// bank. Across the lake a different octave of that range catches the sun.
fn atlasOrigin()->vec2f {
    let t=s.orbit.x;
    let bias=sin(2.39996*edition(15.));
    return vec2f(0.113*sin(0.255*t)+0.247*bias,0.244+0.037*sin(0.33*t)+0.059*s.poise.y);
}
fn atlasRadius()->f32{
    return 0.268+0.029*s.tone.x+0.038*s.chapter.w+0.049*s.climate.w;
}
fn atlasBow(x:f32,t:f32)->f32{
    let u=abs(x);
    let hump=exp(-1.54*x*x);
    return 0.556+0.062*hump-0.124*u+0.138*sin(3.22*u+0.52*t+0.81*x)+0.061*sin(7.41*x-0.281*t);
}
fn atlasFold(x:f32,z:f32,note:f32)->Fold{
    let t=s.orbit.x;
    let origin=atlasOrigin();
    let u=abs(x);
    let trail=cos(5.21*u-2.08*z+0.48*t);
    let w=x*(1.73-0.54*z)+origin.x+0.137*sin(6.2*x+0.49*t+3.3*z)*z;
    let high=atlasBow(w-origin.x,t)+0.19*cos(4.81*x+1.7*z+0.47*t)*z;
    let above=high+0.291*z-0.209*z*sin(PI*1.4*x);
    let vapor=vec2f(w,above);
    let angle=-PI*x-0.21*trail+1.53;
    let ray=vec2f(cos(angle),sin(angle));
    let ring=origin+ray*(atlasRadius()+0.108+0.112*trail);
    let inward=0.179+0.67*smoothstep(0.34,0.98,z)+0.148*sin(t*0.42);
    let aurora=mix(vapor,ring,inward);
    // Bass dips towards the sun. Overtones lift and fold the two curtains
    // to either side, then drift into the bright disk with the next beat.
    let low=exp(-17.*x*x);
    let vector=mix(vec2f(0.49*sin(4.7*x),0.69-1.51*low),-ray,inward);
    let line=0.608+0.083*cos(6.19*x+0.34*t-1.3*z);
    let bend=max(0.,aurora.y-line);
    let curl=vec2f(0.18*bend*sin(8.6*x),bend/(1.+3.15*bend)-bend);
    let xy=aurora+curl+vector*note;
    return Fold(xy,0.65+0.13*trail+0.12*z,2.84+1.4*x+3.1*z+trail);
}
fn atlasOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let a=u*TAU;
    let ray=vec2f(cos(a),sin(a));
    let undulation=0.012*cos(16.*a-0.22*s.orbit.x-2.3*k);
    let radius=atlasRadius()+0.019+0.17*k+undulation+0.218*note+0.19*scatter;
    return atlasOrigin()+ray*radius;
}

fn atlasCrown(p:vec2f,band:f32,t:f32)->vec3f{
    let r=length(p);
    let a=atan2(p.y,p.x);
    let d=r-atlasRadius();
    let phi=3.*a+0.21*t;
    let note=height(12.4+101.3*(0.5+0.5*cos(phi)),0);
    let foil=cos(24.*a+2.87*sin(12.*a+0.189*t)+0.36*t-16.*r);
    let flame=0.71+0.19*cos(79.*a-0.91*t+2.6*foil)+0.139*foil;
    let radial=exp(-max(0.,d)*8.);
    let corona=vec3f(2.1,0.47,0.112)*radial*(0.126+0.38*flame+0.279*note);
    let ray=vec3f(1.46,0.421,0.067)*pin(d,0.084+0.073*note);
    let fringe=pin(d-0.041-0.018*foil,0.0028)+0.58*pin(d-0.093-0.047*foil,0.0025);
    var rgb=corona+0.322*ray+fringe*vec3f(1.47,0.94,0.21)*(0.28+0.69*band);
    let grain=weaveCloud(p*6.17+vec2f(0.331*t,0.));
    let swirl=a+2.2*r+2.4*grain+0.17*t;
    let leaf=sin(31.*swirl-4.13*grain+0.106*t);
    let dusk=vec3f(0.023,0.007,0.064)+vec3f(0.178,0.021,0.035)*grain;
    let plate=dusk*(0.47+0.42*leaf)+vec3f(0.71,0.089,0.046)*exp(-abs(d)*27.);
    let spark=vec3f(2.18,1.08,0.243)*(pin(d,0.0061)+0.38*pin(d+0.018,0.0036));
    return mix(plate,rgb,smoothstep(-0.003,0.003,d))+spark;
}

fn atlasSky(p:vec2f,h:f32,t:f32,band:f32)->vec3f{
    let origin=atlasOrigin();
    let q=p-origin;
    let elevation=p.y-h;
    let direction=q/max(length(q),0.14);
    let dark=vec3f(0.019,0.007,0.071);
    let sky=mix(vec3f(0.64,0.071,0.124),dark,smoothstep(-0.04,0.83,elevation));
    let gold=vec3f(1.7,0.523,0.054);
    let sunrise=gold*0.67*exp(-0.74*q.x*q.x-3.9*abs(elevation));
    let spoke=turn(direction,0.019*t)*13.41;
    let nebula=weaveCloud(p*vec2f(2.73,6.93)-vec2f(0.083*t,0.))*0.61+0.39*noise2(spoke+3.21*q);
    let arc=atlasBow(q.x,t);
    let lace=0.049*sin(q.x*11.2+t*0.71)+0.026*sin(q.x*21.7-0.59*t);
    let edge=p.y-arc+lace-0.036;
    let wisp=noise2(vec2f(q.x*34.+1.74*edge,t*0.21+edge))*0.6+0.4*noise2(vec2f(102.*q.x-4.*edge,edge+t*0.37));
    let veil=mix(vec3f(0.096,0.094,0.89),vec3f(0.036,1.02,0.73),0.53+0.46*cos(4.1*p.x-t*0.44+1.72*wisp));
    let sweep=exp(-4.7*max(0.,edge))*smoothstep(-0.13,0.053,edge);
    let light=veil*(1.24*sq(wisp)+0.44*band+0.29*s.lead.z)*sweep;
    let sparks=dust(p*vec2f(14.,14.)-vec2f(0.014*t,0.),t);
    let haze=(sky+sunrise)*(0.58+0.72*nebula);
    let rays=noise2(spoke*5.31+q);
    let shafts=gold*(0.129+0.181*s.tone.x)*sq(rays*nebula*2.)*exp(-1.97*length(q));
    let plain=haze+light+shafts+vec3f(1.21,0.81,0.408)*sparks;
    let sun=atlasCrown(q,band,t);
    return mix(vec3f(0.),plain,smoothstep(-0.003,0.002,length(q)-atlasRadius()))+sun;
}
fn atlasPeak(p:vec2f,h:f32,t:f32,k:f32,base:vec3f)->vec3f{
    let u=p.x-atlasOrigin().x;
    let x=abs(u)*(1.03-0.064*k);
    let phase=0.117*t+2.91*k;
    let offset=0.089*sin(phase)+0.097*k;
    let profile=x+offset;
    let limit=0.114+0.265*k;
    let bank=smoothstep(limit,limit+1.04,x);
    let rocky=abs(fract(profile*1.74+0.067*u+0.53*k)-0.5);
    let coord=vec2f(3.11*profile+1.93*k+0.291*u,19.41+k);
    let crags=weaveCloud(coord);
    let ridge=abs(2.*crags-1.);
    let pitch=satur(0.057+x*0.61+0.071*k);
    let note=height(127.*pitch,0);
    let summit=0.46+0.42*ridge+0.54*rocky+0.105*note;
    let heightOf=bank*summit*(0.61+0.126*k)+0.013+0.081*crags-0.127*k+0.027*sin(2.53*u+k);
    let y=p.y-h;
    let down=heightOf-y;
    if down< -0.015 {return base;}
    let slope=fract(profile*1.74+0.067*u+0.53*k);
    let light=smoothstep(0.398,0.54,slope)*(1.-smoothstep(0.853,1.,slope));
    let slide=vec2f(4.51*profile+0.42*y+1.37*rocky,1.54*y);
    let ice=weaveCloud(slide*vec2f(2.86,2.24)+vec2f(0.,k*8.31));
    let streak=sin(28.*slide.x+13.8*ice+6.38*k+6.71*y);
    let pit=pin(streak-0.54,0.202);
    let cool=vec3f(0.037,0.014,0.114);
    let iris=mix(vec3f(0.22,0.106,0.76),vec3f(0.028,0.462,0.622),ice);
    let rock=mix(cool,iris,sq(satur(0.44*light+0.91*ice*ice)))*(1.-0.26*k);
    let relief=pit*iris*(0.094+0.67*light)*smoothstep(-0.43,0.88,y);
    let amber=vec3f(1.35,0.384,0.088);
    let rim=exp(-abs(down)*26.)*(0.11+0.41*light)*amber;
    let snow=pin(down,0.0056)*mix(iris,amber,light)*(0.61+0.85*note);
    let fog=vec3f(0.489,0.088,0.24)*exp(-0.79*x-6.2*max(0.,y)-1.79*k);
    return mix(base,rock+relief+snow+rim+fog,smoothstep(-0.0036,0.0036,down));
}
@fragment fn atlas(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,10u);
    if q.gain<=0.{return vec4f(0.);}
    let xy=q.p;
    let t=s.orbit.x;
    let h=-0.226+0.037*sin(0.41*t)+0.045*s.pose.z;
    let depth=max(0.,h-xy.y);
    let perspective=1./(0.213+depth);
    let water=vec2f(xy.x*3.17,-4.35)*perspective;
    let ripples=noise2(water+vec2f(0.,0.42*t))-0.5;
    let wave=noise2(vec2f(xy.x*8.71,depth*127.+1.41*t))-0.5;
    let span=abs(xy.x-atlasOrigin().x);
    let note=height(127.*satur(0.593*span),0);
    let spray=sin(81.*depth-1.68*t+6.78*wave);
    let wobble=(0.16*ripples+0.086*wave+0.072*note*spray)*smoothstep(0.,0.69,depth);
    let mirror=vec2f(xy.x+0.71*wobble,xy.y+2.*depth+wobble);
    let upper=atlasSky(mirror,h,t,q.band);
    let afar=atlasPeak(mirror,h,t,0.,upper);
    let mid=atlasPeak(mirror,h,t,1.,afar);
    let near=atlasPeak(mirror,h,t,2.,mid);
    let light=xy.x-atlasOrigin().x+3.73*wobble;
    let gold=pin(light,0.11+0.18*depth)*sq(0.67+0.75*wave+0.38*ripples);
    let glitter=pin(spray+0.22,0.118)*sq(satur(ripples+note+0.22));
    let wakes=vec3f(0.041,0.551,0.871)*glitter*(0.86+1.31*s.kit.z);
    let reflected=near*(0.417+0.327*ripples)+vec3f(1.35,0.627,0.137)*gold+wakes;
    let body=mix(near,reflected,smoothstep(0.,0.051,depth));
    return expose(q,body);
}
