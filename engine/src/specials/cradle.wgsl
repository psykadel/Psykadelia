// Cradle. Two articulated hands pluck a moving string figure.
// The point at the end of each thread follows precisely the transform
// of its matching phalanx. Rest dimensions: script/sculpture/cradle.py.
const CR_DARK=vec3f(0.004,0.003,0.019);
const CR_SNOW=vec3f(0.691,0.921,1.21);
const CR_LEFT=vec3f(0.019,1.173,1.73);
const CR_RIGHT=vec3f(1.41,0.037,0.791);

fn crRoot(f:u32)->vec4f {
    switch f {
        case 0u: {return vec4f(-0.246,0.236,0.083,0.913);}
        case 1u: {return vec4f(-0.276,0.858,0.016,0.163);}
        case 2u: {return vec4f(-0.084,0.887,0.006,0.029);}
        case 3u: {return vec4f(0.105,0.864,0.010,-0.099);}
        default: {return vec4f(0.283,0.789,0.029,-0.237);}
    }
}

fn crLengths(f:u32)->vec4f {
    switch f {
        case 0u: {return vec4f(0.29,0.239,0.217,0.105);}
        case 1u: {return vec4f(0.387,0.219,0.168,0.089);}
        case 2u: {return vec4f(0.431,0.244,0.187,0.093);}
        case 3u: {return vec4f(0.404,0.228,0.176,0.087);}
        default: {return vec4f(0.321,0.161,0.16,0.079);}
    }
}

// Let adjacent notes cross over. The index and ring control the
// higher voice of each pair, with the lowest notes on the little finger.
fn crKey(f:u32)->f32 {
    return array<f32,5>(0.7,0.9,0.3,0.5,0.1)[f];
}

fn crPluck(f:u32,side:f32)->vec4f {
    let key=crKey(f);
    let detail=sampleDetail(key*127.,0);
    let gain=1.+0.983*side*(detail.x*2.-1.);
    let now=sampleHistory(key,0.);
    let hold=sampleHistory(key,27.);
    return vec4f(satur(gain*now*1.71),satur(1.31*hold),detail.z,detail.y);
}

struct CradleJoint {
    origin:vec3f,
    frame:mat3x3f,
    rest:vec4f,
}

fn crBend(f:u32,j:u32,side:f32,note:vec4f)->CradleJoint {
    let t=s.special.y;
    let k=f32(f);
    let root=crRoot(f);
    let bones=crLengths(f);
    let lane=select(select(1u,2u,f<=1u),0u,f>=3u);
    let turn0=s.marks[2u*lane]*13.3;
    let hammer=turn0/(1.+turn0*turn0);
    let strike=dot(s.marks[2u*lane+1u],hammer*(1.+0.77*side*s.side[lane]));
    let beat=s.wheel.x*(TAU/8.);
    let hand=0.29*side+0.137*s.special.z;
    let tension=0.5+0.5*sin(beat+1.37*k+hand);
    let power=satur(0.31*tension+0.33*strike+0.21*note.y+0.27*note.x);
    let fold=k-2.317;
    let fan=root.w-fold*(0.093+0.059*cos(t*0.51+hand)+0.071*note.w);
    let angle=select(fan,root.w+0.131*sin(t*0.713+hand),f==0u);
    let u=vec3f(cos(angle),sin(angle),0.);
    let v=vec3f(-u.y,u.x,0.);
    let z=vec3f(0.,0.,1.);
    let base=0.063+0.499*power+0.093*sin(beat+0.971*k);
    let curls=base+vec3f(0.,0.11,0.217)+vec3f(0.071,0.79,1.121)*power;
    let pose=select(curls,vec3f(0.391,0.493,0.657)+power*vec3f(0.27,0.49,0.63),f==0u);
    let dy=select(0.,bones.x,j>=1u);
    let dz=select(0.,bones.y,j>=2u);
    let x=cos(pose);
    let y=sin(pose);
    let start=root.xyz+v*(dy*x.x+dz*x.y)+z*(dy*y.x+dz*y.y);
    let joint=mat3x3f(u,v*x[j]+z*y[j],z*x[j]-v*y[j]);
    return CradleJoint(start,joint,vec4f(root.xyz,dy+dz));
}

fn crMatrix(side:f32)->mat3x3f {
    let t=s.special.y;
    let unwind=smoothstep(3.47,9.31,t)*(1.-smoothstep(14.31,21.71,t));
    let spread=-1.17+0.319*unwind+0.071*sin(0.671*t+0.91*side);
    let roll=(0.519+0.23*unwind)*cos(0.53*t+0.61*side)+0.17*side*s.stereo.x;
    let pitch=0.209+0.239*sin(0.61*t+side*0.97);
    let x=vec3f(-side*cos(spread),sin(spread),0.);
    let y=vec3f(side*sin(spread),cos(spread),0.);
    let z=vec3f(0.,0.,1.);
    let u=x*cos(roll)+z*sin(roll);
    let w=z*cos(roll)-x*sin(roll);
    return mat3x3f(u,y*cos(pitch)+w*sin(pitch),w*cos(pitch)-y*sin(pitch));
}

fn crWorld(side:f32,p:vec3f)->vec3f {
    let t=s.special.y;
    let carry=0.241*side*sin(t*0.47)+0.09*s.pose.x;
    let sweep=0.079*cos(t*0.73+side)+0.041*s.pose.y;
    let wrist=vec3f(side*(1.363+sweep),-0.317+carry,-0.191);
    return wrist+0.667*(crMatrix(side)*p);
}

fn crProject(p:vec3f)->vec4f {
    let aspect=s.view.x/s.view.y;
    let bank=PI*0.5*(1.-smoothstep(0.591,1.091,aspect));
    let k=sq(sin(bank));
    // In a nearly square portrait the wrists can swing to the same
    // edge. Leave their full diagonal reach before turning end-on.
    let diagonal=4.*k*(1.-k);
    let zoom=min(aspect/(mix(1.714,1.073,k)+0.187*diagonal),
                 1./(mix(1.073,1.714,k)+0.057*diagonal));
    let xy=turn(p.xy,bank)*vec2f(zoom/aspect,zoom);
    return vec4f(xy,0.5-0.24*p.z,1.);
}

struct CradlePanel {
    @builtin(position) pos:vec4f,
    @location(0) normal:vec3f,
    @location(1) local:vec3f,
    @location(2) @interpolate(flat) code:vec4u,
    @location(3) @interpolate(flat) note:vec4f,
    @location(4) @interpolate(flat) side:f32,
}

@vertex fn cradleHand(@location(0) point:vec4i,@location(1) normal:vec4f,
                      @location(2) code:vec4u,@builtin(instance_index) i:u32)->CradlePanel {
    let side=2.*f32(i)-1.;
    let model=vec3f(point.xyz)*(2./32767.);
    var pose=model;
    var n=normal.xyz;
    var note=vec4f(s.spectrum.xyz,s.stereo.y);
    if code.y!=0u {
        let f=code.y-1u;
        let angle=crRoot(f).w;
        note=crPluck(f,side);
        let bend=crBend(f,code.z,side,note);
        let q=model-bend.rest.xyz;
        let local=vec3f(turn(q.xy,-angle)-vec2f(0.,bend.rest.w),q.z);
        pose=bend.origin+bend.frame*local;
        n=bend.frame*vec3f(turn(n.xy,-angle),n.z);
    }
    return CradlePanel(crProject(crWorld(side,pose)),crMatrix(side)*n,model,code,note,side);
}

@fragment fn cradleEnamel(p:CradlePanel)->@location(0) vec4f {
    let t=s.special.y;
    let n=normalize(p.normal);
    let side=p.side;
    let q=p.local;
    let light=select(CR_LEFT,CR_RIGHT,side>0.);
    let shadow=select(CR_RIGHT,CR_LEFT,side>0.);
    let view=reflect(vec3f(0.,0.,-1.),n);
    let key=dot(n,normalize(vec3f(-0.19,0.731,0.37)));
    let back=dot(n,normalize(vec3f(-side*0.871,0.47,0.371)));
    let rim=sq(1.-satur(n.z));
    let strip=pin(view.y-0.47+0.139*cos(view.x*3.7),0.147);
    let glare=pin(view.x+side*0.291,0.057);
    let vitreous=CR_SNOW*(0.91*strip+0.77*glare+0.79*pin(key-1.,0.031));
    let live=p.note.x;
    let mark=p.note.y;
    let top=CR_SNOW*(0.097+0.573*smoothstep(-0.43,0.83,key));
    let fill=light*(0.091+0.53*rim+0.39*back*back)*(0.53+0.69*live);
    let edge=shadow*pin(view.y+0.47,0.29)*0.31;
    let enamel=p.code.x;
    var rgb=top+fill+edge+vitreous;
    if enamel==0u || enamel==2u {
        rgb=CR_DARK+fill*0.097+vitreous*0.117+0.073*edge;
        if enamel==2u {rgb+=light*(0.023+0.531*mark);}
    } else if enamel==1u {
        rgb=vec3f(1.13,0.57,0.13)*(0.093+0.57*back*back+0.671*rim)+vitreous;
    } else if enamel==3u || enamel==5u {
        rgb=light*(0.329+1.917*live+0.691*p.note.z+0.417*back)+vitreous;
        if enamel==5u {rgb*=0.21;}
    }
    // Inlaid brass pinstripes, interrupted at the pivot points. These
    // marks live on the ceramic itself and follow the fingers when they curl.
    if p.code.y==0u {
        let plate=q.xy-vec2f(0.,0.469);
        let r=length(plate);
        let angle=atan2(plate.y,plate.x+0.000001);
        let hand=angle*12./TAU;
        let tone=u32(floor(hand+12.5))%12u;
        let chord=s.notes[tone/4u][tone%4u];
        let gate=1.-smoothstep(0.301,0.481,abs(fract(hand+0.5)-0.5));
        if p.code.z==0u && enamel==6u {
            let path=r-0.259-0.031*cos(angle*4.);
            let stamp=pin(path,0.009)*0.73+pin(r-0.224,0.011)
                +gate*pin(r-0.307,0.031)*chord;
            let trace=vec3f(0.19,0.079,0.029)+vec3f(0.83,0.47,0.117)*strip;
            rgb=mix(rgb,trace,satur(stamp))+light*gate*chord*pin(r-0.303,0.017);
        } else if p.code.z==1u {
            let bevel=fract((-q.y-0.164)/0.19);
            let pulse=0.17+0.67*mark;
            let band=pin(bevel-0.57,0.047);
            rgb=mix(rgb,CR_DARK+0.11*vitreous,
                0.891*smoothstep(0.19,0.23,bevel)*(1.-smoothstep(0.57,0.631,bevel)));
            rgb+=band*(light*pulse+0.37*vitreous);
        } else if p.code.z==2u {
            if enamel==2u || enamel==5u {
                rgb=0.083*rgb+light*(0.061+1.67*chord)*gate*pin(r-0.139,0.021);
            }
        } else if p.code.z==3u {
            // A mechanical iris opens over the prism as a note sustains.
            let pupil=0.021+0.028*mark;
            let iris=smoothstep(pupil-0.007,pupil+0.003,r);
            let glint=0.61+0.31*cos(angle*12.+1.71*t-0.41*side);
            rgb=(iris*glint)*rgb+light*pin(r-pupil,0.013)+0.37*vitreous;
        }
    }
    return vec4f(max(rgb,vec3f(0.)),1.);
}

fn crTip(f:u32,side:f32)->vec3f {
    let bend=crBend(f,2u,side,crPluck(f,side));
    let bone=crLengths(f);
    let seat=vec3f(0.,0.751*bone.z,0.699*bone.w);
    return crWorld(side,bend.origin+bend.frame*seat);
}

struct CradleString {
    @builtin(position) pos:vec4f,
    // Folded threads can cover only one corner of a pixel.
    @location(0) @interpolate(perspective,centroid) xy:vec2f,
    @location(1) @interpolate(perspective,centroid) color:vec3f,
}

fn crLine(a:vec3f,b:vec3f,u:f32,theta:f32,key:f32,live:f32,fan:f32,warp:f32)->vec3f {
    let t=s.special.y;
    let bell=4.*u*(1.-u);
    let flat=mix(a,b,u);
    let w=theta+u*TAU*1.19;
    let ringing=sin(u*TAU*2.71+t*6.7+theta);
    let flex=sin(theta)*0.23+cos(w)*(0.033+live*0.081)+ringing*live*0.039;
    let straight=flat+bell*vec3f(0.,flex,0.079*sin(w));
    let angle=theta+u*TAU*(0.69+0.67*warp)+t*0.47;
    let helix=vec3f((u-0.5)*1.47,0.457*cos(angle),0.531*sin(angle));
    let radius=0.459+0.117*sin(3.*angle+t*0.417)+0.11*live;
    let lobe=radius*vec2f(cos(angle),sin(angle));
    let knot=vec3f(lobe,0.437*sin(3.*angle+t*0.17));
    let voice=(key-0.5)*(1.137-0.411*warp);
    let position=mix(helix,knot,warp)+vec3f(0.,0.041+0.091*cos(t*0.413)+voice,0.177);
    let envelope=smoothstep(0.,0.281,min(u,1.-u));
    let bow=mix(straight,position,fan*envelope);
    let over=max(0.,abs(bow.y)-0.799);
    let lift=over*inverseSqrt(1.+sq(4.17*over));
    return vec3f(bow.x,bow.y+envelope*sign(bow.y)*(lift-over),bow.z);
}

@vertex fn cradleThread(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->CradleString {
    let u=f32(v/2u)/52.;
    let edge=2.*f32(v%2u)-1.;
    let digit=i/13u;
    let j=i%13u;
    let stripe=f32(j)/12.-0.5;
    let cross0=select(0u,select(4u,1u,j>6u),abs(stripe)>0.341);
    let a=crTip(digit,-1.);
    let b=crTip((digit+cross0)%5u,1.);
    let t=s.special.y;
    let fan=smoothstep(2.41,8.21,t)*(1.-smoothstep(18.47,23.31,t));
    let weave=smoothstep(6.71,12.63,t)*(1.-smoothstep(15.47,20.71,t));
    let key=crKey(digit)-0.171*stripe;
    let detail=sampleDetail(key*127.,0);
    let live=sampleHistory(key,0.);
    let theta=TAU*(0.9-key)+t*0.137;
    let gain=1.+(2.*u-1.)*0.961*(2.*detail.x-1.);
    let excitation=live*gain;
    let p=crLine(a,b,u,theta,key,excitation,fan,weave);
    let tip=crLine(a,b,u+0.003,theta,key,excitation,fan,weave);
    let d=tip.xy-p.xy;
    let normal=vec2f(-d.y,d.x)/max(0.00001,length(d));
    // Counter-propagating waves carry the two attacks separately.
    // Use pan at the time of the strike even after the image moves.
    let delay=37.+13.*key;
    let r0=delay*u;
    let r1=delay*(1.-u);
    let left=detailHistory(key,r0);
    let right=detailHistory(key,r1);
    let l=sampleHistory(key,r0)*(1.-left.x);
    let r=sampleHistory(key,r1)*right.x;
    let echo=l+r;
    let flares=left.z*(1.-left.x)+right.z*right.x;
    let energy=satur(1.73*excitation+0.57*detail.z);
    let weight=select(0.671,1.69,j==6u);
    let width=(0.00149+0.0014*energy+0.0031*echo+0.0071*flares)*weight;
    let band=mix(CR_LEFT,CR_RIGHT,smoothstep(0.,1.,u));
    let hue=0.57+0.43*cos(vec3f(0.,2.,4.)+theta+TAU*0.71*u);
    let dye=mix(band,hue*1.37,0.391+0.39*fan);
    let reflected=l*CR_LEFT+r*CR_RIGHT;
    let color=(dye*(0.117+0.71*energy+0.81*echo)+1.19*reflected)*weight
        +CR_SNOW*(0.21*detail.z+1.79*flares);
    let world=p+vec3f(edge*width*normal,0.);
    return CradleString(crProject(world),vec2f(u,edge),color);
}

// Where a wide view exposes the ends of the wrists, let the
// two bundles carry the fading notes back into the surrounding space.
@vertex fn cradleCord(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->CradleString {
    let edge=2.*f32(v%2u)-1.;
    let u=f32(v/2u)/32.;
    let side=select(-1.,1.,i>=7u);
    let key=(f32(i%7u)+0.5)/7.;
    let angle=TAU*key;
    let t=s.special.y;
    let root=vec3f(0.141*cos(angle),-0.873,0.077*sin(angle));
    let wrist=crWorld(side,root);
    let elbow=crWorld(side,root-vec3f(0.,0.957,0.));
    let high=0.839*sin(angle+0.293*t+0.179*side);
    let outlet=vec3f(side*5.7,high,-0.763);
    let r=4.*u*(1.-u);
    let phase=angle+TAU*0.91*u+t*0.63;
    let f=vec3f(0.,0.271*cos(phase),0.179*sin(phase));
    let p=mix(mix(wrist,elbow,u),mix(elbow,outlet,u),u)+r*f;
    let d=(2.*mix(elbow-wrist,outlet-elbow,u)+4.*(1.-2.*u)*f).xy
        -vec2f(0.,1.55*r*sin(phase));
    let normal=vec2f(-d.y,d.x)/max(0.0001,length(d));
    let stereo=detailHistory(key,68.*u);
    let gain=1.+0.871*side*(stereo.x*2.-1.);
    let spark=satur((sampleHistory(key,68.*u)+stereo.z)*gain);
    let dye=select(CR_LEFT,CR_RIGHT,side>0.);
    let width=0.0031+0.0041*spark;
    let color=(dye*(0.131+0.73*spark)+CR_SNOW*stereo.z)*(1.-u);
    return CradleString(crProject(p+vec3f(width*edge*normal,0.)),vec2f(u,edge),color);
}

@fragment fn cradleWire(p:CradleString)->@location(0) vec4f {
    return vec4f(p.color*(1.19-0.47*min(abs(p.xy.y),1.)),1.);
}

@fragment fn cradleNight(p:Pixel)->@location(0) vec4f {
    let q=p.uv*2.-1.;
    let t=s.special.y;
    let size=s.view.xy/min(s.view.x,s.view.y);
    let sky=q*size;
    let drift=vec2f(0.031*t,0.041*sin(t*0.51));
    let atmosphere=weaveCloud(sky*1.79+drift);
    let shade=mix(CR_LEFT,CR_RIGHT,smoothstep(-1.13,1.13,sky.x));
    // Minor pulls the clouds into deep blue. Major brings the two
    // colors of the hands into the sky.
    let cool=vec3f(0.019,0.053,0.271)+shade*0.011;
    let haze=mix(cool,vec3f(0.002,0.009,0.193),satur(-s.chord.x))
        +shade*(0.081*satur(s.chord.x));
    let stars=dust(19.*sky+drift,0.67*t);
    let night=CR_DARK+haze*atmosphere*atmosphere;
    return vec4f(night+mix(CR_SNOW,shade,0.27)*stars,1.);
}
