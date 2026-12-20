// Project the music history onto a logarithmic spiral. One complete turn
// takes us one lap further into the past. The depth is continuous across
// the angle seam, and the unlit edges hide changes to the history row.
fn towEye()->vec2f{
    let a=0.237*s.orbit.x+2.39*edition(83.);
    return vec2f(0.279*cos(a)+0.079*s.diction.w,0.157*sin(1.271*a));
}
fn towSpin()->f32{
    return 0.381*s.orbit.x+0.117*s.pose.x+1.137*edition(83.);
}
fn towGrowth()->f32{
    return 0.667+0.093*cos(0.381*s.orbit.x)+0.057*s.chord.y;
}
fn towEdge(u:f32,z:f32,note:f32)->vec2f {
    let k=2.173*u-0.331*z;
    let a=TAU*k+towSpin();
    let r=(1.091+0.211*z)*exp(-towGrowth()*k)+0.377*note;
    return towEye()+r*vec2f(cos(a),sin(a));
}
fn undertowFold(x:f32,z:f32,note:f32)->Fold{
    let u=0.5+0.5*x;
    return Fold(towEdge(u,z,note),0.819-0.517*u,7.91*u+2.17*z);
}
fn undertowOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return towEdge(u,0.161+0.711*k,0.19*note+scatter);
}
@fragment fn undertow(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,78u);
    if q.gain<=0.{return vec4f(0.);}
    let t=s.orbit.x;
    let p=q.p-towEye();
    let r=max(length(p),0.001);
    let a=atan2(p.y,p.x)-towSpin();
    let depth=log(1.091/r)/towGrowth();
    let v=fract(depth-a/TAU+0.5)-0.5;
    let lap=depth-v;
    let age=clamp(lap*37.,0.,223.);
    let band=0.493-0.447*cos(a+0.103*t+0.71*lap);
    let note=sampleHistory(band,age);
    let detail=detailHistory(band,age);
    let width=0.167+0.179*note+0.047*detail.w;
    let x=v/width;
    let angle=4.13*lap+0.117*t;
    let grain=weaveCloud(vec2f(4.17*x,11.731*lap+0.131*t));
    let pulse=0.519+0.471*cos(2.*angle+3.13*grain+4.39*x);
    let color=mix(vec3f(0.037,0.937,0.917),vec3f(0.931,0.119,1.437),pulse);
    let flame=mix(color,vec3f(1.37,0.371,0.043),satur(0.11+1.17*detail.z+0.277*note));
    let w=fieldPixel()/r;
    let edge=pin(abs(x)-0.819,0.073+1.37*w);
    let blade=pin(x+0.111,0.119+w);
    let silk=pin(sin(17.*x+0.731*grain+0.241*angle),0.291)*(1.-smoothstep(0.011,0.073,w));
    let cut=(1.-smoothstep(0.79,1.231,abs(x)))*(1.-smoothstep(0.391,0.497,abs(v)));
    let ink=0.069+0.571*sq(grain)+0.23*silk;
    let line=0.711*edge+0.173*blade+0.327*sq(grain);
    let cord=(flame*ink+line*mix(flame,vec3f(1.11,0.931,0.613),0.519));
    let sustain=0.439+0.913*note+0.437*detail.z;
    let fade=smoothstep(0.013,0.177,r)*(1.-smoothstep(1.21,2.19,r));
    let fog=weaveCloud(turn(p,depth+0.093*t)*3.39);
    let stars=dust(p*23.191,t);
    let base=vec3f(0.011,0.013,0.037)+vec3f(0.173,0.053,0.391)*sq(fog)+0.331*stars;
    return expose(q,base+cord*cut*fade*sustain);
}
