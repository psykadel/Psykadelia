// Lamella. Five slow generations of a liquid doublet.
// Sample both sides of a thin membrane without marching rays:
// the square of the height is the larger of two spherical caps,
// joined through a differentiable waist of finite extent.
struct Lamella {
    @builtin(position) pos: vec4f,
    @location(0) offset: vec2f,
    @location(1) anchor: vec2f,
    @location(2) @interpolate(flat) hinge: vec4f,
    @location(3) @interpolate(flat) phase: vec4f,
}

fn lamellaFibre(n:u32,code:u32,t:f32)->vec2f {
    let vertical=n%2u==1u;
    let salt=random(code+37u*n+71u)*TAU;
    let length0=select(0.739,0.477,vertical)*exp2(-floor(f32(n)*0.5));
    let aspect=max(s.view.x/s.view.y,s.view.y/s.view.x);
    let bias=select(clamp(aspect/1.61,0.863,1.16),1.,vertical);
    let span=bias*length0*(1.+0.031*sin(salt+t*0.373));
    let sway=select(0.207,0.133,n==0u);
    let a=select(0.,PI/2.,vertical)+sway*cos(salt+0.391*t);
    let b=0.051*sin(0.537*t)+s.stereo.x*0.051;
    let face=select(0.,PI/2.,s.view.y>s.view.x);
    return turn(vec2f(span,0.),a+b+face);
}

fn lamellaAir()->vec2f {
    let t=s.special.y;
    let response=s.marks[0]*8.21;
    let stretch=dot(s.marks[1],response/(1.+response*response));
    let v=0.081*stretch+0.031*s.pose.x;
    return vec2f(1.+v,1.-0.73*v);
}

@vertex fn lamellaDivide(@builtin(vertex_index) v:u32,@builtin(instance_index) instance:u32)->Lamella {
    let t=s.special.y;
    let age=clamp((t-1.91)/3.37,0.,4.9999);
    let generation=u32(age);
    let end=smoothstep(17.89,22.37,t);
    if instance>=(1u<<generation) && instance<16u {
        return Lamella(vec4f(0.,0.,-1.,1.),vec2f(0.),vec2f(0.),vec4f(0.),vec4f(0.));
    }
    var center=vec2f(0.);
    var code=u32(s.special.z);
    for (var j=0u;j<generation;j++) {
        let b=(instance>>(generation-j-1u))&1u;
        center+=lamellaFibre(j,code,t)*(2.*f32(b)-1.);
        code=code*2u+b;
    }
    // Look back to the instant this pair began to divide. A singing
    // partial at birth advances just its own pair. The displacement
    // vanishes at both ends, so children inherit their exact centres.
    let u=fract(age);
    let birth=u*(3.37*60.)+2.;
    let partial=0.061+0.897*random(code+71u*generation+237u);
    let pressure=0.57*sampleHistory(partial,birth)+0.43*sampleHistory(partial,birth+11.);
    let pace=clamp(1.93*pressure+0.73*random(code+119u)-0.713,-1.,1.);
    let amount=smoothstep(0.019,0.979,u+0.89*pace*u*(1.-u));
    let axis=lamellaFibre(generation,code,t);
    let size=0.849*exp2(-0.5*f32(generation));
    let normal=normalize(axis);
    let aspect=s.view.xy/min(s.view.x,s.view.y);
    let stretch=lamellaAir();
    let digit=vec2f(f32(v&1u),f32(v/2u))*2.-1.;
    var radius=size*mix(1.,sqrt(0.5),amount);
    var span=amount*length(axis);
    var neck=size*size*1.21*4.*amount*(1.-amount);
    var visibility=1.-smoothstep(0.53,1.,end);
    center*=1.+0.71*end;
    if instance==16u {
        radius=0.887*end+0.007;
        span=0.;
        neck=0.;
        visibility=smoothstep(0.,0.17,end);
        center=vec2f(0.);
    }
    let offset=digit*(vec2f(1.17*radius+0.011)+span*abs(normal));
    let p=(offset+center)*stretch+0.051*vec2f(cos(t*0.31),sin(t*0.513));
    // Pull back as the groups spread. Fit the long axis first in
    // a nearly square window. Let the last flock leave the frame.
    let room=mix(1.,min(1.,max(aspect.x,aspect.y)/1.43),smoothstep(0.,0.71,age));
    let crowd=1.-0.119*smoothstep(0.91,1.71,age)-0.037*smoothstep(2.81,3.81,age);
    let fit=mix(min(room,crowd),1.,end);
    let pos=vec4f(p*fit/aspect,0.,1.);
    return Lamella(pos,offset,p,vec4f(normal,span,neck),vec4f(radius,visibility,age,end));
}


// Integrate the phase over three narrow bands of wavenumbers.
// A Gaussian window damps fringes beyond the coherence length.
fn lamellaIris(film:f32,mu:f32)->vec3f {
    let c=sqrt(max(0.,1.-(1.-mu*mu)/(1.333*1.333)));
    let phase=(2.*TAU*1.333*film*c)/vec3f(604.,538.,453.);
    let variance=phase*vec3f(0.049,0.051,0.061);
    let spectral=0.5-0.5*cos(phase)*exp(-0.5*variance*variance);
    let light=dot(spectral,vec3f(0.29,0.63,0.08));
    return max(vec3f(0.009),spectral*1.43-light*0.51);
}

@fragment fn lamellaField(pixel:Pixel)->@location(0) vec4f {
    let v=s.view.xy/min(s.view.x,s.view.y);
    let p=(pixel.uv*2.-1.)*v;
    let t=s.special.y;
    let cold=vec3f(0.023,0.183,0.231);
    let warm=vec3f(0.181,0.019,0.113);
    let haze=weaveCloud(p*1.23+vec2f(t*0.027,71.11));
    let dye=mix(cold,warm,0.5+0.49*cos(p.x*1.8-0.17*t));
    let corona=pin(length(p)-0.91,0.641);
    let rgb=vec3f(0.003,0.003,0.019)+dye*haze*haze*corona;
    return vec4f(rgb,1.);
}

@fragment fn lamellaFilm(p:Lamella)->@location(0) vec4f {
    let t=s.special.y;
    let xy=p.offset;
    let axis=p.hinge.xy;
    let a=p.hinge.z;
    let k=max(p.hinge.w,0.0000001);
    let r=p.phase.x;
    let x=dot(xy,axis);
    let bridge=0.25*k*sq(max(0.,1.-abs(4.*a*x)/k));
    let field=r*r-dot(xy,xy)-a*a+abs(2.*a*x)+bridge;
    let pixel=max(0.00001,fwidth(field)*0.57);
    if field < -pixel {return vec4f(0.);}
    let local=xy-axis*(a*clamp(4.*a*x/k,-1.,1.));
    let z=sqrt(max(0.0000001,field));
    // Kicks disturb the lower pole. A travelling wave changes both
    // the reflection angle and the optical path at its leading edge.
    let surface=normalize(vec3f(local,z));
    let fall=s.marks[0];
    let strike=0.407+surface.y*0.5+0.26*sq(surface.x)+0.11*surface.z-s.side[0]*(0.241*surface.x);
    let d=(strike-2.91*fall)/(0.081+0.089*fall);
    let crest=vec4f(1.)/(1.+d*d);
    let hit=s.marks[1]*(1.-smoothstep(vec4f(0.031),vec4f(0.371),fall));
    let shock=dot(hit,crest*crest);
    let slope=dot(hit,crest*crest*d);
    let n=normalize(surface+vec3f(0.,slope*0.147,0.));
    let edge=1.-n.z;
    let fresnel=sq(sq(edge))*edge;
    let reflection=reflect(vec3f(0.,0.,-1.),n);
    // A tilted stack of standing bands remains recognisable even as
    // the currents wrap it over two facing lobes.
    let pivot=p.anchor-local*lamellaAir();
    let spin=0.329*sin(0.43*t+2.17*pivot.x+1.77*pivot.y+0.71*s.special.z);
    let flow=vec3f(turn(n.xy,spin),n.z);
    let tilt=0.297*(1.-flow.z)+0.091*sin(flow.x*4.3+0.517*t);
    let key=clamp(0.5+0.349*p.anchor.y+0.239*flow.y+tilt*flow.x,0.003,0.997);
    let detail=sampleDetail(key*127.,0);
    let side=clamp(p.anchor.x*0.71+n.x*0.73,-1.,1.);
    let live=sampleHistory(key,0.)*(1.+0.87*side*(detail.x*2.-1.));
    let history=sampleHistory(key,12.+107.*edge);
    let u=flow+vec3f(1.13*pivot,t*0.071);
    // Drainage, broad gyres and finely folded rivulets.
    let tide=t*0.137;
    let a0=vec3f(noise3(u*2.17+vec3f(0.,tide,13.41)),
                 noise3(u*2.03+vec3f(73.,tide,31.11)),0.5)-0.5;
    let a1=turn(a0.xy,1.71);
    let gyre=u+vec3f(a1*0.433,0.);
    let plume=noise3(3.71*gyre-vec3f(0.,tide*0.73,11.3));
    let cloud=noise3(7.19*gyre+vec3f(2.31*plume,1.317*plume,11.87));
    let whirl=noise3(18.*gyre+2.13*vec3f(plume,cloud,0.));
    let whorls=0.813*plume+0.437*cloud+0.13*whirl-0.691;
    let drainage=mix(1.,0.291,smoothstep(0.,4.,p.phase.z)) + 0.53*p.phase.w;
    let bed=0.327+0.149*cos(3.7*pivot.x+4.31*pivot.y+t*0.57);
    let track=bed+drainage*(-0.167*flow.y+0.237*whorls+0.091*flow.x);
    let film=track*1000.+shock*39.+37.*history+23.*live+47.*detail.y;
    let dye=lamellaIris(film,n.z);
    let back=lamellaIris(167.+film*0.49+71.*n.x,n.z);
    let strip=pin(reflection.y+0.71,0.021)*smoothstep(-0.31,0.47,reflection.x);
    let highlight=dot(reflection,normalize(vec3f(-0.61,0.61,0.41)));
    let crescent=pin(reflection.y-0.573,0.063)*smoothstep(0.21,0.53,-reflection.x);
    let tear=pin(reflection.x-0.73,0.027)*smoothstep(0.21,0.39,reflection.y);
    let spot=pin(1.-highlight,0.0037);
    let lamp=smoothstep(0.966,0.977,highlight);
    let sparkle=pin(edge-0.849,0.037)+0.39*pin(edge-0.651,0.051);
    let dark=0.013+0.123*pin(reflection.y+0.79,0.21);
    let aura=pin(reflection.y-0.57,0.31)*(0.69-0.57*reflection.x);
    let light=dark+0.59*aura+0.197*edge+0.67*fresnel+0.141*live+0.23*history;
    let skin=0.53+0.47*sin(2.*TAU*track*7.);
    let vein=skin*skin*skin*skin;
    let lace=vein*(0.23+0.717*live+0.37*detail.w)+0.14*whirl;
    let color=vec3f(0.47,0.851,1.09);
    var rgb=dye*dye*light+back*back*(0.019+0.147*edge+0.091*live);
    rgb+=color*strip*(0.297+0.41*live)+mix(vec3f(0.471),dye,0.71)*lace*light;
    rgb+=mix(vec3f(0.31),dye,0.69)*(crescent*2.91+tear*1.53+0.771*lamp);
    rgb+=vec3f(0.759,0.931,1.13)*(spot*3.79+sparkle*0.43);
    rgb+=dye*(0.29+detail.z*1.59)*(sparkle+0.71*vein);
    let gleam=pin(reflection.y-0.219,0.017)*pin(reflection.x+0.437,0.237);
    let arc=pin(0.961-n.y,0.009)*smoothstep(-0.31,0.27,-n.x);
    let horizon=pin(reflection.y+0.273,0.019)*smoothstep(0.23,0.89,n.z);
    let metal=pin(edge-0.83,0.07);
    rgb+=vec3f(0.913,1.13,1.91)*(gleam*0.91+0.79*arc+0.051*horizon);
    rgb+=mix(dye,back,0.37)*(metal*0.371+arc+gleam);
    rgb+=mix(dye,vec3f(0.69,0.91,1.29),0.47)*shock*(0.179+0.39*skin);
    let cover=p.phase.y*smoothstep(-pixel,pixel,field);
    return vec4f(rgb,0.31+0.69*edge)*cover;
}

// The halo of smaller droplets drifts through the focal plane.
// Each bright dot carries a short, delayed echo of its own channel.
struct LamellaBead {
    @builtin(position) pos:vec4f,
    @location(0) uv:vec2f,
    @location(1) @interpolate(flat) tint:vec4f,
    @location(2) @interpolate(flat) light:vec4f,
}

fn lamellaFall(v:u32,i:u32,front:bool)->LamellaBead {
    let t=s.special.y;
    let id=i+u32(s.special.z)*107u+select(0u,1019u,front);
    let aspect=s.view.xy/min(s.view.x,s.view.y);
    let seed=random(id+237u);
    let speed=select(0.017,0.053,front)*(0.41+0.79*seed);
    let life=fract(random(id+131u)+t*speed);
    let depth=random(id+53u);
    let arc=TAU*(random(id+173u)+0.067*life);
    let drift=0.197*sin(arc+0.513*t)+0.19*life*s.stereo.x;
    let center=aspect*vec2f((random(id+7u)-0.5)*2.41,(life-0.5)*2.53)+vec2f(drift,0.);
    let size=random(id+79u);
    let mix0=smoothstep(0.11,0.63,abs(depth-0.371));
    let key=satur(0.527+0.287*center.y+0.21*(seed-0.5));
    let detail=sampleDetail(key*127.,0);
    let note=sampleHistory(key,0.)*(1.+0.79*(2.*detail.x-1.)*clamp(center.x,-1.,1.));
    let ring=sampleHistory(key,79.*(1.-depth));
    let rad=0.006+0.051*sq(size)+0.143*mix0*size+0.011*ring;
    let u=(2.*vec2f(f32(v%2u),f32(v/2u))-1.)*1.37;
    let point=center+rad*u;
    let f=smoothstep(0.,0.111,min(life,1.-life));
    let hard=1.-smoothstep(0.071,0.41,abs(depth-0.39));
    let power=select(0.81,0.47,front)*(0.39+0.61*hard);
    let glow=mix(vec3f(0.173,0.91,1.31),vec3f(0.737,0.193,0.979),seed);
    let hue=mix(glow,vec3f(1.136,0.57,0.119),smoothstep(0.69,0.91,random(id+431u)));
    return LamellaBead(vec4f(point/aspect,0.,1.),u,vec4f(hue,power*f),vec4f(hard,note,ring,detail.z));
}

@vertex fn lamellaShoal(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->LamellaBead {
    return lamellaFall(v,i,false);
}

@vertex fn lamellaSpray(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->LamellaBead {
    return lamellaFall(v,i,true);
}

@fragment fn lamellaPearl(p:LamellaBead)->@location(0) vec4f {
    let q=p.uv;
    let d=length(q);
    let aa=max(0.016,fwidth(d)*0.53);
    let hard=p.light.x;
    let blur=mix(0.31,0.023,hard);
    let core=1.-smoothstep(0.79-blur,0.79+blur,d);
    let shell=pin(d-0.81,aa+blur*0.71);
    let focus=pin(length(q-vec2f(-0.29,0.41)),0.097+blur);
    let glint=pin(length(q-vec2f(0.39,-0.61)),blur+0.13);
    let fade=1.-smoothstep(0.93,1.37,d);
    let light=0.29+p.light.y*0.69+0.39*p.light.z+0.41*p.light.w;
    let body=p.tint.rgb*(core*0.091+shell*0.319+glint*0.81);
    let shine=vec3f(0.63,0.919,1.061)*focus*(0.33+1.57*hard);
    return vec4f((body+shine)*light,0.17*core)*p.tint.a*fade;
}
