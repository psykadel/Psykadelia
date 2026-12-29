// Sisyphus. Two sides of one painted frieze. Each figure has a planted
// leg and a free leg. Their palms stay on the stone as it grows into the
// common wheel. The red and black glazes exchange places on the way out.
const SB_SOOT=vec3f(0.0031,0.0019,0.009);
const SB_COAL=vec3f(0.017,0.011,0.039);
const SB_WINE=vec3f(0.319,0.017,0.071);
const SB_SLIP=vec3f(0.993,0.173,0.047);
const SB_CLAY=vec3f(1.319,0.419,0.097);
const SB_GOLD=vec3f(1.491,0.831,0.223);
const SB_CHALK=vec3f(1.713,1.201,0.623);
const SB_BLUE=vec3f(0.091,0.093,0.371);
const SB_STEP=TAU*0.489/12.;

struct SbScene {
    @builtin(position) pos:vec4f,
    @location(0) p:vec2f,
    @location(1) @interpolate(flat) stage:vec4f,
    @location(2) @interpolate(flat) ball:vec4f,
    @location(3) @interpolate(flat) spine:vec4f,
    @location(4) @interpolate(flat) nearLeg:vec4f,
    @location(5) @interpolate(flat) farLeg:vec4f,
    @location(6) @interpolate(flat) nearArm:vec4f,
    @location(7) @interpolate(flat) farArm:vec4f,
    @location(8) @interpolate(flat) fire:vec4f,
    @location(9) @interpolate(flat) stress:vec4f,
}

fn sbJoint(start:vec2f,end:vec2f,a:f32,b:f32,side:f32)->vec2f {
    let v=end-start;
    let d=max(0.001,length(v));
    let e=v/d;
    let x=(d*d+a*a-b*b)/(2.*d);
    let y=sqrt(max(0.,a*a-x*x));
    return start+x*e+side*y*vec2f(-e.y,e.x);
}

// The stance moves back at exactly the speed of the key pattern.
// The free foot swings forward and lands before the other lifts.
fn sbStep(hip:vec2f,floorY:f32,phase:f32)->vec4f {
    let u=fract(phase);
    let air=satur((u-0.581)/0.419);
    let swing=sin(PI*air);
    let distance=SB_STEP*(0.581-2.*u+2.*smoothstep(0.,1.,air));
    let foot=vec2f(hip.x+distance-0.019,floorY+0.039+0.103*swing);
    let knee=sbJoint(hip,foot,0.219,0.217,1.);
    return vec4f(knee,foot);
}

fn sbGrip(disc:vec4f,angle:f32)->vec2f {
    return disc.xy+disc.z*vec2f(-cos(angle),sin(angle));
}

@vertex fn sbStage(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->SbScene {
    let t=s.special.y;
    let phase=s.special.z*0.419;
    let side=select(1.,-1.,i==1u);
    let aspect=s.view.x/s.view.y;
    let portrait=1.-smoothstep(0.61,1.43,aspect);
    let reveal=smoothstep(3.091,10.39,t)*(1.-smoothstep(19.931,26.113,t));
    let meet=smoothstep(9.39,14.091,t)*(1.-smoothstep(18.61,22.891,t));
    let beat=s.wheel.y;
    let stance=0.5*beat+0.25*f32(i);
    let rock=cos(TAU*fract(beat)+0.23*side);
    let force=s.marks[0]*17.;
    let hit=dot(s.marks[1],force/(1.+force*force));
    let gust=dot(s.marks[5],vec4f(1.)/(1.+13.*s.marks[4]));
    let height=0.073;
    let wheel=mix(0.489,0.683,meet);
    let center=vec2f(0.117*(1.-reveal),(height+wheel)*(1.-meet));
    let angle=TAU*fract(beat/12.);
    let ball=vec4f(center,wheel,angle);

    let base=0.237+0.017*sin(phase+t*0.617)+0.031*hit;
    let reach=mix(base,1.031,meet);
    let near=sbGrip(ball,reach-0.097);
    let far=sbGrip(ball,reach+0.097);
    let roll=0.013*rock-0.017*hit+0.013*s.stereo.x*side;
    let reachX=(near.x+far.x)*0.5-mix(0.291,0.247,meet);
    let shoulder=vec2f(reachX+roll,height+0.607+roll-0.053*meet);
    // Resist with the shoulders without dragging the planted heel.
    let anchor=sbGrip(ball,mix(0.237,1.031,meet));
    let hip=vec2f(anchor.x-0.507,height+0.397+0.013*rock-0.017*hit);
    let nearArm=vec4f(sbJoint(shoulder,near,0.161,0.173,-1.),near);
    let farArm=vec4f(sbJoint(shoulder,far,0.161,0.173,-1.),far);
    let nearLeg=sbStep(hip,height,stance);
    let farLeg=sbStep(hip,height,stance+0.5);

    let slope=mix(0.313,0.131,reveal)+portrait*0.353+0.057*sin(0.29*t+phase);
    let halfHeight=max(0.721+0.499*reveal,(0.941+0.391*reveal+0.261*portrait*(1.-reveal))/aspect);
    let focus=vec2f(-0.237,0.551)*(1.-reveal)*(1.-0.937*portrait);
    let overscan=halfHeight*(2.417+aspect);
    let path=vec2f(2.*f32(v&1u)-1.,f32(v/2u))*overscan;
    let q=turn(side*path-focus,slope)/halfHeight;
    let aa=1.43*halfHeight/s.view.y;
    let stage=vec4f(side,aa,meet,t);
    let fire=vec4f(beat,hit,gust,phase);
    let stress=vec4f(height,roll,reveal,slope);
    return SbScene(vec4f(q.x/aspect,q.y,0.,1.),path,stage,ball,vec4f(hip,shoulder),
        nearLeg,farLeg,nearArm,farArm,fire,stress);
}

// A pale incision in dark slip or the reverse, as on the second half.
fn sbStroke(d:f32,w:f32,aa:f32)->f32 {
    return 1.-smoothstep(w-aa,w+aa,abs(d));
}

fn sbSolid(d:f32,aa:f32)->f32 {return 1.-smoothstep(-aa,aa,d);}

fn sbAxis(p:vec2f,a:vec2f,b:vec2f)->vec2f {
    let dir=normalize(b-a);
    let q=p-a;
    return vec2f(dot(q,dir),dot(q,vec2f(-dir.y,dir.x)));
}

struct SbGlaze {
    ink:vec3f, gold:vec3f, ground:vec3f, clay:vec3f,
    live:f32, trail:f32, flash:f32, side:f32, glare:f32,
}

fn sbColor(p:SbScene)->SbGlaze {
    let t=p.stage.w;
    let warm=smoothstep(-0.23,0.23,t-16.331+0.89*p.p.x*p.stage.x);
    let side=select(warm,1.-warm,p.stage.x<0.);
    let key=p.pos.x/s.view.x;
    let live=sampleHistory(key,0.);
    let edge=sampleDetail(key*127.,0);
    let lag=sampleHistory(key,10.+min(p.p.y,2.29)*91.);
    let flash=0.71*edge.z+0.29*edge.y;
    let soot=SB_SOOT+SB_BLUE*0.011;
    let coal=mix(soot,SB_SLIP*0.691,side);
    let orange=mix(SB_CLAY,SB_COAL,side);
    let ground=mix(SB_SLIP*0.813,SB_SOOT+0.069*SB_BLUE,side);
    // Raking light follows the stereo centre. Each midrange strike
    // sends two narrower reflections out from its own stereo position.
    let axis=2.*key-1.+0.049*p.p.y*p.stage.x;
    let focus=pin(axis-0.691*s.stereo.x,0.237);
    let front=(abs(vec4f(axis)-0.81*s.side[1])-1.59*s.marks[2])*11.;
    let arcs=dot(s.marks[3],vec4f(1.)/((1.+front*front)*(1.+4.*s.marks[2])));
    let glare=0.369*focus+1.31*arcs;
    let gold=mix(SB_GOLD,SB_CHALK,side)*(0.537+0.731*live+flash+glare);
    return SbGlaze(coal,gold,ground,orange,live,lag,flash,side,glare);
}

// The calves and shoulders have a wider part off centre. Put a
// hairline through it and carry the incision around the joint.
fn sbLimb(q:vec2f,a:vec2f,b:vec2f,start:f32,end:f32,belly:f32,aa:f32)->vec2f {
    let v=b-a;
    let along=satur(dot(q-a,v)/max(0.000001,dot(v,v)));
    let width=mix(start,end,along)+belly*sin(PI*pow(along,0.817));
    let d=length(q-a-along*v)-width;
    let edge=sbStroke(d+0.009,0.0017,aa);
    let seam=sbStroke(d+0.023,0.0013,aa)*smoothstep(0.231,0.471,along);
    return vec2f(sbSolid(d,aa),0.73*edge+0.43*seam);
}

fn sbLeg(q:vec2f,g:SbGlaze,p:SbScene,leg:vec4f,under:vec3f,far:bool)->vec3f {
    let knee=leg.xy;
    let ankle=leg.zw;
    let aa=p.stage.y;
    let hip=p.spine.xy;
    let cloth=mix(g.ink,SB_COAL,select(0.,0.39,far));
    let a=sbLimb(q,hip,knee,0.059,0.033,0.016,aa);
    let b=sbLimb(q,knee,ankle,0.034,0.019,0.016,aa);
    let shin=sbAxis(q,knee,ankle);
    let bronze=sbStroke(shin.x-0.069,0.0037,aa)*b.x;
    let skin=max(a.x,b.x);
    let draw=max(a.y,b.y)+0.77*bronze;
    let flesh=cloth+g.gold*draw*select(0.51,0.29,far);
    var c=mix(under,flesh,skin);
    let lift=satur((ankle.y-p.stress.x-0.039)/0.103);
    let toe=ankle+vec2f(0.079-0.009*lift,-0.024-0.026*lift);
    let pad=ankle-vec2f(0.009,0.019-0.007*lift);
    let sole=taperedStroke(q,pad,toe,0.019,0.013);
    let instep=taperedStroke(q,ankle,toe,0.021,0.011);
    let sandal=sbSolid(min(sole,instep),aa);
    let rope=sbStroke(sole+0.0037,0.0017,aa)+sbStroke(abs(q.x-ankle.x-0.031)-0.007,0.0017,aa);
    c=mix(c,cloth+0.73*rope*g.gold,sandal);
    return c;
}

fn sbArm(q:vec2f,g:SbGlaze,p:SbScene,arm:vec4f,under:vec3f,far:bool)->vec3f {
    let aa=p.stage.y;
    let shoulder=p.spine.zw;
    let elbow=arm.xy;
    let palm=arm.zw;
    let a=sbLimb(q,shoulder,elbow,0.047,0.029,0.013,aa);
    let b=sbLimb(q,elbow,palm,0.027,0.014,0.008,aa);
    let hand=normalize(palm-p.ball.xy);
    let finger=vec2f(hand.y,-hand.x);
    let wrist=palm+0.011*hand;
    let tip=wrist+0.049*finger-0.004*hand;
    let heel=taperedStroke(q,wrist-0.011*finger,tip,0.017,0.009);
    let thumb=taperedStroke(q,wrist,wrist+0.027*hand+0.013*finger,0.014,0.007);
    let edge=sbStroke(heel+0.007,0.0017,aa);
    let handInk=sbSolid(min(heel,thumb),aa);
    let cloth=mix(g.ink,SB_COAL,select(0.,0.39,far));
    let bracelet=sbStroke(length(q-palm)-0.049,0.006,aa)*b.x;
    let shadow=select(0.59,0.31,far);
    let line=max(max(a.y,b.y),edge)+bracelet;
    return mix(under,cloth+shadow*g.gold*line,max(handInk,max(a.x,b.x)));
}

fn sbHead(q:vec2f,g:SbGlaze,p:SbScene,under:vec3f)->vec3f {
    let aa=p.stage.y;
    let neck=p.spine.zw+vec2f(0.049,0.079);
    let nod=0.147+0.13*p.fire.y-0.091*s.lead.z;
    let v=turn(q-neck,nod);
    let skull=oval(v,vec2f(0.077,0.091));
    let nose=taperedStroke(v,vec2f(0.059,0.031),vec2f(0.097,-0.016),0.013,0.006);
    let cheek=oval(v-vec2f(0.047,-0.027),vec2f(0.034,0.047));
    let hair=oval(v-vec2f(-0.023,0.041),vec2f(0.089,0.073));
    let beard=taperedStroke(v,vec2f(0.031,-0.041),vec2f(0.087,-0.123),0.039,0.007);
    let base=min(min(skull,nose),min(min(hair,cheek),beard));
    let jaw=sbSolid(base,aa);
    let brow=taperedStroke(v,vec2f(0.027,0.037),vec2f(0.069,0.031),0.0023,0.0013);
    let eye=oval(v-vec2f(0.053,0.019),vec2f(0.013,0.007));
    let pupil=length(v-vec2f(0.059,0.019));
    let white=sbSolid(eye,aa)*smoothstep(0.0029,0.005,pupil);
    let mouth=sbStroke(v.y+0.037,0.0023,aa)*smoothstep(0.057,0.071,v.x);
    let curl=length(fract(v*41.+vec2f(0.,0.131*sin(103.*v.x)))-0.5);
    let ring=sbStroke(curl-0.29,0.069,aa*23.);
    let curls=ring*sbSolid(min(beard,hair),aa);
    let ear=sbStroke(oval(v-vec2f(-0.021,-0.007),vec2f(0.011,0.017)),0.0017,aa);
    let band=sbStroke(v.y-0.063+0.291*v.x,0.0041,aa)*sbSolid(hair,aa);
    let beardLine=sbStroke(beard+0.011,0.0019,aa);
    let ornament=0.31*curls+0.53*beardLine+band+0.71*ear+0.91*mouth;
    let profile=g.ink+g.gold*(ornament+sbSolid(brow,aa))+SB_CHALK*white*1.131;
    return mix(under,profile,jaw);
}

fn sbCarrier(q:vec2f,g:SbGlaze,p:SbScene,under:vec3f)->vec3f {
    let hip=p.spine.xy;
    let shoulder=p.spine.zw;
    if q.x<hip.x-0.59 || q.x>shoulder.x+0.52 || q.y>1.091 {return under;}
    let aa=p.stage.y;
    var c=sbArm(q,g,p,p.farArm,under,true);
    c=sbLeg(q,g,p,p.farLeg,c,true);
    c=sbLeg(q,g,p,p.nearLeg,c,false);
    let chest=sbAxis(q,hip,shoulder);
    let torso=length(shoulder-hip);
    let back=taperedStroke(q,hip,shoulder,0.071,0.093);
    let breast=oval(chest-vec2f(0.71*torso,-0.043),vec2f(0.107,0.067));
    let body=roundJoin(breast,back,0.041);
    let line=sbStroke(body+0.017,0.0019,aa)+sbStroke(chest.y+0.073,0.0031,aa);
    let strap=sbStroke(chest.x+0.53*chest.y-0.19,0.014,aa);
    let weave=0.57+0.31*sin(147.*chest.y);
    let cloth=mix(g.ink,g.gold*weave,strap)+g.gold*line*0.49;
    c=mix(c,cloth,sbSolid(body,aa));
    let neck=taperedStroke(q,shoulder,shoulder+vec2f(0.071,0.083),0.049,0.041);
    c=mix(c,g.ink,sbSolid(neck,aa));
    c=sbHead(q,g,p,c);
    c=sbArm(q,g,p,p.nearArm,c,false);

    let waist=turn(q-hip,0.419);
    let folds=sin(73.*waist.x-14.71*waist.y);
    let hem= -0.111+0.011*folds;
    let skirt=max(abs(waist.x)-0.103+0.67*waist.y,max(waist.y-0.041,hem-waist.y));
    let border=0.87*sbStroke(waist.y-hem-0.019,0.0047,aa);
    let pleat=sbStroke(folds+0.1,0.19,aa*37.);
    let belt=sbStroke(waist.y-0.029,0.007,aa);
    let apron=SB_WINE*(0.79+0.41*folds)+g.gold*(0.317*pleat+border+belt);
    return mix(c,apron,sbSolid(skirt,aa));
}

// One continuous square meander. One step advances two repeats.
fn sbMeander(p:SbScene,g:SbGlaze)->vec3f {
    let a=fract(2.*(p.p.x/SB_STEP+p.fire.x));
    let b=p.p.y/p.stress.x;
    let rail=min(abs(b-0.019),abs(b-0.971));
    let h1=max(abs(a-0.42)-0.42,abs(b-0.14));
    let h2=max(abs(a-0.61)-0.23,abs(b-0.66));
    let h3=max(abs(a-0.52)-0.14,abs(b-0.49));
    let h4=max(abs(a-0.41)-0.25,abs(b-0.31));
    let h5=max(abs(a-0.58)-0.42,abs(b-0.84));
    let v1=max(abs(a-0.84),abs(b-0.40)-0.26);
    let v2=max(abs(a-0.38),abs(b-0.575)-0.085);
    let v3=max(abs(a-0.66),abs(b-0.40)-0.09);
    let v4=max(abs(a-0.16),abs(b-0.575)-0.265);
    let v5=max(min(a,1.-a),abs(b-0.49)-0.35);
    let h=min(min(h1,h2),min(min(h3,h4),h5));
    let v=min(min(v1,v2),min(min(v3,v4),v5));
    let path=min(h,v)-0.036;
    let step=sbSolid(min(path,rail-0.021),p.stage.y*9.91);
    let light=0.39+0.91*g.live+0.71*g.flash;
    return mix(SB_SOOT,g.gold*light,step);
}

// Inverted halves are complementary. As the drums meet, every part
// of the ornament repeats after half a turn, including the hub.
fn sbWheel(p:SbScene,g:SbGlaze,under:vec3f)->vec3f {
    let v=p.p-p.ball.xy;
    let r=length(v)/p.ball.z;
    let aa=p.stage.y/p.ball.z;
    if r>1.073 {return under;}
    let u=turn(v,p.ball.w)/p.ball.z;
    let angle=atan2(u.y,u.x+0.00001);
    let direction=u/max(r,0.0001);
    let c=0.5+0.5*cos(12.*angle);
    let index=fract(angle*12./TAU+0.5)-0.5;
    let groove=length(vec2f(3.91*(r-0.557),1.87*index));
    let note=0.217+0.61*g.live+0.43*g.trail+0.23*p.fire.y;
    let lamp=0.57+0.419*cos(24.*angle);
    let sun=0.311+0.091*c+0.057*note;
    let spoke=sbSolid(groove-0.91,aa*7.);
    let inside=sbSolid(r-sun,aa);
    let tear=sbSolid(length(vec2f(6.5*(r-0.549),4.71*index))-0.831,aa*7.);
    let rim=sbStroke(r-0.921,0.013,aa)+sbStroke(r-0.971,0.007,aa);
    let lip=sbStroke(r-0.801,0.009,aa)+sbStroke(r-0.771,0.007,aa);
    // A lapis pair, half a turn apart, makes the wheel's travel readable
    // even on the beat when all twelve petals line up again.
    let lapis=smoothstep(0.94,0.991,abs(direction.x));
    let jewel=sbSolid(abs(r-0.557)+0.29*abs(index)-0.093,aa*1.73)*lapis;
    let key=abs(fract(48.*angle/TAU)-0.5);
    let ticks=sbSolid(max(abs(r-0.864)-0.031,key-0.21),aa*2.);
    let relief=sbStroke(groove-0.909,0.031,aa*7.);
    let ring=sbStroke(r-sun,0.017,aa)+0.91*sbStroke(r-0.191,0.013,aa);
    let wave=sbStroke(r-0.131-0.019*cos(8.*angle),0.009,aa);
    let hub=pin(r,0.091);
    let mineral=noise2(abs(u)*23.71)+0.51*noise2(abs(u)*57.93);
    let glaze=SB_WINE*(0.217+0.231*mineral)+SB_COAL*0.79;
    let blue=SB_BLUE*(0.37+0.31*note);
    var color=mix(glaze,blue,sbSolid(r-0.779,aa));
    let enamel=mix(SB_SLIP,SB_BLUE*vec3f(1.7,2.1,1.7),lapis);
    color=mix(color,enamel*(0.493+0.37*note),spoke);
    color=mix(color,SB_SOOT,max(inside,tear));
    color+=SB_CHALK*jewel*(0.91+0.51*p.fire.z+0.57*note);
    color+=g.gold*(0.471*rim+0.73*lip+(0.19+0.47*lamp)*ticks);
    color+=g.gold*(0.69*relief+0.73*ring+wave+1.391*hub)*(0.71+0.61*g.flash);
    let edge=sbStroke(r-1.,0.007,aa);
    color+=SB_CHALK*edge*(0.69+0.19*direction.y*p.stage.x);
    color+=SB_CLAY*g.glare*(0.211*spoke+0.057)*smoothstep(0.237,0.83,r);
    let glow=SB_SLIP*pin(r-1.,0.063)*0.53*g.live;
    // For a few beats the two interlocking strokes of the meander
    // run through the centre. Draw them down to a last seam of hot
    // gold just as the ornaments on both faces come into register.
    let seal=smoothstep(0.471,1.,p.stage.z);
    let joint=p.stress.x*(1.-seal);
    let heat=smoothstep(0.031,0.419,p.stage.z)*(1.-smoothstep(0.967,1.,p.stage.z));
    let weld=heat*pin(p.p.y-joint,0.012+0.007*p.fire.y);
    let opening=smoothstep(joint-p.stage.y,joint+p.stage.y,p.p.y+p.stage.y*seal);
    let seam=SB_GOLD*weld*(1.07+g.live);
    return mix(under+glow,color+seam,sbSolid(r-1.003,aa)*opening);
}

fn sbLand(p:SbScene,g:SbGlaze)->vec3f {
    let q=p.p;
    let side=g.side;
    let aa=p.stage.y;
    let time=p.stage.w;
    let x=q.x+time*0.113+0.009*sin(TAU*fract(p.fire.x));
    let z=noise2(vec2f(x*3.17,p.fire.w));
    let contour=0.53+0.17*cos(1.71*x)+0.39*z+0.131*g.trail;
    let high=q.y-contour;
    let slope=0.391+0.419*g.live+0.439*g.flash;
    let light=pin(q.y-0.537,0.771);
    let shadow=SB_BLUE*(0.37+0.319*g.live)+SB_WINE*0.219;
    let dark=mix(g.ground,shadow,0.57);
    let day=g.clay*(0.47+0.391*light+0.331*g.live);
    let sky=mix(day,dark,smoothstep(0.97-0.53*side,1.97-0.39*side,q.y));
    let smoke=noise2(q*vec2f(3.119,14.13)+vec2f(0.131*time,p.fire.w));
    var land=sky*(0.87+0.37*smoke);
    let hill=mix(g.ground*0.69,SB_BLUE*0.039,side);
    land=mix(land,hill*(0.893+0.17*slope),sbSolid(high,aa)*0.57);
    let ridge=sbStroke(high-0.017,0.0031,aa);
    land+=SB_CLAY*(ridge*(0.31+0.271*slope+1.391*g.glare)+0.217*pin(high,0.193)*g.glare);
    let stars=dust(q*7.399+vec2f(0.057*time,p.fire.w),0.147*time);
    land+=SB_CHALK*stars*side*(1.73+3.17*g.trail);
    let arch=abs(fract(1.77*x)-0.5);
    let cypress=0.211+0.137*sin(13.1*floor(x*1.77))+0.077*g.trail;
    let tree=abs(arch-0.331)-0.031*satur(1.-abs(q.y-0.5*cypress)*2./cypress);
    let grove=sbSolid(max(tree,q.y-cypress),aa);
    land=mix(land,SB_WINE*0.419,grove);
    let specks=dust(q*13.+vec2f(0.137*time,-0.31*time),0.563*time);
    let trail=dust(q*37.+vec2f(0.711*time,-0.71*time),time);
    land+=SB_CHALK*(0.53+g.flash+slope)*(specks+0.63*trail);
    let base=0.129+0.081*smoke+0.057*g.trail;
    let bank=sbSolid(q.y-base,aa);
    land=mix(land,SB_COAL+0.171*SB_WINE,0.63*bank);
    return land;
}

@fragment fn sbClay(p:SbScene)->@location(0) vec4f {
    let g=sbColor(p);
    var color=sbLand(p,g);
    if p.p.y<p.stress.x {color=sbMeander(p,g);}
    color=sbWheel(p,g,color);
    color=sbCarrier(p.p,g,p,color);
    let grit=noise2(vec2f(211.*p.p.x,219.*p.p.y));
    let fired=0.81+0.33*grit;
    return vec4f(color*fired,1.);
}
