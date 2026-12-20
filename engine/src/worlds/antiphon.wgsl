// Twelve pairs, left to right in chromatic order. Pitch-class energy
// narrows the gap. An upper partial excites the pendant independently.
fn choirTilt()->f32 {
    return 0.19*sin(0.311*s.orbit.x+1.27*edition(71.))+0.119*s.pose.x;
}
fn cleft(x:f32)->f32 {
    let t=s.orbit.x;
    return 0.179*sin(2.31*x-0.431*t+1.17*edition(71.))+0.107*cos(4.71*x+0.527*t)+0.091*s.poise.y;
}
fn chime(id:u32)->vec2f{
    let note=s.notes[id/4u][id%4u]*(0.41+0.59*s.tonality.z);
    let bright=s.upper[id/4u][id%4u];
    return vec2f(note,bright);
}
fn reeds(q:Joint,key:vec3u,id:u32)->Joint {
    let t=s.orbit.x;
    let note=chime(id);
    let upper=key.x==2u;
    let signum=select(-1.,1.,upper);
    let x=(f32(id)-5.5)*0.223;
    let drive=select(note.x,satur(0.41*note.x+0.861*note.y),upper);
    let spin=select(0.,0.53*t+0.49*f32(key.y),key.z==2u);
    let angle=t*signum*0.347+f32(id)*1.73+0.517*drive+spin;
    var j=rotateJoint(q,vec3f(0.,angle,0.));
    let wave=sin(3.173*x-signum*0.517*t+edition(71.));
    let depth=0.577*wave+0.113*s.pose.z+0.19*sin(2.41*f32(id));
    let motion=0.073*sin(1.171*t+7.71*x+2.71*signum);
    let tap=select(s.kit.x,s.kit.y,upper);
    let gap=(0.271+motion+0.091*wave)*(1.-0.931*drive)-0.037*tap;
    let y=cleft(x)+signum*gap;
    let z=j.p.z+depth;
    let size=1.-0.249*z;
    let fan=0.091*j.p.y*x*signum;
    j.p=vec3f(vec2f(x+fan,y)*size+j.p.xy*vec2f(0.81,0.973),z);
    j.glow=0.81*drive+0.217*tap+0.041*radialWake(x);
    return j;
}
fn antiphonLine(x:f32,z:f32,note:f32)->vec2f{
    let u=1.317*x;
    let h=cleft(u)+note*0.657+0.149*sin(5.31*u+4.71*z+0.417*s.orbit.x)*z;
    let y=h+0.409*(z-0.347);
    let lens=1.-0.057*sin(3.17*y+0.51*s.orbit.x);
    return turn(vec2f(u/lens,y),choirTilt());
}
fn antiphonFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(antiphonLine(x,z,note),0.491+0.239*sin(3.1*x),3.7*x+1.391*z);
}
fn antiphonOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return antiphonLine(2.*u-1.,0.211+0.411*k,0.139*note+scatter);
}
@fragment fn antiphon(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,66u);
    if q.gain<=0.{return vec4f(0.);}
    let flat=turn(q.p,-choirTilt());
    let p=flat*vec2f(1.-0.057*sin(3.17*flat.y+0.51*s.orbit.x),1.);
    let t=s.orbit.x;
    let y=p.y-cleft(p.x);
    let sapphire=vec3f(0.059,0.133,0.47);
    let gold=vec3f(1.381,0.291,0.039);
    let air=vec3f(0.193,1.279,1.437);
    let side=smoothstep(-0.413,0.419,y);
    let pigment=mix(gold,air,side);
    let fog=weaveCloud(p*vec2f(3.743,2.11)+vec2f(1.971,0.071*t));
    let rain=noise2(p*vec2f(41.3,4.31)+vec2f(0.19*t,1.17*t));
    let lane=p.x/0.223+5.5;
    let i=clamp(round(lane),0.,11.);
    let control=chime(u32(i));
    let local=p.x-0.223*(i-5.5);
    let wave=sin(5.73*p.x+0.87*t+1.13*fog);
    let column=pin(local,0.071);
    let energy=control.x+0.639*control.y;
    let recess=pin(y,0.371);
    let shape=(0.21+0.723*recess)*(0.493*sq(fog)+0.141*rain+0.147*wave*wave);
    let halo=column*recess*energy;
    var f=vec3f(0.013,0.004,0.043)+sapphire*shape+pigment*(0.51*shape+0.303*halo);
    f+=dust(17.3*p+vec2f(0.17*t,0.41*t),t)*air*(0.17+0.619*recess);
    f=inlay(p,66u,f);
    let spark=sin(21.71*y+3.73*wave+0.537*t);
    let wire=pin(local+0.017*spark,0.0049);
    let glow=pin(y,0.237+0.291*energy);
    f+=pigment*glow*(0.59*wire+0.164*column)*energy;
    return expose(q,f/(1.+0.173*f));
}
