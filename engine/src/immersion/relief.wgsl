// The authored pigment is evaluated once, before either eye. Two closed
// shells share the same geography but different radii and illumination.
// No view-space UVs, camera motion or eye-dependent displacement.
struct Route {
    eye:vec4f, rotation:vec4f, fov:vec4f, pulse:vec4f, song:vec4f,
    world:vec4f, field:Resonance, listener:vec4f, phrase:vec4f, route:vec4f,
    bands:array<vec4f,128>,
}
@group(0) @binding(0) var<uniform> room:Route;
@group(0) @binding(1) var paint:texture_2d<f32>;
@group(0) @binding(2) var linearPaint:sampler;

struct Relief {
    @builtin(position) clip:vec4f,
    @location(0) uv:vec2f,
    @location(1) light:vec3f,
    @location(2) direction:vec3f,
    @location(3) @interpolate(flat) layer:u32,
}
fn vrDye(uv:vec2f)->vec3f {
    // Mirror folds meet with the same pigment at both poles and the seam.
    let c=textureSampleLevel(paint,linearPaint,1.-abs(2.*fract(uv*.5)-1.),0.).rgb;
    if room.route.x>0. {return c;}
    return 1.-exp(-max(vec3f(0.),c)*1.62);
}
@vertex fn vrRelief(@builtin(vertex_index) id:u32,@builtin(instance_index) layer:u32)->Relief {
    let az=6.2831853*f32((id%257u)%256u)/256.;
    let lat=3.14159265*(f32(id/257u)/64.-.5);
    let d=vec3f(sin(az)*cos(lat),sin(lat),-cos(az)*cos(lat));
    let profile=u32(room.route.x);
    let flare=dot(d.xy,d.xy);
    let gate=smoothstep(.26,.89,flare);
    let angle=atan2(d.y+.000001,d.x);
    let scallop=cos((4.+room.field.section.z)*angle)*gate;
    let low=room.phrase.x*room.pulse.w;
    let fold=cos(6.*az)*cos(lat);
    var warp=vec2f(.65,-.98);
    var ridge=1.41*fold+.83*scallop;
    switch profile {
        case 1u: { // stepped, pixel and block reliefs
            ridge=floor(3.*d.y+fold)*.86;
        }
        case 2u: { // concentric metal and glass
            ridge=2.7*scallop+cos(16.*flare);
            warp*=1.+gate*.16*scallop;
        }
        case 3u: { // broad landscapes
            warp=vec2f(.53,-.84);
            ridge=3.*sin(6.*lat)+.7*fold;
        }
        case 4u: { // droplets and minute airborne forms
            warp*=1.+gate*.18*sin(13.*d.y+2.*fold);
            ridge=sin(17.*d.x)*cos(11.*d.y)*2.8;
        }
        case 5u: { // folding and architectural pieces
            ridge=abs(fold)*4.3-2.;
            warp*=1.+gate*.24*abs(fold);
        }
        case 6u: { // retain the proportions of the central figure
            warp=vec2f(.73,-1.16);
            ridge=gate*(scallop+fold);
        }
        default: {}
    }
    // The sidewalls carry a second, upright reading of the painting.
    let uv=vec2f(.5)+warp*vec2f(d.x*(1.+.98*gate),d.y);
    let pigment=vrDye(uv);
    let level=dot(pigment,vec3f(.24,.61,.15));
    let band=room.bands[u32(clamp(round(63.5*(d.y+1.)),0.,127.))];
    let note=clamp(max(band.x,band.w)*(1.+d.x*band.y*.42),0.,1.);
    let volume=VR_RELIEF*(level+.38*low*gate+.28*note*room.pulse.w);
    // Both shells enclose the entire 13.3 metre path, with generous
    // clearance at the ends. The centre stays fixed as the listener passes.
    let radius=select(26.+ridge-volume,10.8+.47*ridge-.63*volume,layer==1u);
    let p=d*radius*vec3f(1.,1.,select(1.,1.53,layer==1u))-vec3f(0.,0.,6.4);
    let q=room.rotation;
    let r=p-room.eye.xyz;
    let v=r+2.*cross(q.xyz,cross(q.xyz,r)-q.w*r);
    let f=room.fov;
    let z=-v.z;
    let xy=(2.*v.xy-z*(f.yw+f.xz))/(f.yw-f.xz);
    return Relief(vec4f(xy,concertDepth(z),z),uv,vec3f(level,note,gate),d,layer);
}
@fragment fn vrPigment(x:Relief)->@location(0) vec4f {
    let c=vrDye(x.uv);
    let solo=room.route.x>0.;
    let gate=x.light.z;
    if x.layer==0u {
        let tint=c*(1.+.09*x.light.y);
        return vec4f(room.eye.w*tint,select(.95,1.,solo));
    }
    // Floating contours on a detached inner layer. Keep the principal
    // figure readable. Thresholds soften as a fragment gets smaller.
    let value=dot(c,vec3f(.24,.61,.15));
    let edge=abs(value-x.light.x);
    let line=smoothstep(.027,.19,edge);
    let peak=smoothstep(.32,.86,value);
    let etch=.5+.5*cos(36.*x.direction.y+11.*x.direction.x+5.*value);
    let ink=concertColour(room.field,.34*x.direction.y+.21);
    let weight=(.16+.84*gate)*(.14+.51*x.light.y+.23*etch);
    return vec4f(room.eye.w*(c+.26*ink),min(.61,weight*(.56*peak+.84*line)));
}
