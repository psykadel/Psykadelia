// Syzygy. Two voices cut from paper and a brass sky held between them.
// Each horizontal strip carries one key of the live spectrum and two
// echoes. The mouths move independently on either side of the stage.
struct SyzygyLine {
    @builtin(position) pos:vec4f,
    @location(0) q:vec2f,
    @location(1) left:vec4f,
    @location(2) right:vec4f,
    @location(3) song:vec4f,
    @location(4) turn:vec4f,
    @location(5) pole:vec2f,
}

fn syzygyRound(d:f32,w:f32)->f32 {
    return exp(-sq(d/w));
}

fn syzygyMouth(side:f32)->f32 {
    let placement=1.+0.71*s.diction.w*side;
    let hum=sampleHistory(0.36,0.)+sampleHistory(0.41,0.)+sampleHistory(0.51,0.);
    let breath=(s.lead.z*(0.19+0.47*s.lead.w)+0.34*s.diction.y)*placement;
    return satur(0.071+0.31*hum*(0.73+0.27*side*s.stereo.x)+breath);
}

// Rotate the jaw below the lip seam. Decouple both mouths from the
// ear ornament, which can keep ringing after the air column closes.
fn syzygyProfile(y:f32,side:f32,gap:f32)->f32 {
    let jaw=clamp(-0.109-y,0.,gap);
    let h=y+jaw;
    let arch=syzygyRound(h-0.27,0.102);
    let brow=syzygyRound(h-0.396,0.063);
    let nose=smoothstep(-0.003,0.053,h)*pow(1.-smoothstep(0.071,0.294,h),1.15);
    let mouth=0.034*syzygyRound(h+0.082,0.029)+0.033*syzygyRound(h+0.139,0.032)
        -0.022*syzygyRound(h+0.109,0.013);
    let chin=0.025*syzygyRound(h+0.287,0.061)-0.018*syzygyRound(h+0.206,0.036);
    let neck=0.31*smoothstep(0.321,0.529,-h)+0.039*syzygyRound(h+0.606,0.127);
    let robe=0.27*smoothstep(0.65,1.19,-h)+0.16*syzygyRound(h+1.54,0.47);
    let opening=0.034*sq(sin(PI*jaw/max(0.001,gap)))*smoothstep(0.006,0.053,gap);
    let shoulder=0.37*smoothstep(1.5,2.28,-y)+0.19*smoothstep(0.95,1.31,y);
    return 0.278+shoulder+0.1*smoothstep(0.175,0.65,h)+0.31*smoothstep(0.57,1.,h)
        +0.049*arch-0.017*brow-0.104*nose+0.012*syzygyRound(h-0.005,0.029)
        -mouth-chin+neck-robe+opening+0.17*jaw+side*0.013*(arch-brow);
}

fn syzygySide(y:f32,side:f32,level:vec3f,space:vec3f,turning:f32)->vec4f {
    let gain=1.+0.77*side*(space.x*2.-1.);
    let now=satur(level.x*gain*1.41+space.z*0.43);
    let answer=satur(level.y*gain*1.3);
    let t=s.special.y;
    let cadence=sin(0.71*t+0.033*s.special.z+side*0.5);
    let gap=(0.097-0.023*turning)*syzygyMouth(side);
    let ending=smoothstep(19.9,25.7,t);
    let part=(1.-smoothstep(0.,4.71,t))+ending;
    let drift=0.034*cadence+0.027*side*s.stereo.x-0.023*s.poise.y;
    let pulse=(0.011*s.rhythm.z+0.028*s.rhythm.x)*syzygyRound(y+0.617,0.211);
    let width=drift+0.19*part+pulse+0.47*turning;
    let relief=0.011*(0.64*now+0.36*answer+0.17*space.y);
    return vec4f(width+relief,gap,now,answer);
}

@vertex fn syzygyRow(@builtin(vertex_index) index:u32)->SyzygyLine {
    let xy=vec2f(f32(index%2u)*2.-1.,f32(index/2u)/512.-1.);
    let aspect=s.view.x/s.view.y;
    let t=s.special.y;
    let phase=s.special.z*0.317;
    let lift=0.029*cos(0.42*t+phase)+0.018*s.gesture.y;
    let turning=smoothstep(3.67,8.34,t)*(1.-smoothstep(14.71,20.39,t));
    let zoom=min(1.,aspect/1.377)*(0.931+0.033*cos(0.43*t+phase)-0.15*turning);
    let aim=vec2f(0.023*sin(t*0.38)+0.039*s.stereo.x,lift);
    let q=xy*vec2f(aspect,1.)/zoom-aim;
    let y=q.y;
    // As the robes extend into the poles of a tall window, double
    // back through both the scale and the last few seconds of singing.
    let key=1.-abs(fract((0.491+y*0.51)*0.5)*2.-1.);
    let crest=smoothstep(1.06,1.87,abs(y));
    let delay=min(206.,max(0.,abs(y)-1.)*87.);
    let sound=vec3f(sampleHistory(key,delay),sampleHistory(key,delay+24.),sampleHistory(key,delay+59.));
    let detail=detailHistory(key,delay).xyz;
    let along=abs(y)-0.48*turning;
    let echo=sampleHistory(select(0.19,0.81,y>0.),min(219.,57.*max(0.,along)));
    let scroll=0.31*cos(abs(y)*4.1-t*0.59)+0.051*cos(abs(y)*8.2+t*0.21);
    let fold=crest*(scroll-0.16-0.13*echo-0.21*sound.x);
    let left=syzygySide(y,-1.,sound,detail,turning);
    let right=syzygySide(y,1.,sound,detail,turning);
    let a=vec4f(max(0.109,syzygyProfile(y,-1.,left.y)+fold+left.x),left.yzw);
    let b=vec4f(max(0.109,syzygyProfile(y,1.,right.y)+fold+right.x),right.yzw);
    let ornament=vec4f(turning,phase,syzygyTurn(t,phase),right.x);
    return SyzygyLine(vec4f(xy,0.,1.),q,a,b,vec4f(sound,left.x),ornament,vec2f(echo,crest));
}

fn syzygyTurn(t:f32,phase:f32)->f32 {
    return t*0.41+phase+TAU*s.wheel.x/24.;
}

// Wreaths are cut from alternating paper and gold leaf. Each curve
// falls behind the preceding one in time as well as in colour.
fn syzygyWreath(q:vec2f,angle:f32,note:vec4f,bank:f32,px:f32,side:f32,
                  silk:vec3f,gold:vec3f)->vec3f {
    let r=length(q);
    let a=atan2(q.y,q.x);
    // Each drum sends one front out from the central disk. Past
    // strikes stay in order even when the tempo changes.
    let wave=(r-0.17-1.62*s.marks[0])*9.7;
    let placement=vec4f(1.)+s.side[0]*(0.66*side);
    let toll=min(1.,dot(s.marks[1]*placement,vec4f(1.)/(1.+wave*wave)));
    let split=(r-0.094-1.83*s.marks[2])*14.;
    let snap=min(1.,dot(s.marks[3],vec4f(1.)/(1.+split*split)));
    let lobe=cos(13.*a+angle-4.7*r);
    let field=r+0.018*lobe+0.021*note.w-0.023*toll+0.016*snap;
    let scroll=abs(fract(field*9.+bank)-0.5);
    let flutes=0.5+0.5*cos(41.*a+4.*angle+5.7*r);
    let ring=0.52+0.48*cos(56.55*field+TAU*bank);
    let fan=0.051+0.39*ring+0.17*lobe+0.12*flutes;
    var rgb=silk*(0.57+note.z+0.93*toll)*max(fan,0.04);
    rgb+=gold*stroke(scroll-0.33,0.011,px*12.)*(0.091+0.39*ring+0.27*note.w);
    rgb+=gold*stroke(flutes-0.7,0.063,0.16)*pin(r-0.32,0.081)*0.31;
    rgb+=mix(silk,gold,0.31)*toll*(0.073+0.14*ring)+gold*sq(snap)*pin(scroll-0.19,0.13)*0.29;
    let disc=0.193+0.013*s.lead.w;
    let spoke=0.5+0.5*cos(17.*a+angle*1.3125);
    rgb=mix(rgb,vec3f(0.011,0.004,0.037)+silk*(0.16+0.15*ring),1.-smoothstep(0.235-px,0.235+px,r));
    rgb+=gold*(stroke(r-0.235,0.003,px)+stroke(r-0.257,0.001,px))*0.78;
    rgb+=gold*stroke(r-disc,0.002,px)*(0.41+0.6*note.z);
    rgb+=gold*stroke(r-0.219,0.007,px)*sq(spoke)*0.87;
    let halo=0.081+0.033*s.kit.z+0.016*s.rhythm.w;
    let moon=turn(q,0.38*cos(s.special.y*0.65)-0.31);
    let shadow=length(moon-vec2f(-0.051-0.027*s.chord.y,0.031))-halo;
    let crescent=max(r-halo,-shadow);
    let sun=r-halo*(1.+0.42*sq(spoke));
    let mark=select(crescent,sun,side>0.);
    let rays=sq(spoke)*stroke(r-0.137,0.041,px);
    let bright=1.-smoothstep(-px,px,mark);
    rgb+=gold*(bright*(0.34+0.38*s.lead.z)+pin(mark,0.027)*0.39+0.29*rays);
    rgb+=silk*pin(r,0.13)*0.56;
    // A small chain of hammered disks below the ear. Its swing
    // follows the same channel as the upper filigree.
    let fall=max(0.,-q.y-0.249);
    let delay=s.marks[4]-0.15*fall;
    let tinkle=dot(s.marks[5],vec4f(1.)/(1.+delay*delay*571.));
    let sway=q.x+fall*(0.147*sin(s.special.y*1.37+side)+0.043*note.w+0.047*tinkle);
    let cord=vec2f(sway,-q.y-0.251);
    let charm=vec2f(sway,cord.y-0.51);
    let drop=abs(charm.x)*1.58+abs(charm.y);
    let suspension=stroke(sway,0.0027,px)*(1.-smoothstep(0.42,0.43,cord.y));
    let bead=length(vec2f(sway,(fract(cord.y*9.5+0.5)-0.5)/9.5));
    let pearl=pin(bead,0.013)*(1.-smoothstep(0.41,0.442,cord.y));
    let jewel=stroke(drop-0.127,0.003,1.7*px)+0.87*stroke(drop-0.091,0.002,1.7*px);
    let pommel=smoothstep(0.,0.03,cord.y);
    rgb*=1.-0.81*pommel*pin(sway,0.048)*(1.-smoothstep(0.11,0.73,fall));
    rgb+=gold*pommel*(0.51*suspension+1.31*pearl+0.73*jewel+pin(drop,0.031))*(0.71+0.81*note.z+1.23*tinkle);
    return rgb;
}

fn syzygyFace(q:vec2f,d:f32,gap:f32,px:f32,pigment:vec3f,gold:vec3f,
                change:f32,note:vec4f)->vec3f {
    let x=q.x;
    let t=s.special.y;
    let y=q.y;
    let cheek=syzygyRound(y-0.033,0.327)*syzygyRound(x-0.51,0.22);
    let edge=pin(d,0.087);
    var face=vec3f(0.01,0.008,0.048)+pigment*(0.041+0.17*cheek+0.086*edge);
    face+=pigment*pin(d-0.029,0.014)*(0.31+0.63*note.z);
    let step=d+0.017*note.w;
    face+=gold*(0.32+0.48*note.z)*stroke(step-0.013,0.0017,px);

    // A tapered lid, a separate eyebrow and the reflected edge of the
    // cheek. Let the lashes catch the light as the singer takes breath.
    let h=(x-0.547)*5.71;
    let lid=1.-smoothstep(0.63,1.1,abs(h));
    let eye=y-0.239-0.041*sq(h+0.17)-0.012*h+0.051*gap;
    let brow=y-0.389+0.058*sq(h-0.034)+0.017*h;
    let strokePigment=mix(pigment,gold,0.14);
    let ink=vec3f(0.001,0.0003,0.008);
    face+=pigment*pin(eye-0.028,0.033)*lid*0.26;
    face=mix(face,ink,stroke(eye,0.013*lid,px)*lid);
    face+=gold*stroke(eye+0.012,0.004*lid,px)*lid*0.79;
    face+=gold*stroke(eye-0.035,0.0007,px)*lid*0.26;
    let lashes=max(0.,cos(h*54.+139.*eye))*smoothstep(0.21,0.67,h);
    face+=gold*lashes*pin(eye+0.029,0.012)*lid*0.31;
    face+=gold*stroke(brow,0.008+0.008*lid,px)*lid*(0.27+0.22*s.diction.x);
    let tear=length(vec2f((x-0.625)*1.47,y-0.106));
    face+=gold*(stroke(tear-0.029,0.001,px)*0.32+pin(tear,0.009)*0.67);
    let nose=x-0.282;
    let nostril=y-0.026-0.19*nose+6.63*sq(nose);
    face+=strokePigment*stroke(nostril,0.006,px)*syzygyRound(nose,0.032)*0.33;

    let lip=x-0.26;
    let span=satur(lip/0.197);
    let line=y+0.109+0.5*gap+0.016*span-0.007*sin(span*5.97);
    let gapRadius=0.004+0.52*gap*(1.-smoothstep(0.21,0.98,span));
    let height=0.031+gapRadius+0.004*cos(span*13.);
    let lipstick=syzygyRound(lip-0.017,0.108);
    let rouge=mix(vec3f(0.79,0.053,0.102),pigment,0.33);
    face+=rouge*syzygyRound(line,height)*lipstick*0.79;
    face=mix(face,ink,stroke(line,gapRadius,px)*(1.-smoothstep(0.53,0.94,span)));
    face+=gold*stroke(line+gapRadius+0.019,0.002,px)*sq(lipstick)*0.27;
    face+=strokePigment*pin(d-0.063+note.z*0.021,0.007)*0.19;
    let glow=0.56+0.44*cos(7.9*y+1.93*t-8.*d);
    face+=gold*(0.38+glow*0.33)*stroke(d,0.003,px);
    return mix(face,vec3f(0.021,0.009,0.043)+0.18*face,change);
}

// Orthographic projection of an inclined brass ring. The signed
// distance is in the picture plane, even along the compressed axis.
// For any one sight line the larger sphere surrounds the smaller,
// so its near half always crosses in front, its far half behind.
fn syzygyBand(q:vec2f,axis:f32,tilt:f32,radius:f32,px:f32,
              gold:vec3f,song:vec4f)->vec4f {
    let p=turn(q,axis)*vec2f(1.,1./tilt);
    let r=length(p);
    let norm=max(0.01,length(p*vec2f(1.,1./tilt)));
    let scale=max(tilt,r/norm);
    let d=(r-radius)*scale;
    let lathe=atan2(p.y,p.x);
    let chime=0.5+0.5*cos(12.*lathe);
    let side=smoothstep(-0.076,0.076,p.y);
    let light=0.29+0.71*side+song.x*0.43;
    let gilt=stroke(d,0.008,px)+0.48*stroke(d-0.051*scale,0.003,px);
    let gem=stroke(d,0.017,px)*smoothstep(0.97,0.999,chime);
    let gleam=0.79+0.21*cos(5.*lathe+axis);
    let brightness=(gilt*gleam+gem*(0.81+s.kit.z)+0.11*pin(d,0.039))*light;
    return vec4f(gold*brightness,side);
}

// Let both voices travel around the equator. Each inlaid stone
// corresponds to a pitch class. The finer teeth between them pick
// up notes from the full, unfolded frequency range.
fn syzygyHorizon(p:vec2f,angle:f32,px:f32,gold:vec3f)->vec3f {
    let r=length(p);
    let a=atan2(p.y,p.x)+angle*0.1875;
    let dial=fract(a/TAU)*12.;
    let key=u32(dial+0.5)%12u;
    let fret=s.notes[key/4u][key%4u];
    let local=(fract(dial+0.5)-0.5)*TAU/12.;
    let gap=r-0.963;
    let d=length(vec2f(local,gap));
    let alt=vec3f(0.017,1.3,1.51);
    let stone=(1.-smoothstep(0.028,0.033+px,d))*(0.31+2.91*fret);
    let ring=stroke(r-0.91,0.007,px)+0.73*stroke(r-1.016,0.004,px);
    let collar=stroke(d-0.043,0.006,px);
    let pitch=0.5+0.49*p.y/max(r,0.001);
    let note=sampleHistory(pitch,0.);
    let tooth=abs(fract(local*18.57+0.5)-0.5);
    let cut=1.-smoothstep(0.091,0.14+px*19.,tooth);
    let incisions=cut*stroke(gap,0.024,px)*smoothstep(0.039,0.071,d);
    let lengthening=0.027+0.21*note;
    let spike=stroke(r-1.068-lengthening*0.5,lengthening*0.5,px);
    let spokes=spike*cut*smoothstep(0.,0.11,note);
    let resonance=pin(d,0.069)*fret;
    return gold*(0.69*ring+0.29*incisions+0.94*collar+note*0.39*spokes)
         +alt*(stone+0.61*resonance+0.31*spokes);
}

fn syzygyEclipse(q:vec2f,sky:vec3f,px:f32,gold:vec3f,song:vec4f)->vec3f {
    let t=s.special.y;
    let sweep=2.*smoothstep(6.27,16.91,t)-1.;
    let line=turn(vec2f(0.279*sweep,0.),t*0.47+0.91*s.chord.y);
    let sun=q-line;
    let moon=q+line;
    let r=length(sun);
    let theta=atan2(sun.y,sun.x);
    let d=r-0.274;
    let spire=0.5+0.5*cos(19.*theta+t*1.91+song.z);
    let rays=0.5+0.5*cos(43.*theta-3.2*t+14.1*r);
    let prominence=(0.094+0.109*song.x+0.071*s.rhythm.x)*(0.17+spire*0.63+0.27*rays);
    let burst=vec3f(1.91,0.43,0.029)*pin(d,prominence);
    let core=mix(vec3f(2.1,0.24,0.011),gold,0.43+0.47*cos(16.*r+4.*song.y));
    let day=mix(sky,core,1.-smoothstep(-px,px,d))+burst+gold*stroke(d,0.007,px);
    let c=moon/0.253;
    let h=sqrt(max(0.,1.-dot(c,c)));
    let n=vec3f(c,h);
    let facing=max(0.,dot(n,vec3f(-0.64,0.73,0.31)));
    let grain=noise3(n*3.91+vec3f(t*0.41,0.,0.))+0.31*noise3(n*9.71);
    let ocean=vec3f(0.023,0.31,0.73)*facing*grain;
    let mountains=pin(grain+0.24*c.y-0.743-song.z*0.11,0.071);
    let night=vec3f(0.002,0.017,0.071)+ocean+vec3f(0.011,0.49,0.41)*mountains*facing;
    let shadow=length(moon)-0.253;
    let limb=vec3f(0.21,0.79,1.37)*(0.71+song.x)*pin(shadow,0.013);
    return mix(night,day,smoothstep(-px,px,shadow))+limb;
}

fn syzygySphere(q:vec2f,night:vec3f,angle:f32,px:f32,
                gold:vec3f,song:vec4f)->vec3f {
    let t=s.special.y;
    let a=syzygyBand(q,angle*0.3125,0.46+0.21*sin(0.41*t),0.811,px,gold,song);
    let b=syzygyBand(q,1.79-0.29*t,0.59+0.21*cos(0.91*t),0.681,px,gold,song);
    let behind=a.rgb*(1.-a.w)+b.rgb*(1.-b.w);
    let front=b.rgb*b.w+a.rgb*a.w;
    let air=night*(0.27+0.73*smoothstep(0.97,1.33,length(q)));
    var sphere=syzygyEclipse(q,air+behind,px,gold,song)+front;
    if length(q)>0.81 {
        sphere+=syzygyHorizon(q,angle,px,gold);
    }
    return sphere;
}

// The two singers feed opposite ends of a braid. A sound travels from
// either lip to the central crossing in just over half a second.
fn syzygySong(q:vec2f,note:vec4f,channel:f32,dye:vec3f,px:f32)->vec3f {
    let u=satur(abs(q.x)/max(0.15,note.x));
    let splay=sin(PI*u);
    let t=s.special.y;
    let frequency=0.13+0.71*u;
    let t0=(1.-u)*35.;
    let tone=sampleHistory(frequency,t0);
    let spread=detailHistory(frequency,t0);
    let force=tone*(1.+channel*(spread.x*2.-1.)*0.83)+0.41*spread.z;
    let y=q.y+0.109+note.y*0.5*smoothstep(0.,1.,u);
    let wind=0.022*sin(2.51*t+u*PI)*splay;
    let twist=u*(9.+6.*s.lead.x)+channel*(t*3.81+0.39*s.gesture.x);
    let fan=splay*(0.025+0.67*note.y+0.071*force);
    let a=y-wind-fan*sin(twist);
    let b=y-wind-fan*cos(twist+0.47);
    let c=y-wind+fan*sin(twist-0.51*force);
    let strokeWidth=max(px*0.91,0.0027);
    let lines=pin(a,strokeWidth)+0.79*pin(b,strokeWidth)+0.61*pin(c,strokeWidth);
    let aura=pin(y,0.071+0.04*force);
    let bead=pin(length(vec2f(q.x,y)),0.016+0.021*s.lead.w+0.017*s.rhythm.w);
    let ink=mix(dye,vec3f(1.27,0.93,0.61),0.21+0.71*sq(1.-u));
    return ink*(lines+0.072*aura+1.2*bead)*(0.39+2.3*force+7.41*note.y);
}

@fragment fn syzygyPaint(p:SyzygyLine)->@location(0) vec4f {
    let q=p.q;
    let t=s.special.y;
    let change=p.turn.x;
    let angle=p.turn.z;
    let side=select(-1.,1.,q.x>=0.);
    let note=select(p.left,p.right,q.x>=0.);
    let width=note.x;
    let d=abs(q.x)-width;
    let px=max(0.0001,fwidth(q.y));
    let shiftX=select(p.song.w,p.turn.w,q.x>=0.);
    let aa=clamp(fwidth(d)*0.64,px*0.85,px*3.2);
    let shift=0.5+0.5*cos(p.turn.y+0.471*t);
    let warm=mix(vec3f(0.97,0.066,0.097),vec3f(0.81,0.043,0.41),shift);
    let blue=mix(vec3f(0.009,0.39,0.71),vec3f(0.019,0.061,0.84),shift);
    let silk=select(blue,warm,q.x>=0.);
    let gold=mix(vec3f(1.73,0.632,0.193),vec3f(1.61,0.99,0.371),shift);
    let grain=noise2(0.37*p.pos.xy);
    let stitch=0.41+weaveCloud(q*6.71+7.);
    let mirrorPoint=vec2f(abs(q.x),q.y);

    // Pull the brocade back as the pair open up the central space.
    let center=vec2f(1.107+shiftX+0.031*sin(0.47*t+side),0.11+0.039*cos(0.63*t));
    let ear=mirrorPoint-center;
    let reel=angle*side;
    let arch=abs(q.x)-shiftX-0.861+0.39*sq(q.y-0.017)+0.051*sin(4.7*q.y+reel*0.8125);
    let frame=max(arch-0.018*note.z-0.021*note.w+0.024*change+0.41*smoothstep(0.41,0.66,-q.y),0.279-length(ear));
    // The edge derivatives are known before choosing a material.
    // Shade both sides only where their antialiased masks intersect.
    var paper=vec3f(0.);
    if d>=-aa {
        if frame<px {
            paper=syzygyFace(mirrorPoint-vec2f(shiftX,0.),d,note.y,px,silk,gold,change*0.31,note);
        }
        if frame>-px {
            let wreath=syzygyWreath(ear,reel,note,side*0.137*t,px,side,silk,gold);
            paper=mix(paper,wreath,smoothstep(-px,px,frame));
        }
        paper+=gold*(stroke(frame,0.006,px)*0.81+stroke(frame+0.037,0.002,px)*0.61);
        paper*=1.-0.31*pin(frame+0.024,0.017);
    }
    var sky=vec3f(0.);
    if d<=aa {
        let mouth=q-vec2f(0.,-0.109-note.y*0.5);
        let field=weaveCloud(q*3.43+vec2f(0.,-t*0.21));
        let mist=weaveCloud(3.81*q+field*4.6-vec2f(t*0.19,0.1*t));
        let alignment=1.-smoothstep(0.41,6.71,abs(t-11.59));
        let warmAir=mix(vec3f(0.061,0.009,0.241),vec3f(0.59,0.067,0.273),field);
        let coldAir=mix(vec3f(0.027,0.029,0.17),vec3f(0.017,0.56,0.57),sq(field));
        let air=0.19+0.59*mist;
        var night=mix(warmAir,coldAir,alignment)*air;
        night+=gold*air*pin(mouth.y,0.361)*(0.23+0.42*p.song.x);
        night+=vec3f(0.37,0.27,0.76)*dust(q*31.,t)*(1.41+alignment);
        let polar=abs(q.y);
        if polar>0.31 {
            // A string of stars connects the poles. The notes travel
            // away from the dial after the two voices have met.
            let reach=smoothstep(0.31+0.281*change,0.71+0.21*change,polar);
            let along=polar-0.48*change;
            let dotY=(fract(along*4.57)-0.5)/4.57;
            let size=length(vec2f(q.x,dotY));
            let star=abs(q.x*1.47)+abs(dotY);
            let beat=0.39+0.31*cos(0.71*s.special.y-5.71*polar);
            let echo=p.pole.x;
            let strike=pin(size,0.016+0.021*echo);
            let spark=stroke(star-0.063,0.002,px*1.6)*beat;
            let line=stroke(q.x,0.0017,px)*(0.39+0.39*echo);
            night+=gold*reach*(0.094+0.63*change+0.71*p.pole.y)*(strike+spark+line);
            if polar>1.16 {
                let arch=length(vec2f(q.x,polar-1.21));
                let orbit=fract(arch*2.6-t*0.13)-0.5;
                let engraving=stroke(orbit,0.009,px*3.)+0.53*stroke(orbit+0.21,0.004,px*3.);
                night+=gold*p.pole.y*(0.095+0.41*echo)*engraving;
            }
        }
        let aura=length(mouth*vec2f(1.,0.81));
        night+=gold*pin(aura,0.137)*(0.031+0.28*s.lead.w);
        if abs(mouth.y)<0.31 && d<0.03 {
            night+=syzygySong(q,note,side,silk,px)*(1.+1.11*change)*(1.-smoothstep(0.233,0.303,abs(mouth.y)));
        }
        sky=night;
        if change>0. {
            let hub=q-vec2f(0.,-0.109+0.099*change);
            let size=0.061+(0.47+0.011*s.rhythm.x)*change;
            let circle=hub/size;
            let join=smoothstep(0.,0.47,change)*(1.-smoothstep(1.29,1.46,length(circle)));
            if join>0. {
                sky=mix(night,syzygySphere(circle,night,angle,px/size,gold,p.song),join);
            }
        }
    }
    var color=mix(sky,paper,smoothstep(-aa,aa,d));
    color+=gold*stroke(d,0.003,aa)*0.86;
    color*=0.71+0.37*stitch+0.12*(grain-0.5);
    color/=1.+0.231*dot(q,q);
    return vec4f(max(color,vec3f(0.)),1.);
}
