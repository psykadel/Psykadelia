// Both lips of the chalice are a profile of the same sleeping figure.
// Let the light trade places between figure and ground with each phrase.
fn hypnosLight()->f32 {
    let phase=0.669*s.orbit.x+2.713*edition(97.);
    return smoothstep(-0.711,0.921,cos(phase)+0.539*s.poise.z+0.41*s.chord.w);
}
fn hypnosGap()->f32{
    return 0.829+0.057*cos(s.orbit.x*0.31+edition(97.))+0.067*s.lead.w+0.061*s.poise.z;
}
fn hypnosTurn()->f32{
    return 0.044*sin(s.orbit.x*0.271+edition(97.))+0.077*s.poise.w;
}
fn dreamBronze(input:Joint,key:vec3u)->Joint{
    var j=input;
    let phase=s.orbit.x*0.423+0.719*edition(97.);
    j.glow=0.077+0.183*s.lead.y;
    if key.x==2u{
        let pulse=pitchLight(f32(key.y)*5.+3.);
        let flicker=0.039*cos(4.1*phase+0.791*f32(key.y));
        let tilt=flicker+0.097*pulse+0.041*s.poise.z;
        let hinge=vec3f(-0.037,0.147,0.);
        j.p-=hinge;
        j=rotateJoint(j,vec3f(0.,0.,tilt));
        j.p+=hinge;
        j.glow=0.117+0.829*pulse;
    }
    if key.x==3u {j.glow+=0.491*s.diction.x;}
    let yaw=-0.29+0.273*cos(phase)-0.177*s.chord.y;
    let tilt=0.091*sin(phase*0.69)-0.073*s.lead.w;
    j=rotateJoint(j,vec3f(0.042*cos(phase*1.73),yaw,tilt));
    j.p*=0.89;
    return j;
}
fn hypnosPatina(x:CarvedCorner,c:vec3f,rim:f32,r:vec3f)->vec3f{
    let bronze=vec3f(1.43,0.591,0.153);
    let teal=vec3f(0.041,0.719,0.713);
    let t=s.orbit.x;
    let p=x.local;
    let light=hypnosLight();
    let turnLight=pin(r.y-0.21+0.49*sin(0.431*t),0.391);
    var pigment=c*(0.641+0.713*x.aura);
    if x.finish==6u{
        let line=8.7*p.y+7.1*p.x+2.19*sin(7.*p.z+11.*p.y-0.173*t);
        let vein=pin(sin(4.191*line),0.109);
        let wash=0.5+0.5*cos(1.09*line+0.313*t);
        let shade=satur(dot(normalize(x.normal),vec3f(-0.89,0.37,0.313)));
        pigment=mix(bronze,teal,0.771*wash);
        pigment*=0.079+0.327*shade+0.219*turnLight+0.089*vein;
        pigment+=0.47*c+0.68*rim*bronze+0.21*teal*turnLight;
    }
    if x.finish==2u {
        pigment+=teal*sq(x.aura)*1.31+0.16*bronze*turnLight;
    }
    return pigment*(1.-0.857*light)+teal*rim*(0.21+0.19*s.lead.w);
}

fn hypnosLine(x:f32,z:f32,note:f32)->vec2f{
    let sway=0.109*sin(2.63*x-0.671*s.orbit.x+2.61*z);
    let mouth=hypnosGap()-0.369;
    let margin=0.089*abs(x);
    let width=mouth+0.647*z+0.49*x*x+margin;
    let height=0.371+0.161*abs(x)+0.227*z+sway*abs(x)+0.731*note;
    return turn(vec2f(x*width,height),hypnosTurn());
}
fn hypnosFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(hypnosLine(x,z,note),0.893-0.291*z+0.047*x,3.1*x+1.3*z);
}
fn hypnosOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return hypnosLine(2.*u-1.,k*0.71,0.31*note+scatter);
}

@fragment fn hypnos(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,92u);
    if q.gain<=0. {return vec4f(0.);}
    let p=turn(q.p,-hypnosTurn());
    let t=s.orbit.x;
    let gap=hypnosGap();
    let light=hypnosLight();
    let head=vec2f(abs(p.x)-gap,p.y);
    let r=length(head);
    let a=atan2(head.y,head.x);
    let wake=radialWake(r);
    let sun=vec3f(1.79,0.749,0.181);
    let ink=vec3f(0.029,0.061,0.331);
    let teal=vec3f(0.029,0.771,0.791);
    let grape=vec3f(0.461,0.041,0.273);
    let haze=weaveCloud(vec2f(1.73,4.39)*head+vec2f(-0.133,0.093)*t);
    let choir=sin(41.*a+0.331*t+5.731*r);
    let rays=sq(0.51+0.49*choir)*pin(r-0.78,0.251);
    let halo=pin(r-0.71,0.011)+0.47*pin(r-0.747,0.014);
    var c=ink*(0.083+0.79*haze)+grape*sq(haze);
    c+=sun*(0.181*rays+halo*0.71+0.107*wake)*smoothstep(0.37,0.83,abs(p.x));
    c+=teal*wake*0.17;
    // A bright core behind the actual moving profiles, bounded by a
    // hammered gold lip and a flared foot. Each flute has its own note.
    let flute=13.*p.x/(gap-0.347+0.207*sin(6.1*p.y))+0.317*t;
    let run=pin(sin(flute),0.237);
    let voice=pitchLight(12.+abs(flute/PI));
    let flow=4.21*p.y+1.031*t+0.73*sin(flute);
    let color=mix(teal,sun,0.53+0.43*sin(flow));
    let vessel=color*(0.159+0.41*run+0.57*voice)+sun*pin(p.x,0.171);
    let lip=gap-0.391;
    let top=0.381+0.047*(1.-sq(p.x/lip));
    let base=gap-0.231;
    let foot=-0.621+0.039*sq(p.x/base);
    let wall=base-0.091*pin(p.y+0.513,0.131);
    let edge=max(max(foot-p.y,p.y-top),abs(p.x)-wall);
    let inside=1.-smoothstep(-0.007,0.009,edge);
    let band=p.y-0.033*sq(p.x/lip);
    let trim=pin(band-0.341,0.012)+pin(band-0.309,0.007);
    let shoulder=0.711*pin(band-0.249,0.021)+pin(band-0.161,0.011);
    let inlayGold=trim+shoulder*sq(cos(29.*p.x/lip+0.51*t));
    let loss=smoothstep(0.,0.767,abs(p.x)/base);
    let glow=vessel*(0.093+1.07*light)*(1.-0.739*loss);
    let pool=1.-smoothstep(0.36,0.395,band);
    c=mix(c,glow*(0.391+0.609*pool)+sun*inlayGold*(0.117+0.51*light),inside);
    let flange=pin(p.y-foot,0.011)+0.47*pin(p.y-foot-0.029,0.014);
    let bases=flange*(1.-smoothstep(base-0.031,base+0.01,abs(p.x)));
    c+=sun*bases*(0.147+0.721*light);
    c=inlay(head,92u,c);
    // A shallow ellipse at the mouth holds the first row of the spectrum.
    let brim=length(vec2f(p.x/lip,(p.y-0.377)*21.31));
    c+=sun*pin(brim-1.,0.089)*(0.159+0.781*light);
    let gleam=pin(p.x-0.113*sin(t*0.711),0.053);
    c+=teal*gleam*pin(band-0.341,0.011)*1.71;
    let embers=dust(p*11.7+vec2f(0.011,-0.197)*t,t);
    c+=sun*embers*(0.371+0.913*s.kit.z);
    return expose(q,c/(1.+0.271*c));
}
