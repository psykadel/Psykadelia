// Funambule. Every set of pins comes back to the comb in four seconds.
// The weight above it passes from one foot to the other on the same wire.
// During the closing turn the pole carries the spectrum instead.
const FU_DRUM=vec3f(0.,-0.613,0.021);
const FU_SILVER=vec3f(0.741,0.837,0.917);
const FU_HOT=vec3f(1.931,1.417,0.811);
const FU_GOLD=vec3f(1.197,0.513,0.093);
const FU_RED=vec3f(1.139,0.017,0.071);
const FU_INK=vec3f(0.009,0.003,0.021);
const FU_JADE=vec3f(0.073,1.413,1.181);
const FU_IRIS=vec3f(0.391,0.173,1.61);

struct FuShow {
    age:f32, edition:f32, step:f32, weight:f32,
    height:f32, lean:f32, wrist:f32, head:f32,
    center:vec3f, aspect:f32, tilt:f32, turn:f32, roll:f32, size:f32,
    root:vec3f, wings:f32,
}

fn fuDip(x:f32,sag:f32)->f32 {
    return 0.021-sag*(1.-sq(x/1.469));
}

fn fuShow()->FuShow {
    let t=s.special.y;
    let v=s.special.z*0.247;
    let a=s.view.x/s.view.y;
    let box=smoothstep(1.371,7.173,t);
    let focus=smoothstep(11.971,16.771,t);
    let arc=smoothstep(13.171,22.93,t);
    let wings=smoothstep(14.13,21.317,t);
    let step=5.5*smoothstep(2.873,23.77,t);
    let sag=0.071+0.027*s.rhythm.y+0.017*sin(0.73*t+v)+0.019*s.rhythm.z;
    let x=(step-2.75)*0.387;
    let h=sin(TAU*step);
    let hip=vec3f(x,fuDip(x,sag)+0.653+0.017*h*h,0.021+0.021*h);
    let lean=0.097*h+0.071*s.stereo.x+0.039*sin(0.5*PI*s.wheel.x);
    let wrists=-0.213*h-0.191*s.stereo.x+0.069*sin(1.31*t);
    let nod=-0.143+0.089*sin(0.5*PI*s.wheel.x)+0.171*s.lead.z;
    let aim=FU_DRUM+vec3f(0.31*sin(v+0.371*t),0.051,0.299);
    let middle=vec3f(0.,0.173,0.);
    let center=mix(mix(aim,middle,box),hip+vec3f(0.,0.093,0.),focus);
    let tilt=mix(mix(0.591,0.19,box),0.073+0.153*arc,focus)+0.053*sin(0.41*t+v);
    let yaw=(0.493-0.317*box-0.151*arc)*cos(v+0.279*t)+1.241*arc;
    let roll=0.093*cos(t*0.321+v)+0.031*s.stereo.x;
    let bell=mix(max(0.417,0.637/a),max(1.597,2.063/a),box);
    let push=max(0.893,0.653/a);
    let end=max(1.093,1.953/a);
    let size=mix(bell,mix(push,end,arc),focus);
    return FuShow(t,v,step,sag,h,lean,wrists,nod,center,a,tilt,yaw,roll,size,hip,wings);
}

fn fuTurn(q:vec3f,c:FuShow)->vec3f {
    let part=turn(q.xz,c.turn);
    let side=turn(vec2f(q.y,part.y),c.tilt);
    return vec3f(turn(vec2f(part.x,side.x),c.roll),side.y);
}

fn fuClip(q:vec3f,c:FuShow)->vec4f {
    let z=4.907-q.z;
    // Keep the nearer silk inside the frame on the turn.
    let shift=vec2f(0.187,0.)*sq(c.wings);
    return vec4f((q.xy+shift)*(4.907/c.size)/vec2f(c.aspect,1.),z-0.163,z);
}

fn fuPalette(f:f32)->vec3f {
    let low=mix(FU_RED,FU_GOLD,smoothstep(0.071,0.451,f));
    let high=mix(FU_JADE,FU_IRIS,smoothstep(0.651,0.931,f));
    return mix(low,high,smoothstep(0.413,0.681,f));
}

struct FuPose {
    p:vec3f, n:vec3f,
}

fn fuPolar(v:vec3f,a:f32)->vec3f {
    return vec3f(v.x,turn(v.yz,a));
}

fn fuTilt(v:vec3f,a:f32)->vec3f {
    return vec3f(turn(v.xy,a),v.z);
}

fn fuBack(p:vec3f,c:FuShow)->vec3f {
    return c.root+fuPolar(p-vec3f(0.,0.667,0.),c.lean);
}

fn fuArms(p:vec3f,c:FuShow)->vec3f {
    let joint=vec3f(0.,1.007,0.);
    return fuBack(joint+fuPolar(p-joint,c.wrist),c);
}

// The supporting shoe stays at a fixed x. Both shoes hold for a
// little under one twelfth of a stride, then the trailing leg lifts.
// Solve the two equal rigid links from the hip to the ankle.
fn fuLeg(p:vec3f,n:vec3f,c:FuShow,part:u32,sign:f32)->FuPose {
    let phase=fract(c.step+0.043+0.25*(sign+1.));
    let slide=smoothstep(0.579,1.,phase);
    let lift=4.*slide*(1.-slide);
    let x=c.root.x+0.387*(0.2895-phase+slide);
    let floor=fuDip(x,c.weight);
    let angle=atan(2.*x*c.weight/sq(1.469))-0.337*lift*(1.-slide);
    let toe=vec3f(x,floor+0.005+0.103*lift,0.021+sign*0.093*lift);
    let offset=fuTilt(vec3f(0.027,-0.063,0.),angle);
    let ankle=toe-offset;
    let rest=vec3f(0.,0.031,sign*0.047);
    if part==15u {return FuPose(ankle+fuTilt(p-rest,angle),fuTilt(n,angle));}
    let socket=c.root+vec3f(0.,0.,sign*0.047);
    let delta=ankle-socket;
    let down=normalize(delta);
    let reach=sqrt(max(0.,sq(0.318)-0.25*dot(delta,delta)));
    let outwards=vec3f(1.,0.,sign*0.423);
    let bend=normalize(outwards-down*dot(down,outwards));
    let knee=(socket+ankle)*0.5+reach*bend;
    let calf=part==14u;
    let a=select(socket,knee,calf);
    let b=select(knee,ankle,calf);
    let y=normalize(a-b);
    let xAxis=normalize(cross(y,vec3f(0.,0.,1.)));
    let axes=mat3x3f(xAxis,y,cross(xAxis,y));
    let start=rest+vec3f(0.,select(0.636,0.318,calf),0.);
    return FuPose(a+axes*(p-start),axes*n);
}

fn fuPose(p:vec3f,n:vec3f,c:FuShow,ids:vec4u)->FuPose {
    let part=ids.y;
    if part==10u {
        return FuPose(fuBack(p,c),fuPolar(n,c.lean));
    }
    if part==11u {
        let axis=vec3f(0.,1.097,0.);
        let q=axis+fuTilt(p-axis,c.head);
        return FuPose(fuBack(q,c),fuPolar(fuTilt(n,c.head),c.lean));
    }
    if part==12u {
        return FuPose(fuArms(p,c),fuPolar(n,c.wrist+c.lean));
    }
    if part>=13u {
        return fuLeg(p,n,c,part,select(-1.,1.,ids.z==1u));
    }
    return FuPose(p,n);
}

struct FuFigure {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective, centroid) point:vec3f,
    @location(1) @interpolate(perspective, centroid) normal:vec3f,
    @location(2) @interpolate(perspective, centroid) bind:vec3f,
    @location(3) @interpolate(flat) ids:vec4u,
    @location(4) light:vec4f,
}

@vertex fn fuMotion(@location(0) vertex:vec4i,@location(1) norm:vec4f,
                    @location(2) ids:vec4u)->FuFigure {
    let c=fuShow();
    let q=vec3f(vertex.xyz)*(2./32767.);
    let part=ids.y;
    var node=fuPose(q,norm.xyz,c,ids);
    var key=satur(0.5+q.x*0.393);
    if part==1u {
        let spin=-TAU*(s.transport.x+s.transport.y)/240.;
        node.p=FU_DRUM+fuPolar(q-FU_DRUM,spin);
        node.n=fuPolar(norm.xyz,spin);
    }
    if part==2u {key=(f32(ids.z)+0.5)/32.;}
    if part>=10u {key=satur(0.51+q.y*0.351);}
    if part==12u {key=satur(0.5-q.z*0.39);}
    let power=sampleHistory(key,0.);
    let pulse=sampleDetail(key*127.,0);
    let hit=pulse.z;
    let tone=power+0.773*hit;
    let pan=2.*pulse.x-1.;
    if part==2u {
        let hinge=vec3f(q.x,-0.707,0.689);
        let play=0.117*power+0.143*hit+0.061*power*sin(25.*c.age+key*8.);
        node.p=hinge+fuPolar(q-hinge,play);
        node.n=fuPolar(node.n,play);
    }
    let p=fuTurn(node.p-c.center,c);
    return FuFigure(fuClip(p,c),p,fuTurn(node.n,c),q,ids,vec4f(tone,pan,power*pulse.y,key));
}

fn fuPatina(v:vec3f,n:vec3f,base:vec3f)->vec3f {
    let r=reflect(-v,n);
    let l=normalize(vec3f(-0.43,0.711,0.391));
    let key=0.053+0.55*satur(dot(l,n));
    let shine=pow(satur(dot(r,l)),33.);
    let warm=pin(r.y-0.69,0.117);
    let blue=pin(r.x-0.39*r.y-0.691,0.163);
    let fres=1.-satur(dot(v,n));
    let bounce=pin(r.y+0.721,0.211);
    let brass=base*(key+warm+0.451*bounce);
    let rim=(0.113+0.517*blue)*sq(fres);
    return brass+FU_HOT*(1.319*shine+0.17*warm)+FU_JADE*(0.091*blue+rim);
}

@fragment fn fuEnamel(p:FuFigure)->@location(0) vec4f {
    let tag=p.ids.y;
    let metal=p.ids.x;
    let n=normalize(p.normal);
    let v=normalize(vec3f(0.,0.,4.907)-p.point);
    let q=p.bind;
    let voice=p.light;
    let hue=fuPalette(voice.w);
    let side=0.5+0.5*voice.y;
    var base=FU_INK;
    if metal==1u {base=FU_GOLD;}
    if metal==2u {base=vec3f(0.017,0.173,0.197);}
    if metal==6u {base=FU_SILVER;}
    if metal==7u {base=FU_RED;}
    if metal==8u {base=vec3f(0.071,0.019,0.107);}
    let noise=noise3(q*137.);
    var col=fuPatina(v,n,base)*(0.813+0.273*noise);
    let roll=vec2f(q.y-FU_DRUM.y,q.z-FU_DRUM.z);
    if tag==1u && abs(q.x)<1.25 {
        let grid=abs(fract(vec2f(q.x/0.077,atan2(roll.x,roll.y)*40./TAU)+0.5)-0.5);
        let seam=pin(grid.x,0.073);
        let fine=pin(grid.y,0.081);
        let lamp=pin(grid.x-0.417,0.119)*pin(grid.y,0.137);
        let level=0.091+0.671*voice.x;
        let reflection=0.053+0.091*voice.x;
        col=col*(0.611-0.317*seam-0.131*fine)+hue*level*lamp+reflection*seam;
    } else if tag==0u {
        let line=pin(q.y+0.917,0.019);
        col+=line*hue*voice.x;
        if metal==7u {col+=FU_RED*voice.x;}
    } else if tag==2u {
        let u=(q.z-0.341)/0.349;
        let blade=1.-0.91*smoothstep(0.,1.,u);
        let wave=pin(u-0.193-0.411*voice.x,0.139);
        col+=hue*voice.x*(0.157+blade*0.813+wave*side)+FU_SILVER*0.097*voice.z;
        if metal==1u {col+=hue*voice.x*1.171*blade;}
    } else if tag>=10u {
        let rim=pow(1.-satur(dot(n,v)),3.);
        col+=base*(0.19+0.119*voice.x)+FU_HOT*rim*0.173;
        if metal==3u {col+=hue*(0.73+1.09*voice.x);}
        if tag==11u && metal==6u {col+=FU_SILVER*0.31;}
    }
    return vec4f(col,1.);
}

struct FuPin {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective, centroid) uv:vec2f,
    @location(1) @interpolate(flat) heat:vec4f,
}

@vertex fn fuPin(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->FuPin {
    let c=fuShow();
    let slot=f32(i/40u);
    let key=(slot+0.5)/32.;
    let age=f32(i%40u)*6.+f32(u32(s.transport.x)%6u)+s.transport.y;
    let angle=TAU*age/240.;
    let radial=vec3f(0.,sin(angle),cos(angle));
    let axis=vec3f((slot-15.5)*0.077,0.,0.);
    let flash=detailHistory(key,age);
    let level=sampleHistory(key,age)+0.857*flash.z;
    let wave=level*smoothstep(0.,1.9,age)*(1.-smoothstep(229.,239.,age));
    let height=0.017+0.083*wave;
    let lamp=0.19+0.771*wave;
    let side=select(-1.,1.,v%2u==1u);
    let u=f32(v/2u)/5.;
    let taper=0.49+0.513*sin(u*PI);
    let base=FU_DRUM+axis+(0.309+height*u)*radial;
    let x=fuTurn(base-c.center,c);
    let r=fuTurn(radial,c);
    let axis0=r.xy*(4.907-x.z)+x.xy*r.z;
    let n=vec2f(-axis0.y,axis0.x)*inverseSqrt(max(0.0001,dot(axis0,axis0)));
    let shift=vec3f(n*(side*0.013*taper),0.);
    let heat=vec4f(fuPalette(key),lamp);
    return FuPin(fuClip(x+shift,c),vec2f(side,u),heat);
}

@fragment fn fuLens(p:FuPin)->@location(0) vec4f {
    let uv=p.uv;
    let seam=pin(uv.x-0.33,0.31);
    let lens=smoothstep(0.47,0.89,uv.y);
    let base=FU_GOLD*(0.213+0.73*seam);
    let glow=p.heat.w*p.heat.rgb*(1.+seam);
    return vec4f(mix(base,glow,lens),1.);
}

struct FuLine {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) uv:vec2f,
    @location(1) @interpolate(perspective,centroid) light:vec3f,
}

@vertex fn fuCord(@builtin(vertex_index) v:u32)->FuLine {
    let c=fuShow();
    let f=f32(v/2u)/128.;
    let side=select(-1.,1.,v%2u==1u);
    let x=(2.*f-1.)*1.469;
    let y=fuDip(x,c.weight);
    let p=vec3f(x,y,0.021);
    let level=sampleHistory(f,0.);
    let pulse=sampleDetail(f*127.,0);
    let power=level+0.71*pulse.z;
    let color=mix(FU_HOT,fuPalette(f),0.621);
    let lamp=color*(0.371+1.933*power);
    let dy=side*(0.007+0.003*power);
    let point=fuTurn(p+vec3f(0.,dy,0.)-c.center,c);
    return FuLine(fuClip(point,c),vec2f(side,f),lamp);
}

@vertex fn fuVeil(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->FuLine {
    let c=fuShow();
    let side=select(-1.,1.,v%2u==1u);
    let u=f32(v/2u)/48.;
    let key=(f32(i)+0.5)/48.;
    let x=2.*key-1.;
    let wing=sign(x);
    let z=-wing*(0.211+1.071*abs(x));
    let axis=vec3f(0.227,0.804-0.121*sq(z/1.28),z);
    let base=fuArms(axis,c);
    let age=117.*u;
    let prev=detailHistory(key,age);
    let memory=sampleHistory(key,age);
    let power=sampleHistory(key,0.);
    let pulse=sampleDetail(127.*key,0);
    let tone=power+1.171*pulse.z;
    let voice=memory+prev.z;
    let time=c.age*1.13+7.31*x;
    let swing=sin(time-4.71*u);
    let pan=prev.x*2.-1.;
    let flutter=sin(0.31*time+u*11.71);
    let fall=0.17+0.411*abs(x)+0.17*tone;
    let angle=0.173*pan+0.231*c.wrist;
    let wind=vec3f(-0.317+0.197*swing,-fall+0.083*flutter,
                   angle-0.243*x+0.091*swing*voice);
    let g=abs(x);
    let tension=0.097*voice+0.071*swing;
    let a=vec2f(0.363+0.091*g,-0.713-0.17*g-tension);
    let b=vec2f(0.253+0.511*g,0.539+0.641*g+tension);
    let d=vec2f(0.113-0.737*g,0.311+0.417*g+0.073*flutter);
    let k=1.-u;
    let sail=3.*k*k*a+3.*k*u*b+u*u*d;
    let edge=normalize(0.0001+k*k*a+2.*k*u*(b-a)+u*u*(d-b));
    let ripple=0.051*(0.411+0.773*voice)*flutter;
    let arch=vec3f(-0.597+0.411*swing,sail.y+edge.x*ripple,
                   -wing*(sail.x-edge.y*ripple)+angle);
    let lift=smoothstep(16.1,22.19,c.age+0.61*g);
    let reach=smoothstep(0.,0.061,c.wings);
    let width=0.0181*(0.711+0.713*voice)*(1.-u*u)*reach;
    let across=vec3f(0.,edge.x,wing*edge.y);
    let tip=base+u*c.wings*mix(wind,arch,lift)
        +mix(vec3f(0.,0.,wing),across,lift)*side*width;
    let lamp=0.571+1.207*voice+1.31*tone*(1.-u);
    let dye=mix(fuPalette(key),fuPalette(1.-key),smoothstep(0.17,0.93,u)*lift);
    let col=dye*lamp+FU_HOT*prev.y*voice*0.17+FU_HOT*pin(u-0.973,0.093)*voice;
    return FuLine(fuClip(fuTurn(tip-c.center,c),c),vec2f(side,u),col);
}

@fragment fn fuStrand(p:FuLine)->@location(0) vec4f {
    let gleam=pin(p.uv.x,0.439);
    return vec4f(p.light*(0.331+0.897*gleam),1.);
}

// A pair of warm footlights and floating dust under the follow spot.
@fragment fn fuStage(p:Pixel)->@location(0) vec4f {
    let t=s.special.y;
    let q=vec2f(s.view.x/s.view.y,1.)*(p.uv-0.5)*2.;
    let swell=sin(0.271*t+s.special.z*0.247);
    let x=q.x+0.17*swell+0.71*smoothstep(13.,23.,t);
    let y=q.y;
    let folds=x*23.7+y*0.271+0.31*sin(7.91*x);
    let velvet=sq(0.5+0.5*cos(folds));
    let depth=0.31+0.69*smoothstep(-0.09,1.419,abs(q.x));
    let curtain=FU_RED*0.143*depth*velvet*(0.731+0.263*sin(0.491*folds));
    let ray=(q.x-0.27*y+0.107*swell)/(2.+y);
    let lamp=pin(ray,0.143);
    let shafts=0.071*cos(ray*47.)+0.031*cos(ray*91.);
    let cone=(0.311+shafts)*lamp*(1.-smoothstep(-1.23,0.73,y));
    let spot=mix(FU_IRIS,FU_SILVER,0.511)*cone;
    let flecks=dust(vec2f(x*14.,y*14.+t*0.331),t*0.391);
    let u=vec2f(x*8.3,y*6.-0.49*abs(q.x));
    let tier=floor(u.y);
    let bead=vec2f(fract(u.x+0.31*tier),fract(u.y))-0.5;
    let circle=dot(bead,bead);
    let edge=pin(abs(bead.y)-0.19,0.031);
    let glint=pin(circle-0.017,0.023)+0.43*edge;
    let line=smoothstep(0.17,0.913,y)*smoothstep(0.157,1.17,abs(q.x));
    let lights=line*glint*(0.173+0.117*sin(floor(u.x+0.31*tier)*3.1+0.53*t+tier));
    return vec4f(FU_INK+spot+curtain+FU_HOT*(flecks*(lamp+0.311)+lights),1.);
}
