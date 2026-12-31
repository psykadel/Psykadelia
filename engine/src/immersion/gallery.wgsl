// Stereo exhibition of the original rigged meshes opposite the relief.
// Matches the prefix of the binocular uniform in garden.wgsl.
struct GalleryEye {
    eye:vec4f, rotation:vec4f, fov:vec4f, pulse:vec4f,
    song:vec4f,
}
@group(1) @binding(0) var<uniform> viewer:GalleryEye;
fn exhibition(p:vec3f)->vec3f {
    return vec3f(0.,.06,3.95)+p*vec3f(-1.42,1.42,-1.42);
}
@vertex fn galleryPose(@location(0) point:vec4i,@location(1) n:vec4f,@location(2) codes:vec4u,
                      @builtin(instance_index) serial:u32)->CarvedCorner {
    var x=carvedPose(point,n,codes,serial);
    let q=viewer.rotation;
    let p=exhibition(x.pos)-viewer.eye.xyz;
    let v=p+2.*cross(q.xyz,cross(q.xyz,p)-q.w*p);
    let f=viewer.fov;
    let z=-v.z;
    let xy=(2.*v.xy-z*(f.yw+f.xz))/(f.yw-f.xz);
    x.clip=vec4f(xy,(z-.08)*1.002,z);
    return x;
}
@fragment fn galleryLight(x:CarvedCorner)->@location(0) vec4f {
    let separation=length(exhibition(x.pos)-viewer.eye.xyz);
    let arrival=smoothstep(0.,.74,viewer.song.w);
    let alpha=smoothstep(.85,1.65,separation)*arrival;
    let colour=carvedLight(x).rgb;
    return vec4f(viewer.eye.w*colour*1.65/(.88+colour*colour),alpha);
}
