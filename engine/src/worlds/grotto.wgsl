// Grotto • an endless molten passage. A gyroid repeats exactly once
// every sixteen beats. On its central track the field stays positive
// whatever the phase, leaving room to breathe even during a bass drop.
struct Grotto { eye:vec3f, tilt:f32, sway:vec2f, lens:f32, mouth:f32 }
fn gyroidFlight()->Grotto{
    let t=s.orbit.x;
    let alt=2.39996*edition(46.);
    let phase=TAU*fract(s.wheel.x/16.);
    let roll=TAU*fract(s.wheel.z/8.)+0.119*t;
    let r=0.103+0.037*s.pose.z;
    let eye=vec3f(0.5*PI+r*cos(roll),r*sin(roll),phase+alt);
    let shift=vec2f(0.191*sin(phase+0.717)+0.109*s.pose.x,0.173*cos(phase)+0.051*s.poise.y);
    let lens=1.217+0.17*cos(0.31*t+alt)+0.109*s.melody.x;
    let aperture=0.039+0.147*sin(0.319*t)+0.061*s.chapter.w;
    return Grotto(eye,roll,shift,lens,aperture);
}
fn gyroid(p:vec3f)->f32{
    return dot(sin(p),cos(p.yzx));
}
fn throat(g:Grotto,a:f32,z:f32,note:f32)->vec2f{
    let depth=1.71+2.61*z+0.17*cos(3.*a+g.eye.z);
    let axis=vec2f(cos(a),sin(a));
    let probe=g.eye+vec3f(axis,depth);
    let force=gyroid(probe)-g.mouth;
    let tooth=0.117*cos(4.*a-0.31*s.orbit.x-1.39*z);
    let r=0.731+0.219*force+tooth+0.413*note;
    return turn(g.lens*(r*axis/depth-g.sway),g.tilt);
}
fn grottoFold(x:f32,z:f32,note:f32)->Fold{
    let g=gyroidFlight();
    let a=PI*x+0.173*s.orbit.x+0.137*z;
    let light=0.57+0.39*sin(4.*a+g.eye.z+0.91*z);
    let p=throat(g,a,z,note);
    return Fold(p,0.57+0.351*light,7.31*x+3.71*z+light);
}
fn grottoOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let g=gyroidFlight();
    return throat(g,TAU*u,k*0.83,0.47*note+scatter);
}
fn cavernSky(d:vec3f,t:f32)->vec3f{
    let p=d.xy;
    let r=length(p);
    let location=sin(4.*d.x+4.13*d.y+t*0.13);
    let tint=mix(vec3f(0.013,0.713,1.711),vec3f(0.573,0.031,1.177),0.5+0.49*location);
    let cloud=noise3(d*4.+vec3f(t*0.091,0.,0.));
    let beam=pin(r-0.171,0.057);
    let dust=pin(r-0.69,0.043)*pin(p.x,0.137);
    let level=0.023+0.297*beam+0.271*sq(cloud)+0.673*dust;
    return tint*level+vec3f(1.783,0.591,0.071)*(pin(r,0.091)+0.371*pin(r-0.113,0.009));
}
fn grottoLight(g:Grotto,p:vec3f,d:vec3f,z:f32,t:f32,px:f32,band:f32)->vec3f{
    let k=cos(p);
    let v=sin(p);
    let n=normalize(k*k.yzx-v*v.zxy+vec3f(0.000001));
    let facing=satur(-dot(n,d));
    let rim=sq(1.-facing);
    let sky=cavernSky(reflect(d,n),t);
    let depth=0.5+0.5*cos(p.z-0.53*t+0.97*band);
    let salt=0.5+0.49*cos(1.29*p.x+2.71*p.y+2.*p.z+0.31*t);
    let signal=height(127.*salt,0);
    let path=gyroid(2.*p+vec3f(-0.131*t,0.217*t,0.));
    let field=gyroid(4.*p.yzx+0.47*path-0.19*t);
    let fine=gyroid(8.*p+0.71*field+0.071*t);
    let hero=0.5+0.49*sin(1.7*path-0.731*field+0.391*t);
    let light=vec3f(1.271,0.931,0.492);
    let amber=vec3f(1.891,0.271,0.019);
    let pink=vec3f(1.317,0.017,0.347);
    let jade=vec3f(0.037,1.571,1.09);
    let blue=vec3f(0.017,0.047,1.217);
    let dye=mix(amber,pink,hero);
    let ice=mix(jade,blue,0.13+0.79*depth);
    let flame=path+0.39*field+0.117*fine-0.571;
    let glass=0.113+0.73*smoothstep(-0.19,0.27,flame);
    let coat=mix(ice,dye,glass);
    let march=vec3f(0.,0.,1.93+1.271*sin(g.eye.z));
    let source=g.eye+march-p;
    let strength=1./(1.+0.417*dot(source,source));
    let normal=normalize(source);
    let radiant=satur(dot(n,normal));
    let spec=pow(satur(dot(reflect(d,n),normal)),25.);
    let key=0.043+0.437*radiant+0.39*strength;
    let width=px*(5.31/(0.13+facing));
    let core=streakAt(flame,0.047,width);
    let secondary=streakAt(flame-0.217,0.027,width);
    let relief=pin(flame,0.33);
    let sheen=streakAt(abs(field)-0.671,0.063,width*1.41);
    let lace=streakAt(abs(fine)-0.139,0.071,width*2.13);
    let channel=streakAt(field+0.471*path,0.039,width);
    let glow=0.211+0.311*band+0.573*signal;
    let energy=light*(core+0.411*secondary)*(0.19+glow)+dye*0.37*relief*glow;
    let fire=(lace*0.213+channel*0.419+sheen*0.173)*glow;
    let reflected=sky*(0.171+0.731*rim+0.331*salt);
    let surf=coat*(0.113+0.219*sq(hero)+fire);
    let glint=spec*light*(0.231+0.93*strength);
    // The shell grows smaller ridges along the surface. All coordinates
    // are periodic in Z, including the subdivisions of the reflected key.
    let seed=gyroid(7.*p+0.31*field+0.29*path);
    let wisp=gyroid(17.*p.yzx+0.41*seed+0.111*t);
    let chain=sin(17.*flame+0.71*wisp-0.419*t);
    let seam=streakAt(chain,0.13,width*14.);
    let crest=streakAt(cos(31.*flame-0.317*t+0.93*field),0.091,width*27.);
    let bubble=length(vec2f(0.71*seed,fine));
    let rimlet=streakAt(bubble-0.731,0.049,width*1.491);
    let spot=pin(bubble-0.231,0.127);
    let nacre=0.49+0.471*cos(vec3f(0.,2.21,4.27)+1.7*seed+7.3*flame+fine-0.31*t);
    let rib=mix(nacre,coat,0.431)*(0.31*rimlet+0.171*sq(spot)+0.131*crest);
    let thread=mix(dye,light,0.381)*(0.31*seam+0.113*crest)*relief;
    let shine=(rib+thread)*(0.41+0.79*glow);
    let grain=0.57+0.43*sq(0.5+0.49*cos(11.1*flame+0.361*wisp-0.417*t));
    let acid=0.063*sq(spot)*nacre;
    let wall=surf*(0.171+key)*grain+energy*0.901+reflected*0.431+glint+shine+acid;
    let fog=exp(-z*0.187);
    return wall*fog+ice*(1.-fog)*0.061;
}
@fragment fn grotto(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,41u);
    if q.gain<=0.{return vec4f(0.);}
    let g=gyroidFlight();
    let t=s.orbit.x;
    let p=turn(q.p,-g.tilt);
    let dir=normalize(vec3f(p/g.lens+g.sway,1.));
    let step=fieldPixel()/g.lens;
    var z=0.;
    var d=0.;
    var halo=0.;
    for(var i=0;i<31;i++){
        d=gyroid(g.eye+dir*z)-g.mouth;
        if d<0.0011+0.331*step*z || z>9.41{break;}
        z+=0.541*d;
        halo+=0.001317/(0.049+d);
    }
    let far=cavernSky(dir,t);
    var color=far;
    if z<9.41{
        let pos=g.eye+dir*z;
        let wall=grottoLight(g,pos,dir,z,t,z*step,q.band);
        let coverage=(1.-smoothstep(0.003,0.11+0.71*step*z,d))*(1.-smoothstep(6.39,9.41,z));
        color=mix(far,wall,coverage);
    }
    return expose(q,color+halo*vec3f(0.21,0.09,0.413));
}
