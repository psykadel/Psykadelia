// An isometric sequencer. Each row has its own vanishing point at infinity.
// Enumerate the short run of rows that can cover this pixel, nearest first.
fn switchSide()->f32 {
    return select(1.,-1.,u32(edition(49.))%2u==1u);
}
fn switchRail(x:f32,z:f32)->vec2f {
    let t=s.orbit.x;
    let u=1.52*x;
    let v=1.2*(z-0.36)+0.177*sin(0.64*t+1.7*x);
    let w=0.52*(abs(u+0.46*sin(t*0.49))-0.748);
    return vec2f(u*switchSide(),v+w);
}
fn switchyardFold(x:f32,z:f32,note:f32)->Fold{
    let p=switchRail(x,z);
    return Fold(p+vec2f(sign(x)*switchSide()*0.22,1.13)*note,
        0.611+0.17*cos(4.*x-2.*z),3.*x-1.+1.9*z);
}
fn switchyardOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let a=u*TAU;
    return switchRail(cos(a),0.51+0.5*sin(a))+vec2f(0.,note+0.119*k+0.24*scatter);
}
struct SwitchBlock { pos:vec2f, key:f32, light:f32, lift:f32 }
fn switchBlock(p:vec2f,r:f32,scroll:vec2f)->SwitchBlock {
    let c=floor((p.x-r+1.)*0.5);
    let w=c*2.+r;
    let h=seedAt(vec2f(c,r));
    let u=0.5+0.47*sin(w*0.327-r*0.21+edition(49.)*1.71);
    // The camera can travel for hours. Keep both banks of the shock
    // wave relative to the listener, even as the blocks scroll away.
    let local=vec2f(w,r+2.)-scroll;
    let rail=local.y-abs(local.x)+3.86-2.27*s.pose.x;
    let note=height(u*127.,0);
    let pulse=radialWake(0.106*(local.x-2.91*s.stereo.x));
    let lane=pin(rail,1.63);
    let running=0.5+0.5*cos(1.52*local.x-PI*s.wheel.y);
    let level=satur(0.78*note+0.51*pulse+0.19*s.kit.z*h+lane*(0.36+0.29*running));
    let elevation=0.14+1.2*h+2.82*level+0.77*lane;
    return SwitchBlock(p-vec2f(w,r+elevation),h,level,elevation);
}
fn switchPaint(b:SwitchBlock,aa:f32)->vec3f{
    let p=b.pos;
    let x=abs(p.x);
    let edge=1.-x;
    let lid=edge-abs(p.y);
    let north=mix(vec3f(0.284,0.038,0.431),vec3f(0.063,0.714,0.717),b.key);
    let fire=mix(vec3f(1.91,0.098,0.28),vec3f(2.31,1.13,0.17),b.key);
    let beat=smoothstep(0.17,0.91,b.light);
    let dye=mix(north,fire,beat);
    let lane=step(0.5,p.x+0.5);
    let wall=dye*(0.079+0.27*lane)*(0.47+0.53*exp(min(0.,0.46*p.y)));
    let slats=stroke(fract(2.13*(p.y+edge))-0.5,0.044,aa*2.1);
    let slot=slats*smoothstep(0.08,0.17,x)*smoothstep(0.071,0.17,edge);
    let dash=0.5+0.5*cos(7.4*x+5.7*b.key-2.8*s.orbit.x);
    let gild=vec3f(1.47,0.718,0.18);
    var stone=wall+slot*dye*(0.043+0.54*b.light*dash);
    stone+=gild*pin(p.y+edge+0.15,0.037)*(0.16+0.76*beat);
    let glaze=smoothstep(-aa,aa,lid);
    let gleam=pin(lid-0.148,0.038)+0.37*pin(lid-0.31,0.029);
    let core=cos(5.3*p.x+4.62*p.y+7.3*b.key);
    let raised=0.39+0.14*b.lift+0.14*core;
    stone=mix(stone,dye*raised+gleam*(0.21+beat)*gild,glaze);
    return stone+dye*(0.16+0.55*b.light)*pin(lid,0.037);
}
@fragment fn switchyard(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,44u);
    if q.gain<=0.{return vec4f(0.);}
    let t=s.orbit.x;
    let p=vec2f(switchSide()*q.p.x,q.p.y+0.037*sin(3.91*q.p.x-0.6*t));
    let k=1.+0.117*cos(0.337*t+edition(49.));
    let scroll=vec2f(0.73,-0.73)*t;
    let xy=p*vec2f(5.84,10.72)*k+scroll;
    let row0=floor(xy.y);
    let aa=fieldPixel()*10.7*k;
    var cover=0.;
    var f=vec3f(0.);
    for(var i=6;i>=-2;i--){
        let b=switchBlock(xy,row0-f32(i),scroll);
        let d=1.-abs(b.pos.x)-b.pos.y;
        if d < -aa {continue;}
        let opacity=smoothstep(-aa,aa,d);
        f+=switchPaint(b,aa)*(1.-cover)*opacity;
        cover+=(1.-cover)*opacity;
        if cover>=0.9999 {break;}
    }
    let depth=0.17+0.67*pin(p.y+0.19-0.59*abs(p.x),0.53);
    return expose(q,f*depth+vec3f(0.03,0.007,0.061));
}
