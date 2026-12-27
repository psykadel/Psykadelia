// Janus watches two horizons. An engraved double portrait shares one
// forehead, but each side is lit by its own channel. The vowel envelope
// separates the lips; a harmony change travels up the diadem.
fn janusTurn()->f32 {
    return 0.093*sin(0.31*s.orbit.x+edition(146.)*1.37)+0.071*s.poise.x;
}
fn janusWidth()->f32 {
    return 0.57+0.037*cos(0.43*s.orbit.x)+0.043*s.poise.z;
}
fn janusFold(x:f32,z:f32,note:f32)->Fold {
    let a=x*2.47;
    let r=0.81+0.23*z+0.69*note+0.039*cos(19.*a-2.*z);
    let p=vec2f(sin(a)*r,cos(a)*r-0.219*z);
    return Fold(turn(p,janusTurn()),0.47-0.17*z,2.7*x+1.91*z);
}
fn janusOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    let r=0.13+k*0.31+0.13*note+scatter;
    return turn(vec2f(r*cos(a)*0.53,r*sin(a)+0.19),janusTurn());
}
// Forehead, glabella, bridge, tip, philtrum, lips and chin described
// as a continuous profile. Keep the lower lip attached to the jaw.
fn janusProfile(y:f32,mouth:f32)->f32 {
    let forehead=0.081*smoothstep(0.16,0.37,y)-0.37*sq(smoothstep(0.23,0.74,y));
    let brow=0.031*pin(y-0.169,0.043);
    let nose=0.147*smoothstep(-0.12,-0.049,y)*(1.-smoothstep(-0.069,0.137,y));
    let upper=0.069*pin(y+0.169,0.031);
    let bottom=0.074*pin(y+0.239+mouth,0.031);
    let chin=0.053*pin(y+0.39+mouth,0.067);
    let throat=0.319*smoothstep(0.423,0.591,-y-mouth);
    let shoulders=0.91*smoothstep(0.68,1.19,-y-mouth);
    return janusWidth()+forehead+brow+nose+upper+bottom+chin-throat+shoulders;
}
@fragment fn janus(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,141u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=turn(q.p,-janusTurn());
    let side=sign(p.x);
    let x=abs(p.x);
    let y=p.y;
    let a=atan2(p.x,p.y);
    let r=length(p);
    let u=x-janusWidth();
    let opening=0.061*s.lead.w*s.lead.z*(1.+0.37*s.diction.w*side);
    let outline=janusProfile(y,opening);
    let gap=pin(y+0.199+0.49*opening,0.003+0.21*opening);
    let skin=max(x-outline+0.053*gap,y-0.62+0.47*x*x);
    let low=front(0u,vec4f(0.43*r),0.21,0.57,0.73*side);
    let warmth=0.5+0.49*tanh(9.*p.x)*cos(0.19*t+edition(146.)*2.1);
    let amber=vec3f(1.41,0.31,0.037);
    let lapis=vec3f(0.019,0.41,1.41);
    let light=mix(amber,lapis,warmth);
    let gold=vec3f(1.71,0.91,0.29);
    let pale=vec3f(1.31,1.13,0.87);
    let black=vec3f(0.013,0.007,0.043);
    let band=height(127.*satur(abs(a)/PI),0);
    let aurora=weaveCloud(p*2.73+vec2f(0.19*t,0.21*t));
    let sky=weaveCloud(p*5.37+2.7*aurora);
    let halo=pin(r-0.81,0.23);
    let flare=pow(0.5+0.5*cos(51.*a+0.57*t+0.39*sin(2.*a)),7.);
    let disk=pin(r-0.83,0.006)+0.53*pin(r-0.877,0.003);
    var c=black+light*(0.27*sq(aurora)+halo*(sq(sky)+0.31*flare+0.17*low));
    c+=gold*(0.39+0.49*sky)*disk;
    c+=pale*dust(p*17.+0.27*t,t)*(0.31+band);
    // Gilded closed eyelid and an arched eyebrow, separate from the
    // engraved contours that carry the light around the cheek.
    let eye=u+0.119;
    let lid=y-0.063-1.49*sq(eye)+0.13*eye;
    let brow=y-0.19+2.71*sq(eye+0.023);
    let lash=pin(lid,0.009)*pin(eye,0.13);
    let line=pin(brow,0.014)*pin(eye,0.14);
    let cheek=length(vec2f(eye,y+0.16));
    let shadow=pin(lid-0.049,0.057)*pin(eye,0.13);
    let nose=pin(y+0.083+0.13*u,0.009)*pin(u-0.071,0.027);
    let philtrum=pin(y+0.194+0.51*opening+0.19*u,0.013)*pin(u+0.017,0.089);
    let contour=sin(121.*(r+0.041*sky-0.17*pin(cheek,0.17)));
    let etch=pin(contour,0.29);
    let sculpt=0.19*pin(cheek,0.113)+0.31*pin(lid+0.031,0.047)+0.21*sq(aurora);
    let shade=1.-0.83*shadow-0.71*nose;
    let enamel=black+light*(sculpt+0.12*etch+0.39*pin(skin,0.049))*shade;
    let face=enamel+gold*(lash+0.71*line+0.61*philtrum+0.29*nose);
    c=mix(c,face,1.-smoothstep(-0.006,0.003,skin));
    c+=pale*pin(skin,0.004)*(0.47+0.71*low+0.49*band);
    // Alternating blades in the crown. Cut out a central vesica in
    // which a moving blue star answers the voice.
    let angle=atan2(x,y+0.13);
    let radius=length(vec2f(x,y+0.13));
    let tooth=fract(11.*angle/PI+0.5)-0.5;
    let harmonic=0.5+0.5*cos(11.*angle);
    let base=0.43+0.13*sin(angle*3.);
    let cap=0.79+0.14*harmonic+0.071*band;
    let blade=max(max(base-radius,radius-cap),abs(tooth)*0.27-0.19*(cap-radius+0.081));
    let crown=1.-smoothstep(0.73,1.07,angle);
    let pearl=pin(length(vec2f(tooth*0.17,radius-base-0.093)),0.017);
    c=mix(c,black+light*0.19*(0.57+harmonic+etch),crown*(1.-smoothstep(-0.003,0.003,blade)));
    c+=crown*gold*(pin(blade,0.004)*(0.37+low)+pearl*(1.+s.chord.z));
    let gem=length(vec2f(x+0.41,y-0.17))-0.53;
    let star=length(vec2f(x,y-0.17-0.09*s.poise.y));
    let jewel=black+light*(0.21+pin(star,0.041)*(1.17+s.lead.z));
    c=mix(c,jewel,1.-smoothstep(-0.013,0.003,gem));
    c+=gold*pin(gem,0.006)+pale*pin(star,0.009);
    return expose(q,c);
}
