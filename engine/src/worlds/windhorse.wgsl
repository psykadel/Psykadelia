// A four-beat gallop. The trailing hind foot lands first. The other
// hind leg and then the two forelegs follow. During suspension all four
// hooves tuck beneath the body while the mane streams out behind it.
fn windhorseClock()->f32 {return fract(0.5*s.wheel.y+0.13*edition(168.));}
fn windhorseBank()->f32 {
    return 0.071*sin(0.29*s.orbit.x)+0.039*s.pose.x;
}
fn windhorseRoad(x:f32)->f32 {
    return -0.67+0.031*sin(5.3*x+0.81*s.orbit.x);
}
fn windhorseFold(x:f32,z:f32,note:f32)->Fold {
    let u=1.57*x-0.51*z;
    let ground=windhorseRoad(u)-0.47*z+0.13*z*sin(6.1*x-0.31*s.orbit.x);
    return Fold(turn(vec2f(u,ground+0.47*note),windhorseBank()),0.61-0.27*z,5.71*x-2.13*z);
}
fn windhorseOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let w=0.67-2.13*u;
    let y=0.47+0.21*u*sin(9.3*u-1.31*s.orbit.x)+0.21*k+0.17*note+scatter;
    return turn(vec2f(w,y),windhorseBank());
}

fn windhorseLeg(p:vec2f,root:vec2f,phase:f32,fore:bool)->vec3f {
    let foot=fract(phase);
    let arc=TAU*(foot-0.119);
    let flight=smoothstep(0.21,0.57,foot)*(1.-smoothstep(0.67,1.,foot));
    let reach=-0.457*sin(arc);
    let kneeLift=0.27+0.069*sin(arc-0.39);
    let lift=flight*select(0.24,kneeLift,fore);
    let footing=root.x+reach;
    let hoof=vec2f(footing,windhorseRoad(footing)+0.031+lift);
    let ankle=hoof+vec2f(-0.031+0.067*flight,0.063);
    // The elbow points back, the stifle forward. Solve the lower two
    // links in their common plane with the knee and hock opposed.
    let offset=select(0.137,-0.083,fore);
    let joint=root+vec2f(offset+0.29*reach,-0.181+0.31*lift);
    let chord=ankle-joint;
    let len=dot(chord,chord);
    let radius=select(0.273,0.247,fore);
    let bend=sqrt(max(0.001,sq(radius)-0.25*len)/max(0.001,len));
    let knee=0.5*(ankle+joint)+vec2f(-chord.y,chord.x)*bend*select(-1.,1.,fore);
    let muscle=taperedStroke(p,root,joint,select(0.173,0.131,fore),0.079);
    let shin=taperedStroke(p,joint,knee,0.073,0.033);
    let cannon=taperedStroke(p,knee,ankle,0.029,0.017);
    let fetlock=taperedStroke(p,ankle,hoof,0.027,0.019);
    let shoe=turn(p-hoof,-0.71*reach-0.43*flight);
    let hoofLine=max(abs(shoe.x-0.013)+0.31*shoe.y-0.033,abs(shoe.y)-0.031);
    let lower=roundJoin(cannon,min(hoofLine,fetlock),0.019);
    let d=roundJoin(roundJoin(muscle,shin,0.031),lower,0.019);
    return vec3f(d,hoofLine,length(p-knee));
}

fn windhorseLocks(p:vec2f,u:f32,t:f32,wind:f32)->vec2f {
    let fan=satur(u);
    let flex=sin(9.11*fan-1.71*t)+0.37*cos(17.*fan-2.71*t);
    let flutter=cos(29.*fan-2.11*t);
    let flow=p.y-fan*(0.091*flex+0.13*wind);
    let span=0.031+0.13*sin(PI*fan)+0.083*fan;
    let comb=flow/span;
    let wave=3.17*fan-0.61*t;
    let split=1.31*sin(wave+2.31*comb)+1.07*cos(2.71*wave-3.73*comb);
    let wisp=sin(14.*comb+split+2.71*fan+flutter+0.41*t);
    let edge=abs(comb)-1.+0.37*fan*flutter+0.21*split;
    let cloak=(1.-smoothstep(0.11,0.47,edge))*smoothstep(-0.07,0.073,u)*(1.-smoothstep(0.63,1.13,u));
    let shine=0.69+0.31*sin(7.*comb+2.*wave);
    return vec2f(cloak,cloak*pin(wisp,0.27)*shine);
}

@fragment fn windhorse(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,163u);
    if q.gain<=0. {return vec4f(0.);}
    let v=turn(q.p,-windhorseBank());
    let aa=fieldPixel();
    let t=s.orbit.x;
    let time=windhorseClock();
    let gait=TAU*time;
    let ink=vec3f(0.017,0.009,0.067);
    let violet=vec3f(0.31,0.041,0.61);
    let rose=vec3f(1.43,0.061,0.213);
    let sky=vec3f(0.031,0.41,1.31);
    let silk=vec3f(1.13,1.07,0.87);
    let star=vec3f(1.61,0.79,0.13);
    let draft=v+vec2f(t*0.67,0.);
    let cloud=weaveCloud(draft*vec2f(1.61,7.11));
    let trail=weaveCloud(draft*vec2f(3.13,37.)+0.79*cloud);
    let spark=front(0u,vec4f(0.43*abs(v.x)),0.21,0.43,tanh(v.x));
    let road=v.y-windhorseRoad(v.x);
    var c=ink+violet*sq(cloud)*0.61+rose*pin(road-0.53,0.47)*sq(trail)*0.63;
    c+=silk*dust(draft*11.,t)*(0.31+s.kit.z);
    c+=mix(sky,star,trail)*pin(road,0.119)*(0.13+spark)*cloud;
    let spring=0.043*cos(gait+0.91)+0.037*s.poise.y;
    let ride=0.073*sin(gait+0.71);
    let focus=vec2f(0.11*sin(0.31*t),spring+0.031);
    let p=turn(v-focus,-ride);
    let head=vec2f(0.69+0.031*sin(gait),0.51+0.039*cos(gait-0.79));
    let neck=vec2f(0.47,0.39+0.027*cos(gait));
    let rump=vec2f(-0.373,0.063);
    let shoulder=vec2f(0.31,0.071);
    let tail=windhorseLocks(p-vec2f(-0.51,0.137),(-p.x-0.49)*0.93,t,sin(gait)-0.69);
    let mane=windhorseLocks(p-head+vec2f(0.,0.047),head.x-p.x,t,0.43+0.47*sin(gait));
    let note=height(127.*satur(abs(p.x)),0);
    let hair=tail+mane;
    c=mix(c,violet*0.23+sky*sq(cloud),hair.x*0.79);
    c+=hair.y*mix(star,silk,trail)*(0.53+0.91*note);
    if abs(p.x)>1.17 || abs(v.y)>0.93 {return expose(q,c);}
    let hip=turn(rump,ride)+focus;
    let breast=turn(shoulder,ride)+focus;
    var rim=1.;
    for(var i=0;i<2;i++) {
        let side=f32(i);
        let lag=0.149*side;
        let rear=windhorseLeg(v,hip,time-lag,false);
        let foreleg=windhorseLeg(v,breast,time-0.347-lag,true);
        let d=min(rear.x,foreleg.x);
        let toe=min(rear.y,foreleg.y);
        let facet=pin(min(rear.z,foreleg.z),0.043);
        let enamel=mix(violet*0.47+rose*0.093,silk*0.39+sky*0.31,side)+star*facet*0.29;
        c=mix(enamel,c,smoothstep(-aa,aa,d));
        c+=silk*(0.21+0.29*side)*pin(d,0.004);
        c+=star*pin(toe,0.013)*(0.47+spark);
        rim=min(rim,d);
    }
    let angle=-0.57+0.091*sin(gait+0.91)+0.091*s.melody.y;
    let face=turn(p-head,-angle);
    let cheek=oval(face,vec2f(0.137,0.11));
    let jaw=taperedStroke(face,vec2f(0.013,0.039),vec2f(0.311,0.043),0.073,0.057);
    let nose=oval(face-vec2f(0.307,0.029),vec2f(0.073,0.067));
    let ear=taperedStroke(p,head+vec2f(-0.039,0.043),head+vec2f(-0.013,0.217),0.043,0.003);
    let far=taperedStroke(p,head+vec2f(0.031,0.073),head+vec2f(0.093,0.191),0.033,0.001);
    let skull=roundJoin(min(ear,far),roundJoin(cheek,min(jaw,nose),0.039),0.031);
    let neckBase=taperedStroke(p,shoulder,neck,0.19,0.149);
    let arch=taperedStroke(p,neck,head,0.149,0.089);
    let barrel=oval(p-vec2f(-0.031,0.029),vec2f(0.469,0.211));
    let croup=oval(p-rump,vec2f(0.221,0.213));
    let body=roundJoin(barrel,croup,0.081);
    let crest=roundJoin(neckBase,arch,0.053);
    let d=roundJoin(roundJoin(body,crest,0.073),skull,0.059);
    let socket=turn(face-vec2f(0.073,0.059),-0.37);
    let eye=oval(socket,vec2f(0.037,0.021));
    let snout=oval(turn(face-vec2f(0.331,0.049),0.61),vec2f(0.019,0.011));
    let muzzle=pin(face.y+0.009-1.31*sq(face.x-0.293),0.004)*pin(face.x-0.31,0.043);
    let fur=weaveCloud(p*vec2f(11.31,21.73));
    let curve=p.y+0.091*cos(5.7*p.x+1.9*p.y);
    let swirl=sin(23.*curve+11.3*p.x+2.71*fur-t);
    let haunch=oval(turn(p-rump-vec2f(0.079,-0.079),0.39),vec2f(0.11,0.19));
    let silkLine=pin(haunch,0.011)*smoothstep(-0.31,0.21,curve)*pin(p.x+0.41,0.097);
    let flank=silkLine+pin(neckBase+0.069,0.013)*pin(p.x-0.41,0.073);
    let light=0.17+0.39*smoothstep(-0.17,0.39,curve)+0.23*fur+0.17*swirl;
    var coat=mix(sky*0.21+violet*0.17,silk,satur(light));
    coat+=star*flank*(0.13+0.67*note)+sky*0.23*pin(d+0.023,0.011);
    coat*=1.-0.97*max(max(1.-smoothstep(-aa,aa,min(eye,snout)),muzzle),0.51*pin(nose+0.029,0.039));
    coat+=star*pin(eye-0.007,0.004)+silk*pin(length(socket-vec2f(0.009,0.007)),0.004);
    c=mix(coat,c,smoothstep(-aa,aa,d));
    c+=silk*pin(d,0.009)*(0.31+0.31*s.lead.z)*smoothstep(-0.11,0.003,rim);
    return expose(q,c);
}
