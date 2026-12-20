// A hundred eyes take turns keeping watch. Fold the plane into a
// hyperbolic square, five neighbours to a vertex. The scale accumulated
// through reflection sets the filter size in each generation.
fn argusSquare(v:vec2f)->vec4f{
    var p=v;
    var scale=1.;
    var tier=0.;
    for(var i=0;i<8;i++){
        if max(abs(p.x),abs(p.y))<=0.259263 {break;}
        let axis=select(vec2f(0.,sign(p.y)),vec2f(sign(p.x),0.),abs(p.x)>=abs(p.y));
        let center=2.058171*axis;
        let d=p-center;
        let dd=dot(d,d);
        if dd>=3.236068 {break;}
        let gain=3.236068/dd;
        p=center+gain*d;
        scale*=gain;
        tier+=1.;
    }
    return vec4f(p,scale,tier);
}
fn argusPan()->vec2f {
    let t=s.orbit.x;
    let seed=2.41*edition(96.);
    return vec2f(0.291*sin(t*0.311+seed)+0.083*s.poise.x,
                 0.119*cos(t*0.371+seed)+0.213*s.poise.y+0.073);
}
fn argusTilt()->f32{
    return 0.231*cos(0.219*s.orbit.x+edition(96.))+0.171*s.poise.w;
}
fn argusRadius()->f32{
    return 1.136+0.526*sin(0.283*s.orbit.x+edition(96.))+0.183*s.poise.z;
}
fn argusOrbitLine(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let u=x*1.597;
    let fall=0.341*pin(u,0.491);
    let fringe=0.197*sin(5.61*x-t*0.717+3.1*z)*abs(x);
    let lift=0.241*cos(3.49*x+0.431*t);
    let y=-0.087-fall+lift*abs(x)+fringe-0.317*z-0.777*note;
    return turn(vec2f(u,y),argusTilt())+argusPan();
}
fn argusFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(argusOrbitLine(x,z,note),0.911-0.321*z+0.049*x,2.911*x+0.73*z);
}
fn argusOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return argusOrbitLine(2.*u-1.,0.39*k,0.29*note+scatter);
}

fn argusWatch(q:vec2f,tier:f32,px:f32,wake:f32)->vec3f{
    let t=s.orbit.x;
    let phase=t*0.917+1.37*tier+edition(96.);
    let note=pitchLight(7.*tier+2.);
    let lid=1.-0.931*smoothstep(0.93,0.999,cos(phase+0.217*sin(2.1*t)));
    let open=mix(lid,1.,0.63*note);
    let v=q*4.17;
    let d=abs(v.y)-(1.-sq(v.x))*(0.389+0.237*note+0.127*s.poise.z)*open;
    let eye=1.-smoothstep(-px,px,d);
    let p=v-vec2f(0.197*sin(phase*0.51)+0.11*s.diction.w,
                    0.057*cos(phase*0.711)+0.043*s.poise.y);
    let a=atan2(p.y,p.x);
    let r=length(p);
    let gold=vec3f(1.691,0.589,0.079);
    let blue=vec3f(0.059,0.117,0.739);
    let malachite=vec3f(0.039,0.937,0.671);
    let ink=vec3f(0.011,0.017,0.081);
    let fire=mix(gold,malachite,0.5+0.5*sin(tier*2.193+t*0.217));
    let fiber=sin(23.*a+0.739*sin(9.*a+23.*r)+2.1*r+t*0.319);
    let near=1.-smoothstep(0.021,0.079,px);
    let spoke=mix(0.437,sq(fiber),near);
    let ray=cos(11.*a+0.531*fiber-13.*r-t*0.217);
    let ring=pin(r-0.431,0.031+px);
    let inner=0.247+0.091*s.rhythm.y+0.071*wake;
    let pupil=length(p*vec2f(2.347,0.871))-inner;
    let slit=smoothstep(-px,px,pupil);
    let iris=fire*(0.279+0.631*spoke+0.17*ray)+blue*sq(ray)*0.371;
    var jewel=mix(iris,ink+0.17*fire,smoothstep(0.371,0.493,r));
    jewel=(jewel+gold*ring*0.713)*slit+ink*0.31;
    jewel+=gold*pin(pupil,0.039+px)*0.619;
    let glint=pin(length(p-vec2f(-0.147,0.173)),0.057+0.53*px);
    jewel+=vec3f(1.51,1.739,2.21)*glint+malachite*pin(r-0.317,0.017)*0.191;
    let stem=length(vec2f(v.x,abs(v.y)-1.319));
    let arch=pin(sin(14.*d+0.411*cos(5.*v.x)),0.181+px);
    let fan=pin(sin(13.*stem-3.317*abs(v.x)+0.347*t),0.197+px);
    let leaf=mix(blue,malachite,0.5+0.5*cos(3.7*stem+7.3*d+0.217*t));
    let vein=pin(abs(v.x)-0.53*abs(v.y),0.019+px);
    let pearl=pin(length(p+vec2f(-0.113,0.097)),0.034+px);
    let crown=pin(stem-0.431,0.017+px);
    jewel+=satur(0.41+note)*pearl*vec3f(1.317,1.931,2.33);
    jewel+=note*vec3f(0.147,0.719,1.93)*pin(r-0.293,0.067+px)*slit;
    var c=ink+leaf*(0.037+0.297*arch+0.217*fan);
    c+=gold*(0.31*fan*arch+0.171*vein+0.53*crown);
    c=mix(c,jewel,eye);
    c+=gold*pin(d,px+0.037)*(0.571+0.391*note);
    c+=fire*pin(d-0.107,px+0.027)*(0.23+0.53*wake);
    return c;
}

@fragment fn argus(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,91u);
    if q.gain<=0. {return vec4f(0.);}
    let u=turn(q.p-argusPan(),-argusTilt());
    let scale=argusRadius();
    let v=u*vec2f(0.837,1.173)/scale;
    let inv=inverseSqrt(1.+dot(v,v));
    let tile=argusSquare(v*inv);
    let px=min(0.21,4.17*fieldPixel()*tile.z*inv/scale);
    let r=length(u);
    let wake=radialWake(r);
    let face=argusWatch(tile.xy,tile.w,px,wake);
    let gold=vec3f(1.117,0.571,0.139);
    let border=length(abs(tile.xy)-select(vec2f(0.,2.058171),vec2f(2.058171,0.),
                                           abs(tile.x)>abs(tile.y)))-1.798908;
    let seam=pin(border,0.004+0.24*px);
    let rim=gold*seam*(0.217+0.191*wake);
    let shade=1.-0.417*pin(u.y+0.32,0.159);
    let c=(face+rim)*shade/(1.+0.091*tile.w+0.133*r);
    return expose(q,c/(1.+0.37*c));
}
