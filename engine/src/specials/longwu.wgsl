// Longwu. Follow a lantern along a line of eleven staffs. Curl
// the line into a helix and bring the dragon round to face the house.
const LW_MASK=vec3f(1.041,0.,0.);
const LW_LAMP=vec3f(1.821,0.,0.);
const LW_RUN=2.42;
const LW_NIGHT=vec3f(0.0031,0.0013,0.019);
const LW_LIME=vec3f(0.611,1.741,0.071);
const LW_SILK=vec3f(0.011,0.571,0.213);
const LW_CORAL=vec3f(2.213,0.097,0.171);
const LW_PINK=vec3f(1.711,0.019,0.491);
const LW_TOOTH=vec3f(1.39,1.731,1.811);
const LW_GAS=vec3f(0.019,1.331,1.771);

fn lwMusic(k:f32)->vec4f {
    let live=sampleHistory(k,0.);
    let a=sampleDetail(127.*k,0);
    let last=sampleHistory(k,17.+83.*k);
    let echo=sampleHistory(k,101.+109.*k);
    return vec4f(live+0.461*a.z,last,echo,(2.*a.x-1.)*live);
}

fn lwStrike(i:u32,delay:f32)->f32 {
    // A drum can light the paint in one hop. Allow the performers
    // four frames to lift the actual prop, including in close-up.
    let d=s.marks[i]-(0.067+delay);
    let lift=smoothstep(vec4f(-0.071),vec4f(0.),d);
    return dot(s.marks[i+1u],lift/(1.+141.83*d*d));
}

struct LwShow {
    time:f32,
    aspect:f32,
    open:f32,
    spiral:f32,
    close:f32,
    phase:f32,
    angle:f32,
    bend:f32,
    radius:f32,
    center:vec2f,
    hit:vec3f,
}

fn lwScore()->LwShow {
    let t=s.special.y;
    let aspect=s.view.x/s.view.y;
    let open=smoothstep(0.817,6.753,t);
    let spiral=smoothstep(6.37,13.341,t);
    let orbit=smoothstep(12.73,22.31,t);
    let close=smoothstep(18.91,24.17,t);
    let phase=TAU*fract(s.wheel.y*0.25)+s.special.z*0.471;
    let side=(1.-smoothstep(0.639,1.417,aspect))*(1.-smoothstep(0.,0.51,spiral));
    let angle=0.317+(0.371+0.58*open)*side+2.817*spiral+4.717*orbit+0.117*sin(t*0.91)+0.117*s.stereo.x;
    let bend=0.831+7.31*spiral;
    let radius=6.513/bend;
    // Start nearly straight. The centre of the arc comes to rest on
    // the axis of the tower as the last hoop turns under the first.
    let mid=angle-0.5*bend;
    let center=radius*(1.-spiral)*vec2f(sin(mid),-cos(mid));
    let hit=vec3f(lwStrike(0u,0.011),lwStrike(2u,0.),lwStrike(4u,0.));
    return LwShow(t,aspect,open,spiral,close,phase,angle,bend,radius,center,hit);
}

// The head leads a swing which travels backwards along the poles.
// Each hoop rises again as the delayed bass accent reaches its carrier.
fn lwStaff(u:f32,c:LwShow)->vec3f {
    let a=c.angle-c.bend*u;
    let r=c.radius+(0.5-u)*c.spiral*(0.447+0.21*s.stereo.y);
    let q=r*vec2f(sin(a),-cos(a))-c.center;
    let wave=cos(c.phase-13.71*u);
    let height=0.119+(0.5-u)*(0.17+1.331*c.spiral);
    let swing=(0.331-0.197*c.spiral)*wave;
    let nod=0.143*lwStrike(0u,u*0.783);
    return vec3f(q.x,height+swing+nod,q.y);
}

fn lwPearl(head:vec3f,c:LwShow)->vec3f {
    let lead=c.angle+0.33*sin(c.time*1.39)+0.17*s.stereo.x;
    let aim=mix(0.29*sin(c.phase+0.839),-0.413,c.close);
    let reach=1.03+0.083*c.hit.y;
    return head+vec3f(cos(lead)*reach,aim+0.137*s.melody.x,sin(lead)*reach);
}

fn lwGaze(p:vec3f,head:vec3f,orb:vec3f,c:LwShow)->vec4f {
    let side=1.-smoothstep(0.639,1.417,c.aspect);
    let window=4.751-2.423*c.spiral-1.917*side*(1.-smoothstep(0.,0.51,c.spiral));
    let zoomOut=min(0.447-0.013*c.spiral,c.aspect/window);
    let shift=side*(1.-smoothstep(0.,0.51,c.spiral))*0.451*(orb.x-1.39);
    let wide=vec3f(0.411-0.37*c.spiral+shift,-0.307+0.137*c.spiral,0.);
    let opening=vec3f(0.5*(head.x+orb.x)-0.107,0.237+0.391*(head.y-0.217),head.z);
    let ending=vec3f(head.x,head.y-0.037,head.z);
    let tight=min(1.13,c.aspect*0.839);
    let last=min(1.133,c.aspect*0.959);
    // Move the frame in projected coordinates. Interpolating the aim
    // and zoom independently sends the lantern out of frame mid-zoom.
    let a=tight*(1.-c.open)*(1.-c.close);
    let b=zoomOut*c.open*(1.-c.close);
    let e=last*c.close;
    let delta=(p-opening)*a+(p-wide)*b+(p-ending)*e;
    let q=turn(delta.yz,0.093+0.119*c.spiral*(1.-c.close)+0.139*side*c.open*(1.-c.close));
    let d=1.-(0.113-0.039*c.open*(1.-c.close))*q.y/(a+b+e);
    let image=vec2f(delta.x/c.aspect,q.x);
    return vec4f(image,d*0.831-0.371,d);
}

struct LwPlayer {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) n:vec3f,
    @location(1) @interpolate(perspective,centroid) silk:vec3f,
    // Narrow teeth and folds can cover just one sample. Read the
    // note there, too, to avoid extrapolating beyond the silk.
    @location(2) @interpolate(perspective,centroid) note:vec4f,
    @location(3) @interpolate(flat) code:vec4u,
    @location(4) @interpolate(flat) lamps:vec3f,
}

fn lwAim(p:vec3f,heading:f32,pitch:f32)->vec3f {
    let v=turn(p.xy,pitch);
    let a=turn(vec2f(v.x,p.z),heading);
    return vec3f(a.x,v.y,a.y);
}

fn lwActor(home:vec3f,code:vec4u,c:LwShow)->vec3f {
    let i=f32(code.z);
    let z=select(1.041-LW_RUN*i/11.,1.821,code.z==11u);
    var p=home-vec3f(z,-1.681,0.);
    let side=2.*f32(code.w)-1.;
    let step=c.phase*2.-i*0.391;
    let kick=side*sin(step);
    let shift=0.017*cos(step*2.)-0.039*c.hit.x;
    if code.y==12u {
        let foot=1.-smoothstep(0.031,0.353,p.y);
        p.x+=0.107*foot*kick+0.051*sin(PI*foot);
        p.y+=0.079*foot*max(0.,side*cos(step))+shift*(1.-foot);
    } else {
        // Pin both hands to the pole. Let each shoulder move with
        // the knees, tapering the offset to zero at the wrist.
        let free=smoothstep(0.013,0.127,-p.x);
        p.y+=shift*free;
        p.x+=0.021*sin(step)*free;
    }
    return p;
}

@vertex fn lwPlayer(@location(0) point:vec4i,@location(1) normal:vec4f,
                    @location(2) code:vec4u)->LwPlayer {
    let home=vec3f(point.xyz)*(2./32767.);
    let c=lwScore();
    let head=lwStaff(0.,c);
    let orb=lwPearl(head,c);
    let part=code.y;
    let hoop=part==5u || part==6u || part>=10u;
    let u=select(satur((LW_MASK.x-home.x)/LW_RUN),f32(code.z)/11.,hoop);
    let a=c.angle-c.bend*u;
    let staff=lwStaff(u,c);
    let pearl=part==8u || part==9u || (part>=10u && code.z==11u);
    let note=lwMusic(select(0.083+0.891*u,0.391,pearl));
    var n=normal.xyz;
    var p=home-LW_MASK;
    var k=vec3f(u,home.yz);
    if part<=3u {
        let targetAngle=atan2(orb.z-head.z,orb.x-head.x);
        let pitch=0.39*(orb.y-head.y)+0.131*cos(c.phase+0.43)+0.091*c.hit.x;
        if part==1u || part==3u {
            let jaw=-0.079-0.417*c.hit.x-0.131*note.x+0.071*c.hit.y;
            let joint=vec2f(0.043,-0.093);
            if part==3u {
                let swing=sin(3.91*c.time+7.*p.y+0.37*f32(code.z));
                p.x+=smoothstep(0.117,0.417,-p.y)*(0.117*swing-0.097*c.hit.z);
            }
            p=vec3f(joint+turn(p.xy-joint,jaw),p.z);
            n=vec3f(turn(n.xy,jaw),n.z);
        } else if part==2u {
            let root=vec2f(0.39,0.063);
            let curl=smoothstep(0.13,0.51,abs(p.z))*(0.317*c.hit.z+0.217*cos(c.phase)+0.29*s.stereo.y);
            p=vec3f(root+turn(p.xy-root,curl),p.z);
            n=vec3f(turn(n.xy,curl),n.z);
        }
        k=p;
        p=head+1.197*lwAim(p,targetAngle,pitch);
        n=lwAim(n,targetAngle,pitch);
    } else if part==4u || part==5u {
        let rad=1.13+0.19*s.stereo.y+0.137*note.x+0.079*note.y;
        let section=vec3f(0.,home.yz*rad);
        p=staff+lwAim(section,a,0.);
        n=lwAim(n,a,0.);
    } else if part==7u {
        let wave=0.271*cos(c.phase+1.717+home.y)+0.197*c.hit.z;
        p=staff+lwAim((home+vec3f(1.379,0.,0.))*1.319,a,wave);
        n=lwAim(n,a,wave);
    } else if part==8u {
        k=(home-LW_LAMP)/0.117;
        let spin=0.71*c.time+TAU*fract(s.wheel.y*0.0625);
        let r=1.17+0.37*note.x+0.157*c.hit.x;
        p=orb+r*lwAim(home-LW_LAMP,spin,0.451);
        n=lwAim(n,spin,0.451);
    } else {
        let top=select(staff,orb,pearl);
        let low=vec3f(top.x,-1.731,top.z);
        let bearing=select(a,c.angle,pearl);
        if part>=10u {
            p=low+lwAim(lwActor(home,code,c),bearing,0.);
            n=lwAim(n,bearing,0.);
        } else {
            let x=select(1.041-LW_RUN*u,LW_LAMP.x,pearl);
            let grip=low+vec3f(0.,0.411,0.);
            p=mix(top,grip,satur(-home.y/1.27))+vec3f(home.x-x,0.,home.z);
            k.x=-home.y;
        }
    }
    let lit=vec3f(n.x,turn(n.yz,0.093+0.119*c.spiral*(1.-c.close)));
    return LwPlayer(lwGaze(p,head,orb,c),lit,k,note,code,c.hit);
}

fn lwWire(d:f32,w:f32)->f32 {
    let width=0.57*fwidth(d);
    let den=w*w+width*width;
    return w*sqrt(den)/(d*d+den);
}

@fragment fn lwPaint(v:LwPlayer)->@location(0) vec4f {
    let mat=v.code.x;
    let part=v.code.y;
    let music=v.note;
    let live=music.x+0.531*music.y+0.371*music.z;
    let n=v.n*inverseSqrt(max(0.0001,dot(v.n,v.n)));
    let side=satur(0.47+0.47*n.x+0.29*music.w);
    let light=0.337+0.591*satur(dot(n,vec3f(-0.631,0.739,0.241)));
    let edge=sq(1.-satur(n.z));
    let gloss=pin(1.-dot(n,vec3f(-0.533,0.329,0.779)),0.019);
    let neon=mix(LW_LIME,LW_GAS,side);
    let hot=mix(LW_PINK,LW_CORAL,side);
    let p=v.silk;
    if part>=10u {
        let footlight=sq(satur(0.43+0.47*n.z-0.611*n.y+0.31*n.x));
        let rim=LW_GAS*(0.123*edge+0.19*light)+vec3f(0.391,0.119,0.91)*footlight;
        let weave=0.43+0.311*live+0.171*v.lamps.y;
        let strip=hot*(0.177+0.513*live);
        let suit=select(LW_NIGHT,strip,mat!=0u);
        return vec4f(suit+rim*weave,1.);
    }
    if part==6u || part==9u {
        let stripe=lwWire(p.x-1.101,0.043);
        return vec4f(LW_NIGHT+neon*(0.057+0.45*stripe)*(0.661+live),1.);
    }
    var hue=LW_NIGHT;
    if mat==1u {hue=LW_LIME;}
    if mat==2u {hue=LW_SILK;}
    if mat==3u {hue=LW_GAS;}
    if mat==4u {hue=LW_CORAL;}
    if mat==6u {hue=LW_TOOTH;}
    if mat==7u {hue=LW_PINK;}
    if part==4u && mat==2u {
        // Staggered rows of luminous scallops sewn across the hoops.
        let a=atan2(p.z,p.y+1.e-7);
        let swerve=0.291*music.w+0.073*sin(0.73*s.special.y);
        let row=4.31*p.x+swerve;
        let y=cos(10.*a+TAU*row);
        let rows=TAU*23.*p.x+2.31*y;
        let line=lwWire(sin(0.5*rows),0.171);
        let belly=smoothstep(0.23,0.81,-cos(a));
        let flame=mix(neon,hot,0.53+0.47*sin(6.*TAU*p.x+2.71*music.y));
        let pattern=mix(LW_SILK*0.39,flame,0.37+0.291*sin(rows));
        let scales=mix(pattern,LW_LIME,0.43*belly)+neon*line*(0.37+0.631*live);
        hue=scales*(0.39+0.831*live);
    }
    if part==8u {
        let key=lwWire(abs(p.y)-0.571,0.049);
        let flare=sin(23.7*p.y+1.71*cos(6.*atan2(p.z,p.x+1.e-7)));
        let tracery=lwWire(flare,0.137)*(1.-smoothstep(0.65,0.997,abs(p.y)));
        let silk=mix(vec3f(1.511,0.391,0.011),LW_CORAL,0.21+0.73*edge);
        let lamp=silk*(0.73+music.x+0.311*flare)+LW_TOOTH*(key+0.491*tracery);
        hue=select(lamp,vec3f(0.471,0.141,0.019),mat==1u);
    }
    // Brushwork rides with the mask, even when the jaw swings open.
    if part<=1u && mat!=0u && mat!=6u {
        let wave=0.043*sin(23.7*p.x+4.93*p.y);
        let line=p.y-wave-0.059+0.071*sin(p.x*7.97);
        let red=lwWire(line,0.013);
        let gilt=lwWire(abs(line)-0.031,0.0043);
        let leaf=cos(31.71*(p.z+0.073*sin(19.71*p.y)));
        let stripe=lwWire(leaf,0.171);
        let dark=0.393+0.31*n.z*n.z+0.17*leaf;
        let gold=vec3f(1.831,0.93,0.167);
        if mat==2u {
            hue=mix(hue*dark,LW_CORAL,red)+gold*(gilt+0.21*stripe);
        } else {
            let edgework=lwWire(sin(49.73*p.x+1.43*cos(37.9*p.y)),0.291);
            hue=hue*(dark+0.31*edgework)+gold*stripe*0.311;
        }
    }
    let lift=0.127+0.291*live+0.097*v.lamps.z;
    let flare=select(0.,0.437,mat==0u && part==0u);
    let wire=select(0.091,0.511,part==5u || part==2u);
    let lacquer=hue*(light+lift)+neon*edge*(wire+0.13*live);
    let lamp=LW_TOOTH*gloss*(flare+0.317*live);
    return vec4f(lacquer+lamp,1.);
}

struct LwCourt {
    @builtin(position) pos:vec4f,
    @location(0) p:vec2f,
    @location(1) tone:vec4f,
    @location(2) @interpolate(flat) ground:f32,
}

@vertex fn lwCourt(@builtin(vertex_index) v:u32)->LwCourt {
    let t=f32(v/2u)/127.;
    let xy=vec2f(f32(v&1u),t)*2.-1.;
    let c=lwScore();
    let head=lwStaff(0.,c);
    let orb=lwPearl(head,c);
    let deck=lwGaze(vec3f(0.,-1.731,0.),head,orb,c);
    return LwCourt(vec4f(xy,1.,1.),xy*vec2f(c.aspect,1.),lwMusic(1.-t),deck.y/deck.w);
}

@fragment fn lwVelvet(v:LwCourt)->@location(0) vec4f {
    let t=s.special.y;
    let p=v.p;
    let tone=v.tone;
    let light=tone.x+0.71*tone.y+0.371*tone.z;
    let cyan=mix(LW_PINK,LW_GAS,0.5+0.471*sin(p.y*4.31+0.37*t+0.317*tone.w));
    let q=p+vec2f(0.019,-0.043)*t;
    let mist=noise2(2.71*q)+0.371*noise2(9.11*q);
    let moon=pin(length(p)-0.517,0.431);
    let ripple=0.043*sin(7.13*p.y+0.717*t);
    let ray=sin((p.x+ripple)*(17.31+1.73*p.y));
    let night=LW_NIGHT+cyan*moon*sq(mist)*(0.051+0.047*light);
    let house=night+cyan*pin(ray,0.491)*(0.0031+0.019*tone.y);
    let gap=p.y-v.ground;
    let drape=lwWire(gap-0.081,0.021);
    let lamp=lwWire(sin(11.39*p.x),0.311);
    let deck=mix(LW_GAS,LW_PINK,0.5+0.49*cos(7.91*p.x+t));
    let shine=deck*(0.43+light)*lamp*(0.261*pin(gap,0.101)+0.241*drape);
    let floor=LW_NIGHT*0.717+shine*(0.37+noise2(q*vec2f(7.91,91.31)));
    return vec4f(mix(floor,house,smoothstep(0.,0.157,gap))+shine,1.);
}
