// Same bind pose, rig and materials as the desktop. Place each actor in
// metres before projecting it through the actual asymmetric eye frustum.
struct GalleryEye {
    eye:vec4f, rotation:vec4f, fov:vec4f, pulse:vec4f, song:vec4f, world:vec4f,
    field:Resonance,
}
@group(1) @binding(0) var<uniform> viewer:GalleryEye;

struct Actor {
    @builtin(position) clip:vec4f,
    @location(0) normal:vec3f,
    @location(1) pos:vec3f,
    @location(2) local:vec3f,
    @location(3) @interpolate(flat) finish:u32,
    @location(4) @interpolate(flat) aura:f32,
    @location(5) @interpolate(flat) air:f32,
    @location(6) @interpolate(flat) scene:u32,
    @location(8) room:vec3f,
    @location(9) facing:vec3f,
    @location(7) @interpolate(flat) observer:vec4f,
}

@vertex fn galleryPose(@location(0) point:vec4i,@location(1) n:vec4f,@location(2) codes:vec4u,
                      @builtin(instance_index) serial:u32)->Actor {
    let flight=select(1u,3u,viewer.world.x==2.);
    let school=(serial%MODEL_INSTANCES)/flight;
    let x=carvedPose(point,n,codes,serial-school*flight);
    var center=vec3f(0.,viewer.world.z,-4.2);
    var scale=viewer.world.y;
    var a=0.;
    if school>0u {
        let k=f32(school);
        a=k*6.2831853/select(7.,4.,flight==3u)+.18*sin(7.*k);
        let radius=8.7+2.1*cos(k*4.3);
        center=vec3f(-sin(a)*radius,1.1+2.5*sin(4.2*k),-cos(a)*radius);
        scale*=.68+.22*sin(k*2.2);
    }
    let u=vec3f(cos(a),0.,-sin(a));
    let w=vec3f(sin(a),0.,cos(a));
    let basis=mat3x3f(u,vec3f(0.,1.,0.),w);
    let observer=transpose(basis)*(viewer.eye.xyz-center)/scale;
    let q=viewer.rotation;
    let p=basis*(x.pos-observer)*scale;
    let v=p+2.*cross(q.xyz,cross(q.xyz,p)-q.w*p);
    let f=viewer.fov;
    let z=-v.z;
    let xy=(2.*v.xy-z*(f.yw+f.xz))/(f.yw-f.xz);
    return Actor(vec4f(xy,concertDepth(z),z),x.normal,x.pos,x.local,x.finish,x.aura,x.air,x.scene,p+viewer.eye.xyz,basis*x.normal,vec4f(observer,scale));
}
@fragment fn galleryLight(a:Actor)->@location(0) vec4f {
    let x=CarvedCorner(a.clip,a.normal,a.pos,a.local,a.finish,a.aura,a.air,a.scene);
    let separation=length(a.observer.xyz-x.pos)*a.observer.w;
    let alpha=smoothstep(.95,1.75,separation)*smoothstep(0.,1.,viewer.song.w);
    let colour=carvedLightFrom(x,a.observer.xyz).rgb;
    let mist=1.-.64*smoothstep(5.5,11.,separation);
    // Reflected spectrum on the outer silhouette and the underside.
    let normal=normalize(a.facing);
    let incident=normalize(a.room-viewer.eye.xyz);
    let rim=1.-abs(dot(normal,incident));
    let reflected=concertLight(viewer.field,a.room+reflect(incident,normal)*.84);
    let bounce=reflected*(.23*rim*rim+.16*max(0.,-normal.y)+.045);
    let lit=colour*1.65/(.88+colour*colour);
    return vec4f(mist*viewer.eye.w*(lit+bounce*(1.-lit)),alpha);
}
