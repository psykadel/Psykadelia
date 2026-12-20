// Concentric bands appear to spiral when a much finer set of marks
// crosses the grain obliquely. An interval can reverse the apparent
// direction without spinning the world or opening a seam in the rings.
fn paradoxCenter()->vec2f {
    let t=s.orbit.x;
    let seed=edition(92.)*1.357;
    return vec2f(0.217*cos(0.31*t+seed)+0.117*s.poise.x,
                 0.137*sin(0.427*t+seed)+0.047*s.poise.y);
}
fn paradoxLoom()->vec2f {
    return vec2f(1.251+0.163*cos(0.39*s.orbit.x),0.911+0.101*sin(0.411*s.orbit.x));
}
fn paradoxArc(a:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let angle=a+0.134*t+0.317*z;
    let spread=0.063*cos(5.*angle+0.717*t+2.1*z)+0.107*sin(2.*a+1.39*t+3.217*z);
    let radius=0.691+0.227*z+spread+0.79*note;
    let orbit=vec2f(cos(angle),sin(angle))*radius*paradoxLoom();
    return turn(orbit,0.291*sin(t*0.197))+paradoxCenter();
}
fn paradoxFold(x:f32,z:f32,note:f32)->Fold{
    let a=PI*x;
    return Fold(paradoxArc(a,z,note),0.739+0.181*sin(a)-0.131*z,3.79*x+0.71*z);
}
fn paradoxOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return paradoxArc(TAU*u,0.29*k,note*0.371+scatter);
}

@fragment fn paradox(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,87u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let seed=edition(92.)*1.37;
    let p=turn(q.p-paradoxCenter(),-0.291*sin(t*0.197))/paradoxLoom();
    let r=length(p);
    let a=atan2(p.y,p.x);
    let scale=3.431;
    let phase=0.237*sin(t*0.311+seed)+0.231*s.poise.y;
    // Let a sung phrase pull a corolla from the round iris.
    let folds=5.+floor(fract(0.79*seed+0.531)*5.);
    let petal=sin(folds*a+1.11*sin(t*0.317+seed)+1.41*r);
    let lilt=0.071+0.117*s.poise.z+0.257*s.lead.y;
    let blossom=petal*lilt*pin(r-0.473,0.713);
    let arc=scale*log2(1.+4.317*r)+phase+blossom;
    let k=floor(arc+0.5);
    let d=arc-k;
    let turnIn=cos(t*0.219+seed+0.591*s.chord.x);
    let bias=sin(t*0.243+0.931*k+seed);
    let pulse=front(0u,vec4f(r*0.531),0.219,0.517,p.x);
    let note=pitchLight(12.+k);
    let count=6.+floor(1.771*k);
    let carrier=count*a+2.719*k+1.497*sin(t*0.457+k)+0.391*s.tone.x;
    let tilt=17.391*turnIn+4.73*bias;
    let u=carrier+tilt*d;
    let tooth=sin(u);
    let px=fieldPixel();
    let footprint=px*21.37/(1.+4.317*r);
    let falloff=1.-smoothstep(0.71,2.41,footprint*abs(tilt)+count*px/max(r,0.001));
    let angle=sin(carrier*2.+2.71*d);
    let tall=0.27+0.091*note+0.047*bias;
    let band=1.-smoothstep(tall-footprint,tall+footprint,abs(d));
    let raised=sqrt(max(0.,1.-sq(d/tall)));
    let ivory=vec3f(1.137,0.917,0.647);
    let bright=vec3f(0.009,1.039,0.841);
    let dark=vec3f(0.073,0.013,0.172);
    let violet=vec3f(1.027,0.031,0.391);
    let glaze=mix(bright,violet,0.5+0.5*bias);
    let cord=mix(dark,ivory,mix(0.381,smoothstep(-0.357,0.357,tooth),falloff));
    let sheen=0.31+0.337*cos(a-0.347*t+0.379*k)+0.417*raised;
    let relief=pin(d+0.119+0.053*tooth,0.037);
    let filigree=pin(abs(d)-tall,0.019+0.39*footprint);
    let flick=pin(tooth+0.51,0.271)*falloff;
    let paint=cord*max(sheen,0.037)*(0.391+0.29*pulse)+glaze*(0.163+0.47*flick+0.29*note);
    let gleam=ivory*relief*(0.207+0.441*note+0.29*pulse);
    let studs=pin(cos(carrier),0.157)*pin(d,0.071)*falloff;
    let jewels=glaze*(0.21+0.69*note)*pin(tooth,0.31)*falloff;
    let twist=pow(abs(0.61*tooth+0.39*bias),7.);
    let shade=cos(12.*a+t*0.319+3.1*arc);
    var c=dark*0.33+glaze*(0.043+0.151*sq(shade));
    c=mix(c,paint+gleam+jewels+0.47*ivory*studs,band);
    c+=glaze*sq(petal)*filigree*(0.37+0.41*twist+0.473*pulse);
    c+=ivory*filigree*(0.213+0.211*angle)*(0.63+0.719*pulse);
    // Cast a soft shadow along the live edge of the sheet. The carriers
    // stay visible in the core even with a matching green-on-green dye.
    let warp=0.063*cos(5.*a+0.717*t)+0.107*sin(2.*a+1.122*t);
    let shadow=pin(r-0.823-warp,0.203);
    let attenuation=smoothstep(0.037,0.231,r)*(1.-0.841*shadow);
    let center=pin(r-0.071-0.009*petal,0.017);
    c=c*attenuation+bright*center*(0.341+0.377*sq(petal)+0.19*pulse);
    c+=violet*pin(r-0.129,0.047)*(0.119+0.47*sq(sin(2.*folds*a+0.37*t)));
    return expose(q,c/(1.+0.31*c));
}
