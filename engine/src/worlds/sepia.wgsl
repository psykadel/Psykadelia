// A cuttlefish can move waves of pigment over its mantle while the
// paired fins propel it. Keep the two waves on separate clocks.
fn sepiaFold(x:f32,z:f32,note:f32)->Fold {
    let t=s.orbit.x;
    let u=x*(1.61+0.47*z);
    let flow=0.113*sin(7.71*u-3.17*z+1.37*t);
    return Fold(vec2f(u,-0.681-0.49*z+flow+0.29*note),0.57-0.17*z,1.71*x-2.91*z);
}
fn sepiaOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let x=2.*u-1.;
    let y=0.739+0.13*sin(7.17*x-s.orbit.x+1.39*k);
    return vec2f(1.81*x,y+0.13*k+0.19*note+scatter);
}

fn sepiaSwim(j:Joint,key:vec3u)->Joint {
    let t=s.orbit.x;
    let e=edition(230.);
    let p=j.p;
    var v=j;
    let hand=select(-1.,1.,key.y%2u==1u);
    let u=f32(key.z)/255.;
    let f=satur((p.x+1.137)*0.431);
    let note=height(127.*f,0);
    let sub=front(0u,vec4f(0.51*f),0.31,0.39,tanh(3.71*p.x));
    let snap=front(2u,vec4f(0.471*f),0.29,0.37,hand);
    let light=front(4u,vec4f(0.31*(1.-f)),0.23,0.31,hand);
    v.glow=0.43*note+0.57*sub+0.39*snap+0.33*light;
    if key.x==1u {
        // The wave is pinned to the body. Transform the normal by
        // the slopes across the fin and along the length of its edge.
        let phase=14.71*p.x+4.79*t+0.71*hand*s.stereo.y;
        let amplitude=0.059+0.037*s.view.w+0.019*s.lead.z;
        let offset=sin(phase)*amplitude-0.031;
        let dx=14.71*cos(phase)*amplitude;
        let width=0.047+0.153*sqrt(max(0.,sin(PI*(p.x+1.11)/1.34)));
        v.p.y+=u*offset;
        v.n.x-=j.n.y*u*dx;
        v.n.z-=j.n.y*hand*offset/width;
    } else if key.x==3u {
        let tier=f32(key.y/2u);
        let pivot=vec3f(0.49,0.,hand*0.091);
        let wave=3.17*u-1.39*t+0.69*tier+hand*0.93;
        let reach=u*(0.21+0.061*s.dynamics.y+0.11*snap);
        let stretch=u*(0.23*sin(wave)+0.053*note);
        let sway=hand*reach*(0.63+0.51*cos(1.31*wave));
        let twist=0.37*hand*u*cos(wave);
        let arm=pose(p-pivot,twist,sway,stretch);
        v.p=arm+pivot;
        v.n=pose(v.n,twist,sway,stretch);
    }
    let breath=1.+0.039*s.rhythm.x+0.027*cos(2.71*t);
    let lift=mix(breath,1.,smoothstep(-0.31,0.19,p.x));
    v.p.y*=lift;
    v.n.y/=lift;
    let pitch=0.413+0.317*cos(0.39*t+e)+0.047*s.pose.z;
    let yaw=0.317+0.431*sin(0.29*t+0.41*e);
    let roll=0.071+0.149*cos(0.471*t)+0.057*s.pose.y;
    let placed=rotateJoint(v,vec3f(pitch,yaw,roll));
    v.p=placed.p*0.931;
    v.n=placed.n;
    v.glow=placed.glow;
    v.p.y+=0.057+0.091*cos(0.73*t)+0.043*s.pose.z;
    v.p.x+=0.057*sin(0.49*t);
    return v;
}

// Staggered pigment sacs. The moving activation band exposes pale
// iridescent skin between dark spots. Average the distant dots.
fn sepiaPigment(uv:vec2f,phase:f32)->vec2f {
    let row=floor(uv.y);
    let grid=uv+vec2f(0.5*row,0.);
    let cell=floor(grid);
    let hash=seedAt(cell);
    let d=length(fract(grid)-0.5);
    let pulse=smoothstep(-0.37,0.57,phase+0.39*hash);
    let radius=0.079+0.31*pulse+0.11*hash;
    let scale=fwidth(uv);
    let blur=0.093+0.31*max(scale.x,scale.y);
    let spot=1.-smoothstep(radius-blur,radius+blur,d);
    let pore=pin(d,0.13)*smoothstep(0.73,0.97,hash);
    let focus=smoothstep(0.31,0.871,max(scale.x,scale.y));
    return mix(vec2f(spot,pore),vec2f(PI*radius*radius,0.017),focus);
}
fn sepiaSkin(x:CarvedCorner,n:vec3f,r:vec3f,rim:f32)->vec3f {
    let p=x.local;
    let t=s.orbit.x;
    let level=x.aura;
    let ink=vec3f(0.003,0.004,0.013);
    let sea=vec3f(0.011,0.23,0.43);
    let mint=vec3f(0.031,1.19,0.913);
    let purple=vec3f(0.37,0.031,0.71);
    let coral=vec3f(1.43,0.041,0.097);
    let gold=vec3f(1.57,0.53,0.091);
    let white=vec3f(1.41,1.53,1.29);
    let key=satur(0.53+0.51*n.y+0.29*n.z);
    let light=0.17+0.53*key+0.31*rim;
    let caustic=pin(r.y-0.591+0.23*r.x,0.087);
    let shine=white*(0.19+0.19*level)*caustic;
    let crest=TAU*s.wheel.x/4.;
    let wave=p.x+0.13*sin(7.13*p.z)+0.071*sin(13.71*p.y+3.71*p.z);
    let pattern=sin(23.91*wave-crest-1.31*t);
    let band=sin(7.31*wave-0.71*t+0.79*level);
    let cells=sepiaPigment(vec2f(p.x*41.,p.y*47.+31.*p.z),pattern);
    if x.air==2. {
        if x.finish==6u {return white;}
        if x.finish==1u {
            // A continuous horizontal pupil. Its double dip softens
            // as it dilates and both tips tuck into the dark limbus.
            let eye=(p.xy-vec2f(0.387,0.083))/vec2f(0.127,0.091);
            let a=atan2(eye.y,eye.x);
            let d=length(eye);
            let open=0.51+0.27*sin(0.73*t)+0.19*s.lead.z;
            let centre=0.21*(1.-0.39*open)*cos(TAU*eye.x)+0.27*sq(sq(eye.x));
            let slit=abs(eye.y-centre)/(0.137+0.179*open);
            let aperture=sqrt(sq(eye.x/0.91)+sq(slit));
            let fringe=1.-smoothstep(0.83,1.,d);
            let streak=sq(cos(29.*a+0.571*sin(13.*a)+1.97*d));
            let muscle=0.53+0.31*streak+0.19*sin(11.*d+2.*a);
            let iris=mix(gold,mint,satur(0.27+0.19*band+0.37*eye.y));
            let glass=iris*muscle*light*fringe;
            let gloss=0.13*white*pin(d-0.89,0.057);
            return mix(ink,glass+gloss,smoothstep(0.87,1.13,aperture))+0.39*shine;
        }
        if x.finish==2u {return sea*0.23+gold*0.071*key+shine;}
    }
    if x.air==1. {
        let ray=sq(satur(0.39+0.61*cos(113.*p.x+13.*p.z)));
        let fringe=mix(purple,mint,0.51+0.47*band);
        let hem=select(0.,1.,x.finish==3u);
        return fringe*(0.17+0.37*ray+0.39*level)+white*(0.11*rim+0.73*hem)+shine;
    }
    let value=0.5+0.5*band;
    let rust=mix(purple,coral,value);
    let goldline=mix(mint,gold,0.53+0.39*band);
    let paint=smoothstep(-0.51,0.39,pattern+0.29*level);
    let dark=mix(ink+sea*0.29,rust,0.17+0.57*value);
    let dye=mix(dark,goldline,paint);
    let skin=dye*(0.17+0.63*light+0.491*level)*(1.-0.71*cells.x);
    let pearl=white*cells.y*(0.31+0.53*level);
    let rimlight=sea*rim+gold*pin(pattern-0.41,0.19)*(0.13+0.27*s.lead.z);
    return skin+pearl+shine+rimlight;
}

// Look towards the sun through the moving surface. Narrow light shafts
// pass over a dark shelf and suspended snow at different depths.
@fragment fn sepia(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,225u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let aa=fieldPixel();
    let p=q.p;
    let ink=vec3f(0.003,0.009,0.031);
    let sea=vec3f(0.009,0.13,0.39);
    let jade=vec3f(0.013,0.813,0.671);
    let white=vec3f(1.13,1.47,1.31);
    let red=vec3f(0.93,0.037,0.071);
    let pan=tanh(p.x);
    let kick=front(0u,vec4f(0.41*abs(p.x)),0.31,0.41,pan);
    let clap=front(2u,vec4f(0.37*abs(p.y)),0.29,0.39,pan);
    let hat=front(4u,vec4f(0.37*abs(p.x+0.17)),0.27,0.39,pan);
    let source=vec2f(-0.49+0.29*cos(0.31*t),1.47);
    let delta=p-source;
    let angle=atan2(delta.x,-delta.y);
    let cone=weaveCloud(vec2f(13.*angle+0.39*t,t*0.17));
    let fog=weaveCloud(3.71*p-0.071*t);
    let glow=pin(length(delta),0.63+0.17*fog);
    let light=0.43+0.39*s.lead.z+0.57*clap+0.29*kick;
    let d=max(0.19,1.29-p.y);
    let surface=vec2f(p.x/d-0.31*t,3.71/d-0.43*t);
    let wake=weaveCloud(5.71*surface+1.37*fog);
    var c=ink+sea*sq(cone)*(0.29+fog+0.39*light);
    c+=jade*glow*light*(0.17+1.79*sq(cone));
    c+=white*sq(sq(wake))*smoothstep(0.47,1.17,p.y)*(0.43+0.53*hat);
    for (var i=0;i<3;i++) {
        let k=f32(i);
        let u=p.x+0.037*t*(1.+k);
        let reef=weaveCloud(vec2f(3.71*u,13.71*k));
        let high=0.591*reef+0.23*abs(p.x)+0.051*noise2(vec2f(47.*u,k));
        let drop=-0.91-0.23*k+high;
        let haze=0.071+0.27*sq(1.-0.37*k);
        let rock=ink+sea*(0.17+fog)*haze+red*0.17*pin(p.y-drop,0.097)*reef;
        c=mix(rock,c,smoothstep(-aa,aa,p.y-drop));
    }
    c+=white*dust(p*27.19-0.49*t,t)*(0.39+0.71*hat);
    let fish=inlay(p,225u,c);
    let snow=dust(p*9.71+vec2f(0.73,-0.49)*t,0.73*t);
    return expose(q,fish+white*snow*(0.11+0.23*kick));
}
