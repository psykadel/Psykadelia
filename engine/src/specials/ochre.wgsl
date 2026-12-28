// Ochre. Light grazes an ochre panel, the incisions come to life,
// then peel away from the back of the mammoth and light up the sky.
const OC_OXIDE=vec3f(0.723,0.081,0.013);
const OC_COAL=vec3f(0.019,0.006,0.003);
const OC_NIGHT=vec3f(0.003,0.007,0.027);
const OC_BONE=vec3f(1.41,0.971,0.571);
const OC_FLAME=vec3f(1.937,0.511,0.117);
const OC_ICE=vec3f(0.461,1.831,1.671);
const OC_BLUE=vec3f(0.131,0.411,1.393);

struct OcWalk {
    center:vec2f, scale:vec2f, stride:f32, breathe:f32, drift:f32, night:f32,
}

fn ocWalk()->OcWalk {
    let t=s.special.y;
    let aspect=s.view.x/s.view.y;
    let enter=smoothstep(0.931,7.071,t);
    let night=smoothstep(12.37,21.71,t);
    let lift=smoothstep(13.17,23.,t);
    let size=mix(max(0.631,0.671/aspect),max(0.937,1.437/aspect),enter);
    let scale=vec2f(aspect,1.)*size*(1.+0.297*lift);
    let pan=vec2f(-2.471,0.137)*(1.-enter);
    let center=pan+vec2f(0.071*sin(0.413*t),0.277*lift);
    let pace=0.391*(t-2.71)+0.031*sin(0.5*PI*s.wheel.x);
    let step=pace*smoothstep(2.71,5.71,t);
    let stride=fract(1.+step);
    let bob=0.019*cos(2.*TAU*stride)+0.011*s.rhythm.z;
    let drift=0.493*step;
    return OcWalk(center,scale,stride,bob,drift,night);
}

fn ocProject(q:vec2f,w:OcWalk)->vec4f {
    return vec4f((q-w.center)/w.scale,0.,1.);
}

struct OcStone {
    @builtin(position) pos:vec4f,
    @location(0) rock:vec2f,
    @location(1) q:vec2f,
    @location(2) uv:vec2f,
    @location(3) night:f32,
}

@vertex fn ocStone(@builtin(vertex_index) i:u32)->OcStone {
    let w=ocWalk();
    let uv=vec2f(f32((i<<1u)&2u),f32(i&2u))*2.-1.;
    let q=w.center+w.scale*uv;
    let rock=q+vec2f(w.drift,s.special.z);
    return OcStone(vec4f(uv,0.,1.),rock,q,uv,w.night);
}

@fragment fn ocCave(p:OcStone)->@location(0) vec4f {
    let t=s.special.y;
    let q=p.rock;
    let grain=noise2(q*173.);
    let bank=weaveCloud(q*vec2f(1.91,3.31));
    let seam=q*vec2f(3.41,2.73)+bank*1.13;
    let bump=noise2(seam*2.7)+0.317*noise2(seam*8.31)+0.097*grain;
    let groove=abs(noise2(seam)+0.071*bump-0.517);
    let veining=pin(groove,0.011)+0.39*pin(groove,0.093);
    let surface=0.617*bank+0.197*bump-0.043*veining;
    let rate=max(fwidth(q.x),0.00051);
    let slope=vec2f(dpdx(surface),dpdy(surface))/rate;
    let torch=vec2f(0.69*sin(0.513*t)+0.19*s.stereo.x,-0.41+0.17*sin(0.731*t));
    let toLight=torch-p.uv;
    let n=normalize(vec3f(-slope.x,slope.y,8.71));
    let diffuse=satur(dot(n,normalize(vec3f(toLight,0.761))));
    let flicker=0.493+0.171*s.rhythm.y+0.09*s.rhythm.z+0.021*sin(9.83*t);
    let distance=dot(toLight,toLight);
    let illum=0.291+flicker*(0.231+0.91*diffuse)/(0.631+distance);
    let pigment=mix(vec3f(0.357,0.131,0.053),vec3f(1.237,0.837,0.493),bank);
    let fossil=pigment*illum*(0.37+0.673*surface+0.213*grain);
    let star=dust(p.q*19.,t*0.191)+0.673*dust(p.q*41.,t*0.331);
    let ice=p.q*vec2f(3.71,15.)+vec2f(t*0.31,0.);
    let wind=noise2(ice+0.971*bank)+0.41*noise2(ice*2.793);
    let mountain=vec2f(p.q.x+0.011*t,s.special.z);
    let ridge=abs(2.*weaveCloud(mountain*1.831)-0.823);
    let clefts=abs(noise2(mountain*13.71)-0.5);
    let run=p.q.y+0.619;
    let height=run-0.417*ridge-0.119*clefts-0.013*wind;
    let ridgeMix=smoothstep(-0.009,0.011,height);
    let haze=pin(run-0.181,0.771);
    let dusk=vec3f(0.273,0.117,0.219);
    let curtain=OC_BLUE*0.273*haze+OC_ICE*0.107*bank;
    let sky=OC_NIGHT+curtain+OC_ICE*0.913*star+dusk*pin(height,0.227);
    let snow=pin(run,0.191);
    let summit=pin(height+0.093,0.291);
    let tint=mix(OC_BLUE*0.131,OC_BONE*0.197,smoothstep(0.13,0.89,wind));
    let peaks=tint*summit*(0.293+0.83*ridge);
    let ranges=mix(peaks,sky,ridgeMix);
    let floor=OC_NIGHT+0.359*OC_ICE*snow*(0.273+0.631*wind)+0.037*fossil;
    let land=mix(floor,ranges,smoothstep(0.,0.037,run+0.011*wind));
    let fade=smoothstep(0.071,0.93,p.night+0.251*(bank-0.5));
    let vignette=1.-0.273*dot(p.uv,p.uv);
    let shade=pin(p.q.y+0.713,0.043)*pin(p.q.x+0.319,0.711);
    return vec4f(mix(fossil,land,fade)*vignette*(1.-0.81*shade*fade),1.);
}

struct OcPrint {
    @builtin(position) pos:vec4f,
    @location(0) uv:vec2f,
    @location(1) paint:vec4f,
}

@vertex fn ocHand(@builtin(vertex_index) i:u32,@builtin(instance_index) id:u32)->OcPrint {
    let w=ocWalk();
    let uv=vec2f(f32(i%2u),f32(i/2u))*2.-1.;
    let side=select(-1.,1.,id%2u==0u);
    let number=f32(id/2u);
    let rnd=random(id+319u);
    var origin=vec2f(-2.471-0.339*side,0.049-0.107*side);
    var size=0.489-0.097*rnd;
    var rot=0.39*side;
    if id>=2u {
        origin=vec2f(-2.971+1.13*(number-1.)+0.171*rnd,side*(0.951+0.197*rnd));
        size=0.311+0.093*rnd;
        rot=3.117*(rnd-0.5);
    }
    let f=select((f32(id)+0.5)/14.,select(0.117,0.883,id==1u),id<2u);
    let attack=sampleDetail(127.*f,0);
    let pulse=sampleHistory(f,0.)+attack.z;
    let col=mix(OC_OXIDE,OC_COAL,0.37*rnd)+OC_FLAME*0.617*pulse;
    let at=origin+turn(uv*size,rot)-vec2f(w.drift,0.);
    let point=uv*vec2f(side,1.);
    return OcPrint(ocProject(at,w),point,vec4f(col,(1.-w.night)*(0.791+0.117*pulse)));
}

fn ocTip(p:vec2f,a:vec2f,b:vec2f,r:f32)->f32 {
    let ab=b-a;
    let u=satur(dot(p-a,ab)/dot(ab,ab));
    return length(p-mix(a,b,u))-r*(1.-0.291*u);
}

@fragment fn ocPrint(p:OcPrint)->@location(0) vec4f {
    let uv=p.uv;
    let rag=noise2(uv*117.);
    let q=uv+0.027*(noise2(uv*13.)-0.5)+0.023*(rag-0.5);
    let ball=length((q+vec2f(0.029,0.097))*vec2f(1.,0.83))-0.311;
    let thenar=ocTip(q,vec2f(0.051,-0.203),vec2f(0.233,-0.047),0.191);
    let wrist=abs(q.x+0.041+0.043*q.y)-0.207+q.y*0.031;
    var d=min(min(ball,thenar),max(wrist,q.y+0.251));
    d=min(d,ocTip(q,vec2f(-0.249,0.013),vec2f(-0.463,0.397),0.081));
    d=min(d,ocTip(q,vec2f(-0.159,0.079),vec2f(-0.253,0.629),0.089));
    d=min(d,ocTip(q,vec2f(-0.031,0.097),vec2f(0.003,0.723),0.099));
    d=min(d,ocTip(q,vec2f(0.113,0.079),vec2f(0.267,0.597),0.093));
    d=min(d,ocTip(q,vec2f(0.201,-0.117),vec2f(0.521,0.107),0.117));
    let dusting=pin(d,0.217+0.097*rag);
    let edge=smoothstep(-0.017,0.039,d)*(1.-smoothstep(0.69,0.973,length(q)));
    let wall=0.43*rag+0.57*noise2(q*41.);
    let flakes=smoothstep(0.093,0.411,wall);
    let alpha=satur(p.paint.a*edge*dusting*flakes);
    return vec4f(alpha*p.paint.rgb*(0.513+0.713*wall),alpha);
}

// Impressed dots from two trails of palm stamps. Older notes
// travel further into the rock as the stratum passes.
@vertex fn ocEmber(@builtin(vertex_index) i:u32,@builtin(instance_index) id:u32)->OcPrint {
    let w=ocWalk();
    let uv=vec2f(f32(i%2u),f32(i/2u))*2.-1.;
    let f=(f32(id%32u)+0.5)/32.;
    let lane=f32(id/32u);
    let rnd=random(id+113u);
    let age=61.*lane;
    let detail=detailHistory(f,age);
    let power=sampleHistory(f,age)+detail.z;
    let x=-3.263+f*1.63+lane*1.698;
    let y=0.337+0.481*sin(3.31*x)+0.031*lane;
    let point=vec2f(x,0.103*rnd+y)-vec2f(w.drift,0.);
    let col=0.31*OC_OXIDE+OC_FLAME*power*0.89;
    let radius=0.019+0.013*rnd+0.013*power;
    let alpha=(1.-w.night)*(0.43+0.217*power);
    return OcPrint(ocProject(point+radius*uv,w),uv,vec4f(col,alpha));
}

@fragment fn ocPaint(p:OcPrint)->@location(0) vec4f {
    let nib=noise2(p.uv*7.);
    let mask=1.-smoothstep(0.471,0.893,length(p.uv)+0.23*(nib-0.5));
    let alpha=satur(mask*p.paint.a);
    return vec4f(alpha*p.paint.rgb,alpha);
}

struct OcStroke {
    @builtin(position) pos:vec4f,
    @location(0) st:vec2f,
    @location(1) ink:vec4f,
    @location(2) paper:vec2f,
    @location(3) @interpolate(flat) tag:u32,
}

// The back and belly share one contour with the engraved lines.
fn ocProfile(x:f32,w:OcWalk)->vec3f {
    let rise=pow(satur(4.*x*(1.-x)),0.391);
    let y=0.061+0.071*x+w.breathe;
    let ridge=0.337+0.117*x+0.131*pin(x-0.711,0.179);
    return vec3f(-1.113+1.563*x,y+rise*ridge,y-rise*0.397);
}

fn ocElephant(q:vec2f,w:OcWalk)->vec2f {
    let nape=vec2f(0.253,0.319);
    let lift=0.059*sin(2.*TAU*w.stride)+0.053*s.lead.z+0.137*w.night;
    return nape+turn(q-nape,lift)+vec2f(0.,w.breathe);
}

fn ocArc(a:vec2f,b:vec2f,c:vec2f,d:vec2f,u:f32,offset:f32)->vec2f {
    let k=1.-u;
    let q=mix(k*k*a+2.*k*u*b+u*u*c,k*k*b+2.*k*u*c+u*u*d,u);
    let slope=k*k*(b-a)+2.*k*u*(c-b)+u*u*(d-c);
    return q+offset*normalize(vec2f(-slope.y,slope.x));
}

// Hind foot, then forefoot on the same side, half a cycle apart
// on opposite sides. The planted portion travels with the wall.
fn ocPillar(id:u32,u:f32,side:f32,w:OcWalk)->vec2f {
    let fore=id%2u==0u;
    let near=id>2u;
    let phase=fract(w.stride+select(0.5,0.,near)-select(0.,0.183,fore)+1.);
    let front=select(-0.817,0.073,fore);
    let root=vec2f(front+select(0.053,0.,near),0.013+w.breathe);
    let walk=smoothstep(0.631,1.,phase);
    let lift=4.*walk*(1.-walk);
    let stride=0.493*(0.3155-phase+walk);
    let ground=select(-0.683,-0.717,near);
    let foot=vec2f(root.x+stride,ground+0.107*lift);
    let elbow=select(0.123,-0.091,fore)*(0.711+0.47*lift);
    let x=mix(root.x,foot.x,u)+elbow*4.*u*(1.-u);
    let y=mix(root.y,foot.y,u);
    let width=0.163-0.087*smoothstep(0.093,0.63,u)+0.021*smoothstep(0.841,0.979,u);
    let toe=0.027*smoothstep(0.863,1.,u);
    let heel=0.073*smoothstep(0.889,1.,u);
    let round=1.-0.113*sq(heel/0.073);
    let lean=0.031*lift*side*u*u;
    return vec2f(x+round*width*side+toe,y+lean);
}

@vertex fn ocPanel(@builtin(vertex_index) v:u32,@builtin(instance_index) id:u32)->OcStroke {
    let w=ocWalk();
    let side=select(-1.,1.,v%2u==1u);
    let u=f32(v/2u)/64.;
    let h=sqrt(max(0.,4.*u*(1.-u)));
    let pulse=sampleDetail(127.*u,0).z;
    let level=sampleHistory(u,0.);
    let warm=OC_OXIDE*(0.19+0.171*level);
    let dark=mix(OC_COAL,OC_NIGHT,w.night);
    let coat=mix(warm+dark,dark+OC_BLUE*0.021,w.night);
    let chalk=mix(OC_BONE,OC_ICE,w.night);
    let swing=sin(TAU*w.stride);
    var alpha=1.;
    var q=vec2f(0.);
    var color=dark;
    if id==0u {
        let width=0.017+0.031*pin(u-0.901,0.079);
        q=ocArc(vec2f(-1.013,0.173+w.breathe),vec2f(-1.223,0.171),
            vec2f(-1.09+0.091*swing,-0.23),vec2f(-1.23+0.071*swing,-0.431),u,side*width);
    } else if id<=4u {
        q=ocPillar(id,u,side,w);
        color=mix(dark,coat,select(0.173,0.937,id>2u));
    } else if id==5u {
        let l=ocProfile(u,w);
        q=vec2f(l.x,mix(l.z,l.y,0.5+0.5*side));
        color=coat;
    } else {
        if id==6u || id==13u || id==14u {
            // The two arcs of ivory turn inward at different depths.
            let far=id==6u;
            let inlay=id==14u;
            let end=select(vec2f(1.031,0.211),vec2f(0.901,0.051),far);
            let radius=0.059*(1.-u)*select(1.,0.81,far);
            let bow=select(-0.257,-0.381,far);
            let bend=select(1.653,1.479,far);
            let nib=select(side,0.119*side-0.513,inlay);
            q=ocArc(vec2f(0.547,0.131),vec2f(0.721,bow-0.211),
                    vec2f(bend,bow),end,u,nib*radius);
            let value=(0.439+0.471*level+0.97*pulse)*smoothstep(0.,0.053,u);
            color=select(chalk*value,dark,inlay)*select(1.,0.71,far);
        } else if id==7u {
            let x=0.171+0.551*u;
            q=vec2f(x,0.339+0.333*h*side-0.041*u);
            color=coat;
        } else if id==8u {
            let roll=cos(TAU*w.stride+0.711);
            let tip=vec2f(0.943+0.119*roll,-0.531+0.073*swing+0.193*w.night);
            let taper=1.-0.131*smoothstep(0.827,0.977,u);
            q=ocArc(vec2f(0.58,0.433),vec2f(0.777,0.231),
                    vec2f(0.621+0.119*roll,-0.701),tip,u,taper*side*(0.141-0.119*u));
            color=coat;
        } else if id==9u || id==16u {
            let line=id==16u;
            let x=0.197+0.241*u;
            let y=0.321+0.131*u+0.027*swing*(1.-u);
            let dye=select(side,-0.811+side*0.061,line);
            q=vec2f(x+0.041*dye*h,y+0.187*dye*h);
            color=select(dark,0.213*chalk,line);
        } else if id==10u {
            q=ocArc(vec2f(0.391,0.511),vec2f(0.487,0.513),
                 vec2f(0.643,0.391),vec2f(0.679,0.331),u,0.011*side*h);
        } else if id==11u || id==12u {
            let eye=select(vec2f(0.031,0.012),vec2f(0.009,0.011),id==12u);
            q=vec2f(0.564,0.317)+vec2f(2.*u-1.,h*side)*eye;
            color=select(chalk*(0.583+0.311*s.lead.z),dark,id==12u);
        } else {
            q=ocArc(vec2f(0.227,0.433),vec2f(0.391,0.771),
                    vec2f(0.593,0.691),vec2f(0.673,0.479),u,0.051*side*h);
            color=dark;
        }
        q=ocElephant(q,w);
    }
    return OcStroke(ocProject(q,w),vec2f(u,side),vec4f(color,alpha),q,id);
}

@fragment fn ocStroke(p:OcStroke)->@location(0) vec4f {
    let st=p.st;
    let edge=abs(st.y);
    let cracks=noise2(p.paper*49.);
    let chip=noise2(p.paper*129.);
    let smear=noise2(vec2f(97.,4.1)*p.paper+0.71*cracks);
    let grain=0.571*chip+0.429*cracks;
    let outline=smoothstep(0.683,0.961,edge+0.113*grain);
    let coverage=satur((1.-edge)/max(0.001,fwidth(st.y))+0.31+grain-0.49);
    var alpha=coverage*p.ink.a*(0.911+0.089*grain);
    let rough=0.591+0.351*smear+0.251*grain;
    let night=smoothstep(12.,21.,s.special.y);
    let lit=OC_BLUE*night*0.049;
    let ridge=0.071*OC_FLAME*grain*grain*(1.-night);
    let skin=0.811+0.179*cos(109.31*st.x+2.3*cracks);
    var base=p.ink.rgb*rough*skin*(1.-0.617*outline)+(lit+ridge)*outline;
    let mark=mix(OC_BONE,OC_ICE,night);
    if p.tag>=1u && p.tag<=4u {
        let foot=st.x+0.041*edge*edge;
        let rim=pin(foot-0.947,0.009);
        let nails=smoothstep(0.931,0.973,foot);
        let toes=smoothstep(0.171,0.837,cos(13.7*st.y));
        base+=mark*(0.097*rim+0.117*nails*toes)*(0.311+grain);
        alpha*=1.-smoothstep(0.989,1.013,foot);
    } else if p.tag==8u {
        let fold=sin(127.31*st.x+1.31*st.y*st.y+grain);
        base+=mark*0.131*smoothstep(0.691,1.,fold)*edge;
    } else if p.tag==7u || p.tag==9u || p.tag==15u {
        let plume=0.5+0.5*cos(97.1*st.x+0.83*st.y+4.91*grain);
        base+=mark*(0.013+0.197*plume*grain)*outline;
    }
    return vec4f(base*alpha,alpha);
}

struct OcMark {
    @builtin(position) pos:vec4f,
    @location(0) nib:vec3f,
    @location(1) pigment:vec4f,
}

fn ocMark(q:vec2f,side:f32,u:f32,width:f32,c:vec3f,alpha:f32,w:OcWalk)->OcMark {
    let dx=side*(width+0.0071);
    return OcMark(ocProject(q+vec2f(dx,0.),w),vec3f(u,dx,width),vec4f(c,satur(alpha)));
}

// Every frequency has its own lock of hair. New attacks catch at
// the ridge. Let the heat run down the fibres toward the tips.
@vertex fn ocFleece(@builtin(vertex_index) v:u32,@builtin(instance_index) id:u32)->OcMark {
    let w=ocWalk();
    let u=f32(v/2u)/28.;
    let side=select(-1.,1.,v%2u==0u);
    let f=(f32(id%128u)+0.5)/128.;
    let rnd=random(173u+id);
    let line=id>=128u;
    let age=u*93.;
    let now=sampleHistory(f,0.);
    let detail=detailHistory(f,age);
    let voice=sampleHistory(f,age)+detail.z;
    let pulse=sampleDetail(127.*f,0).z;
    let force=voice+(1.-u)*(0.673*now+0.931*pulse);
    let pan=(2.*detail.x-1.)*voice;
    let profile=ocProfile(f*0.927,w);
    let ends=4.*f*(1.-f);
    let tuft=0.029+0.091*rnd;
    let wag=sin(11.*f+TAU*w.stride-3.13*u);
    // Out-of-phase sound lifts the warm incision off its dark cut.
    let split=0.049*s.stereo.y+0.071*detail.y*voice;
    let offset=select(-0.391,1.,line)*split;
    let wind=0.047*wag+0.027*pan+offset;
    let x=profile.x+u*(wind+0.119*(f-0.811))+0.013*rnd;
    let size=(0.631+0.209*rnd+select(0.271,0.,line));
    let y=mix(profile.y+0.013*rnd,profile.z-ends*tuft,u*size);
    let radius=select(0.011,0.0043,line)*sqrt(max(0.,u*(1.-u)))*(2.213+0.37*rnd+0.377*force);
    let ink=mix(OC_COAL,OC_NIGHT,w.night);
    let warmth=mix(OC_FLAME,OC_BONE,f);
    let pigment=mix(warmth,mix(OC_ICE,OC_BLUE,f),w.night);
    let cover=0.673+0.157*rnd;
    let color=select(ink+OC_OXIDE*force*0.21,pigment*(0.103+0.93*force),line);
    return ocMark(vec2f(x,y),side,u,radius,color,cover,w);
}

// The upper ends of the cuts lift out of the limestone at dusk.
@vertex fn ocSky(@builtin(vertex_index) v:u32,@builtin(instance_index) id:u32)->OcMark {
    let w=ocWalk();
    let f=(f32(id)+0.5)/128.;
    let u=f32(v/2u)/40.;
    let side=select(-1.,1.,v%2u==0u);
    let age=113.*u;
    let detail=detailHistory(f,age);
    let level=sampleHistory(f,age)+1.173*detail.z;
    let live=sampleHistory(f,0.);
    let heat=level+0.379*live;
    let t=s.special.y;
    let a=0.493*t+4.17*f-1.131*u;
    let swell=0.193*sin(a)+0.171*cos(2.07*a);
    let wave=sin(11.31*f+0.41*t+u*2.);
    let out=smoothstep(11.7,20.3,t+1.71*f);
    let profile=ocProfile(f*0.927,w);
    let x=profile.x+out*u*(3.391*(f-0.511)+0.531*wave+0.137*detail.x+0.311*detail.y+0.177*sin(u*7.3+a));
    let y=profile.y+out*u*(1.137+swell+0.247*wave+0.171*live);
    let hue=mix(OC_ICE,OC_BLUE,smoothstep(0.171,0.941,f));
    let violet=vec3f(1.117,0.073,1.39);
    let color=mix(hue,violet,smoothstep(0.317,1.,u+0.237*f))*(0.359+1.107*heat);
    let edge=smoothstep(0.,0.103,f)*(1.-smoothstep(0.847,1.,f));
    let opacity=edge*(1.-u*u)*out*(0.573+0.613*heat);
    let width=0.0147*(1.-u*u+u)*(0.811+0.417*heat);
    return ocMark(vec2f(x,y),side,u,width,color,opacity,w);
}

@fragment fn ocIncise(p:OcMark)->@location(0) vec4f {
    let u=p.nib.x;
    let dx=p.nib.y;
    let radius=p.nib.z;
    let px=max(0.0001,0.711*fwidth(dx));
    let cover=1.-smoothstep(-px,px,abs(dx)-radius);
    let grain=noise2(vec2f(17.*u,331.*dx));
    let amount=cover*satur(radius/px)*p.pigment.a;
    let dye=p.pigment.rgb*(0.713+0.393*grain);
    return vec4f(dye*amount,amount);
}
