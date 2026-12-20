// Draw long-exposure traces of the 60 Hz spectral ring at a fixed cost.
// A pen records one point and its tangent, ready for a screen-space stroke.
struct Stroke {
    p:vec2f,
    tangent:vec2f,
    color:vec3f,
    size:f32,
}
struct Pen {
    @builtin(position) clip:vec4f,
    @location(0) color:vec3f,
    @location(1) side:f32,
}
@vertex fn drawSound(@builtin(vertex_index) v:u32,@builtin(instance_index) line:u32)->Pen {
    let u=f32(v>>1u)/512.;
    let edge=f32(v&1u)*2.-1.;
    let track=line%64u;
    var h:Stroke;
    switch line/64u {
        case 73u: {h=fathomTrace(u,track);}
        case 76u: {h=siderealTrace(u,track);}
        case 86u: {h=cascadeTrace(u,track);}
        case 94u: {h=calderaTrace(u,track);}
        case 100u: {h=attractorTrace(u,track);}
        case 108u: {h=hanabiTrace(u,track);}
        case 110u: {h=faradayTrace(u,track);}
        case 114u: {h=leapfrogTrace(u,track);}
        case 124u: {h=parhelionTrace(u,track);}
        case 131u: {h=filamentTrace(u,track);}
        default: {h=harmonicTrace(u,f32(track)/47.);}
    }
    let normal=vec2f(-h.tangent.y,h.tangent.x)*inverseSqrt(0.000001+dot(h.tangent,h.tangent));
    let point=(h.p+(3.1/960.)*h.size*edge*normal)/PLATE;
    return Pen(vec4f(point,0.,1.),h.color,edge);
}
@fragment fn silverInk(p:Pen)->@location(0) vec4f{
    let coverage=1.-smoothstep(0.017,1.,abs(p.side));
    // Color accumulates at intersections. Transparent alpha leaves the
    // destination factor of the premultiplied blend equal to one.
    return vec4f(coverage*p.color,0.);
}
fn recordedLight(p:vec2f,id:u32)->vec3f {
    let uv=p*vec2f(0.5,-0.5)/PLATE+0.5;
    let edge=max(abs(uv.x-0.5),abs(uv.y-0.5));
    if edge>=0.5 {return vec3f(0.);}
    let c=projectedSample(uv,id).rgb;
    return (1.-smoothstep(0.447,0.496,edge))*c*(1.091+1.79*c);
}
