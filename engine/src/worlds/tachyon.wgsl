// A supersonic wake seen broadside. Straight streaks split around the
// moving bow and recombine in the tail. Each velocity lane catches a
// different note; high attacks race from the bow along the two shocks.
fn tachyonBank()->f32 {
    return 0.37+0.31*sin(0.24*s.orbit.x+2.47*edition(155.))+0.093*s.pose.x;
}
fn tachyonTip()->vec2f {
    return vec2f(0.67+0.13*cos(0.49*s.orbit.x)+0.11*s.pose.z,0.061*s.poise.y);
}
fn tachyonWake(x:f32)->f32 {
    let t=s.orbit.x;
    return 0.113*x*sin(3.17*x-0.61*t)+0.061*x*sin(5.47*x-0.41*t);
}
fn tachyonShock(x:f32)->f32 {
    return (0.49+0.071*s.tone.x+0.053*sin(0.37*s.orbit.x))*sqrt(x*(0.73+x));
}
fn tachyonFold(x:f32,z:f32,note:f32)->Fold {
    let d=abs(x)*2.13+0.57*z;
    let h=tachyonWake(d)+sign(x)*(tachyonShock(d)*(0.81-0.59*z)+0.71*note);
    let p=tachyonTip()+vec2f(-d,h);
    return Fold(turn(p,tachyonBank()),0.73-0.31*z,4.7*x+3.17*z);
}
fn tachyonOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    let v=vec2f(cos(a),sin(a));
    let r=0.13+0.31*k+0.21*note+scatter;
    return turn(tachyonTip()+r*v*vec2f(0.41,1.),tachyonBank());
}

fn tachyonLane(p:vec2f,count:f32,t:f32,aa:f32)->vec3f {
    let row=floor(p.y*count);
    let key=seedAt(vec2f(row,count));
    let y=abs(fract(count*p.y)-0.5);
    let band=height(127.*key,0);
    let speed=0.91+1.61*key;
    let phase=fract(p.x*0.47+key*71.19+t*speed);
    let tip=0.21+0.47*key;
    let head=pin(phase-tip,0.019);
    let gate=smoothstep(0.,0.13,phase)*(1.-smoothstep(0.91,1.,phase));
    let length=pin(phase-tip,0.073+0.31*band);
    let beam=0.071+0.11*key;
    let width=beam+0.39*aa*count;
    let line=pin(y,width)*beam/width*(1.-smoothstep(0.27,0.49,y));
    let ice=vec3f(0.047,0.57,1.49);
    let red=vec3f(1.53,0.041,0.071);
    let dye=mix(red,ice,smoothstep(0.17,0.73,key));
    let pearl=vec3f(1.13,1.27,1.47);
    return (pearl*head+dye*length*(0.71+1.37*band))*line*gate;
}
@fragment fn tachyon(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,150u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=turn(q.p,-tachyonBank())-tachyonTip();
    let x=max(0.,-p.x);
    let y=p.y-tachyonWake(x);
    let a=abs(y);
    let shock=tachyonShock(x);
    let d=select(a-shock,length(p),p.x>0.);
    let aa=fieldPixel();
    let band=height(127.*satur(0.47*x),0);
    let pulse=front(0u,vec4f(0.39*x),0.21,0.47,0.);
    let hi=front(4u,abs(s.glint-vec4f(0.47*x)),0.25,0.23,0.);
    let bend=pin(d,0.11)*(0.061+0.049*pulse);
    let split=p.y+0.13*tanh(7.*p.y)*pin(p.x,0.47)-tanh(9.*y)*bend;
    let lane=vec2f(p.x,split);
    let red=vec3f(1.61,0.057,0.019);
    let blue=vec3f(0.041,0.31,1.51);
    let mint=vec3f(0.071,1.31,1.27);
    let white=vec3f(1.71,1.47,1.37);
    let flow=vec2f(p.x+1.37*t,19.*y);
    let trail=weaveCloud(flow);
    let spray=weaveCloud(vec2f(2.11*flow.x,31.*d)+1.71*trail);
    let fire=mix(red,mint,0.5+0.47*tanh(9.*y));
    var c=vec3f(0.014,0.007,0.059)+blue*sq(spray)*0.19;
    c+=0.51*tachyonLane(lane,41.,0.57*t,aa)+0.27*tachyonLane(lane,113.,0.91*t,aa);
    let wing=pin(d,0.043+0.031*band);
    let blade=pin(d-0.081*(spray-0.5),0.011);
    let after=pin(d+0.21*x,0.029);
    c+=fire*(0.37+band+pulse)*(wing+0.51*after+0.31*pin(d,0.19));
    c+=white*blade*(sq(spray)+hi+0.27);
    let veil=pin(y,0.061+0.16*x)*(1.-smoothstep(0.,0.13,p.x));
    c+=mix(blue,fire,trail)*veil*sq(trail)*(0.71+band+hi);
    c+=mint*pin(y,0.011)*veil*(0.41+0.61*trail);
    let lens=pin(length(p),0.089);
    c+=white*lens*(1.71+pulse)+fire*pin(p.x,0.013)*pin(p.y,0.31);
    return expose(q,c/(1.+0.17*c));
}
