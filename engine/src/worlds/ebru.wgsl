// Ebru. Read back through successive combings to find the pigment
// that was under the paper. A tine moves paint parallel to its track
// by an amount that dies off exponentially on both sides.
fn ebruAngle()->f32 {
    return 0.19*sin(0.173*s.orbit.x+1.39*edition(192.))+0.17*s.pose.x;
}
fn ebruFold(x:f32,z:f32,note:f32)->Fold {
    let t=s.orbit.x;
    let d=cos(9.31*x+0.41*t+1.37*z);
    let plume=0.57*d/(1.31-0.61*d*d);
    let y=0.33*plume-0.37+0.47*note+0.73*z;
    let v=turn(vec2f(x*1.79,y),ebruAngle());
    return Fold(v,0.57-0.31*z,4.31*x+1.37*z);
}
fn ebruOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let x=(u-0.5)*3.71;
    let y=0.47+0.17*cos(7.31*x-0.39*s.orbit.x)+0.19*k+0.39*note+scatter;
    return turn(vec2f(x,y),ebruAngle());
}
// Opposing teeth, rounded where the stylus enters the bath.
// Carry the local slope so the fine gold veins can fade at distance.
fn ebruComb(d:f32)->vec2f {
    let x=fract(0.5*d)*2.-1.;
    let a=abs(x);
    let r=sqrt(x*x+0.011);
    let v=sqrt(sq(1.-a)+0.011);
    let f=exp(-3.31*r);
    let g=exp(-3.31*v);
    return vec2f(f-g,-3.31*(f*x/r+g*(1.-a)*sign(x)/v));
}

fn ebruDrop(p:vec2f,centre:vec2f,r:f32)->vec2f {
    let diff=p-centre;
    let d=dot(diff,diff);
    return centre+diff*sqrt(max(0.,1.-r*r/max(d,0.00001)));
}

@fragment fn ebru(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,187u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let aa=fieldPixel();
    let p=turn(q.p,-ebruAngle());
    let editionId=edition(192.);
    let phase=0.27*t+2.71*editionId;
    let pan=tanh(p.x);
    let wake=front(0u,vec4f(abs(p.x)*0.47),0.29,0.51,pan);
    let tide=front(2u,vec4f(abs(p.y)*0.61),0.31,0.37,pan);
    let leaf=front(4u,vec4f(0.37*length(p)),0.23,0.27,pan);
    let paper=weaveCloud(89.31*p);
    let tall=4.31+0.43*sin(phase);
    let rack=2.11+0.53*cos(phase*0.71);
    let comb=0.279+0.11*cos(phase)+0.071*s.lead.z;
    let drag=0.29+0.13*sin(0.41*t);
    // A stylus turns circles through the wet print. Vary the angle
    // with radius but leave the radius (and the area) unchanged.
    let first=vec2f(0.57*sin(0.37*phase),0.13*cos(phase));
    let secondEye=vec2f(-0.73*cos(0.57*phase),-0.39*sin(phase));
    let r1=pin(length(p-first),0.39);
    let rotated=first+turn(p-first,(2.91+1.39*sin(phase))*r1);
    let r2=pin(length(rotated-secondEye),0.37);
    let bath=secondEye+turn(rotated-secondEye,-3.71*r2);
    let swerve=0.19*sin(3.31*bath.y+0.71*phase);
    let x=bath.x+swerve;
    let rake=ebruComb(tall*x+0.71*sin(phase));
    let y=bath.y-comb*rake.x;
    let second=ebruComb(rack*y-0.27*t);
    let l=x+drag*second.x;
    let crosswise=ebruComb(4.73*l+phase);
    let stretch=0.13+0.071*sin(0.31*t);
    let v=vec2f(l,y+stretch*crosswise.x);
    let a=-comb*tall*rake.y;
    let b=drag*rack*second.y;
    let d=stretch*4.73*crosswise.y;
    let remap=vec2f(1.+a*b,b);
    let skew=vec2f(a,1.)+d*remap;
    let blur=aa*max(length(remap),length(skew))*(1.+1.37*max(r1*(1.-r1),r2*(1.-r2)));
    let lake=vec3f(0.013,0.23,0.37);
    let plum=vec3f(0.31,0.009,0.091);
    let iris=vec3f(0.047,0.039,0.31);
    let jade=vec3f(0.017,0.69,0.51);
    let ochre=vec3f(0.91,0.21,0.013);
    let yellow=vec3f(1.51,0.71,0.039);
    let milk=vec3f(1.37,1.13,0.91);
    let ink=vec3f(0.003,0.019,0.031);
    // The last drop displaces all older pigment. Rewind by subtracting
    // its area, keeping the paint inside that disc on the surface.
    var u=v;
    var c=vec3f(0.);
    var clear=1.;
    for(var i=0;i<7;i++) {
        let n=f32(i);
        let row=2.37*n+0.173*phase;
        let centre=vec2f(0.39*(n-3.),0.53*sin(row));
        let delta=length(u-centre);
        let r=0.29+0.069*sin(phase+n*2.31);
        let margin=delta-r;
        let fall=1.-smoothstep(-blur,blur,margin);
        let rose=0.5+0.49*cos(3.71*n+phase);
        let drop=mix(plum,iris,rose);
        let hue=mix(jade,ochre,rose);
        let ring=pin(delta-0.61*r,0.023+blur);
        let inside=mix(drop,hue,(1.-smoothstep(-blur,blur,delta-r*0.41)));
        let rim=pin(margin,blur+0.011)*0.011/(blur+0.011);
        let gild=pin(delta-0.79*r,blur+0.007)*0.007/(blur+0.007);
        let colour=inside+ring*drop*0.53+milk*gild*0.43+yellow*rim*(0.49+leaf);
        c+=clear*fall*colour;
        clear*=1.-fall;
        u=ebruDrop(u,centre,r);
    }
    let ripple=11.*u.y+2.17*sin(3.31*u.x+phase);
    let band=sin(ripple);
    let surface=mix(lake,ink,smoothstep(-0.27,0.27,band));
    let foil=pin(sin(2.*ripple),0.119+blur*19.)*0.119/(0.119+blur*19.);
    c+=clear*(surface+yellow*foil*(0.71+leaf));
    let thread=pin(rake.x,0.041)*pin(second.x,0.17);
    let bloom=height(127.*satur(0.47+0.31*p.x),0);
    c*=0.39+0.49*paper+0.47*bloom+0.53*wake+0.57*tide;
    c+=milk*thread*(0.13+0.39*leaf)*paper;
    return expose(q,c);
}
