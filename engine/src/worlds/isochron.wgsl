// Look along a rack of fifteen independent pendulums. Their lengths
// follow 1/f², for 51 through 65 swings in 128 musical beats. They
// separate into travelling waves and pairs and come back into phase.
fn isochronClock()->f32 {
    return TAU*fract(s.wheel.x/128.+0.171*edition(190.));
}
fn isochronFold(x:f32,z:f32,note:f32)->Fold {
    let u=0.5*(x+1.);
    let a=1.43*x-0.39*z;
    let phase=isochronClock();
    let h=0.17*cos(3.*a+phase)*sin(2.*phase);
    let y=-0.73+0.17*x+0.41*note+h-0.43*z;
    return Fold(vec2f(x*1.47,y),0.51-0.31*z,5.31*u-1.37*z);
}
fn isochronOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let p=2.*u-1.;
    return vec2f(1.47*p,0.79+0.039*p+0.13*k+0.21*note+scatter);
}

fn isochronGlobe(p:vec2f,shade:vec3f,accent:vec3f,hit:f32,aa:f32)->vec3f {
    let r=length(p);
    let h=sqrt(satur(1.-r*r));
    let ink=vec3f(0.011,0.013,0.039);
    let light=vec3f(1.67,1.39,0.91);
    let reflected=2.*h*p;
    let horizon=reflected.y+0.39*reflected.x+0.21;
    let band=pin(horizon,0.071+aa);
    let window=length(reflected-vec2f(-0.43,0.57));
    let flare=pin(window,0.13+aa);
    let back=pin(length(p-vec2f(0.29,-0.57)),0.23);
    let rim=pin(r-0.93,0.057+aa);
    let reflection=0.13+0.37*smoothstep(0.13,0.31,horizon)+0.29*rim;
    var c=accent*reflection+ink+shade*sq(satur(-horizon));
    c+=light*(1.51*flare+0.47*band+0.17*rim)*(0.79+hit);
    c+=accent*back*(0.49+hit);
    return c;
}

@fragment fn isochron(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,185u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let phase=isochronClock();
    let p=vec2f(q.p.x*1.083-0.11,q.p.y);
    let aa=fieldPixel();
    let black=vec3f(0.007,0.003,0.021);
    let wood=vec3f(0.19,0.019,0.013);
    let gold=vec3f(1.53,0.71,0.071);
    let pool=vec3f(0.013,0.71,0.93);
    let light=vec3f(1.41,1.13,0.73);
    let plum=vec3f(0.23,0.017,0.17);
    let floorLevel=p.y+0.79-0.17*p.x;
    let wine=weaveCloud(p*vec2f(7.71,1.31)+vec2f(0.13*sin(0.37*t),0.));
    let flute=sin(21.3*p.x+0.71*p.y+3.31*wine);
    let side=tanh(p.x);
    let roll=front(2u,vec4f(0.51*abs(p.x)),0.31,0.29,side);
    let strike=front(4u,vec4f(0.47*abs(p.y)),0.27,0.23,side);
    let push=front(0u,vec4f(0.57*abs(floorLevel)),0.23,0.47,side);
    var c=black+mix(wood,plum,0.5+0.41*flute)*sq(wine)*(0.71+roll);
    let spill=pin(p.x+0.71*p.y-0.39*sin(0.313*t),0.47);
    c+=pool*sq(wine)*spill*0.23+gold*dust(11.37*p,t)*spill;
    let rail=abs(p.y-0.811-0.041*p.x)-0.037;
    let frame=wood*sq(0.39+flute)+gold*pin(rail,0.007)*(0.57+strike);
    c=mix(frame,c,smoothstep(-aa,aa,rail));
    let polish=weaveCloud(p*vec2f(3.71,49.3));
    c=mix(black+wood*sq(polish)*0.53,c,smoothstep(-aa,aa,floorLevel));
    c+=gold*pin(floorLevel,0.013)*(0.13+0.23*push);
    // Draw far to near. Retain the true circular path even as the
    // bob rises and its specular image slides along the floor.
    for(var i=14;i>=0;i--) {
        let n=f32(i);
        let u=n/14.;
        let ax=2.*u-1.;
        let start=vec2f(0.91*ax,0.811+0.041*0.91*ax);
        let v=p-start;
        let f=51.+n;
        let depth=1.-0.223*u;
        let arm=1.413*sq(51./f)*depth;
        let radius=0.103*depth;
        if abs(v.x)>arm*0.57+radius*2.93 {continue;}
        let angle=0.437*cos(phase*f);
        let dir=vec2f(sin(angle),-cos(angle));
        let off=v-dir*arm;
        let dist=length(off);
        let cord=abs(dot(v,vec2f(-dir.y,dir.x)));
        let alongArm=dot(v,dir);
        let thread=pin(cord,0.0013+0.49*aa)*step(0.,alongArm)*step(alongArm,arm);
        let disk=length(v)-0.023;
        c=mix(gold*(0.71+strike),c,smoothstep(-aa,aa,disk));
        c+=light*thread*(0.17+0.39*spill+0.43*strike);
        let track=pin(length(v)-arm,0.003+0.31*aa);
        let arch=track*(1.-smoothstep(0.39,0.53,abs(v.x/arm)))*step(v.y,0.);
        let shade=0.5+0.49*cos(0.37*n+0.29*t+2.31*edition(190.));
        let colour=mix(pool,gold,shade);
        c+=colour*arch*(0.071+0.21*roll);
        if dist<radius*2.91 || (floorLevel<0. && abs(off.x)<0.37) {
            let note=height(7.+8.17*n,0);
            let hit=note+0.39*push+0.47*strike;
            let d=dist-radius;
            let shine=pin(d,0.013)*pin(d,0.081);
            c+=colour*shine*(0.23+hit);
            if d<aa {
                let glass=isochronGlobe(off/radius,c,colour,hit,aa/radius);
                c=mix(glass,c,smoothstep(-aa,aa,d));
            }
            let reflection=vec2f(off.x,off.y-2.*floorLevel);
            let copy=pin(length(reflection),radius*1.31);
            c+=colour*copy*sq(polish)*(0.31+hit)*smoothstep(0.,0.21,-floorLevel);
        }
    }
    return expose(q,c);
}
