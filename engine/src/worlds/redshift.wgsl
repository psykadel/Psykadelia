// Binary gravitational lens. A foreground disc stretches the light of its
// companion into arcs. Both depth orders meet at the plane of the sky.
fn binaryRoll()->f32 {
    return 0.273*cos(0.211*s.orbit.x+2.17*edition(72.))+0.137*s.pose.x;
}
fn binaryAxis()->vec3f {
    let a=0.27+0.219*s.orbit.x+TAU*fract(s.wheel.z/16.)+1.917*edition(72.);
    let spread=0.739+0.139*s.stereo.y+0.031*s.pose.z;
    return vec3f(spread*cos(a),0.237*sin(a),sin(a));
}
fn redshiftPath(u:f32,z:f32,note:f32)->vec2f {
    let axis=binaryAxis();
    let a=TAU*u;
    let r=0.847+0.533*abs(axis.x)+0.171*z+0.471*note;
    let h=0.093+0.091*z+0.099*s.pose.z;
    let bend=cos(a)*axis.y*0.79;
    let stream=sin(a)*(h+0.129*cos(2.*a+0.13*s.orbit.x));
    let swell=0.251*sin(a)*cos(2.*a+0.379*s.orbit.x);
    let rise=0.371*note+0.349*z;
    return turn(vec2f(r*cos(a),bend+swell+stream-rise),binaryRoll());
}
fn redshiftFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(redshiftPath(0.5*x+0.571,z,note),0.531+0.271*sin(PI*x),3.71*x+1.743*z);
}
fn redshiftOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    return redshiftPath(u+0.37,0.491*k,0.143*note+scatter);
}
fn gravitate(p:vec2f,d:vec2f,r:f32,amount:f32)->vec2f {
    let scale=amount*sq(1.69*r)/max(dot(d,d),0.83*r*r);
    return p-d*scale;
}
fn photonRing(p:vec2f,r:f32,spin:f32,blue:bool,px:f32)->vec4f {
    let d=p/r;
    let radius=length(d);
    let edge=px/r;
    let t=s.orbit.x;
    let shift=d.x/(radius+0.189);
    let boost=0.71-0.43*spin*shift;
    let hot=select(vec3f(1.71,0.231,0.027),vec3f(0.031,0.431,1.641),blue);
    let white=select(vec3f(1.67,0.873,0.271),vec3f(0.311,1.371,1.811),blue);
    let ring=pin(radius-1.057,0.013+edge);
    let silhouette=1.-smoothstep(0.97-edge,1.+edge,radius);
    let slope=0.13+0.047*sin(0.319*t+spin)+0.059*s.tone.y;
    let near=1.-smoothstep(-0.117,0.117,d.y);
    let side=smoothstep(0.931,1.931,abs(d.x));
    let arc=mix(1.413,1.23,near);
    let arch=radius-arc-0.17*side;
    let tangent=d.y/(slope+0.041*abs(d.x));
    let disk=length(vec2f(d.x,tangent));
    let blended=mix(arch*3.719,disk-1.63,side);
    let optical=atan2(d.y,d.x);
    let inner=blended+0.17*sin(3.*optical+1.331*t+spin);
    let g=vec2f(6.31*inner,1.39*sin(optical+0.41*spin*t));
    let gas=noise2(g+vec2f(0.117*t,1.86*t));
    // Suppress detail where thin or grazing streamlines fall below a pixel.
    let footprint=edge*mix(3.719,1./(slope+0.041*abs(d.x)),side);
    let antialias=1.-smoothstep(0.047,0.113,footprint);
    let strand=antialias*sin(31.*inner-0.371*t+2.41*gas+1.17*sin(7.*optical-1.97*spin*t));
    let stream=0.413+0.391*gas+0.213*strand;
    let taper=mix(1.,1.-smoothstep(2.13,4.16,disk),side);
    let flume=mix(pin(arch,0.287),pin(tangent,0.71),side);
    let core=mix(pin(arch-0.047,0.041+edge),pin(tangent,0.21),side);
    let halo=0.179*pin(radius-1.231,0.591);
    let detail=0.771+0.243*sin(2.73*d.x+0.7*t)+0.091*s.diction.y;
    let attack=select(s.rhythm.z,s.lead.z,blue);
    let heat=stream*(0.43+0.691*boost)+0.213*attack;
    let luminous=mix(hot,white,satur(heat-0.213));
    let wake=luminous*flume*heat*1.673+core*(0.331+0.729*gas)*white;
    let back=1.-0.349*near;
    let diskLight=(wake*back*taper*detail+hot*halo)*(1.-silhouette);
    let fire=(1.413+0.413*s.kit.z)*white*ring;
    let veil=satur(silhouette+0.47*flume*taper);
    return vec4f((diskLight+fire)*boost,veil);
}
@fragment fn redshift(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,67u);
    if q.gain<=0.{return vec4f(0.);}
    let centering=select(0.,smoothstep(0.,0.74,s.flight.z),s.flight.x==1.);
    let t=s.orbit.x;
    let axis=binaryAxis();
    let share=smoothstep(-0.241,0.241,axis.z);
    let a=0.711*axis.xy;
    let b=-1.147*axis.xy;
    let p=turn(q.p,-binaryRoll())+a*centering;
    let r=0.307+0.049*s.rhythm.x+0.031*s.kit.x-select(0.,0.12*s.flight.z,s.flight.x==1.);
    let small=0.177+0.047*s.lead.y+0.026*s.kit.y;
    let u=gravitate(p,p-b,small,1.-share);
    let v=gravitate(p,p-a,r,share);
    let front=photonRing(turn(u-a,-0.031),r,1.,false,fieldPixel());
    let far=photonRing(turn(v-b,0.183*sin(0.37*t+0.43)),small,-1.,true,fieldPixel());
    let uv=gravitate(v,v-b,small,1.)+u-p;
    let fog=weaveCloud(3.971*uv+vec2f(0.037*t,1.31));
    let light=dust(uv*19.71,t)+0.313*dust(uv*31.61,t);
    let stream=pin(uv.y+0.171*uv.x-0.711*fog+0.371,0.279);
    var f=vec3f(0.007,0.009,0.034)+vec3f(0.091,0.041,0.281)*fog*fog*(1.+stream);
    f+=light*vec3f(1.041,0.913,0.873);
    f*=1.-max(front.a,far.a);
    f+=front.rgb*(1.-(1.-share)*far.a)+far.rgb*(1.-share*front.a);
    return expose(q,f/(1.+0.213*f));
}
