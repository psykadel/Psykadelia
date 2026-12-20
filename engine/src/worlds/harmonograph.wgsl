// Two tones describe a third shape between them. Each pass leaves a curve
// in a slightly different phase, as in a twin-pendulum harmonograph.
fn penRatios()->vec2f {
    let choice=u32(edition(75.))%5u;
    switch choice {
        case 1u:{return vec2f(3.,2.);}
        case 2u:{return vec2f(4.,5.);}
        case 3u:{return vec2f(1.,2.);}
        case 4u:{return vec2f(3.,5.);}
        default:{return vec2f(2.,3.);}
    }
}
fn penAxis()->f32 {
    return 0.227*sin(0.213*s.orbit.x)+0.139*s.pose.x+0.17*s.diction.w;
}
// Each historical line spans just under three rows. Average across that
// interval without smearing a fresh hit on the leading stroke.
fn penLevel(u:f32,lag:f32)->f32 {
    let w=min(0.847,lag);
    return 0.5*(sampleHistory(u,lag-w)+sampleHistory(u,lag+w));
}
fn harmonicTrace(u:f32,z:f32)->Stroke {
    let t=s.orbit.x;
    let lag=z*134.;
    let depth=0.149+0.851*sq(1.-z);
    let mid=penLevel(0.521,lag);
    let bass=penLevel(0.173,lag);
    let high=penLevel(0.791,lag);
    let w=min(0.847,lag);
    let detail=0.5*(detailHistory(0.421,lag-w)+detailHistory(0.421,lag+w));
    let balance=(2.*detail.x-1.)*smoothstep(0.03,0.27,mid);
    let pitch=phraseAt(lag);
    let r=penRatios();
    let x=TAU*u;
    let a=0.513*t+2.117*edition(75.);
    let phase=vec2f(1.471*sin(a*0.83)+z*(1.431+0.711*s.chord.y),
                    1.113*cos(a)+z*(0.347+0.73*s.stereo.y))+vec2f(0.17*balance,0.13*pitch.x);
    let angle=r*x+phase;
    let radius=vec2f(1.109+0.153*bass,0.613+0.127*mid)*(1.-0.373*z);
    let echo=0.173+0.057*s.poise.z;
    let k=x-0.297*t+1.319*z;
    let flame=0.041*sin(3.*x+z-0.317*t);
    let pen=radius*sin(angle)+echo*vec2f(cos(k),sin(k))+vec2f(0.,flame);
    let d=radius*r*cos(angle)+echo*vec2f(-sin(k),cos(k))+vec2f(0.,0.123*cos(3.*x+z-0.317*t));
    let cobalt=vec3f(0.071,0.271,1.63);
    let magenta=vec3f(1.41,0.019,0.313);
    let gold=vec3f(1.473,0.889,0.173);
    let ice=vec3f(0.041,1.371,1.211);
    let shade=0.5+0.5*sin(angle.x-angle.y+0.317*t);
    let wave=mix(mix(gold,magenta,shade),mix(ice,cobalt,shade),0.5+0.5*sin(7.31*z+x));
    let accent=0.13+0.347*bass+0.27*mid+0.531*high+0.231*detail.z;
    let color=wave*(0.157+0.49*accent)*(0.317+depth);
    let angleXY=penAxis();
    return Stroke(turn(pen,angleXY),turn(d,angleXY),color,1.379+0.571*accent);
}
fn harmonicLine(u:f32,z:f32,note:f32)->vec2f {
    let h=harmonicTrace(u,0.317+0.571*z);
    return h.p*(0.981+0.489*note);
}
fn harmonographFold(x:f32,z:f32,note:f32)->Fold {
    let u=0.5*x+0.5;
    return Fold(harmonicLine(u,z,note),0.563+0.271*cos(TAU*u),2.39*x+1.173*z);
}
fn harmonographOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    return harmonicLine(u,0.39+0.37*k,0.187*note+scatter);
}
@fragment fn harmonograph(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,70u);
    if q.gain<=0.{return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let light=recordedLight(p,70u);
    let cloud=weaveCloud(3.13*turn(p,0.087*t));
    let fog=vec3f(0.091,0.071,0.179)*sq(cloud);
    let a=turn(p,-penAxis());
    let haze=pin(length(a*vec2f(0.73,1.21))-0.73,0.219);
    let dusting=0.31*dust(p*23.73+vec2f(0.,0.031*t),t);
    let glow=light*(0.891+0.331*s.tone.y+0.271*q.band);
    let f=vec3f(0.011,0.009,0.021)+fog*(1.+haze)+dusting+glow;
    return expose(q,f);
}
