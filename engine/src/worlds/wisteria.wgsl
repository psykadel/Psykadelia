// Descending florets unfold on the chromatic pitches. Their reflections
// and the sweep of the trellis share the same low, slow wind.
fn arborBreeze(y:f32)->f32 {
    let t=s.orbit.x;
    return (1.1-y)*(0.076*sin(0.73*t-1.74*y)+0.128*s.pose.x+0.067*s.poise.w);
}
fn petalBrook(x:f32,z:f32)->vec2f {
    let phase=0.53*s.orbit.x;
    let u=1.41*x;
    let v=0.102*sin(4.31*u-phase-5.1*z)+0.21*cos(2.7*u+phase+4.12*z);
    return vec2f(u+0.13*arborBreeze(v)-0.42*z*sin(phase+1.6*u),
        -0.37+v+0.52*z+0.19*x*x);
}
fn wisteriaFold(x:f32,z:f32,note:f32)->Fold{
    let p=petalBrook(x,z);
    let a=0.67*cos(4.1*x+z*2.6-0.53*s.orbit.x);
    return Fold(p+vec2f(sin(a),cos(a))*note,0.59+0.21*sin(5.37*x+4.17*z),4.2+x-z*2.9);
}
fn wisteriaOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    let r=0.26*(1.-cos(2.*a))+0.053*k;
    return petalBrook(cos(a)*0.94,r)+vec2f(0.,0.086*sin(a)+note*0.27+scatter);
}
fn wisteriaSpray(p:vec2f,scale:f32,layer:f32,bg:vec3f)->vec3f{
    let t=s.orbit.x;
    let swerve=arborBreeze(p.y);
    let u=(p.x-swerve*(0.43+0.23*layer))*scale+layer*9.41;
    let stalk=floor(u+0.5);
    let seed=seedAt(vec2f(stalk,2.91+layer));
    let key=fract(seed*67.3);
    let side=smoothstep(0.16,1.31,abs(p.x-0.19*cos(t*0.38)));
    let branch=0.412+0.34*seed-0.89*side+0.147*sin(2.31*p.x+layer+edition(52.));
    let endY=branch-0.23*key;
    let span=(p.y-endY)*scale;
    if span < -0.369 {return bg;}
    let tone=pitchLight(floor(key*12.));
    let gain=(0.31+0.64*tone+0.17*s.kit.z)*(0.46+0.19*layer);
    let twist=2.64*span+TAU*key+0.53*t;
    let x=u-stalk+0.067*sin(twist);
    let taper=smoothstep(-0.34,3.7,span);
    let y=span*1.93+0.31*seed;
    let interval=floor(y);
    let phase=2.4*interval+19.1*seed+0.43*t;
    let sprout=0.5+0.5*cos(phase);
    // A pair of curled petals clasp a drooping centre. Offset whole
    // blossoms rather than jittering the outlines as the stem swings.
    let coord=vec2f(x-0.082*taper*sin(phase),(fract(y)-0.5)*0.656);
    let petal=turn(vec2f(abs(coord.x)-0.107,coord.y-0.057),0.946+0.49*sprout);
    let radius=(0.47+0.51*taper)*(0.87+0.18*sprout+0.097*tone);
    let wing=oval(petal,vec2f(0.134,0.213)*radius);
    let keel=oval(coord+vec2f(0.,0.078),vec2f(0.079,0.191)*radius);
    let dist=min(wing,keel);
    let aa=scale*fieldPixel();
    let flower=(1.-smoothstep(-aa,aa,dist))*smoothstep(-0.087,0.22,span);
    let lit=0.51+0.49*sin(twist+0.38*s.orbit.y);
    let ink=mix(vec3f(0.23,0.046,0.381),vec3f(0.88,0.237,0.977),lit);
    let ivory=vec3f(1.76,1.24,1.96);
    let pearl=pin(wing,0.032+aa)*0.56+0.48*pin(petal.x,0.041)*sprout;
    let nectar=vec3f(1.71,0.931,0.129)*pin(length(coord),0.052);
    let bloom=mix(ink,ivory,satur(0.79*pearl+0.36*tone))+nectar;
    let green=vec3f(0.076,0.429,0.297)*pin(x,0.018+aa);
    let droplet=pin(length(vec2f(x,span+0.094)),0.057);
    let bud=vec3f(1.62,0.97,1.36)*droplet*(0.44+1.7*tone+0.68*lit);
    return mix(bg+green,bloom*gain,flower)+bud;
}
fn wisteriaLights(p:vec2f,layer:f32)->vec3f {
    let uv=p*(2.73+1.19*layer)+vec2f(11.7*layer-0.117*s.orbit.x,-0.22*s.orbit.x);
    let id=floor(uv);
    let h=seedAt(id);
    let d=fract(uv)-0.5;
    let v=d+0.56*(fract(h*vec2f(7.31,11.7))-0.5);
    let lantern=oval(v,vec2f(0.092,0.127));
    let glow=pin(length(v),0.181);
    let shade=(1.-smoothstep(-0.013,0.012,lantern))*(0.71+0.18*cos(v.y*141.));
    let hot=vec3f(2.69,0.84,0.146);
    let mask=(1.-smoothstep(0.33,0.5,max(abs(d.x),abs(d.y))))*smoothstep(0.66,0.92,h);
    return hot*mask*(shade+0.61*glow)*(0.53+0.39*s.dynamics.y+0.67*pitchLight(h*12.));
}
@fragment fn wisteria(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,47u);
    if q.gain<=0.{return vec4f(0.);}
    let t=s.orbit.x;
    var p=q.p;
    let pond=max(-0.429-p.y,0.);
    let ripples=noise2(p*vec2f(14.1,106.7)+t*vec2f(0.37,2.3))-0.5;
    if pond>0. {
        p.y+=2.*pond;
        p+=vec2f(0.39,0.12)*ripples*sqrt(pond)*(1.+0.53*radialWake(p.x));
    }
    let breeze=arborBreeze(p.y);
    let m=vec2f(p.x-breeze,0.381*p.y);
    let fog=weaveCloud(m*2.71+0.11*t);
    let forest=weaveCloud(m*vec2f(14.7,1.7));
    let distant=vec3f(0.067,0.011,0.161)+vec3f(0.043,0.63,0.594)*fog*forest;
    let hollow=pin(m.x+0.21,0.52)*pin(p.y+0.13,0.37);
    var f=distant+vec3f(0.16,0.67,0.651)*hollow*fog;
    f+=wisteriaLights(p,1.)+0.37*wisteriaLights(p,2.);
    f=wisteriaSpray(p,13.7,1.,f)*0.64;
    f=wisteriaSpray(p,8.1,2.,f);
    f+=vec3f(0.47,0.79,0.29)*dust(m*26.,t)*2.1;
    f=wisteriaSpray(p,4.91,3.,f);
    f+=wisteriaLights(p,0.);
    if pond>0. {f=f*vec3f(0.52,0.59,0.84)*(0.91+ripples)+vec3f(0.089,0.044,0.151)*ripples;}
    return expose(q,max(vec3f(0.),f));
}
