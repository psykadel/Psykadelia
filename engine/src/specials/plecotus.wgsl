// Plecotus. The call leaves the mouth, strikes a wall of the grotto
// and returns over the water. A different note lights each stone.
const PC_SILT=vec3f(0.0019,0.0017,0.013);
const PC_BARK=vec3f(0.067,0.011,0.097);
const PC_LAKE=vec3f(0.003,0.163,0.119);
const PC_ICE=vec3f(0.031,1.431,0.831);
const PC_LIME=vec3f(1.219,1.493,0.239);
const PC_BLUE=vec3f(0.031,0.271,1.531);
const PC_PEARL=vec3f(1.191,1.431,1.369);
const PC_HONEY=vec3f(1.631,0.631,0.071);
const PC_RUST=vec3f(1.381,0.119,0.069);

struct PcFlight {
    center:vec2f,
    aspect:f32,
    size:f32,
    yaw:f32,
    tilt:f32,
    bank:f32,
    fold:f32,
    phase:f32,
    strike:f32,
    glance:f32,
}

fn pcForce(band:u32,side:f32,lag:f32)->f32 {
    let a=9.31*(s.marks[band*2u]-lag);
    return dot(s.marks[band*2u+1u]*(1.+side*s.side[band]),1./(1.+a*a));
}

fn pcDay()->PcFlight {
    let t=s.special.y;
    let wind=s.special.z*0.347;
    let follow=smoothstep(4.73,12.113,t);
    let face=smoothstep(7.931,13.671,t)*(1.-smoothstep(17.173,22.237,t));
    let turnBack=smoothstep(16.793,23.119,t);
    let distant=smoothstep(21.13,25.953,t);
    let yaw=PI*(follow+turnBack)+0.159*sin(0.971*t+wind)+0.079*s.stereo.x;
    let tilt=-0.317-1.017*face-0.391*distant+0.119*sin(0.719*t);
    let bank=0.157*cos(1.211*t+wind)+0.179*sin(1.929*t)+0.081*s.stereo.x;
    let aspect=s.view.x/s.view.y;
    let wide=min(aspect,1.617);
    let hit=pcForce(0u,0.,0.067);
    let phase=TAU*fract(s.wheel.y/2.)+t*1.913+0.097*wind;
    let pulse=0.69*cos(phase)+0.13*sin(2.*phase)+0.137*hit;
    let x=wide*0.089*sin(t*0.813+wind)+0.039*s.stereo.x;
    let y=0.097*sin(0.91*t+0.91)+0.039-0.073*face-0.069*pulse;
    let diagonal=abs(sin(yaw));
    let size=min(wide*0.589,0.981-0.411*diagonal)
        +wide*(0.391*face*face-0.463*distant+0.107*(1.-smoothstep(0.,3.93,t)));
    let glance=0.181*s.stereo.x+0.131*sin(t*1.173);
    return PcFlight(vec2f(x,y),aspect,size,yaw,tilt,bank,pulse,phase,hit,glance);
}

fn pcPose(p:vec3f,c:PcFlight)->vec3f {
    let a=turn(p.xy,c.yaw);
    let b=turn(vec2f(a.y,p.z),c.tilt);
    return vec3f(turn(vec2f(a.x,b.x),c.bank),b.y);
}

fn pcLens(q:vec3f,c:PcFlight)->vec3f {
    let d=1.-0.247*q.z;
    return vec3f(q.xy*c.size/d+c.center,d);
}

fn pcLook(p:vec3f,c:PcFlight)->vec3f {
    let a=turn(p.xy,c.glance);
    return vec3f(a.x,turn(vec2f(a.y,p.z),0.079*sin(c.phase)+0.097*c.strike));
}

fn pcMouth(c:PcFlight)->vec2f {
    let root=vec3f(0.,0.157,0.057);
    let q=root+pcLook(vec3f(0.,0.19,-0.024),c);
    return pcLens(pcPose(q,c),c).xy;
}

// The leading edge and the lagging hand wing have separate hinges.
// The outer fingers sweep back on the upstroke and release on extension.
fn pcArm(v:vec3f,flex:f32,roll:f32,fold:f32)->vec3f {
    let a=turn(v.xy,flex);
    let b=turn(vec2f(a.x,v.z),roll+fold);
    return vec3f(b.x,a.y,b.y);
}

struct PcBat {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) normal:vec3f,
    @location(1) @interpolate(perspective,centroid) p:vec3f,
    @location(2) music:vec4f,
    @location(3) @interpolate(flat) marks:vec4u,
    @location(4) @interpolate(flat) air:vec3f,
}

@vertex fn pcFly(@location(0) point:vec4i,@location(1) normal:vec4f,
        @location(2) code:vec4u)->PcBat {
    let c=pcDay();
    let home=vec3f(point.xyz)*(2./32767.);
    let side=2.*f32(code.z)-1.;
    var p=home;
    var n=normal.xyz;
    var twitch=0.;
    if code.y==1u || code.y==2u || code.y==5u {
        if code.y==5u {
            let hinge=vec2f(0.261,0.023);
            let open=-0.291*c.strike-0.17*pcForce(1u,0.,0.013);
            p=vec3f(p.x,hinge+turn(p.yz-hinge,open));
            n=vec3f(n.x,turn(n.yz,open));
        }
        if code.y==2u {
            let ear=vec3f(side*0.057,0.217,0.116);
            twitch=pcForce(2u,side*0.61,0.031);
            let lift=side*(0.179+0.107*cos(c.phase)-0.331*twitch);
            let q=p-ear;
            let a=turn(q.xz,lift);
            let b=turn(n.xz,lift);
            p=ear+vec3f(a.x,q.y,a.y);
            n=vec3f(b.x,n.y,b.y);
        }
        let head=vec3f(0.,0.157,0.057);
        p=head+pcLook(p-head,c);
        n=pcLook(n,c);
    } else if code.y>=3u {
        let x=abs(home.x);
        let u=smoothstep(0.089,0.391,x);
        let v=smoothstep(0.439,0.793,x);
        let pan=0.117*s.stereo.x;
        let pace=c.phase-0.591*v+0.29*home.y;
        let base=c.fold+side*pan;
        let roll=side*base*u;
        let lag=0.401*(cos(pace)-cos(c.phase))-0.411*max(0.,-sin(pace));
        let flex=-0.491*side*v*max(0.,-sin(pace));
        let wrist=vec3f(side*0.591,0.309,0.061);
        let shoulder=vec3f(side*0.077,0.119,0.021);
        let root=shoulder+pcArm(wrist-shoulder,0.,roll,0.);
        p=root+pcArm(p-wrist,flex,roll,side*v*lag);
        n=pcArm(n,flex,roll,side*v*lag);
    }
    // Sample the ray passing through this part of the wing *after* the
    // bank. The two ears can cross without swapping the pitch map.
    let ray=pcLens(pcPose(p,c),c);
    let k=satur(0.5+0.5*ray.x/c.aspect);
    let note=sampleHistory(k,0.);
    let detail=sampleDetail(k*127.,0);
    let past=sampleHistory(k,9.+73.*abs(home.x));
    if code.y>=3u {
        let x=abs(home.x);
        let lift=0.047*note+0.021*past+0.013*detail.z;
        p.z+=smoothstep(0.089,0.391,x)*lift*(1.+0.69*sin(5.31*x-c.phase));
    }
    let scene=pcLens(pcPose(p,c),c);
    let d=scene.z;
    let clip=vec4f(scene.xy*d/vec2f(c.aspect,1.),0.803*d-0.421,d);
    let music=vec4f(note,past,detail.z,note*detail.y);
    return PcBat(clip,pcPose(n,c),home,music,code,vec3f(c.strike,twitch,0.137*s.special.z));
}

fn pcStroke(x:f32,w:f32,aa:f32)->f32 {
    let u=w*w+aa*aa;
    return w*sqrt(u)/(x*x+u);
}

@fragment fn pcFur(b:PcBat)->@location(0) vec4f {
    let p=b.p;
    let n=b.normal*inverseSqrt(max(0.0001,dot(b.normal,b.normal)));
    let fresnel=pow(1.-satur(abs(n.z)),2.);
    let f=dot(n,vec3f(-0.291,0.737,0.61));
    let light=satur(f*0.539+0.463);
    let spec=pin(1.-dot(n,vec3f(-0.179,0.329,0.927)),0.027);
    let band=b.music;
    let t=s.special.y;
    let shadow=satur(0.33+0.671*light);
    let comb=length(p.xy-vec2f(0.,0.289));
    let near=pcForce(1u,0.,comb*0.349);
    let far=pcForce(0u,0.,0.291+0.391*(1.39-comb));
    let glow=band.x*0.93+0.621*band.y+0.41*band.z+0.217*band.w;
    let swash=sin(27.31*comb+5.71*p.y-4.3*t);
    let depth=abs(p.x)-0.093-0.173*p.z;
    let whorl=sin(171.*p.z-313.*depth*depth-13.1*depth);
    let pleat=pcStroke(whorl,0.19,0.53*fwidth(whorl));
    let hue=mix(PC_RUST,PC_HONEY,0.5+0.47*cos(0.37*t+b.air.z));
    let enamel=mix(PC_BARK,PC_BLUE*0.231,light);
    let edge=PC_ICE*(0.63+glow+0.417*far);
    let warp=vec2f(abs(p.x),p.y);
    let vein=sin(warp.y*63.1+7.13*sin(3.13*warp.x+warp.y));
    let aa=0.51*fwidth(swash);
    let aa2=0.57*fwidth(vein);
    var color=enamel*shadow+edge*fresnel+PC_PEARL*spec*0.47;
    if b.marks.y==3u {
        let ripple=pcStroke(swash,0.173,aa);
        let folds=pcStroke(vein,0.193,aa2);
        let sea=mix(PC_LAKE,PC_BLUE*0.411,0.5+0.471*cos(4.7*comb-t*0.49));
        let echo=ripple*(near*0.71+0.159*far+0.039+0.371*glow);
        let field=sea*(shadow+0.79*glow+0.421*far)+hue*(0.171*near+0.117*glow);
        color=field+edge*(0.077*folds+echo+0.471*fresnel)+PC_PEARL*spec*0.459;
    } else if b.marks.y==4u {
        color=hue*(0.41+light+0.671*glow+0.917*near)+PC_PEARL*(fresnel*0.31+spec);
    } else if b.marks.y==1u && b.marks.x==1u {
        color=PC_PEARL*(0.39+0.91*light);
    } else if b.marks.y==1u && b.marks.x==4u {
        color=PC_RUST*(0.17+0.813*b.air.x);
    } else if b.marks.x==3u {
        color=PC_ICE*(0.971+0.617*b.air.x);
    } else if b.marks.x==0u {
        color=PC_SILT+spec*PC_PEARL;
    } else if b.marks.y==2u || b.marks.x==7u {
        let base=mix(hue,PC_RUST,0.47);
        let thin=smoothstep(0.11,0.37,p.z);
        let ear=0.069+0.619*b.air.y+0.371*glow;
        let rim=select(fresnel*0.47,0.531,b.marks.x==1u);
        let flush=mix(PC_BARK,base,0.173+0.791*thin);
        color=flush*(shadow*ear+rim)+PC_PEARL*spec;
        color+=thin*pleat*(PC_RUST+0.417*edge)*(0.39+0.69*b.air.y);
    } else {
        let grain=noise3(p*vec3f(171.,39.,127.));
        color+=hue*(0.531*light+0.231*near+0.331*glow)*(0.239+grain);
    }
    return vec4f(color,1.);
}

struct PcCave {
    @builtin(position) pos:vec4f,
    @location(0) xy:vec2f,
    @location(1) tone:vec4f,
    @location(2) mouth:vec2f,
    @location(3) returnLight:vec3f,
}

@vertex fn pcScan(@builtin(vertex_index) v:u32)->PcCave {
    let k=f32(v/2u)/127.;
    let c=pcDay();
    let ndc=vec2f(k,f32(v&1u))*2.-1.;
    let xy=ndc*vec2f(c.aspect,1.);
    let note=sampleHistory(k,0.);
    let atom=sampleDetail(127.*k,0);
    let pan=note*(2.*atom.x-1.);
    let tone=vec4f(note,pan,atom.z,note*atom.y);
    let old=sampleHistory(k,19.+73.*k);
    let far=sampleHistory(k,121.+97.*k);
    let memory=vec3f(old,far,detailHistory(k,49.).z);
    return PcCave(vec4f(ndc,1.,1.),xy,tone,pcMouth(c),memory);
}

// Carve a long taper out of each band of wet stone.
fn pcColumn(p:vec2f,scale:f32,pan:f32)->vec3f {
    let id=floor(p.x*scale);
    let u=fract(p.x*scale);
    let x=abs(2.*u-1.);
    let a=seedAt(vec2f(id,scale+1.12));
    let b=seedAt(vec2f(id+103.71,scale));
    let top=mix(0.19,0.61,a)+0.119*sin(id*0.731+pan);
    let dx=(0.18+0.17*b)*(x*x+0.371*x);
    let d=top-abs(p.y)+dx+0.137*pan;
    let aa=0.017;
    let fill=1.-smoothstep(-aa,aa,d);
    let fluting=pin(u-0.331,0.131)+0.39*pin(u-0.213,0.039);
    let rim=pin(d,0.013);
    return vec3f(fill,fill*fluting*(0.5+0.5*a),rim);
}

@fragment fn pcGlow(c:PcCave)->@location(0) vec4f {
    let p=c.xy;
    let tone=c.tone;
    let memory=c.returnLight;
    let g=s.special.z*0.39;
    let t=s.special.y;
    let h=p.y+0.551;
    let water=1.-smoothstep(-0.009,0.009,h);
    let wave=noise2(vec2f(7.13*p.x-0.31*t,h*113.71+2.731*t))-0.5;
    let wobble=h*0.23*water*wave;
    let q=vec2f(p.x+wobble,abs(h)-0.551+0.33*wobble);
    let far=0.5+0.47*cos(0.71*q.x+0.31*t+g);
    let n=weaveCloud(vec2f(1.731*q.x+g,2.317*q.y-0.271*t));
    let a=pcColumn(q+vec2f(1.171+g,0.013),8.73,far);
    let b=pcColumn(q+vec2f(2.91-g,0.091),17.73,0.137+far);
    let rock=0.471*a+0.591*b;
    let ray=q-c.mouth;
    let r=length(ray);
    let right=ray.x/max(0.007,r);
    let d=r*(0.411+0.173*rock.x);
    let age=s.marks[0]-0.381*r;
    let crest=57.*age;
    let wake1=79.*(age-0.039);
    let wake2=81.*(age-0.073);
    let crests=1./(1.+crest*crest)+0.391/(1.+wake1*wake1)+0.213/(1.+wake2*wake2);
    let pulse=dot(s.marks[1]*(1.+0.53*right*s.side[0]),crests);
    let beam=pcForce(1u,0.57*right,0.17*r);
    let ring=pcForce(2u,0.77*right,0.053+d);
    let edge=pcForce(0u,0.37*right,max(0.013,0.71-0.291*r));
    let power=dot(tone,vec4f(0.973,0.137,0.71,0.591));
    let echo=dot(memory,vec3f(1.,0.31,0.37));
    let twist=0.31*sin(3.17*q.x+0.371*t+g)+0.11*right;
    let color=mix(PC_ICE,PC_BLUE,0.5+twist);
    let surf=vec3f(0.079,0.01,0.137)*n;
    let pool=surf+color*(0.039+0.13*pin(r,0.319))*(0.69+0.39*echo);
    let cave=PC_SILT+PC_LAKE*0.29*n;
    let occlusion=satur(1.47*rock.x+0.137*rock.y);
    let wall=mix(pool,cave,occlusion);
    let path=0.37*rock.y+0.617*rock.z;
    let sheen=(0.031+0.17*power+0.297*echo+0.37*ring)*path;
    let streak=PC_LIME*rock.z*(0.069+0.791*beam+0.377*power+0.23*edge);
    let rim=color*(0.513*pulse+0.063*edge)*(1.137-0.47*rock.x);
    let mist=PC_BLUE*0.179*beam*(0.17+0.63*n);
    let ripple=PC_LIME*(0.11+0.471*beam)*pin(h,0.011+0.003*power);
    let wake=pin(h+0.231*right*right-0.029*wave,0.039);
    let sand=PC_ICE*water*wake*(0.039+0.271*power);
    let sky=wall+color*sheen+streak+rim+mist+PC_BLUE*pin(r,0.47)*0.093*power;
    let shade=sky*mix(1.,0.591+0.49*wave,water)+sand+ripple;
    return vec4f(shade,1.);
}
