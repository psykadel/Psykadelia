// At night the two directions of a junction become continuous opposing
// light trails. Each leaf connects two straight carriageways with three
// quarters of a circle and the larger slip road takes the other turn.
fn interchangeAxis()->f32 {
    return 0.331+0.17*sin(0.139*s.orbit.x+edition(193.))+0.11*s.pose.x;
}
fn interchangeDrift()->vec2f {
    return vec2f(0.33*cos(0.173*s.orbit.x+1.39*edition(193.)),0.11*sin(0.239*s.orbit.x));
}
fn interchangeFold(x:f32,z:f32,note:f32)->Fold {
    let u=1.91*x;
    let bend=0.49*sin(1.91*u-0.31*z);
    let p=vec2f(u,bend+0.41*note-0.63*z);
    let r=turn(p,interchangeAxis())+interchangeDrift();
    return Fold(r,0.53-0.27*z,4.31*x-2.11*z);
}
fn interchangeOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let y=(u-0.5)*2.53;
    let x=0.31*sin(3.11*y+0.39*k)+0.13*note+scatter;
    return turn(vec2f(x,y),interchangeAxis())+interchangeDrift();
}

fn interchangeLights(d:f32,u:f32,flow:f32,w:f32,shade:vec3f,light:f32,aa:f32)->vec3f {
    if abs(d)>w+0.119 {return shade;}
    let t=s.orbit.x;
    let road=vec3f(0.009,0.017,0.049);
    let head=vec3f(0.21,1.17,1.61);
    let rear=vec3f(1.67,0.039,0.013);
    let gold=vec3f(1.61,0.63,0.091);
    let edge=abs(d)-w;
    let lane=abs(d)-w*0.47;
    let lamp=select(rear,head,flow>0.);
    let rate=0.39+0.21*w+sign(d)*0.047;
    let pos=u-flow*t*rate;
    let l=fract(3.13*pos)-0.5;
    let id=seedAt(vec2f(floor(3.13*pos),sign(d)+3.*flow));
    let life=smoothstep(0.23,0.61,id);
    let fade=1.-smoothstep(0.23,0.49,abs(l));
    let rush=pin(l,0.139)*life*fade;
    let glow=pin(lane,0.007+aa);
    let body=pin(lane,0.0039+aa)*pin(l,0.057);
    let wall=pin(edge,0.003+aa);
    let median=pin(d,0.0021+0.39*aa);
    let line=pin(fract(13.71*u)-0.5,0.21);
    let lamps=pin(fract(6.31*u)-0.5,0.13);
    let puncture=0.21+0.37*line+0.29*light;
    let dots=gold*wall*(0.11+lamps*puncture);
    var c=mix(road+gold*median*line*0.21,shade,smoothstep(-aa,aa,edge));
    let lanes=pin(lane,0.021)*pin(d,0.61*w);
    let lights=pin(abs(lane)-0.0061,0.0027+0.17*aa)*pin(l-0.031*flow,0.019);
    c+=lamp*glow*(0.031+0.61*rush)*(0.61+light);
    c+=lamp*((body+lights)*life*fade+0.031*lanes+0.071*pin(lane,0.053)*rush);
    return c+dots;
}
@fragment fn interchange(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,188u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let aa=fieldPixel();
    let p=turn(q.p-interchangeDrift(),-interchangeAxis());
    let block=turn(p+0.19*interchangeDrift(),0.131);
    let night=vec3f(0.003,0.009,0.027);
    let asphalt=vec3f(0.021,0.057,0.131);
    let jade=vec3f(0.009,0.27,0.17);
    let hot=vec3f(1.71,0.51,0.037);
    let cool=vec3f(0.031,0.43,1.19);
    let cell=vec2f(3.31,5.17)*block;
    let city=seedAt(floor(cell));
    let edge=0.5-abs(fract(cell)-0.5);
    let street=min(edge.x,edge.y);
    let map=pin(street,0.027);
    let pan=tanh(p.x);
    let r=length(p);
    let roll=front(0u,vec4f(0.47*r),0.23,0.41,pan);
    let flash=front(4u,vec4f(0.57*abs(p.y)),0.27,0.23,pan);
    let snare=front(2u,vec4f(0.43*abs(p.x)),0.29,0.33,pan);
    let down=height(23.*satur(0.79*r),0);
    let up=height(37.+91.*satur(0.71*r),0);
    let texture=weaveCloud(13.7*block);
    let lots=weaveCloud(53.71*block);
    let colour=mix(cool,hot,city);
    var c=night+asphalt*sq(texture);
    let bars=fract(block*vec2f(24.71,39.31))-0.5;
    let window=pin(bars.x,0.27)*pin(bars.y,0.13);
    let windows=window*sq(lots)*smoothstep(0.29,0.53,city);
    let town=colour*(sq(lots)*(0.11+1.13*map)+0.71*windows)*sq(texture+0.31);
    let light=0.71*flash+0.57*snare+0.47*up;
    c+=town*(0.79+light)+colour*dust(block*31.,t)*(1.31+0.43*snare);
    let v=abs(p);
    let hub=0.511;
    let radius=hub-0.097;
    let d=v-vec2f(hub);
    let range=length(d);
    let swerve=range-radius;
    let flow=sign(p.x*p.y);
    let angle=atan2(d.y,d.x);
    let bank=smoothstep(-0.061,0.051,max(d.x,d.y));
    let lawn=night+jade*sq(texture)*lots;
    c=mix(lawn,c,smoothstep(-0.043,0.17,swerve));
    let road=interchangeLights(swerve,radius*angle,flow,0.041,c,light,aa);
    c=mix(c,road,bank);
    let outer=v-vec2f(1.37);
    let arch=length(outer)-1.19;
    let ramp=interchangeLights(arch,1.19*atan2(outer.y,outer.x),-flow,0.037,c,0.53*roll+up,aa);
    let exitLane=1.-smoothstep(-0.17,0.013,max(outer.x,outer.y));
    c=mix(c,ramp,exitLane);
    let h=interchangeLights(v.y-0.071,p.x,sign(p.y),0.057,c,down+roll,aa);
    c=mix(c,h,1.-smoothstep(0.031,0.17,v.y)*0.091);
    let shadow=pin(p.x-0.039,0.17);
    let bridge=(1.-0.81*shadow)*c;
    c=interchangeLights(v.x-0.071,p.y,-sign(p.x),0.057,bridge,light+0.31*roll,aa);
    c+=hot*pin(v.x-0.141,0.005)*pin(v.y,0.17)*(0.27+roll);
    c+=cool*pin(v.y-0.139,0.013)*pin(v.x,0.29)*snare;
    return expose(q,c);
}
