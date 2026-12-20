// Lacquer, mist and three folded birds. Mountain layers drift at successively
// higher speeds, leaving the lead bird free to climb with a sung interval.
fn craneHand()->f32 {
    return select(1.,-1.,u32(edition(48.))%2u==1u);
}
fn craneOrigin()->vec2f {
    let t=s.orbit.x;
    return vec2f(0.145+0.19*sin(0.43*t)+0.076*craneHand()*s.poise.w,
        0.105+0.102*sin(0.69*t)+0.155*s.poise.y+0.07*s.melody.y);
}
fn craneStream(x:f32,z:f32)->vec2f {
    let t=s.orbit.x;
    let p=craneOrigin();
    let u=x*1.49-0.03+0.12*z;
    let dip=0.068*sin(3.4*u+0.57*t-4.*z)+0.051*sin(6.8*u-0.38*t+z);
    let trail=p.y-0.34-0.46*z+dip+0.169*sin(1.94*u-t*0.46);
    return vec2f(u*craneHand(),trail);
}
fn paperflightFold(x:f32,z:f32,note:f32)->Fold {
    let p=craneStream(x,z);
    let lift=0.19*cos(4.*x-2.7*z+0.65*s.orbit.x);
    return Fold(p+vec2f(lift,-0.93+0.56*x)*note,0.67+lift,1.9*x-2.3*z+lift);
}
fn paperflightOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    return craneStream(cos(a),0.21+0.16*sin(a)+0.29*k)+vec2f(0.,note+0.128*scatter);
}

// Barycentric coordinates give the foil edge, grain and a shaped specular
// reflection from the same three corners as the articulated paper facet.
fn cranePlane(p:vec2f,a:vec2f,b:vec2f,c:vec2f,hue:vec3f,paper:vec3f,aa:f32)->vec3f {
    let u=b-a;
    let v=c-a;
    let w=p-a;
    let det=u.x*v.y-u.y*v.x;
    let h=vec2f(w.x*v.y-w.y*v.x,u.x*w.y-u.y*w.x)*sign(det);
    let e=vec3f(h.x,h.y,abs(det)-h.x-h.y);
    let dist=e*inverseSqrt(max(vec3f(dot(v,v),dot(u,u),dot(v-u,v-u)),vec3f(0.00001)));
    let d=min(dist.x,min(dist.y,dist.z));
    let uv=h/max(abs(det),0.00001);
    let shine=pin(uv.x+0.29*uv.y-0.37-0.27*sin(s.orbit.x),0.18);
    let bevel=stroke(d,0.001,1.9*aa);
    let ink=hue*(0.68+0.44*uv.y+0.37*shine)+vec3f(1.31,0.69,0.19)*bevel;
    return mix(paper,ink,smoothstep(-aa,aa,d));
}
fn paperBird(p:vec2f,phase:f32,size:f32,bg:vec3f)->vec3f {
    let flap=sin(1.82*s.orbit.y+phase+0.49*s.poise.x);
    let q=turn(p/size,-0.073-0.068*flap-0.122*s.poise.x);
    if abs(q.x)>1.09 || abs(q.y)>1.14 {return bg;}
    let aa=fieldPixel()/size;
    let base=vec2f(0.01,-0.13);
    let shoulder=vec2f(0.17,0.017);
    let tail=vec2f(-0.96,0.13-0.14*flap);
    let head=vec2f(0.78,0.37+0.07*s.gesture.z+0.062*s.poise.x);
    let brow=head+vec2f(-0.024,-0.095);
    let wing=vec2f(-0.42+0.15*flap,0.745+0.26*flap+0.057*s.lead.w);
    let tip=vec2f(-0.69-0.055*flap,-0.531+0.344*flap-0.081*s.tone.x);
    let ruby=vec3f(1.19,0.062,0.057);
    let pearl=vec3f(1.39,1.21,0.84);
    let ink=vec3f(0.107,0.038,0.092);
    let fire=vec3f(1.81,0.51,0.086)*(0.89+0.37*s.kit.y);
    let back=mix(tail,wing,0.46)+vec2f(0.38,-0.289);
    var f=cranePlane(q,base,back,wing,ruby,bg,aa);
    f=cranePlane(q,base,wing,shoulder,pearl,f,aa);
    f=cranePlane(q,base,shoulder,tail,ink,f,aa);
    f=cranePlane(q,shoulder,tail,vec2f(-0.32,0.119),fire,f,aa);
    f=cranePlane(q,base,head,shoulder,pearl,f,aa);
    f=cranePlane(q,base,head,brow,ruby,f,aa);
    f=cranePlane(q,head,brow,head+vec2f(0.256,-0.18),ink,f,aa);
    let elbow=vec2f(-0.39,-0.147+0.18*flap);
    f=cranePlane(q,tip,elbow,shoulder,pearl,f,aa);
    f=cranePlane(q,tip,shoulder,base,fire,f,aa);
    let fleck=noise2(q*vec2f(146.,97.));
    return f+(f-bg)*(0.23*fleck-0.115);
}

fn inkRidge(p:vec2f,n:f32,bg:vec3f)->vec3f{
    let x=p.x+0.019*s.orbit.x*(1.+n*n*1.74)+7.3*n;
    let uv=vec2f(x,9.1*n);
    let h=0.17-n*0.237-0.243*cos(x*2.97)+0.39*(weaveCloud(uv*2.8)-0.5)
        +0.031*(noise2(uv*43.)-0.5);
    let y=h-p.y;
    let grain=weaveCloud(vec2f((x+0.48*y)*26.,y*5.7));
    let line=vec3f(1.12,0.41,0.061)*(0.12+0.85*grain)*pin(y,0.004+0.009*grain);
    let value=0.026+0.35*exp(-1.19*n);
    let stone=mix(vec3f(0.024,0.018,0.077),vec3f(0.284,0.829,0.79),value*(0.48+grain));
    return mix(bg,stone+line+vec3f(0.19,0.079,0.19)*smoothstep(0.02,0.39,y),smoothstep(-0.006,0.006,y));
}
@fragment fn paperflight(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,43u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=q.p*vec2f(craneHand(),1.);
    let cloud=weaveCloud(p*vec2f(1.93,9.7)+vec2f(t*0.097,1.7));
    let sunset=vec2f(-0.62+0.073*sin(0.28*t),0.429+0.086*s.feeling.w);
    let ray=length(p-sunset);
    let d=ray-0.326-0.014*s.tone.x;
    var f=mix(vec3f(0.033,0.013,0.099),vec3f(0.82,0.182,0.083),
        satur(0.83-p.y+0.54*cloud-0.24*ray));
    f+=vec3f(0.97,0.42,0.088)*(0.82*pin(d,0.158)+0.19*pin(d-0.046,0.004));
    f=mix(f,vec3f(1.94,0.387+0.71*cloud,0.105),1.-smoothstep(-0.004,0.005,d));
    f+=vec3f(0.98,0.69,0.279)*smoothstep(0.59,0.73,cloud)*(0.31+q.band);
    f=inkRidge(p,0.,f);
    f=inkRidge(p,1.,f);
    f=inkRidge(p,2.,f);
    f=inkRidge(p,3.,f);
    let lead=craneOrigin();
    f=paperBird(p-lead+vec2f(1.15,-0.24-0.075*sin(t*0.92)),3.7,0.198,f);
    f=paperBird(p-lead+vec2f(0.91,0.009+0.063*cos(t)),1.61,0.327,f);
    f=paperBird(p-lead,0.,0.799,f);
    f+=vec3f(1.63,0.92,0.236)*dust(p*17.+vec2f(t*1.63,-t*0.71),t)*(0.66+s.rhythm2.x);
    return expose(q,f);
}
