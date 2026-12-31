// Same bind pose, rig and materials as the desktop. Place each actor in
// metres before projecting it through the actual asymmetric eye frustum.
struct GalleryEye {
    eye:vec4f, rotation:vec4f, fov:vec4f, pulse:vec4f, song:vec4f, world:vec4f,
    field:Resonance,listener:vec4f,phrase:vec4f,route:vec4f,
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
    let flight=u32(viewer.route.y);
    let school=(serial%MODEL_INSTANCES)/flight;
    let x=carvedPose(point,n,codes,serial-school*flight);
    // Leave a clear path down -Z. Each encounter reveals a second
    // landmark ahead, with the previous one still visible behind.
    let k=f32(school);
    let side=select(1.,-1.,school%2u==0u);
    var center=vec3f(0.,viewer.world.z,0.);
    var scale=viewer.world.y;
    var a=0.;
    switch u32(viewer.world.x) {
        case 0u: {
            center+=vec3f(side*(2.04+.33*cos(k*2.7)),.75*sin(2.41*k),-.35-3.57*k);
            scale*=.86+.14*sin(3.8*k);
            a=-side*.79;
        }
        case 1u: {
            center+=vec3f(side*(2.43+.19*k),.65*cos(k*3.),-5.4-7.8*k);
            a=-side*.74;
            scale*=1.14+.16*k;
        }
        case 2u: {
            center+=vec3f(side*2.47,1.07+.79*sin(3.9*k),-3.4-5.8*k);
            a=-side*.62;
        }
        case 3u: {
            center+=vec3f(2.17*side,.97+.48*cos(k*3.),-5.1-7.2*k);
            a=-side*.75;
            scale*=1.19;
        }
        default: {
            center+=vec3f(side*1.87,-.39,-4.9-6.7*k);
            a=-side*1.04;
        }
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
    // Fade an approaching surface before it can fill either eye.
    // Invisible fragments must not occlude the light trails behind them.
    let clearance=select(smoothstep(.95,1.75,separation),smoothstep(.48,.88,separation),viewer.pulse.w>0.);
    let alpha=clearance*smoothstep(0.,1.,viewer.song.w);
    if alpha<.002 { discard; }
    let colour=carvedLightFrom(x,a.observer.xyz).rgb;
    let mist=1.-.49*smoothstep(6.,18.,separation);
    // Reflected spectrum on the outer silhouette and the underside.
    let normal=normalize(a.facing);
    let incident=normalize(a.room-viewer.eye.xyz);
    let rim=1.-abs(dot(normal,incident));
    let reflected=concertLight(viewer.field,a.room+reflect(incident,normal)*.84);
    let bounce=reflected*(.59*rim*rim+.26*max(0.,-normal.y)+.065);
    let lit=colour*1.65/(.88+colour*colour);
    return vec4f(mist*viewer.eye.w*(lit+bounce*(1.-lit)),alpha);
}
