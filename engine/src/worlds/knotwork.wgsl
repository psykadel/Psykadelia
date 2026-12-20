// At each edge the two tiles agree in both value and slope. The sign
// of a moving saddle inside a tile decides which pair of exits connect.
fn tangleAngle()->f32{
    return 0.37*sin(0.237*s.orbit.x+1.31*edition(79.))+0.151*s.pose.x;
}
fn tanglePath(x:f32,z:f32,note:f32)->vec2f{
    let a=0.421*s.orbit.x;
    let y=0.319*sin(6.231*x+a+2.117*z)+0.089*cos(13.*x-1.17*a)+0.449*z+note;
    let l=1.441*x+0.093*cos(7.783*x-a+3.91*z);
    return turn(vec2f(l,y-0.213),tangleAngle());
}
fn knotworkFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(tanglePath(x,z,note),0.691+0.161*cos(5.481*x),5.317*x+1.33*z);
}
fn knotworkOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return tanglePath(2.*u-1.,0.19+0.341*k,0.173*note+scatter);
}
@fragment fn knotwork(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,74u);
    if q.gain<=0.{return vec4f(0.);}
    let t=s.orbit.x;
    let p=turn(q.p,-tangleAngle());
    let r=length(p);
    let frequency=2.31+0.379*cos(edition(79.)*1.42);
    let bent=p+0.089*sin(p.yx*3.714+vec2f(0.313,-0.29)*t);
    let uv=frequency*turn(bent,0.253*r+0.163*s.pose.z)+vec2f(0.077*t,0.23);
    let key=seedAt(floor(uv)+3.91*edition(79.));
    let beat=0.5*TAU*s.wheel.z;
    let a=0.461*t+TAU*key+0.369*sin(beat+3.71*key);
    let shape=0.739*sin(a)+0.287*s.chord.y;
    let b=cos(PI*uv);
    let l=sin(PI*uv);
    let fill=shape*sq(l.x*l.y);
    let value=b.x*b.y+fill;
    let slope=-l*b.yx+2.*shape*l*b*l.yx*l.yx;
    let d=value*inverseSqrt(0.127+dot(slope,slope))/PI;
    let pixelSize=fieldPixel()*frequency*(1.07+0.31*r);
    let strand=abs(d);
    let rail=abs(strand-0.063);
    let glint=0.531+0.427*cos(2.37*uv.x+4.36*uv.y-1.131*t);
    let pulse=radialWake(r);
    let field=weaveCloud(p*3.93+0.047*t);
    let hot=vec3f(1.137,0.273,0.051);
    let cold=vec3f(0.027,0.717,0.763);
    let sky=mix(cold,hot,smoothstep(-0.113,0.113,d));
    let ivory=vec3f(1.343,1.183,0.813);
    let flare=0.331+0.33*field+0.637*pulse+0.339*glint;
    let rim=stroke(rail,0.008,pixelSize);
    let foil=stroke(strand-0.097,0.003,1.1*pixelSize)*(1.-smoothstep(0.009,0.041,pixelSize));
    let ink=stroke(strand,0.029,pixelSize);
    let path=sky*pin(rail,0.029)+ivory*sq(rim)*(0.217+0.91*sq(glint));
    let line=(0.313*ivory+sky)*foil*glint+sky*ink*(0.19+0.293*glint);
    let smoke=sky*(0.031+0.221*sq(field))*pin(strand-0.199,0.123);
    // Keep light off the live ribbon. Let the moving saddle take
    // the foreground as the paths pass above and below the line.
    let y=0.319*sin(4.325*p.x+0.421*t)-0.043;
    let shelter=pin(p.y-y,0.243)*pin(p.x,1.191);
    let mask=(0.317+0.673*pin(r-0.893,0.527))*(1.-0.691*shelter);
    let f=vec3f(0.019,0.011,0.023)+mask*((path+line)*flare+smoke);
    return expose(q,f);
}
