// Read the last drops in reverse. When a circle of radius R spreads,
// the surrounding ink preserves area: r_old² = r_new² - R². No evolving
// framebuffer, so a long held note never blurs the fine edges away.
struct SumiWash {
    p:vec2f, band:f32, spot:f32, stain:f32
}
fn sumiAxis()->f32{
    return 0.247*cos(0.149*s.orbit.x+1.713*edition(88.))+0.139*s.poise.x;
}
fn sumiRun(x:f32)->f32 {
    let t=s.orbit.x;
    return 0.27*sin(3.317*x+0.37*t)+0.131*cos(1.77*x-0.419*t+edition(88.));
}
fn sumiQuill(x:f32,z:f32,note:f32)->vec2f {
    let t=s.orbit.x;
    let bend=sin(5.719*x+1.141*z+0.371*t);
    let sway=sin(3.17*x-0.371*t+5.311*z);
    let run=1.451*x+0.23*bend+0.189*z*sway;
    let lift=0.137*cos(7.*x+0.27*t)+0.419*z*sway;
    let trace=vec2f(run-note*0.59*bend,sumiRun(run)-0.119+lift+0.853*note);
    return turn(trace,sumiAxis());
}
fn sumiFold(x:f32,z:f32,note:f32)->Fold {
    return Fold(sumiQuill(x,z,note),0.713+0.247*cos(5.17*x-2.11*z),3.67*x+3.11*z);
}
fn sumiOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    return sumiQuill(2.*u-1.,0.53+0.37*cos(TAU*k),scatter+0.19*note);
}
fn sumiDrop(w:SumiWash,at:vec2f,radius:f32,id:f32)->SumiWash{
    if w.spot>0. {return w;}
    let d=w.p-at;
    let d2=dot(d,d);
    let under=d2-radius*radius;
    let old=at+d*sqrt(max(under,0.)/max(d2,0.00001));
    let unit=sqrt(d2)/radius;
    let rim=pin(unit-1.,0.017);
    let rings=unit*(1.93+3.79*unit);
    let inside=under<0.;
    return SumiWash(old,select(w.band,rings,inside),select(0.,id,inside),
                    w.stain+rim);
}
// A comb through a gently rippled surface. Undo the ripple after the
// stroke. This sweeps the deposited lines into very different fan shapes.
fn sumiRake(p:vec2f,time:f32)->vec2f{
    let tilt=0.161*sin(0.519*time+edition(88.));
    let v=turn(p,tilt);
    let x=v.x+0.079*sin(4.397*v.y-0.37*time);
    let stripe=cos(10.597*x+0.17*time);
    let trace=pin(1.-abs(stripe),0.213);
    let tooth=0.5+0.5*sin(2.71*x+time*0.23);
    let raking=0.081+0.051*s.poise.z+0.047*cos(0.37*time);
    let rake=mix(stripe,trace*stripe,0.47)*raking*(0.51+0.93*tooth);
    let y=v.y+rake;
    return turn(vec2f(x-0.079*sin(4.397*y-0.37*time),y),-tilt);
}

@fragment fn sumi(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,83u);
    if q.gain<=0. {return vec4f(0.);}
    let time=s.orbit.x;
    let t=time+edition(88.)*4.11;
    let a=turn(q.p,-sumiAxis());
    let river=a.y-sumiRun(a.x);
    let source=vec2f(a.x+0.069*sin(3.1*a.y+t*0.31),river);
    let swept=sumiRake(source,t);
    let swirl=swept-vec2f(0.137*sin(0.173*t),0.19*cos(0.11*t));
    let spin=1.731*pin(length(swirl),0.63)*sin(0.237*t);
    let b=turn(swirl,spin)-swirl+swept;
    let drag=weaveCloud(2.319*b+0.091*t)-0.5;
    let p=b+vec2f(0.073,0.131)*drag;
    let lo=vec2f(-0.821+0.117*sin(t*0.31),0.33+0.13*cos(t*0.379));
    let hi=vec2f(0.817+0.079*cos(t*0.27),-0.361+0.151*sin(0.351*t));
    let bassSize=0.457+0.043*s.poise.z+0.083*cos(0.241*t);
    let midSize=0.39+0.063*cos(0.369*t+0.31);
    // Preserve the tail of one ring when the next stroke lands.
    let bass=(p-lo)/bassSize;
    let snare=(p-hi)/midSize;
    let low=front(0u,vec4f(length(bass)*0.429),0.163,0.541,-0.41);
    let high=front(2u,vec4f(length(snare)*0.437),0.171,0.357,0.43);
    let wake=satur(low+high);
    let pushed=p-0.061*(low*bass+high*snare)*s.transport.w;
    var w=SumiWash(pushed,0.,0.,0.);
    w=sumiDrop(w,lo,bassSize,1.);
    w=sumiDrop(w,hi,midSize,2.);
    w=sumiDrop(w,vec2f(0.297+0.189*cos(t*0.147),0.617),0.421+0.031*s.poise.y,3.);
    w=sumiDrop(w,vec2f(-0.437,-0.617+0.179*sin(t*0.173)),0.391,4.);
    w=sumiDrop(w,vec2f(1.401,0.39),0.471,5.);
    let r=length(w.p*vec2f(0.79,1.)+0.241);
    let field=select(5.117*r+0.029*sin(41.*w.p.x),w.band,w.spot>0.);
    let phase=field-0.379*t+0.073*sin(field*3.11+0.31*t)-0.031*wake;
    let foot=clamp(fwidth(phase),0.001,1.);
    let sharp=1.-smoothstep(0.14,0.511,foot);
    let ink=0.5+0.5*cos(TAU*phase)*sharp;
    // Hold the total light in a fine line close to constant
    // instead of letting it flare when it narrows in projection.
    let width=sqrt(0.041*0.041+0.37*foot*foot);
    let seam=pin(fract(phase+0.131)-0.5,width)*(0.043/width)*sharp;
    let wash=pin(fract(phase*2.931)-0.5,0.039+1.39*foot)*sq(sharp);
    let garnet=vec3f(1.17,0.101,0.039);
    let jade=vec3f(0.021,0.713,0.579);
    let gold=vec3f(1.73,0.91,0.237);
    let deep=vec3f(0.027,0.029,0.143);
    let flow=0.51+0.49*sin(1.971*w.spot+field*0.617+0.273*t+0.71*s.chord.x);
    let stain=mix(jade,garnet,smoothstep(0.31,0.68,flow));
    // As the comb folds one streak under another, unresolved
    // flakes of gold leaf become a continuous metallic sheen.
    let span=fwidth(p);
    let scale=max(span.x,span.y);
    let flakes=mix(noise2(137.*p),0.5,smoothstep(0.351,1.21,137.*scale));
    let grain=mix(noise2(361.*p),0.5,smoothstep(0.351,1.21,361.*scale));
    let leaf=flakes+0.21*grain;
    let gloss=0.27+0.73*noise2(2.117*p+0.037*t);
    // A well of dark ink underneath the quill keeps even a crimson
    // line readable as the pigment under it cycles through scarlet.
    let u=(a.x-0.159*sin(3.937*a.x+0.371*time))/1.451;
    let track=river+0.043-0.121*cos(7.*u+0.27*time);
    let trough=abs(track);
    let channel=smoothstep(0.119,0.67,trough);
    let edge=mix(0.811,channel,1.-smoothstep(1.19,1.79,abs(a.x)));
    let lace=sq(1.-pin(ink-0.53,0.19));
    let black=mix(deep,stain,0.093+0.81*smoothstep(0.237,0.791,ink));
    var c=black*(0.291+0.531*gloss+0.171*wash);
    c+=gold*(seam*(0.29+1.19*sq(leaf))+0.53*w.stain);
    c+=stain*(0.071+0.29*s.lead.y)*wash;
    c*=0.039+0.751*edge;
    let depth=0.173+0.471*gloss;
    c+=deep*(0.091+0.29*lace)*(1.-edge);
    c+=gold*seam*depth*(0.053+0.177*edge);
    c+=gold*wake*(0.191+0.581*edge);
    c+=dust(p*28.,t)*(0.27+s.kit.z)*gold;
    return expose(q,c/(1.+0.27*c));
}
