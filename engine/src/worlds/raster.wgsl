// A deflected colour raster. Adjacent banks of horizontal phosphor
// read the left and right channels. Each reflected bar samples an
// older column of the spectral history.
fn rasterSlope()->f32 {
    return 0.13*sin(0.27*s.orbit.x+2.71*edition(171.))+0.073*s.poise.x;
}
fn rasterSpine(y:f32)->f32 {
    let a=2.73*y+0.21*s.orbit.x;
    return 0.19*sin(a)+0.067*sin(3.*a);
}
fn rasterFold(x:f32,z:f32,note:f32)->Fold {
    let y=1.13*x;
    let curl=0.53+0.39*cos(5.61*y+0.29*s.orbit.x);
    let u=rasterSpine(y)+z*curl+0.79*note;
    return Fold(turn(vec2f(u,y),rasterSlope()),0.51-0.19*z,5.1*x+1.37*z);
}
fn rasterOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let y=2.37*(u-0.5);
    let x=rasterSpine(y)-0.23-0.29*k-0.17*note+scatter;
    return turn(vec2f(x,y),rasterSlope());
}
fn rasterMask(p:vec2f,t:f32)->f32 {
    let a=abs(p.y);
    let y=abs(a-0.41);
    let lead=0.63+0.091*sin(0.69*t);
    let wedge=abs(p.x)+y*1.67-lead;
    let slice=0.13-abs(p.x-0.31*sin(3.71*p.y+0.27*t));
    let cut=max(wedge,slice);
    let eye=abs(max(abs(p.x)*0.79,abs(p.y))-0.79)-0.019;
    return min(cut,eye);
}

@fragment fn raster(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,166u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=turn(q.p,-rasterSlope());
    let aa=fieldPixel();
    let row=floor(p.y*17.);
    let key=seedAt(vec2f(row,71.19));
    let y=(row+0.5)/17.;
    let u=0.51+0.47*sin(2.071*y);
    let k=u*255.;
    let j=u32(k);
    let wave=mix(bands.waveform[j],bands.waveform[j+1u],fract(k));
    let strip=0.5+0.5*cos(3.73*row+0.51*t);
    let air=front(4u,vec4f(0.57*abs(y)),0.23,0.23,0.);
    let beat=front(0u,vec4f(0.37*abs(p.x)),0.27,0.47,0.);
    let reach=0.21*pow(strip,5.)+0.071*air;
    let phase=0.73*t+13.*key;
    let drift=reach*sin(phase)+0.029*(wave.x-wave.y);
    let bend=0.071*sin(7.41*p.y+0.53*t);
    let x=p.x+drift+bend;
    let side=sign(x);
    let v=vec2f(x,p.y)+vec2f(0.043*s.melody.y,0.031*s.poise.y);
    let ln=abs(fract(17.*p.y)-0.5);
    let mask=1.-smoothstep(0.41,0.51,ln);
    let trough=abs(x-rasterSpine(p.y));
    let pitch=0.5-0.49*cos(3.71*y+0.19*t);
    let note=sampleHistory(pitch,87.*satur(abs(x)*0.53));
    let channel=mix(wave.x,wave.y,0.5+0.5*side);
    let mass=0.47*key+note+0.21*abs(channel);
    let hot=pin(abs(x)-mass-0.47,0.029);
    let block=1.-smoothstep(0.31+mass,0.33+mass,abs(x));
    let dark=vec3f(0.011,0.007,0.051);
    let uv=vec3f(0.21,0.021,1.41);
    let red=vec3f(1.71,0.013,0.057);
    let sun=vec3f(1.43,1.09,0.043);
    let mint=vec3f(0.011,1.17,1.31);
    let cyan=mix(uv,mint,0.53+0.43*cos(5.37*p.y+0.37*t));
    let heat=mix(red,sun,0.51+0.47*sin(13.1*key+0.31*t));
    let split=0.027+0.039*s.stereo.y+0.017*beat;
    let a=rasterMask(v-vec2f(split,0.),t);
    let b=rasterMask(v+vec2f(split,0.),t);
    let first=1.-smoothstep(-aa,aa,a);
    let second=1.-smoothstep(-aa,aa,b);
    let grid=abs(fract(vec2f(57.3*x,p.y*91.))-0.5);
    let cell=1.-smoothstep(0.27,0.53,length(grid));
    let sharp=1.-smoothstep(0.003,0.011,aa);
    let phosphor=0.67+0.59*(cell-0.37)*sharp;
    let line=pin(fract(11.*x-0.73*side*t)-0.5,0.31);
    let plate=mix(heat,cyan,smoothstep(-0.37,0.37,v.y+0.27*x));
    var c=dark+plate*sq(key)*mask*(0.039+0.23*block*line);
    c+=plate*(0.39+0.69*note+0.47*beat)*min(first,second);
    c+=red*max(0.,first-second)+mint*max(0.,second-first);
    c+=heat*pin(a,0.009)+cyan*pin(b,0.013);
    c+=plate*hot*mask*(0.29+1.31*air);
    let pulse=pin(x-rasterSpine(p.y)-0.47*channel,0.019);
    c*=phosphor*(0.37+0.63*mask)*(1.-0.79*pin(trough,0.23));
    c+=mix(red,mint,0.5+0.5*sign(p.x))*0.27*pulse;
    return expose(q,c);
}
