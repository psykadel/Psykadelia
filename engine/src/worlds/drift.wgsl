fn medusa(pt:vec2f,t:f32,sep:f32,band:f32)->vec3f {
    let sway=0.081*sin(t*0.83+sep);
    let tilt=0.11*sin(0.29*t+sep)+0.069*s.stereo.x;
    let p=turn(pt,tilt);
    let y=p.y;
    let x=p.x-sway*y-0.045*sin(2.*y+t*0.9);
    let pulse=0.5+0.5*sin(1.65*t+0.94*sep+0.74*s.feeling.w);
    let span=0.65+0.15*pulse-0.066*s.chapter.w;
    let a=x/span;
    let b=y/(0.59-0.081*pulse+0.071*s.feeling.w);
    let rem=sqrt(max(0.,1.-a*a));
    let r=length(vec2f(a,b));
    let z=sqrt(max(0.,1.-r*r));
    let soft=atan2(a,z+0.0001);
    let theta=atan2(a,z+b*0.21+0.0001)+0.16*sin(2.7*b+0.64*t);
    let contour=theta*14.+t*0.52;
    let spine=0.5+0.5*cos(contour);
    let flute=cos(2.6*theta+2.1*b+t*0.32);
    let wire=0.5+0.5*cos(33.*soft-5.1*b+4.1*flute);
    let scallop=0.039*sin(14.*asin(clamp(a,-1.,1.))+t*0.51)*rem;
    let under=0.054*(1.-pulse);
    let lo=-0.141*rem+scallop-under;
    let hi=0.144*rem+scallop-under;
    let col=mix(vec3f(0.009,0.67,1.051),vec3f(0.351,0.027,1.14),0.5+0.5*cos(0.21*t+sep+0.51*flute+s.style.y));
    let sun=mix(vec3f(1.76,0.14,0.31),vec3f(1.83,0.56,0.12),0.5+0.5*sin(t*0.29+sep));
    let pearl=mix(vec3f(0.264,1.38,1.81),vec3f(1.56,0.211,1.16),0.5+0.5*sin(t*0.42+4.*b+sep+s.style.y));
    let frost=vec3f(0.59,1.27,1.53);
    let fade=1.-smoothstep(0.948,1.032,abs(a));
    let opening=smoothstep(lo-0.25,lo+0.09,y);
    let cap=smoothstep(lo-0.012,lo+0.012,y)*(1.-smoothstep(0.98,1.018,r));
    let shell=pin(r-0.993,0.008)*smoothstep(-0.081,0.15,y);
    let crest=pin(y-lo,0.008)+0.33*pin(y-hi,0.012);
    let glass=0.068+0.093*z+0.32*pow(r,5.)+0.11*wire+0.041*cos(22.*r);
    let stripe=pow(spine,16.)+0.26*pow(wire,7.);
    let nerve=0.5+0.5*sin(b*24.+0.52*flute+12.*spine+3.4*t);
    let mesh=pow(nerve,9.)*pow(spine,3.);
    let paint=mix(col,pearl,0.5+0.42*sin(theta*7.+1.3*t+3.81*b));
    let edge=smoothstep(0.12,0.38,abs(a));
    let glow=pin(y-lo,0.118)*fade;
    var c=cap*paint*glass*(0.18+1.23*stripe+0.65*mesh);
    let pulseLine=pin(b-0.44+0.38*cos(t*1.74),0.069);
    let filament=pow(0.5+0.5*cos(theta*26.+t*0.72+0.83*sin(13.*b+soft*4.)),8.);
    let lights=pow(0.5+0.5*cos(67.*b+0.58*cos(11.*theta)+3.1*t),6.)*filament;
    c+=cap*mix(pearl,sun,wire)*lights*(0.94+0.82*s.rhythm2.y);
    c+=cap*frost*(0.031+0.097*band)*filament;
    c+=shell*mix(col,frost,0.38)*0.73+cap*smoothstep(0.,0.23,b)*pulseLine*paint*stripe;
    c+=fade*(sun*(0.21+0.98*wire)+frost*0.42)*crest+glow*(col*0.26+pearl*0.17);
    let bell=length(vec2f(a,b-0.03)*vec2f(0.86,1.11));
    let heart=bell+0.063*sin(8.*atan2(b,a)+0.59*t+0.6*sin(12.*a));
    c+=cap*(pin(heart-0.42,0.043)+0.41*pin(heart-0.26,0.066))*sun*(0.21+0.62*spine+0.29*band);
    c+=pin(length(vec2f(a,b-0.14)),0.31)*pearl*cap*(0.16+0.35*s.rhythm.z);
    // Trailing silk carried by alternating currents under the bell.
    if y>0.234 || y< -1.62 { return c; }
    let v=-min(y,0.);
    let w=atan2(a,0.94);
    let down=smoothstep(-0.17,0.1,-y+rem*0.093);
    let swell=0.05*sin(6.7*v+1.4*t+sep)+0.05*sin(3.4*v-t*0.84+sep);
    var tendril=vec3f(0.);
    for(var i=0;i<4;i++){
        let j=f32(i);
        let dist=0.24+0.15*j+0.067*cos(j*2.05+2.38*v+t*0.82);
        let q=x+swell*min(v*4.,1.)+0.11*sin(3.1*v+1.13*j+t)*v;
        let u=abs(q/dist);
        let phase=5.7*v+1.68*j+t*0.87+0.38*cos(3.*v-t+4.2*u);
        let g=u-0.79-0.14*sin(phase)-0.029*cos(4.91*phase+1.68*u+1.58*t);
        let wave=sin(8.1*phase+v*3.+1.86*t+3.1*g);
        let lace=0.5+0.5*cos(g*43.+0.89*wave+3.61*v);
        let rr=0.078+0.046*sin(j+4.*phase);
        let thread=pin(g,0.013)+0.23*pin(g-rr,0.009);
        let gleam=0.5+0.5*cos(8.*phase+1.12*wave);
        let silk=pin(g,rr)*(0.35+0.65*lace)*(0.47+0.53*gleam);
        let tint=mix(paint,sun,0.5+0.5*sin(0.46*j+3.4*v+0.5*t));
        let lengthFade=1.-smoothstep(0.31+0.28*sin(j),1.34+0.28*cos(j*1.3),v);
        tendril+=lengthFade*(tint*(silk*0.61+thread*0.39)+0.47*pow(gleam,8.)*thread*frost);
    }
    return c+tendril*down*(0.77+0.43*band);
}
fn drift(xy:vec2f,time:f32,band:f32)->vec3f{
    let t=time*0.82;
    let shift=0.16*sin(0.42*t);
    let uv=xy*1.094-vec2f(shift,0.044+0.082*sin(t*0.74)+0.026*s.chapter.w);
    let god=turn(xy,0.13*sin(0.287*t));
    let ray=god.x/(2.1-god.y)+0.064*sin(0.25*t)+0.011*sin(god.x*4.2+god.y*3.2+0.41*t);
    let curtain=pow(0.5+0.5*cos(21.*ray+1.9*cos(12.*ray+0.51*t)+0.49*sin(43.*ray+t*0.3)),2.);
    let sky=vec3f(0.001,0.11,0.24)*exp((god.y-1.)*1.7)*(0.22+0.31*curtain);
    var c=sky+0.09*vec3f(0.019,0.17,0.69)*pin(length(uv),0.88);
    if abs(uv.x)<1.016{
        c+=medusa(uv,t,0.,band)*0.75*(1.-smoothstep(0.873,1.016,abs(uv.x)));
    }
    if abs(xy.x)>0.75 {
        let side=sign(xy.x);
        let point=xy-vec2f(side*(1.21+0.059*sin(0.64*t)),0.18*side+0.211*sin(t*0.48+side*2.1));
        if abs(point.x)<0.47 && point.y<0.42 && point.y> -0.84 {
            let fade=1.-smoothstep(0.376,0.468,abs(point.x));
            c+=medusa(point*2.46,t,2.*side,band)*0.32*smoothstep(0.76,0.98,abs(xy.x))*fade;
        }
    }
    return c;
}
