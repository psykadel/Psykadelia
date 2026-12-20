// Twenty pairs of folds meet at a single pivot. As the fan closes,
// the creases deepen and turn the original normals toward the hinge.
fn fanOpenness()->f32 {
    let phase=0.125*TAU*s.wheel.z+0.319*s.orbit.x+1.79*edition(68.);
    let breath=smoothstep(-0.91,0.841,cos(phase));
    let drop=0.127*s.pose.z+0.077*s.stereo.y+0.069*s.lead.w;
    return 0.469+0.337*breath+drop+0.053*s.feeling.w;
}
fn fanDirection()->vec3f {
    let t=s.orbit.x;
    let ed=edition(68.);
    let leanBack=0.177*sin(0.27*t-0.813*ed)-0.173;
    let turnTo=0.33*sin(0.391*t+1.73*ed)+0.091*s.pose.x;
    let swing=0.233*cos(0.377*t-1.71*ed)+0.087*s.stereo.x;
    return vec3f(leanBack,turnTo,swing);
}
fn palmHinge()->vec3f {
    return vec3f(0.131*sin(0.283*s.orbit.x+1.61*edition(68.)),-0.669+0.023*s.poise.y,0.);
}
fn openFan(q:Joint,key:vec3u)->Joint {
    var j=q;
    if key.x!=0u {
        let aperture=fanOpenness();
        let deeper=sqrt(max(0.41,1.+2.084*(1.-sq(aperture))));
        let a=atan2(j.p.x,j.p.y);
        let fold=a*(1.-aperture);
        let n=turn(j.n.xy,a);
        let normal=turn(vec2f(n.x/aperture,n.y),fold-a);
        j.p=vec3f(turn(j.p.xy,fold),j.p.z*deeper);
        j.n=normalize(vec3f(normal,j.n.z/deeper));
        if key.x==3u {
            let i=f32(key.y);
            let strike=pin(a-0.091*s.pose.x-2.71*s.marks[2].x+1.27,0.237)*s.marks[3].x;
            j.glow=0.679*pitchLight(i+12.)+1.317*strike+0.29*s.kit.z;
        }
    } else {
        j.glow=0.461*s.rhythm.z+0.73*s.lead.z;
    }
    j=rotateJoint(j,fanDirection());
    j.p=j.p*0.879+palmHinge();
    return j;
}
fn fanCrest(x:f32,z:f32,note:f32)->vec2f {
    let a=1.27*x*fanOpenness();
    let angles=fanDirection();
    let sides=sin(5.*PI*x+3.4*z-0.37*s.orbit.x);
    let r=1.239-0.507*z+0.091*sides*z+0.049*cos(5.*PI*x)+0.681*note;
    let edge=vec3f(sin(a)*r,cos(a)*r,0.081+0.107*z);
    let p=pose(edge,angles.x,angles.y,angles.z)+palmHinge();
    let xy=p.xy/(1.-0.249*p.z);
    let high=max(0.,xy.y-0.737);
    return xy-vec2f(0.,sq(high)/(0.197+high));
}
fn palmetteFold(x:f32,z:f32,note:f32)->Fold {
    return Fold(fanCrest(x,z,note),0.511+0.217*cos(3.31*x),4.113*x+1.27*z);
}
fn palmetteOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    return fanCrest(cos(TAU*u),k,0.177*note+scatter);
}
@fragment fn palmette(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,63u);
    if q.gain<=0.{return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let d=p-palmHinge().xy;
    let a=atan2(d.x,d.y);
    let r=length(d);
    let scarlet=vec3f(1.16,0.063,0.173);
    let cobalt=vec3f(0.111,0.063,0.43);
    let gold=vec3f(1.39,0.819,0.217);
    let mist=weaveCloud(p*vec2f(1.871,3.79)+vec2f(0.073*t,3.19));
    let silk=weaveCloud(vec2f(2.931*p.x+0.073*t,7.37*p.y+1.31*mist));
    let rays=0.511+0.479*sin(31.*a+1.079*r+4.413*silk-0.31*t);
    let fringe=pin(r+0.291*mist-1.391,0.263);
    let airy=0.341+0.771*silk;
    let light=0.137+0.381*sq(rays)+0.279*s.tone.y;
    let vein=pin(silk-0.619+0.091*mist,0.017);
    let edge=pin(r-1.431+0.14*(mist-0.5),0.007);
    let soot=0.77-smoothstep(0.241,1.,mist)*0.531;
    var f=vec3f(0.019,0.003,0.026)+scarlet*light*fringe*airy;
    f+=mix(cobalt,scarlet,0.21*vein+0.619*mist)*sq(silk)*soot;
    f+=gold*(0.079*vein+0.31*edge)*light+gold*dust(24.3*p-vec2f(0.117*t,0.343*t),t);
    let ember=pin(r+0.33*silk-1.811,0.317);
    let maze=sin(17.*a+2.71*sin(6.*a+0.731*t)+3.41*r+4.77*mist+1.327*s.chord.y);
    let coat=pin(maze-0.64+0.191*cos(79.*r+1.17*t),0.087);
    f+=mix(scarlet,gold,sq(mist))*ember*(0.061*sq(maze)+0.29*coat*silk);
    f+=scarlet*0.731*sq(mist)*pin(r,0.46);
    f*=0.69+0.361*s.chapter.w;
    f=inlay(p,63u,f);
    f+=gold*pin(r,0.041)*(0.27+0.811*s.kit.x);
    return expose(q,f);
}
