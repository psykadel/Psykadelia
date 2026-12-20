// Trace the outer logarithmic spiral of the same section that Blender
// cuts into the shell. Higher notes and younger chambers share the lip.
const UMBILICUS=vec2f(-0.253,0.289);
fn shellAttitude()->vec3f {
    let t=s.orbit.x;
    let e=edition(76.)*2.399;
    let roll=0.379*sin(0.237*t+e)+0.173*s.diction.w;
    let yaw=0.637*sin(0.319*t+0.731+e)+0.147*s.pose.x;
    let pitch=0.423*cos(0.281*t+e)-0.071-0.211*s.poise.y;
    return vec3f(pitch,yaw,roll);
}
fn coilShell(q:Joint,key:vec3u)->Joint {
    let d=q.p.xy-UMBILICUS;
    let t=s.orbit.x;
    let r=length(d);
    let radius=0.831+0.041*s.pose.z;
    let shift=0.091*sin(0.71*t)+0.129*s.pose.z;
    let angle=shift*(r-0.63);
    let p=vec3f(UMBILICUS+turn(d,angle),q.p.z+0.079);
    let slope=dot(q.n.xy,vec2f(-d.y,d.x))*shift;
    let n=vec3f(turn(q.n.xy-slope*d/max(r,0.001),angle),q.n.z);
    var power=0.051+0.491*radialWake(r*0.71);
    if key.x>=1u && key.x<=3u {
        let u=f32(key.y)/43.;
        let note=pitchLight(f32(key.y));
        let y=0.47+0.49*cos(6.319*u-0.517*t);
        power+=0.147*y+0.649*note+0.391*radialWake(u)+0.19*s.kit.z*sq(u);
    }
    if key.x==5u {power+=0.613*s.lead.z;}
    return rotateJoint(Joint(radius*p,normalize(n),power),shellAttitude());
}
fn spiralPoint(u:f32,z:f32,note:f32)->vec2f {
    let a=-0.39-TAU*1.391*(1.-u);
    let r=1.59*exp(0.188*(a+0.39));
    let wave=(0.491*note+0.241*z)*sqrt(r);
    let point=UMBILICUS+(r+wave)*vec2f(cos(a),sin(a));
    let j=coilShell(Joint(vec3f(point,-0.213*r*z),vec3f(0.,0.,1.),0.),vec3u(4,0,0));
    return j.p.xy/(1.-0.249*j.p.z);
}
fn chambersFold(x:f32,z:f32,note:f32)->Fold {
    let u=0.5+0.5*x;
    return Fold(spiralPoint(u,z,note),0.371+0.461*u,5.171*x+1.071*z);
}
fn chambersOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    return spiralPoint(u,0.71*k,0.113*note+scatter);
}
fn motherOfPearl(p:vec3f,reflection:vec3f,rim:f32,light:vec3f,heat:f32)->vec3f {
    let d=p.xy-UMBILICUS;
    let r=max(length(d),0.019);
    let a=atan2(d.y,d.x);
    let t=s.orbit.x;
    let growth=log(r)/0.188-a;
    let trench=cos(growth+0.71);
    let ripple=sin(9.*growth+2.291*p.z+0.631*sin(7.*a));
    let scales=sin(44.*a+0.71*ripple+4.*growth+1.3*p.z);
    let spec=cos(3.019*ripple+0.751*scales+11.31*p.z+13.*a);
    let polish=sin(2.*growth+1.13*reflection.z+0.531*sin(7.*a+0.71*t)+3.31*p.z);
    let chroma=0.51+0.48*sin(3.03*polish+0.471*ripple+1.173*rim+0.149*t);
    let tint=mix(vec3f(0.043,0.173,0.517),vec3f(0.025,0.769,0.593),chroma);
    let glint=pin(scales+0.439,0.213)*smoothstep(0.17,0.531,r);
    let glaze=mix(vec3f(0.011,0.017,0.043),vec3f(0.031,0.047,0.109),0.57+0.41*trench);
    let glow=vec3f(1.411,0.491,0.127)*sq(pin(spec-0.19,0.273))*glint;
    let flame=vec3f(1.19,0.239,0.083)*pin(polish+0.767,0.137);
    let vein=0.119+0.051*ripple+0.063*scales+0.173*glint;
    let milk=(tint+0.527*flame)*(0.141+0.139*trench+vein+0.813*heat+0.393*rim);
    let deep=1.-smoothstep(0.19,0.561,-p.z);
    let spine=pin(sin(7.*growth+0.479*spec-0.173*t),0.163);
    let star=pin(scales+0.27,0.071)*spine*smoothstep(0.29,0.73,r);
    let pearl=(glaze+milk)*(light+0.227)+glow*(0.431+heat)+0.137*heat;
    let triton=tint*(0.241*spine+0.813*star)*(0.331+1.381*heat);
    return pearl*(0.67+0.619*deep)+triton+star*flame+0.041*tint*(1.-deep);
}
@fragment fn chambers(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,71u);
    if q.gain<=0.{return vec4f(0.);}
    let t=s.orbit.x;
    let p=q.p;
    let core=coilShell(Joint(vec3f(UMBILICUS,0.),vec3f(0.,0.,1.),0.),vec3u(4,0,0));
    let v=p-core.p.xy/(1.-0.249*core.p.z);
    let a=atan2(v.y,v.x);
    let r=length(v);
    let g=weaveCloud(turn(2.731*v,0.131*t-0.713*r));
    let caustic=sin(13.*a-7.3*log(0.091+r)+3.47*g+0.51*t);
    let sparks=dust(turn(21.7*v,-0.089*t+0.29*r),t);
    let jade=vec3f(0.011,0.37,0.537);
    let wine=vec3f(0.371,0.039,0.187);
    let water=mix(jade,wine,0.5+0.483*sin(3.*a+0.117*t));
    let veil=pin(caustic,0.317)*smoothstep(0.173,0.713,r);
    var f=vec3f(0.011,0.003,0.033)+water*sq(g)*(0.53+1.11*veil)+sparks;
    f=inlay(p,71u,f);
    f+=vec3f(1.71,0.913,0.141)*pin(r,0.051)*(0.31+0.571*s.kit.x);
    return expose(q,f/(1.+0.111*f));
}
