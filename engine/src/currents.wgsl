// Two bounded exposures of the painting, a transported warm/cool dye and
// the local contrast. The output of Dreamstate never feeds back into itself.
@group(0) @binding(14) var phosphor:texture_2d<f32>;

fn carryLight(uv:vec2f)->vec3f {
    // Taper outside the viewport. An inner cutoff would be advected
    // repeatedly and leave a luminous rectangle at the edge of the screen.
    let limit=max(abs(uv-0.5)-0.5,vec2f(0.));
    let fade=1.-smoothstep(0.,0.003,dot(limit,limit));
    return textureSampleLevel(phosphor,linearClamp,uv,0.).rgb*fade;
}

@fragment fn advect(pixel:Pixel)->@location(0) vec4f {
    let uv=pixel.uv;
    let clock=s.currents[0];
    let dt=clock.x;
    if dt==0. {
        if s.orbit.z<0.035 || s.transport.w<0.5 || s.style.w<=0. { return vec4f(0.); }
        return textureLoad(phosphor,vec2i(pixel.pos.xy),0);
    }
    let force=s.currents[1];
    let music=s.currents[2];
    // Only luminous edges shed pigment. A broad bright sky should not
    // fill the entire feedback loop. Keep dark outlines around the subject.
    let paint=textureSampleLevel(ink,linearClamp,uv,0.).rgb;
    let halo=textureSampleLevel(glow,linearClamp,uv,0.).rgb;
    let luma=vec3f(0.29,0.50,0.21);
    let value=dot(luma,paint);
    let light=dot(luma,halo);
    let chroma=(paint.r-paint.b)/(0.14+paint.r+paint.b);
    let edge=max(0.,value-light);
    let source=(0.62+0.23*music.y+0.15*music.x)*smoothstep(0.014,0.21,edge+0.36*value);
    let border=4.*uv*(1.-uv);
    let clear=smoothstep(0.,0.25,border.x*border.y)*(1.-smoothstep(0.024,0.205,0.74*value+0.26*light));
    let seed=vec3f(source,source,source*chroma);
    if dt<0. { return vec4f(seed,clear); }

    // Trace the flow backwards in screen-height units. Fold two
    // counter-rotating eddies through a varying petal symmetry.
    let aspect=2.*s.view.xy/min(s.view.x,s.view.y);
    let origin=0.5+center()*vec2f(0.5,-0.5);
    let p=(uv-origin)*aspect;
    let t=s.orbit.x;
    let r=length(p);
    let a=atan2(p.y,p.x+0.00001);
    let petal=mix(sin(3.*a+2.7*r-0.56*t),sin(6.*a-4.*r+0.61*t),force.z);
    let curl=sin(4.7*p+vec2f(0.48,-0.29)*t+0.38*sin(3.9*p.yx));
    let swirl=force.y+petal*(0.46+0.42*force.z)+0.22*sin(6.2*r-0.4*t);
    let radial=force.x+0.37*petal+0.28*curl.x*curl.y;
    let ribbon=vec2f(0.26*s.stereo.x+0.11*s.poise.w, -0.49*force.w);
    let drift=0.42*curl.yx*vec2f(1.,-1.)+ribbon;
    let spiral=radial*p+swirl*vec2f(-p.y,p.x)+drift;
    // An answering pair of whirlpools opens and closes along the stereo
    // axis. A sustained voice pulls the centre stream up between them.
    let delta=p-vec2f(0.63+0.21*s.stereo.y,0.19*sin(0.7*t))*vec2f(sign(p.x),1.);
    let whirl=vec2f(-delta.y,delta.x)*smoothstep(-0.38,0.38,p.x)/(0.17+dot(delta,delta));
    let rivers=0.94*whirl+0.36*drift+p*(0.28+0.68*music.x);
    let split=smoothstep(0.31,1.,music.z+0.39*force.w)*(1.-music.w);
    let velocity=mix(spiral,rivers,split)/(1.+0.17*r*r);
    var old=carryLight(uv-velocity*(dt/aspect));
    // A second, smaller impression can turn into a rosette during
    // sustained phrases. Its energy cannot exceed the parent image.
    if force.z>0.35 {
        let tilt=0.27*t+0.21*r;
        let sector=abs(fract((a-tilt)*(3./PI)+0.5)-0.5)*(PI/3.);
        let mirror=r*vec2f(cos(sector+tilt),sin(sector+tilt));
        let fold=mix(turn(p,0.57+0.12*petal),mirror,smoothstep(-0.82,0.28,music.z));
        let echo=carryLight(origin+fold*(1.28-0.61*music.w)/aspect);
        let amount=smoothstep(0.35,1.,force.z)*(1.-exp(-dt*7.2));
        old=mix(old,echo,amount*smoothstep(0.,0.11,echo.x-old.x));
    }
    let carried=old.x*clock.z;
    let fresh=smoothstep(-0.027,0.027,source-carried);
    let warmth=mix(old.z*clock.z,seed.z,fresh);
    return vec4f(max(source,carried),max(source,old.y*clock.w),warmth,clear);
}

// Sample at Dreamstate resolution. Delayed contours separate into
// iridescent rims; current highlights and the live spectrum stay crisp.
fn afterglow(uv:vec2f)->vec3f {
    let flow=textureSampleLevel(phosphor,linearClamp,uv,0.);
    let memory=max(0.,flow.x-flow.y);
    let gradient=vec2f(dpdx(memory),dpdy(memory));
    let slope=length(gradient);
    let line=33.*memory+5.3*flow.z-0.37*s.orbit.y;
    let band=0.5+0.5*cos(line);
    let foil=sq(sq(band))*(1.-smoothstep(0.036,0.131,slope));
    let etching=smoothstep(0.001,0.047,slope);
    let depth=smoothstep(0.016,0.158,memory);
    let hue=6.5*flow.z+6.9*memory+0.37*s.orbit.x+0.83*s.climate.x;
    let dye=vec3f(0.53,0.5,0.67)+vec3f(0.49,0.46,0.31)*cos(hue+vec3f(1.76,-0.72,-1.44));
    let fringe=mix(dye,dye.brg,smoothstep(-0.03,0.05,gradient.x-gradient.y)*0.57);
    let pearl=vec3f(0.24,0.49,0.73)*sq(etching);
    // A treble strike picks out the rims. Let the interior remain dark.
    let filament=0.5+0.5*cos(2.*line+0.97);
    let gold=vec3f(1.,0.48,0.063)*sq(sq(filament))*foil;
    let silk=(0.105+0.59*foil)*depth+0.31*etching;
    let glints=pearl*(0.22+0.36*s.currents[2].y)+gold*depth*0.47;
    return s.currents[0].y*flow.w*(fringe*silk+glints);
}

// The live spectrum is drawn after the painting. Use its existing
// vertices as a brush here, without reading back or blurring the line.
struct Brush {
    @builtin(position) pos:vec4f,
    @location(0) dye:vec3f,
    @location(1) side:f32,
}
@vertex fn quill(@builtin(vertex_index) index:u32)->Brush {
    let i=index>>1u;
    let k=knots[i];
    let axis=(knots[min(i+1u,STEPS)].pos-knots[max(i,1u)-1u].pos)*s.view.xy;
    let normal=vec2f(-axis.y,axis.x)*inverseSqrt(max(dot(axis,axis),1e-8));
    let side=select(-1.,1.,(index&1u)==1u);
    let reach=(0.024+0.013*s.currents[2].x+0.005*s.lead.z)*min(s.view.x,s.view.y);
    let xy=k.pos+side*reach*normal/s.view.xy;
    let lum=clamp(max(k.rgb.r,max(k.rgb.g,k.rgb.b)),0.,1.);
    let tint=(k.rgb.r-k.rgb.b)/(0.1+k.rgb.r+k.rgb.b);
    let power=(0.49+0.28*lum+0.22*s.currents[2].y)*s.orbit.z;
    return Brush(vec4f(xy,0.,1.),vec3f(power,power,power*tint),side);
}
@fragment fn deposit(p:Brush)->@location(0) vec4f {
    let amount=select(0.,1.-smoothstep(0.05,1.,abs(p.side)),s.currents[0].x!=0.);
    return vec4f(p.dye*amount,amount)*(1.-s.solo.x);
}
