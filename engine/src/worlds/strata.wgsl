// A moving relief print. Broad sandstone benches and eroded spires pass
// at different speeds, while a continuous cut follows the sounding line.
fn mesaWave(x:f32,k:f32)->f32 {
    let t=s.orbit.x;
    return 0.109*sin(2.33*x+0.43*t+1.7*k)+0.093*cos(5.11*x+1.7*k-0.219*t);
}
fn mesaEdge(x:f32,z:f32)->vec2f {
    let flow=1.527*x+0.169*z*sin(0.217*s.orbit.x);
    let fold=0.051*cos(12.71*x-0.573*s.orbit.x+3.29*z);
    return vec2f(flow,mesaWave(flow,z)-0.179-0.491*z+fold);
}
fn strataFold(x:f32,z:f32,note:f32)->Fold{
    let p=mesaEdge(x,z);
    return Fold(p+vec2f(0.167,1.13)*note,0.611+0.171*x,4.69*x+1.07*z);
}
fn strataOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let a=TAU*u;
    return mesaEdge(cos(a),0.393+0.321*sin(a))+vec2f(scatter,0.17*note+0.04*k);
}
fn canyonWall(p:vec2f,size:vec2f,rough:f32)->vec2f{
    let y=p.y;
    let h=y/size.y;
    let ledge=0.011*floor(max(0.,0.61-h)*8.);
    let foot=max(0.,0.53-h);
    let base=foot*(0.31+foot*0.47);
    let shales=0.015*sin(27.*y+size.x*29.)+rough*0.037;
    let tilt=p.x-0.031*cos(7.*y)-0.097*(y-0.17);
    let flank=abs(tilt)-size.x-base+0.091*y-ledge+shales;
    let crown=max(flank,y-size.y+0.021*rough+0.051*tilt);
    let cap=max(flank-0.027,abs(y-size.y+0.031+0.051*tilt)-0.031+rough*0.009);
    let lit=smoothstep(0.21,0.29,(tilt+shales*0.69)/max(0.029,size.x+base));
    return vec2f(min(crown,cap),lit);
}
@fragment fn strata(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,60u);
    if q.gain<=0.{return vec4f(0.);}
    let t=s.orbit.x;
    let ed=edition(65.);
    let p=q.p*vec2f(select(1.,-1.,u32(ed)%2u==1u),1.);
    let aa=fieldPixel();
    let sun=vec2f(0.249+0.161*sin(0.31*t+1.317*ed),0.391+0.081*s.poise.y);
    let ink=vec3f(0.061,0.013,0.061);
    let orange=vec3f(1.117,0.237,0.053);
    let lemon=vec3f(1.461,0.796,0.227);
    let peach=vec3f(1.031,0.503,0.31);
    let sea=vec3f(0.051,0.387,0.447);
    let d=p-sun;
    let r=length(d);
    let a=atan2(d.y,d.x);
    let rough=noise2(p*53.31)-0.5;
    let grain=noise2(p*vec2f(197.,267.));
    let bend=0.081*sin(3.*a-t*0.41)+0.061*cos(2.*a+0.631*t);
    let echo=(r+bend)*7.33-0.25*s.wheel.z;
    let ray=cos(17.*a+2.17*sin(9.*r-0.49*t)+0.263*t);
    let split=0.111+0.269*smoothstep(-0.071,0.071,ray);
    let wisps=weaveCloud(3.17*d+0.71*bend+vec2f(0.081*t,-0.51*t));
    let outline=cos(TAU*(echo+0.039*rough+0.31*wisps));
    let ribbon=0.53+0.47*cos(11.*a+5.17*wisps+0.37*t+3.31*r);
    var f=mix(orange*0.619,sea*0.34,smoothstep(-0.13,0.73,p.y));
    f=mix(f,ink,0.391+0.319*split+0.181*outline);
    let radius=0.327+0.029*s.tone.x+0.041*s.chapter.w;
    let halo=pin(r-radius,0.107+0.14*ribbon*wisps);
    f+=lemon*(0.297+0.87*wisps)*halo*(0.613+ribbon*0.491);
    f+=sea*wisps*wisps*(0.117+0.739*ribbon)*pin(outline,0.213);
    f+=peach*dust(d*29.+0.031*t,t);
    let eclipse=0.063+0.027*sin(0.371*t+ed);
    let disk=length(d-vec2f(eclipse,0.041*cos(0.417*t)));
    let solar=ink*0.211+sea*0.17*wisps*wisps+orange*0.39*pin(r-radius,0.029);
    f=mix(f,solar,1.-smoothstep(radius-aa,radius+aa,disk));
    f+=peach*(0.641*pin(disk-radius-0.006,0.006)+0.171*pin(disk-radius,0.016));
    for(var i=0;i<3;i++){
        let k=f32(i);
        let base=0.031-0.349*k+0.49*mesaWave(p.x,k);
        let v=p+vec2f(t*(0.016+0.037*k)+2.311*k+ed,-base+0.281);
        let cell=floor(v.x/3.93+0.5);
        let seed=seedAt(vec2f(cell,k));
        let px=v.x-3.93*cell;
        let high=0.716+0.436*seed+0.061*s.pose.w;
        let top=canyonWall(vec2f(px+0.793,v.y),vec2f(0.169+0.143*seed,high),rough);
        let hoodoo=canyonWall(vec2f(px+0.547,v.y),vec2f(0.109,high*0.831),rough);
        let spire=canyonWall(vec2f(px-0.731,v.y),vec2f(0.157,high*(0.713+0.63*seed)),rough);
        let rock=min(min(top.x,hoodoo.x),spire.x);
        let y=v.y-0.049*sin(v.x*7.+0.36*t)-0.059*sin(3.721*v.x);
        let canyon=min(rock,y+0.043*rough);
        let lit=select(select(hoodoo.y,top.y,top.x<=hoodoo.x),1.-spire.y,spire.x<=rock);
        let shade=0.546-0.474*lit;
        let hue=mix(orange,ink,0.143+0.361*k);
        let ledge=fract(16.13*y+0.019*rough+0.17*sin(5.34*px)+0.117*k);
        let line=0.613+0.221*smoothstep(0.51,0.57,ledge);
        let face=mix(hue,ink,shade)*line;
        let facet=cos(43.17*px+0.313*floor(v.y*13.4)+rough*0.451);
        let hatching=0.51+0.491*smoothstep(0.36,0.71,facet);
        let etch=0.173*pin(ledge-0.131,0.079)*hatching;
        let warm=(face+peach*etch+lemon*0.164*lit*hatching)*(1.-0.33*k);
        f=mix(f,warm,1.-smoothstep(-aa,aa,canyon));
        f+=lemon*(0.136+0.32*s.kit.y)*pin(canyon,0.009);
    }
    let ground=mesaWave(p.x,0.5)-0.741;
    let edge=p.y-ground+0.031*rough;
    let smoke=weaveCloud(vec2f(p.x*3.31+0.271*t,p.y*7.761+0.71*wisps));
    f+=sea*pin(p.y-ground-0.123,0.197)*sq(smoke)*(0.437+q.band);
    f=mix(f,ink+sea*0.113,1.-smoothstep(-aa,aa,edge));
    f+=peach*0.37*pin(edge,0.006);
    return expose(q,f*(0.91+0.191*grain));
}
