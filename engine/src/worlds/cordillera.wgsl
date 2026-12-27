// A relief print of the last four seconds. The foreground carries the
// live note. Older sound builds successively more distant mountain chains,
// with the two channels opening out on opposite sides of the divide.
fn cordilleraRoll()->f32 {
    return 0.13*sin(0.24*s.orbit.x+edition(153.)*2.47)+0.039*s.poise.x;
}
fn cordilleraLine(x:f32,z:f32)->f32 {
    let t=s.orbit.x;
    let w=x+0.13*sin(0.39*t+z*4.71);
    let ridge=0.17*sin(3.71*w+6.17*z)+0.11*cos(6.37*w-5.71*z+0.31*t);
    return -0.59+1.07*z+ridge+0.043*cos(13.31*w-1.79*z);
}
fn cordilleraFold(x:f32,z:f32,note:f32)->Fold {
    let u=1.71*x;
    let y=cordilleraLine(u,z*0.47)+note;
    return Fold(turn(vec2f(u,y),cordilleraRoll()),0.73-0.37*z,x*3.7+2.3*z);
}
fn cordilleraOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    let x=1.91*cos(a);
    let y=cordilleraLine(x,0.79)+0.21*sin(a)+0.31*k+0.27*note+scatter;
    return turn(vec2f(x,y),cordilleraRoll());
}
@fragment fn cordillera(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,148u);
    if q.gain<=0. {return vec4f(0.);}
    let p=turn(q.p,-cordilleraRoll());
    let t=s.orbit.x;
    let ink=vec3f(0.011,0.007,0.059);
    let plum=vec3f(0.31,0.031,0.29);
    let coral=vec3f(1.37,0.081,0.13);
    let jade=vec3f(0.019,0.91,0.69);
    let mist=vec3f(1.51,0.87,0.37);
    let ice=vec3f(0.29,0.67,1.37);
    let flow=vec2f(2.7*p.x-0.17*t,p.y*7.71);
    let air=weaveCloud(flow);
    var c=ink+plum*(0.17+0.61*air)+mist*pin(p.y-0.53,0.39)*(0.17+sq(air));
    let dawn=pin(sin(19.*p.y+2.31*air),0.29);
    c+=coral*0.17*dawn*air;
    c+=mist*dust(p*19.-vec2f(0.17*t,0.),t);
    let x=p.x;
    let u=satur(abs(x)/1.71);
    let paper=noise2(p*217.)-0.5;
    let fog=weaveCloud(flow*vec2f(1.37,2.7)+0.13*t);
    let stroke=front(0u,vec4f(0.47*abs(x)),0.23,0.47,0.41*x);
    for(var i=7;i>=0;i--) {
        let z=f32(i)/7.;
        let age=227.*z*z;
        let band=sampleHistory(u,age);
        let pan=detailHistory(u,age).x*2.-1.;
        let rock=noise2(vec2f(31.73*x+7.13*z,0.27*t+z*13.19));
        let pitch=band*(0.37+0.11*pan*tanh(5.*x));
        let peak=cordilleraLine(x,z)+pitch+0.13*(rock-0.51)+0.017*paper;
        let d=p.y-peak;
        let slope=sin(23.*x+11.*z+1.37*rock+0.27*t);
        let slopeInk=smoothstep(-0.09,0.11,slope+0.37*paper+0.21*fog);
        let sky=mix(coral,mist,z);
        let land=mix(ice,jade,0.5+0.47*cos(13.*z+0.21*t));
        let tint=mix(land,sky,sq(cos(7.37*z+0.31*t)));
        let facet=0.037+0.17*slopeInk+0.097*sq(rock);
        let wall=mix(ink,plum,0.41*z)+tint*facet*pin(d,0.119);
        let line=pin(d,0.007)+0.31*pin(d+0.027,0.004);
        let crest=mix(tint,mist,0.41*rock)*(line+0.27*pin(d,0.047));
        let cloud=tint*pin(d,0.151)*sq(fog);
        c=mix(wall,c,smoothstep(-0.009,0.003,d));
        c+=crest*(0.31+0.27*z+0.37*band+stroke*(1.-z))+cloud*0.39;
    }
    return expose(q,c*(0.89+0.31*paper));
}
