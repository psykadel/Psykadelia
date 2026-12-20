// Hopper crystals. A stepped edge runs into the adjacent face at a different
// slope. A slow change in viewing angle pulls bands of colour over the steps.
fn oreTilt()->f32{
    return -0.53+0.273*sin(0.29*s.orbit.x+2.19*edition(56.))+0.091*s.pose.x;
}
fn oreAxis()->vec2f{
    return vec2f(-0.296+0.171*cos(0.417*s.orbit.x),0.214*sin(0.367*s.orbit.x));
}
fn oreFrame(a:f32,z:f32,growth:f32)->vec2f{
    let d=vec2f(cos(a),sin(a));
    let ray=d/max(abs(d.x),abs(d.y));
    let size=0.68-0.51*z+growth;
    let track=ray*vec2f(size*1.37,size);
    let stair=vec2f(0.38,-0.26)*z+vec2f(0.217*track.y,0.);
    return oreAxis()+turn(track+stair,oreTilt());
}
fn bismuthFold(x:f32,z:f32,note:f32)->Fold{
    let a=PI*x+PI*0.25+0.29*s.orbit.x;
    return Fold(oreFrame(a,z,note),0.41+0.19*sin(3.*a),2.74*x-2.91*z);
}
fn bismuthOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return oreFrame(TAU*u-PI*0.25,k,0.16*note+scatter);
}
fn oreFilm(phase:f32)->vec3f{
    let hue=vec3f(0.,2.0944,4.18879);
    let fringe=0.5+0.5*cos(hue+phase);
    return vec3f(0.039,0.029,0.108)+fringe*fringe*vec3f(1.49,1.011,1.28);
}
fn crystalSteps(v:vec2f,size:vec2f,depth:f32,bg:vec3f)->vec3f{
    let p=vec2f(v.x-0.217*v.y,v.y);
    let aa=fieldPixel();
    let t=s.orbit.x;
    let lag=t*(0.69+0.127*depth);
    let edge=abs(p)-size;
    let dist=max(edge.x,edge.y);
    let outer=smoothstep(-0.013,0.133,dist);
    if dist>0.133{return bg;}
    // The four faces meet on mitres. Different runs on the vertical
    // and horizontal axes make the optical depth reverse as light turns.
    let bevel=vec2f(0.092+0.036*sign(p.x),0.106-0.031*sign(p.y));
    let steps=-edge/bevel;
    let xface=steps.x<steps.y;
    let dir=select(sign(p.y),sign(p.x),xface);
    let along=select(p.x,p.y,xface);
    let facet=select(-0.91,1.07,xface)*dir;
    let point=min(steps.x,steps.y);
    let ramp=0.46+0.18*sin(0.5*t+depth)+0.23*s.melody.x;
    let turner=point+lag+0.39*depth+0.331*s.tone.x;
    let ledge=fract(turner);
    let reach=abs(steps.x-steps.y);
    // Soften both edges of a step over its projected pixel footprint.
    // Measuring from the middle of a ledge keeps the wrap continuous.
    let span=max(0.027,aa*1.18/select(bevel.y,bevel.x,xface));
    let inside=0.5*(1.-ramp)-abs(fract(turner-0.5*ramp)-0.5);
    let rise=smoothstep(-span,span,inside);
    let k=0.87*point+1.97*depth+0.477*t;
    let octave=0.5+0.5*cos(facet+0.48*along+0.33*t+depth);
    let color=oreFilm(k+0.61*along+1.39*facet+0.83*rise);
    let led=pin(ledge-ramp,0.031)+0.37*pin(min(ledge,1.-ledge),0.036);
    let scratch=0.73+0.21*cos(37.*point+0.31*depth)+0.19*noise2(p*130.);
    let gold=vec3f(1.79,1.41,0.719);
    let spectral=height(0.1+126.*(0.5-0.499*cos(0.91*point+depth)),0);
    let flash=pin(sin(0.84*point+2.31*along+1.33*facet-0.94*t),0.181);
    let flat=0.21+0.46*octave+0.63*spectral;
    let wall=0.091+0.27*(1.-octave);
    let face=mix(flat,wall,rise)*scratch;
    let seam=pin(reach,0.071)*(0.419+0.39*s.rhythm2.x);
    let streak=led*(0.31+0.77*flash+0.61*spectral);
    let shadow=0.127+0.83*exp(-0.29*max(0.,point));
    let gloss=0.13+0.23*s.timbre.w;
    var f=color*face+mix(color,gold,gloss)*(seam+streak+flash*0.31);
    f=f*shadow+0.31*color*pin(dist,aa*1.41);
    let shade=mix(bg*0.117,bg,outer);
    return mix(shade,f,1.-smoothstep(-aa,aa,dist));
}
@fragment fn bismuth(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,51u);
    if q.gain<=0.{return vec4f(0.);}
    let t=s.orbit.x;
    let p=turn(q.p-oreAxis(),-oreTilt());
    let far=turn(p,0.39*sin(0.247*t));
    var f=crystalSteps(far,vec2f(2.71,2.39),-2.,vec3f(0.061,0.026,0.119));
    f=crystalSteps(far-vec2f(1.19,0.97),vec2f(1.16,0.89),-1.,f);
    f=crystalSteps(far+vec2f(1.13,0.83),vec2f(0.637,0.441),0.,f);
    f=crystalSteps(p,vec2f(1.02,0.745),1.,f);
    let near=vec2f(1.37+0.153*sin(t*0.287),-0.414+0.119*s.poise.y);
    f=crystalSteps(p-near,vec2f(0.71,0.64),2.,f);
    f=crystalSteps(p+vec2f(0.913,-0.854),vec2f(0.416,0.437),3.,f);
    return expose(q,f);
}
