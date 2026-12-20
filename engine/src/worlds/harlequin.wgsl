// A printed optical field. The long checks turn through ninety degrees
// at a curved boundary. Let the print drift much more slowly than the silk.
fn harlequinSeam(x:f32)->f32{
    let a=0.179*s.orbit.x+1.191*edition(131.);
    return 0.319*sin(2.917*x+a)+0.13*sin(4.891*x-1.311*a)+0.079*s.poise.y;
}
fn harlequinSilk(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let phase=5.37*x+0.43*t+4.91*z;
    let u=(1.57-0.211*z)*x+0.159*sin(phase)*z;
    let ripple=0.091*sin(phase-0.119*t)+0.077*sin(11.31*x+3.17*z-0.417*t);
    let h=harlequinSeam(u)+ripple+0.719*note-0.371*z;
    return vec2f(u,h);
}
fn harlequinFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(harlequinSilk(x,z,note),0.951-0.411*z,3.13*x+1.391*z);
}
fn harlequinOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return harlequinSilk(2.*u-1.,k,0.319*note+scatter);
}

fn printBlocks(p:vec2f,feather:f32)->f32{
    let longWave=sin(13.57*p.x);
    let shortWave=sin(58.13*p.y);
    let h=smoothstep(-feather,feather,longWave);
    let v=smoothstep(-feather,feather,shortWave);
    return mix(h,1.-h,v);
}

@fragment fn harlequin(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,126u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let phase=0.111*t+0.591*edition(131.);
    let offset=vec2f(0.711*sin(phase),0.277*cos(1.71*phase));
    let pivot=turn(p-offset,0.73*sin(phase));
    let d=length(pivot*vec2f(0.79,1.071));
    let mask=d-0.607-0.079*cos(0.317*t)-0.081*s.chord.y;
    let roll=turn(p,0.419*cos(phase*0.57));
    let swell=0.271*sin(2.931*roll.x-0.091*t)+0.177*cos(3.117*roll.y+phase);
    let print=roll+vec2f(0.169*sin(3.73*roll.y+phase),swell);
    let lens=0.711*pin(d,0.541);
    let coord=turn(print+0.27*lens*pivot,0.137);
    let soft=clamp(0.231+73.1*fieldPixel(),0.29,0.817);
    let inner=printBlocks(coord.yx,soft);
    let outer=printBlocks(coord,soft);
    let board=mix(inner,outer,smoothstep(-0.011,0.011,mask));
    let seam=p.y-harlequinSeam(p.x);
    let edge=0.231+0.071*sin(3.97*p.x+0.31*t);
    let arch=smoothstep(0.019,edge+0.27,abs(seam));
    let tone=pin(swell+0.17,0.171);
    let fall=pin(length(p),1.89);
    let ink=vec3f(0.009,0.007,0.013);
    let paper=vec3f(0.951,0.917,0.793);
    let seal=vec3f(1.437,0.027,0.013);
    let foil=pin(mask,0.017);
    let fringe=pin(mask-0.047,0.006);
    let glint=pin(swell+0.221*sin(2.91*p.y)-0.073,0.13);
    let lit=(0.193+0.47*tone+0.481*glint)*fall;
    let stitch=pin(abs(seam)-edge,0.011);
    let curl=pin(sin(14.73*coord.y+1.17*sin(5.41*coord.x)),0.153);
    var c=ink+paper*lit*(0.031+0.67*board)*arch;
    c+=seal*(0.431*stitch+0.719*foil+0.113*curl*arch)*(0.771+0.37*s.rhythm.y);
    let glintRing=pin(mask+0.023,0.009);
    c+=paper*(0.311*fringe+0.063*curl+0.631*glint*glintRing)*arch;
    return expose(q,c/(1.+0.37*c));
}
