// Reproject the original spectroscope's GPU points and surfaces. Two
// performances flank opposite stretches of the route, facing the aisle.
struct ConcertNote {
    @builtin(position) clip:vec4f,
    @location(0) position:vec3f,
    @location(1) normal:vec3f,
    @location(2) light:vec4f,
    @location(3) uv:vec2f,
}
fn vrFrame(i:u32)->mat3x3f {
    let a=select(-.62,.69,i==1u);
    return mat3x3f(vec3f(cos(a),0.,-sin(a)),vec3f(0.,1.,0.),vec3f(sin(a),0.,cos(a)));
}
fn vrPlace(p:vec3f,i:u32)->vec3f {
    let c=select(vec3f(1.93,-.33,-6.1),vec3f(-1.94,.22,-14.6),i==1u);
    let q=vrFrame(i)*p*VR_INSTRUMENT;
    // Compress very long trajectories towards the edge of the installation.
    return c+q*inverseSqrt(1.+.038*dot(q,q));
}
fn vrNote(p:vec3f,n:vec3f,l:vec4f,uv:vec2f)->ConcertNote {
    let q=viewer.rotation;
    let d=p-viewer.eye.xyz;
    let v=d+2.*cross(q.xyz,cross(q.xyz,d)-q.w*d);
    let f=viewer.fov;
    let z=-v.z;
    let xy=(2.*v.xy-z*(f.yw+f.xz))/(f.yw-f.xz);
    return ConcertNote(vec4f(xy,concertDepth(z),z),p,n,l,uv);
}
fn vrSurface(m:Mirror,i:u32)->ConcertNote {
    return vrNote(vrPlace(m.point,i),vrFrame(i)*m.normal,m.light,m.surface);
}
fn vrCorner(id:u32)->vec2f {
    return vec2f(select(-1.,1.,id==1u||id>=4u),select(-1.,1.,id==2u||id==3u||id==5u));
}
fn vrStroke(v:u32,a:vec3f,b:vec3f,pigment:vec3f,width:f32)->ConcertNote {
    let uv=vrCorner(v);
    let side=cross(b-a,viewer.listener.xyz-a);
    let n=side*inverseSqrt(max(1.e-10,dot(side,side)));
    let p=select(a,b,uv.x>0.)+n*uv.y*width*VR_RIBBON;
    return vrNote(p,n,vec4f(pigment,1.),vec2f(0.,uv.y));
}
@vertex fn vrTrace(@builtin(vertex_index) v:u32,@builtin(instance_index) serial:u32)->ConcertNote {
    let path=traceLayout(u32(s.solo.y));
    let segment=serial/2u;
    let i=segment+segment/path.steps;
    let a=scoreView[i];
    let b=scoreView[i+1u];
    return vrStroke(v,vrPlace(a.position,serial%2u),vrPlace(b.position,serial%2u),
        a.color*a.light,.006+.005*min(2.5,a.size));
}
@vertex fn vrDust(@builtin(vertex_index) v:u32,@builtin(instance_index) serial:u32)->ConcertNote {
    let i=serial/2u;
    var a=scoreView[i];
    if u32(s.solo.y)==EVERSION {a=eversionInk(i,a);}
    let p=vrPlace(a.position,serial%2u);
    let view=normalize(viewer.listener.xyz-p);
    let right=normalize(vec3f(view.z+.00001,0.,-view.x));
    let uv=vrCorner(v);
    let r=(.006+.008*min(2.5,a.size))*VR_PARTICLE;
    return vrNote(p+r*(uv.x*right+uv.y*cross(view,right)),view,vec4f(a.color*a.light,1.),uv);
}
// Unfold the original Tide history into a river below the route. Each
// sample keeps its computed position, shimmer, pigment and age.
fn vrRiver(k:Point,i:u32)->vec3f {
    let lag=f32(i/ROW_WIDTH)/f32(ROWS-1u);
    return vec3f(5.3*k.pos.x,-2.05+1.13*k.pos.y+.19*k.pad*VR_NOTES,3.-lag*24.+.27*k.depth);
}
@vertex fn vrSea(@builtin(vertex_index) v:u32,@builtin(instance_index) serial:u32)->ConcertNote {
    let i=serial+serial/STEPS;
    let a=knots[i];
    return vrStroke(v,vrRiver(a,i),vrRiver(knots[i+1u],i+1u),a.rgb*1.6+a.pigment*.42,.029+.012*a.shimmer);
}
@fragment fn vrGlow(x:ConcertNote)->@location(0) vec4f {
    let clear=smoothstep(.92,1.76,length(viewer.listener.xyz-x.position));
    let energy=max(x.light.rgb,vec3f(0.));
    let coverage=exp2(-5.2*dot(x.uv,x.uv));
    return vec4f(viewer.eye.w*(1.-exp(-1.25*energy)),.68*clear*coverage);
}
// The original material functions use the vector from a point to their
// reference eye for Fresnel, inlay and engraved highlights. Supply the
// actual eye vector in that coordinate system, after world placement.
fn vrMaterial(x:ConcertNote)->Mirror {
    let incident=normalize(x.position-viewer.eye.xyz);
    return Mirror(x.clip,normalize(x.normal),vec3f(0.,0.,3.71)+incident,x.light,x.uv);
}
fn vrReflection(x:ConcertNote)->vec3f {
    let ray=reflect(normalize(x.position-viewer.eye.xyz),normalize(x.normal));
    let uv=vec2f(.5)+vec2f(.46,-.46)*ray.xy;
    let pigment=max(vec3f(0.),textureSampleLevel(ink,linearClamp,uv,0.).rgb);
    let panorama=1.-exp(-2.2*pigment);
    let softness=clamp(fwidth(ray.y),.018,.2);
    let gloss=.12+.74*smoothstep(-softness,softness,ray.y);
    let glint=exp(-abs(ray.y-.47)/softness)*(.033/softness);
    let bounce=concertLight(viewer.field,x.position+ray);
    return vec3f(gloss+glint)+bounce*.57+panorama*.83;
}
