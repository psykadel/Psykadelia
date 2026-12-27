// A dandelion clock. Fold each ring into the local coordinates of a
// single fruit and its crown of silk. Outer seeds drift off the head and
// reappear behind the fine inner spokes as the next phrase blows through.
fn pappusCentre()->vec2f {
    let t=s.orbit.x;
    return vec2f(-0.37+0.13*sin(0.49*t+1.71*edition(144.))+0.09*s.poise.x,
                  0.11+0.047*cos(0.57*t)+0.057*s.poise.y);
}
fn pappusTilt()->f32 {
    return -0.17+0.091*sin(0.67*s.orbit.x)+0.13*s.pose.x;
}
fn pappusFold(x:f32,z:f32,note:f32)->Fold {
    let a=PI*x+pappusTilt();
    let r=0.59-0.23*z+0.071*cos(17.*a-4.*z)+0.52*note;
    let wind=0.39+0.21*sin(2.1*a+0.61*s.orbit.x);
    let drift=vec2f(1.37+0.41*wind,0.31*sin(3.71*a+2.3*z))*z*z;
    let p=pappusCentre()+r*vec2f(cos(a),sin(a))+drift;
    return Fold(p,0.43-0.23*z,3.71*x-1.7*z);
}
fn pappusOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u+pappusTilt();
    let r=0.11+0.49*k+0.057*note+scatter;
    return pappusCentre()+r*vec2f(cos(a),sin(a));
}

// The bristles are filtered in angle. Inside a pixel they approach a
// smooth tuft, and resolve into hairlines again towards the outer ends.
fn pappusSilk(p:vec2f,aa:f32)->f32 {
    let r=length(p);
    let a=atan2(p.y,p.x);
    let splay=abs(a);
    let u=sin(a*13.);
    let strand=pin(u*r,0.039+aa*4.)*0.039/(0.039+aa*4.);
    let rim=0.87+0.139*cos(9.*a)+0.063*cos(15.*a);
    let fan=(1.-smoothstep(0.89,1.57,splay))*(1.-smoothstep(0.63*rim,rim,r));
    return fan*(0.16+1.37*strand)+0.67*pin(r,0.091);
}
fn pappusHead(p:vec2f,count:f32,radius:f32,offset:f32,aa:f32)->vec3f {
    let t=s.orbit.x;
    let phi=atan2(p.y,p.x)-offset;
    let index=floor(phi*count/TAU+0.5);
    let a=index*TAU/count+offset;
    let seed=seedAt(vec2f(index-count*floor(index/count),count));
    let axis=vec2f(cos(a),sin(a));
    let v=vec2f(dot(p,axis),dot(p,vec2f(-axis.y,axis.x)));
    let limit=1.-smoothstep(0.41,0.5,abs(phi*count/TAU-index));
    let band=height(127.*(0.51-0.49*axis.y),0);
    let gust=front(2u,vec4f(0.29+0.27*axis.x),0.26,0.47,0.);
    let reach=radius*(0.84+0.19*seed+0.071*sin(1.17*t+11.*seed)+0.13*band);
    let root=0.13+0.047*seed;
    let stem=pin(v.y,0.0013+0.47*aa)*smoothstep(0.054,0.13,v.x)*(1.-smoothstep(reach-0.013,reach,v.x));
    let hull=pin(v.x-root,0.043)*pin(v.y,0.004);
    let tip=v-vec2f(reach,0.);
    let size=reach*TAU/count;
    let silk=pappusSilk(tip/size,aa/size);
    let gold=vec3f(1.39,0.57,0.071);
    let pearl=mix(vec3f(0.33,0.87,1.41),vec3f(1.37,1.19,0.71),seed);
    let glow=pin(length(tip),0.027);
    let body=stem*(0.27+0.47*seed)+silk*(0.61+0.63*band)+0.43*glow;
    return limit*(pearl*body*(0.63+0.63*gust)+gold*(hull+glow*gust));
}

fn pappusFree(p:vec2f,t:f32,aa:f32)->vec3f {
    let cell=floor(p.y/0.37);
    let seed=seedAt(vec2f(cell,47.));
    let drift=t*(0.21+0.13*seed)+1.57*seed;
    let lane=(p.x-drift)/0.71;
    let key=seedAt(vec2f(floor(lane),cell));
    let x=fract(lane)-0.5+0.47*(key-0.5);
    let y=fract(p.y/0.37)-0.5;
    let a=0.39+0.91*sin(t*(0.67+key)+7.31*seed+3.3*cell);
    let lift=0.14*(fract(key*17.1)-0.5)+0.021*sin(t+seed*3.7);
    let v=turn(vec2f(x*0.71,y*0.37+lift),-a)/(0.47+0.47*key);
    let silk=pappusSilk(v/0.091,aa/0.091);
    let body=pin(v.y,0.0019)*stroke(v.x+0.081,0.077,0.007);
    let grain=pin(v.y,0.004)*pin(v.x+0.147,0.021);
    let fall=smoothstep(0.37,0.94,p.x)*(1.-smoothstep(0.33,0.49,abs(y)));
    return fall*(0.27+0.89*key)*(vec3f(1.39,1.19,0.74)*(silk+0.51*body)+vec3f(1.71,0.51,0.21)*grain);
}
@fragment fn pappus(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,139u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=q.p-pappusCentre();
    let r=length(p);
    let aa=fieldPixel();
    let axis=pappusTilt();
    let wind=vec2f(q.p.x-0.21*t,q.p.y+0.14*sin(3.41*q.p.x-0.47*t));
    let light=weaveCloud(wind*1.91);
    let air=weaveCloud(3.7*wind+light);
    let glow=vec3f(1.37,0.43,0.051);
    let blue=vec3f(0.031,0.29,0.51);
    let violet=vec3f(0.111,0.013,0.21);
    let flare=pin(length(p-vec2f(0.57,0.17)),0.31);
    var c=mix(violet,blue,air)*(0.17+sq(light));
    c+=glow*flare*(0.21+0.71*sq(air));
    c+=vec3f(1.41,0.79,0.31)*dust(wind*9.7,t)*(0.47+s.kit.z);
    let stalk=p.x-0.19*p.y*p.y-p.y*axis;
    let green=vec3f(0.13,0.51,0.29);
    let leaf=green*(0.57+0.31*cos(stalk*397.))+glow*0.47*pin(stalk-0.019,0.007);
    c=mix(c,leaf,stroke(stalk,0.021,aa*2.)*(1.-smoothstep(-0.073,0.,p.y)));
    if r<1. {
        c+=pappusHead(p,39.,0.61,axis,aa);
        c+=0.81*pappusHead(p,31.,0.47,axis+0.051,aa);
        c+=0.63*pappusHead(p,23.,0.29,axis+0.13,aa);
        c+=glow*(0.27+0.61*q.band)*pin(r,0.119);
    }
    let free=p+vec2f(0.,0.097*sin(3.17*p.x-0.71*t)+0.11*p.x);
    c+=pappusFree(free,t,aa)*(0.37+light+0.39*s.diction.z);
    return expose(q,c);
}
