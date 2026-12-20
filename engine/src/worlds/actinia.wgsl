// One sweep runs from the anchored foot of each tentacle to the bead.
// Carry a low pulse along the stem, then let the note light the end.
fn swingActinia(input:Joint,key:vec3u)->Joint{
    var j=input;
    let p=j.p;
    let t=s.orbit.x;
    let seed=1.37*edition(133.);
    let phase=0.819*t+seed;
    if key.x!=0u {
        let ring=f32(key.x);
        let u=f32(key.z)/255.;
        let k=smoothstep(0.,0.817,u);
        let d=normalize(p.xy);
        let bend=phase+4.19*p.y+1.71*p.x-3.37*k;
        let note=pitchLight(f32(key.y));
        let crest=front(0u,vec4f(0.053+0.079*ring+0.329*u),0.257,0.731,d.x);
        let fan=front(4u,vec4f(0.079*ring),0.171,0.433,d.x);
        let bloom=0.083*s.chord.w+0.031*note-0.079*s.chord.y;
        let surge=k*(0.091*sin(bend)+0.037*sin(1.43*phase+ring));
        let curl=k*(0.049*cos(bend+1.071*ring)+bloom);
        let ride=k*(0.041*sin(1.31*phase+p.x*4.17)-bloom);
        j.p+=vec3f(vec2f(surge,0.061*k*cos(bend*0.79))+d*curl,ride);
        j.glow=0.173*note+0.651*crest+0.731*k*fan+0.61*note*u*u;
    }else{
        j.glow=0.33*s.poise.y+0.71*s.rhythm.y;
    }
    let roll=0.171*t+seed;
    let tip=0.529+0.681*sin(0.241*t+seed)+0.17*s.poise.w;
    j=rotateJoint(j,vec3f(0.,0.,roll));
    j=rotateJoint(j,vec3f(-tip,0.391*cos(0.171*t),0.13*sin(phase*0.47)));
    j.p*=0.891+0.042*sin(0.311*t+seed);
    j.p.y+=0.013-0.093*sin(tip);
    return j;
}

fn actiniaGlass(x:CarvedCorner,rim:f32,r:vec3f)->vec3f{
    let p=x.local;
    let t=s.orbit.x;
    let dark=vec3f(0.009,0.013,0.067);
    let rose=vec3f(1.731,0.027,0.219);
    let pulse=vec3f(0.431,1.37,0.039);
    let mint=vec3f(0.017,1.193,0.841);
    let violet=vec3f(0.493,0.041,1.117);
    let pearl=vec3f(1.791,1.117,0.977);
    let gleam=pin(r.x+0.319*r.y-0.451,0.119);
    let coat=pin(r.z+0.331*r.x-0.63,0.171);
    let sheen=0.119+0.291*satur(x.normal.y)+0.227*rim+0.41*gleam;
    let glow=x.aura;
    if x.finish==2u {
        let d=length(p.xy);
        let a=atan2(p.y,p.x);
        let lip=pin(d-0.113+0.026*cos(2.*a),0.025);
        let fold=pin(sin(12.*a+3.17*d),0.231)*smoothstep(0.029,0.103,d);
        return dark+mint*(0.23*sheen+fold*0.41)+pulse*(0.271+0.91*glow)*lip+violet*rim;
    }
    let tip=smoothstep(0.709,0.799,p.z);
    let a=atan2(p.y,p.x);
    let wave=0.5+0.5*cos(3.*a-0.637*t+3.17*p.z);
    let body=mix(violet,mint,0.031+0.89*wave);
    let bead=mix(rose,pulse,0.133+0.757*wave);
    let edge=select(mint,rose,x.finish==7u);
    let gleaming=mix(edge,bead,0.41);
    let spot=pin(sin(37.*p.z+4.73*wave),0.217);
    let stem=body*(0.853*sheen+0.733*glow+0.197*spot)+edge*rim*1.117+mint*0.233*gleam;
    let jewel=gleaming*(0.353+0.917*sheen+glow)+pearl*(0.273*coat+0.577*gleam+0.173*glow);
    return dark+mix(stem,jewel,tip)+mint*0.149*coat;
}

fn actiniaCup(x:f32,z:f32,note:f32)->vec2f{
    let t=0.537*s.orbit.x+edition(133.);
    let a=1.717*x+0.073*cos(0.711*t);
    let r=0.691+0.227*z+0.11*sin(4.71*a+1.913*z-t)+0.419*note;
    let side=1.219+0.137*sin(t*0.37)+0.071*s.chord.w;
    return vec2f(side*sin(a),-0.781*cos(a))*r+vec2f(0.,-0.091+0.061*cos(2.31*a+t));
}
fn actiniaFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(actiniaCup(x,z,note),0.91-0.327*z,0.319*x+3.13*z);
}
fn actiniaOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return actiniaCup(2.*u-1.,k,0.493*note+scatter);
}

@fragment fn actinia(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,128u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let water=vec2f(p.x+0.023*t,p.y-0.051*t);
    let haze=weaveCloud(1.79*water);
    let wave=weaveCloud(3.731*water+vec2f(1.97*haze,-1.13*haze));
    let rays=noise2(vec2f(water.x*9.73+2.437*p.y+0.373*wave,0.107*t));
    let d=length(p);
    let light=smoothstep(-0.871,1.47,p.y)*sq(rays);
    let deep=vec3f(0.007,0.009,0.047);
    let sea=vec3f(0.017,0.49,0.487);
    let blue=vec3f(0.13,0.009,0.517);
    let plankton=dust(9.71*water+vec2f(wave,0.),t);
    var c=deep+blue*(0.19*sq(wave)+0.047*haze);
    c+=sea*(0.71*light+0.47*haze*wave+plankton)*pin(d-0.937,0.841);
    c+=vec3f(0.093,0.73,1.13)*pin(wave-0.61,0.027)*sq(haze)*0.29;
    c=inlay(p,128u,c);
    return expose(q,c/(1.+0.233*c));
}
