// Polyphony • two disjoint Hamiltonian cycles on a rotating tesseract.
// Each visits all 16 vertices. Together they use all 32 edges once.
// One carries the newest spectrum. A countervoice traces the second one.
struct Hyper { spin:f32, dial:f32, angle:f32, bank:f32, blend:f32 }
fn fourSpace()->Hyper{
    let t=s.orbit.x;
    let phase=TAU*fract(s.wheel.x/32.);
    let arc=0.193*t+0.41*s.poise.x;
    let dial=0.113*t+phase;
    let tilt=0.17*t+0.31*s.poise.y;
    let bank=0.5*sin(0.413*t)+0.139*s.pose.x;
    let lift=0.093*s.chapter.w+0.071*s.poise.z+0.041*s.pose.y;
    return Hyper(arc,dial,tilt,bank,lift);
}
fn polyCorner(n:u32,counter:bool)->vec4f{
    // Low nibbles first, one bit per axis.
    let normal=select(0x45762310u,0x8aefb9dcu,(n&8u)!=0u);
    let reply=select(0xdf73ba20u,0x46ec8915u,(n&8u)!=0u);
    let code=select(normal,reply,counter)>>((n&7u)*4u);
    let bits=(vec4u(code)>>vec4u(0u,1u,2u,3u))&vec4u(1u);
    return vec4f(bits)-vec4f(0.5);
}
fn polyRoute(k:f32,counter:bool)->vec4f{
    let i=u32(floor(k));
    return mix(polyCorner(i,counter),polyCorner(i+1u,counter),fract(k));
}
fn polyProject(h:Hyper,p:vec4f,stretch:f32,twist:f32)->vec3f{
    // Independent rotations in orthogonal planes, then perspective into
    // three-space and a second projection onto the display.
    let xw=turn(p.xw,h.spin+twist);
    let yz=turn(p.yz,h.dial-0.416*twist);
    let zw=turn(vec2f(yz.y,xw.y),h.angle);
    let q=vec3f(xw.x,yz.x,zw.x)*(1.729/(1.729-zw.y));
    let n=pose(q,h.bank,h.angle*0.47,-h.dial*2.+0.43*h.angle);
    let focal=3.89/max(1.13,3.89-n.z);
    let radius=(0.827+h.blend)*stretch;
    return vec3f(n.xy*vec2f(1.147,1.)*focal*radius,n.z);
}
fn facetFold(x:f32,z:f32,note:f32)->Fold{
    let h=fourSpace();
    let k=(1.+x)*8.;
    let p=polyRoute(k,false);
    let a=0.89*z+0.073*note;
    let q=polyProject(h,p,1.+0.511*note-0.489*z,a);
    let edge=sin(PI*k);
    let hue=0.52*k+0.291*q.z+3.07*z;
    return Fold(q.xy,0.757+0.141*q.z+0.081*edge*edge,hue);
}
fn facetOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let h=fourSpace();
    let p=polyRoute(16.*u,true);
    return polyProject(h,p,1.-0.241*k+0.21*note,0.271*k+scatter).xy;
}
fn facetDust(v:u32,id:u32)->Gem{
    let h=fourSpace();
    let a=random(id+337u);
    let b=random(id+731u);
    let c=random(id+1357u);
    let d=random(id+1193u);
    let e=random(id+3011u);
    let k=f32((id/2u)&15u);
    let reply=id%2u==0u;
    let cluster=id<8192u;
    let r=select(a,0.,cluster);
    let u=abs((k+r)/8.-1.);
    let hit=height(127.*u,0);
    let radius=select(0.005+0.009*hit,0.042+0.024*hit,cluster);
    let scatter=vec4f(b,c,d,e)-0.5;
    let n=polyRoute(k+r,reply)+scatter*radius;
    let p=polyProject(h,n,1.,0.);
    let note=TAU*fract(s.wheel.x/8.);
    let flash=pow(0.5+0.5*cos(TAU*(k+r)/16.-note),9.);
    let energy=0.103+0.179*hit+0.181*flash+0.087*select(0.,1.,cluster);
    let focus=0.741+0.219*p.z;
    let size=1.91+1.71*pow(c,17.)+0.56*hit+0.677*flash;
    let tint=select(vec3f(1.71,0.33,0.046),vec3f(0.076,0.847,1.671),reply);
    return cloudLight(v,p,tint,size,energy*focus*worldWeight(32.));
}
fn prismFace(d:vec3f,band:f32)->vec3f{
    let t=s.orbit.x;
    let q=pose(d,0.207*t,0.171*t,0.37);
    let a=atan2(q.y,q.x);
    let r=length(q.xy);
    let corona=pin(r-0.617-0.113*sin(4.*a+0.519*t),0.037);
    let slit=pin(q.z-0.27,0.037)+0.637*pin(q.z+0.319,0.097);
    let vertical=pin(sin(6.*a+0.381*t),0.141);
    let fire=0.5+0.5*cos(3.*a+2.67*q.z);
    let hot=mix(vec3f(1.361,0.057,0.147),vec3f(1.537,0.637,0.031),fire);
    let cool=mix(vec3f(0.071,0.073,1.327),vec3f(0.023,1.179,1.631),fire);
    let shade=hot*(0.771*slit+0.31*vertical)+cool*(corona+0.16*vertical);
    return shade*(0.36+band)+cool*0.061;
}
struct Cut { enter:f32, exit:f32, normal:vec3f, back:vec3f, bevel:f32 }
fn trimGlass(o:vec3f,ray:vec3f,slice:f32)->Cut{
    var hit=Cut(-100.,100.,vec3f(0.),vec3f(0.),-101.);
    // Four opposing pairs of triangular facets and three pairs of caps.
    for(var i=0u;i<7u;i++){
        let face=vec3f(1.,select(1.,-1.,(i&1u)!=0u),select(1.,-1.,(i&2u)!=0u));
        let plane=vec3f(select(0.,1.,i==4u),select(0.,1.,i==5u),select(0.,1.,i==6u));
        let n=select(face*0.57735027,plane,i>3u);
        let r=select(0.184,slice,i>3u);
        let offset=dot(o,n);
        let speed=dot(ray,n);
        let turn=select(-1.,1.,speed>0.);
        let denom=max(0.000006,abs(speed));
        let first=(-r-turn*offset)/denom;
        let last=(r-turn*offset)/denom;
        if first>hit.enter{
            hit.bevel=hit.enter;
            hit.enter=first;
            hit.normal=-turn*n;
        }else{hit.bevel=max(hit.bevel,first);}
        if last<hit.exit{
            hit.exit=last;
            hit.back=turn*n;
        }
    }
    return hit;
}
fn opticalJewel(p:vec2f,h:Hyper,band:f32,sky:vec3f)->vec3f{
    let q=p/(1.24+2.78*h.blend+0.139*cos(h.spin*3.));
    if length(q)>0.383{return sky;}
    let o=pose(vec3f(0.,0.,3.21),h.angle,h.dial,h.bank);
    let ray=pose(normalize(vec3f(q,-3.21)),h.angle,h.dial,h.bank);
    let cap=0.237+0.041*sin(h.spin+0.71*h.angle);
    let cut=trimGlass(o,ray,cap);
    let through=cut.exit-cut.enter;
    if through<0.{return sky;}
    let normal=cut.normal;
    let view=reflect(ray,normal);
    let base=o+ray*cut.enter;
    let bent=refract(ray,normal,0.691);
    let cavity=trimGlass(base,bent,cap);
    let beam=reflect(bent,cavity.back);
    let edge=pin(cut.enter-cut.bevel,0.005)+pin(through,0.006);
    let crack=pin(cavity.exit,0.071);
    let x=atan2(beam.y,beam.x)+length(base)*13.;
    let colour=vec3f(0.5)+0.5*cos(vec3f(0.,2.0944,4.18879)+x);
    let path=base+cavity.exit*bent;
    let facet=abs(path.zxy-0.13*beam.xyz);
    let grain=cos(51.*facet.x+14.*facet.y)+sin(57.*facet.z-36.*facet.y);
    let inner=pin(abs(grain)-0.711,0.121);
    let cutout=pin(abs(grain)-0.981,0.071);
    let ribs=pin(through-0.114,0.004)+pin(cut.enter-cut.bevel-0.043,0.004);
    let prism=prismFace(view,band)*0.48+prismFace(beam,band)*0.243;
    let gleam=prism*(0.689+0.171*grain+0.617*inner);
    let fog=colour*0.109+vec3f(0.013,0.009,0.041);
    let lines=vec3f(0.811,0.931,1.313)*edge+colour*crack*0.173;
    let etch=colour*(0.313*cutout+0.181*inner)+ribs*vec3f(0.361,0.119,0.041);
    return fog+gleam+lines+etch;
}
@fragment fn facet(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,27u);
    if q.gain<=0.{return vec4f(0.);}
    let h=fourSpace();
    let t=s.orbit.x;
    let p=q.p;
    let r=length(p);
    let polar=turn(p,0.131*t+0.73*r);
    let fog=weaveCloud(polar*2.731+vec2f(0.073*t,0.));
    let sky=vec3f(0.013,0.021,0.081)*(0.231+fog);
    let light=pin(r,0.411);
    let gas=mix(vec3f(0.113,0.067,0.591),vec3f(0.191,0.041,0.131),smoothstep(-0.37,0.76,p.x));
    let stars=dust(polar*19.21,t)*vec3f(0.819,0.357,0.176);
    let a=atan2(p.y,p.x);
    let ray=0.47+0.513*cos(12.*a+1.53*r-0.471*t);
    let streak=pin(sin(15.*a+0.531*sin(30.*a+0.343*t)-0.74*r),0.313);
    let halo=gas*pin(r-0.41,0.31)*(0.319+0.469*ray*streak+0.271*q.band);
    let bg=sky+gas*light*sq(0.317+fog)+stars+halo;
    return expose(q,opticalJewel(p,h,q.band,bg));
}
