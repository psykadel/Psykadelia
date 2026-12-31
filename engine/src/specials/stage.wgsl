// Rotate an X face onto the selected axis. FXC cannot assign through
// a dynamic vector index, but it can select the equivalent swizzle.
fn faceAxis(v:vec3f,axis:u32)->vec3f {
    return select(select(v,v.zxy,axis==1u),v.yzx,axis==2u);
}

// Draw the sky last. Early depth testing masks the part behind the subject.
@vertex fn specialSky(@builtin(vertex_index) i:u32)->Pixel {
    let uv=vec2f(f32((i<<1u)&2u),f32(i&2u));
    return Pixel(vec4f(uv*vec2f(2.,-2.)+vec2f(-1.,1.),1.,1.),uv);
}

fn specialGather(uv:vec2f,d:vec2f)->vec3f {
    let e=vec2f(-d.x,d.y);
    return (textureSample(ink,linearClamp,uv-d).rgb+textureSample(ink,linearClamp,uv+d).rgb
           +textureSample(ink,linearClamp,uv-e).rgb+textureSample(ink,linearClamp,uv+e).rgb)*0.25;
}

// Show a legible part of each picture at the midpoint. Shapes are
// fixed to the sheet, so they also run backwards if the music stops
// before an entrance finishes. Keep a little of the long dissolve.
fn specialCoverage(uv:vec2f)->f32 {
    let level=s.special.x;
    if level>=1. { return 1.; }
    let q=2.*uv-1.;
    let code=u32(s.special.w);
    let phase=0.271*s.special.z;
    let mirror=select(1.,-1.,fract(0.5*s.special.z)>0.);
    let radius=length(q);
    var order=0.;
    if code==1u || code==2u {
        // A stepped horizon made of tiles. Advance one of twelve
        // columns when its pitch is present in the current chord.
        let cell=floor(uv*vec2f(36.,24.));
        let key=u32(cell.x)%12u;
        let note=s.notes[key/4u][key%4u];
        let stamp=seedAt(cell+phase)-0.5;
        order=1.-(cell.y+0.5)/24.+0.11*stamp-0.053*note;
        if code==1u { order=0.79*radius-0.119+0.113*stamp-0.057*note; }
    } else if code==3u {
        // The eye of the spiral opens first and leaves last.
        let d=q/max(0.001,radius);
        let pair=vec2f(d.x*d.x-d.y*d.y,2.*d.x*d.y);
        let arm=turn(pair,phase+radius*7.1*mirror).x;
        order=0.93*radius-0.211+0.139*arm*smoothstep(0.13,0.69,radius);
    } else if code==4u || code==9u {
        // The stereo halves meet, or swing apart like a pair of doors.
        let edge=abs(q.x);
        let fingers=sin(10.*q.y+phase)+0.391*sin(24.31*q.y);
        order=select(1.-edge+0.073*fingers,0.79*edge+0.21*abs(q.y),code==9u);
    } else if code==5u {
        // Long streaks travel along the line of motion.
        let streaks=sin(19.*q.y+phase)+0.531*sin(53.*q.y-1.7*phase);
        order=0.5+0.47*q.x*mirror+0.061*q.y+0.083*streaks;
    } else if code==6u {
        // Scalloped edge of a wash wicking through paper.
        let a=2.37*q+phase;
        let wick=sin(a.x+1.57*sin(a.y))+0.61*sin(3.27*a.y+2.9*sin(2.*a.x));
        let tear=seedAt(floor(uv*vec2f(444.,270.)));
        order=0.59+0.197*wick+0.27*q.y+0.119*(tear-0.5)-0.11*abs(q.x);
    } else if code==10u {
        // The balance rises above its reflection. Keep both trays
        // visible through the middle of the handoff.
        order=0.61*abs(q.y)+0.49*abs(q.x)+0.071*sin(4.73*q.x+phase);
    } else if code==7u {
        // Fan the feathers out of the lower binding.
        let fold=length(vec2f(0.719*q.x,uv.y-1.));
        order=1.21*fold-0.227+0.069*sin(14.*q.x+phase);
    } else {
        // Rosettes of type or scanning rows of a phosphor screen.
        let cell=floor(uv*vec2f(72.,42.));
        order=abs(q.y)+0.083*sin(0.581*cell.x+phase)+0.091*sin(cell.y*2.47);
    }
    let center=mix(0.21,0.79,satur(order));
    let local=smoothstep(center-0.21,center+0.21,level);
    return mix(local,level,0.163);
}

@fragment fn specialDevelop(p:Pixel)->@location(0) vec4f {
    let px=1./vec2f(textureDimensions(ink));
    var light=vec3f(0.);
    if s.special.w==1. {
        light=textureLoad(ink,vec2i(p.uv*vec2f(textureDimensions(ink))),0).rgb;
    } else {
        let radius=select(0.28,0.491,s.special.w==10.);
        light=specialGather(p.uv,px*radius);
    }
    if s.special.w==10. {
        light=maRiver(p.uv,light);
    }
    let near=textureSample(glow,linearClamp,p.uv).rgb;
    let far=textureSample(mist,linearClamp,p.uv).rgb;
    let flare=max(near-0.43,vec3f(0.))*0.33+max(far-0.23,vec3f(0.))*0.61;
    let x=0.86*light+(0.19+0.61*s.style.z)*flare;
    let developed=x*(1.07*x+0.17)/(x*(0.98*x+0.63)+0.19);
    let amount=specialCoverage(p.uv);
    return vec4f(developed*amount,amount);
}
