// One palm and one turned wrist, balanced across a floating stone.
// Transform around the index pads so their light follows the gap even
// while the bracelets describe much larger circles.
fn offeringTip(signum:f32)->vec3f{
    let t=s.orbit.x;
    let phase=t*0.773+1.471*edition(93.);
    let reach=0.041+0.039*cos(phase)+0.059*s.chord.y;
    let spread=vec3f(0.067+reach,0.213+reach-0.034*s.chord.w,0.031*cos(phase*0.63));
    return -signum*spread;
}
fn offeringRoll()->f32{
    return -0.063+0.087*cos(0.269*s.orbit.x+edition(93.))+0.066*s.poise.x;
}
fn offeringSize()->f32{
    return 0.847+0.023*s.feeling.z;
}
fn offeringAngles(hand:f32)->vec3f{
    let w=s.orbit.x*0.657+2.471*edition(93.)+1.371*hand;
    return vec3f(0.213*sin(w),0.371*cos(0.73*w)+0.109*s.poise.w,0.069*cos(w));
}
fn offerCrystal(input:Joint,key:vec3u)->Joint{
    var j=input;
    let t=s.orbit.x;
    let breath=t*0.657+2.471*edition(93.);
    if key.x==2u {
        let angles=vec3f(0.377*sin(breath),0.739*t+s.poise.y,0.311*cos(1.13*t));
        j=rotateJoint(j,angles);
        j.p*=0.931+0.081*s.chord.w+0.067*s.kit.x;
        j.glow=0.091+0.191*s.feeling.z+0.377*s.lead.y;
    }else{
        let hand=select(-1.,1.,key.z==1u);
        let tip=-hand*vec3f(0.07,0.201,0.033);
        let w=breath+1.371*hand;
        let poseArm=offeringAngles(hand);
        let q=(j.p-tip)*hand;
        let digit=smoothstep(0.051,0.363,-q.y)*smoothstep(-0.673,-0.117,q.x);
        let arc=0.231*sin(1.37*w+4.79*q.y)+0.187*s.lead.y;
        let knuckle=tip-vec3f(0.381,0.211,0.)*hand;
        j.p-=knuckle;
        j=rotateJoint(j,vec3f(0.,arc*digit,0.11*arc*digit));
        j.p+=knuckle-tip;
        j=rotateJoint(j,poseArm);
        j.p+=offeringTip(hand);
        let note=pitchLight(f32(key.y)+select(0.,7.,hand>0.));
        let strum=front(2u,vec4f(0.51*length(q)),0.27,0.419,hand);
        j.glow=0.043+0.391*strum+0.119*s.lead.y;
        if key.x!=0u {j.glow+=0.571*note;}
    }
    j=rotateJoint(j,vec3f(0.,0.,offeringRoll()));
    j.p*=offeringSize();
    return j;
}
fn offeringSkin(x:CarvedCorner,c:vec3f,rim:f32,r:vec3f)->vec3f{
    let p=x.local*select(-1.,1.,x.local.x<0.);
    let t=s.orbit.x;
    let amber=vec3f(1.739,0.611,0.051);
    let cobalt=vec3f(0.049,0.171,0.739);
    let fire=vec3f(1.317,0.031,0.21);
    let turquoise=vec3f(0.019,1.041,0.943);
    if x.finish==5u {
        let vein=sin(27.*r.x+23.*x.local.y+1.391*t);
        let star=pin(vein,0.21)*pin(r.y,0.29);
        let facets=mix(cobalt,turquoise,0.5+0.5*cos(17.*r.z+0.711*t));
        return c*0.283+facets*(0.513+0.419*vein)+amber*rim+2.1*star;
    }
    if x.finish==3u {return c*(0.371+0.721*x.aura);}
    if x.finish!=6u {return c*(0.67+0.511*x.aura)+amber*rim*0.139;}
    let v=p.xy+vec2f(0.899,0.613);
    let a=atan2(v.y,v.x);
    let rad=length(v);
    let meander=2.317*sin(11.*p.x+19.*p.z+2.317*sin(17.*p.y));
    let marbling=sin(meander+51.*p.y+11.*p.z+0.793*t);
    let veins=pin(marbling,0.129);
    let ray=pin(cos(13.*a+5.11*rad),0.09)*pin(rad-0.147,0.117);
    let stars=pin(sin(63.*rad+0.27*cos(5.*a)-0.79*t),0.171);
    let ceramic=mix(cobalt,turquoise,0.33+0.27*cos(7.43*rad+1.171*marbling));
    let night=ceramic*(0.19+0.21*max(x.normal.y,0.)+0.37*rim);
    let light=x.aura+0.23*pin(r.x,0.317);
    let filigree=amber*(0.471*ray+stars*(0.031+0.73*ray));
    return 1.53*night+0.493*c+1.47*filigree+veins*(turquoise*(light+0.191)+0.19*amber);
}

fn offeringLine(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    // A short central turn connects the two fingertips. Both tails
    // peel away in the open space between the hands and cuffs.
    let arch=-0.61+0.5*PI*(1.-x);
    let coil=TAU*(1.-smoothstep(-0.541,0.541,x));
    let angle=arch+coil+0.19*sin(3.71*x-0.673*t)+0.107*z;
    let rise=sin(9.71*x+0.91*t+2.13*z);
    let radius=0.231+1.21*smoothstep(0.281,1.13,abs(x))+0.117*z+0.811*note;
    let p=vec2f(cos(angle),sin(angle))*(radius+0.173*abs(x)*rise);
    return turn(p,offeringRoll());
}
fn offeringFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(offeringLine(x,z,note),0.71+0.137*x-0.121*z,3.17*x-0.791*z);
}
fn offeringOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return offeringLine(2.*u-1.,0.371*k,0.39*note+scatter);
}

// Continue the metalwork into filaments. Find the projected end of
// the cuff in the unrolled plane, sharing its pose with the sculpture.
fn offeringSleeve(v:vec2f)->vec3f{
    let hand=select(-1.,1.,v.x<0.);
    let a=offeringAngles(hand);
    let offset=-hand*vec3f(1.287,0.469,0.029);
    let end=(pose(offset,a.x,a.y,a.z)+offeringTip(hand))*offeringSize();
    let axis=end.xy/(1.-0.249*end.z);
    let uv=turn((v-axis)*hand,-0.091-a.z);
    let d=-uv.x;
    if d< -0.219 {return vec3f(0.);}
    let t=s.orbit.x;
    let trail=max(0.,d);
    let y=uv.y+trail*(0.131+0.217*sin(4.173*trail+0.931*t));
    let k=y/(0.241+trail*0.481);
    let current=front(0u,vec4f(trail),0.217,0.527,hand);
    let stroke=sin(19.*k+0.711*sin(6.*k+7.31*d+0.931*t)+0.71*sin(2.13*trail-0.71*t));
    let filament=pin(stroke,0.231)*pin(k,1.07);
    let edge=pin(abs(k)-0.871,0.057);
    let sparks=pow(abs(cos(4.37*k+9.31*d+2.71*t)),13.);
    let taper=smoothstep(-0.217,0.013,d)*(1.-smoothstep(0.793,1.317,abs(k)));
    let alloy=vec3f(1.79,0.521,0.051);
    let vapor=vec3f(0.091,0.739,1.279);
    let arm=vapor*(0.17+filament*(0.431+0.571*current))+alloy*(0.63*edge+sparks*filament);
    return arm*taper*pin(trail,0.913);
}

@fragment fn offering(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,88u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let seed=edition(93.)*3.713;
    let v=turn(p,-offeringRoll());
    let h=offeringTip(1.).xy*offeringSize();
    let r=length(p);
    let a=atan2(p.y,p.x);
    let mist=weaveCloud(vec2f(2.71,1.43)*p+vec2f(seed,0.117*t));
    let gold=vec3f(1.371,0.613,0.061);
    let rose=vec3f(1.119,0.037,0.209);
    let sapphire=vec3f(0.019,0.131,0.789);
    let wake=radialWake(r);
    let stage=0.5+0.5*cos(a*2.+0.271*t+1.71*mist);
    let color=mix(sapphire,rose,stage);
    let lobe=pow(abs(sin(3.*a+r+0.171*t)),4.);
    var c=color*(0.061+0.51*sq(mist)*lobe+0.27*pin(r,0.513));
    let petals=5.+floor(6.*fract(seed));
    let vein=cos(petals*a-0.417*t+0.713*s.poise.z);
    let scallop=cos(19.*r+1.637*vein+0.731*t);
    let paths=pin(scallop,0.147)*pin(r-0.461,0.517);
    let grain=pin(sin(2.*petals*a+1.371*r+0.93*t),0.167);
    c+=gold*paths*(0.131+0.237*wake+0.647*grain);
    c+=color*grain*pin(r-0.473,0.37)*0.39;
    let outer=abs(r-1.239-0.151*vein);
    let rays=sin(57.*a+0.391*t);
    c+=gold*pin(outer,0.027)*(0.031+0.71*sq(rays)*mist);
    c+=color*pin(outer-0.137,0.033)*(0.431+0.37*s.poise.y);
    c+=gold*(dust(19.*v,t)*0.391+dust(9.*p+0.317*t,t));
    let d=min(length(v-h),length(v+h));
    let arc=pin(length(v)-0.171,0.031)*0.47;
    c+=rose*pin(r,0.213)+gold*arc*(0.47+0.637*s.chord.w);
    c+=offeringSleeve(v);
    let thread=abs(dot(v,normalize(vec2f(h.y,-h.x))));
    let strand=sin(31.*r-2.37*t)*sin(2.*a+2.13*t);
    let threadWidth=0.009+0.006*strand;
    let draw=pin(thread,threadWidth)*(1.-smoothstep(length(h),length(h)+0.013,r));
    c+=gold*draw*(0.47+0.611*s.lead.y+0.17*strand);
    c=inlay(p,88u,c);
    c+=gold*pin(d,0.027)*(0.439+0.937*s.kit.x)+rose*pin(d,0.107)*0.351;
    return expose(q,c/(1.+0.31*c));
}
