// Each of the four most recent hits in three registers can paint one
// firework. Recover its starting phase from the history cursor and age.
// When another hit moves it to a different slot its sky position is stable.
fn hanabiCenter(lane:u32,hit:u32,age:f32)->vec3f{
    let drum=lane==2u;
    let bass=lane==0u;
    let start=(s.transport.x+s.transport.y-60.*age)*(TAU/240.);
    let ed=edition(113.);
    let id=start+ed*1.71+f32(lane)*0.913;
    let anchor=sin(3.*id)+0.273*sin(5.*id);
    let along=0.931*anchor+0.119*s.side[lane/2u][hit];
    let h=select(select(-0.063,0.161,drum),0.353,bass);
    let wind=0.173*sin(0.237*s.orbit.x+ed);
    return vec3f(along+wind,h+0.131*cos(id*7.),id);
}

fn hanabiGlow(v:vec2f,lane:u32)->vec3f{
    var light=vec3f(0.);
    for(var j=0u;j<3u;j++){
        let age=s.marks[lane][j];
        let velocity=s.marks[lane+1u][j];
        if age>0.841 || velocity<0.013 {continue;}
        let pos=hanabiCenter(lane,j,age);
        let d=length(v-pos.xy);
        let shine=0.321+0.271*cos(5.*pos.z+vec3f(0.,2.091,4.191));
        let lead=0.113+0.311*age;
        let heat=0.679*(1.-smoothstep(0.043,0.829,age))*velocity;
        let halo=pin(d,lead)+0.271*pin(d-0.119-0.39*age,lead);
        light+=shine*heat*halo;
    }
    return light;
}
// Four slower lights rise from the shore, carrying a few seconds
// of the vocal line and sustained tones up into the smoke.
fn hanabiLantern(u:f32,index:u32)->Stroke{
    let k=f32(index);
    let t=s.orbit.x;
    let show=0.131*t+0.25*k+0.137*edition(113.);
    let seed=seedAt(vec2f(k+3.71,floor(show)+11.));
    let h=fract(show);
    let pitch=0.173+0.591*seed;
    let age=139.*(1.-u);
    let tone=sampleHistory(pitch,age);
    let voice=phraseAt(age);
    let strength=detailHistory(pitch,age).w;
    let air=sin(u*4.711-0.77*t+51.31*seed);
    let spread=-1.279+0.819*k+0.53*(seed-0.51);
    let lengthwise=1.441*(h-(1.-u)*0.581);
    let meander=0.073*sin(5.113*lengthwise+7.31*seed)+0.067*air;
    let x=spread+meander*lengthwise+0.043*air*tone+0.079*voice.y*voice.z;
    let y=-0.267+lengthwise;
    let drift=vec2f(0.29*cos(4.71*u-0.77*t),1.);
    let gold=vec3f(1.271,0.477,0.091);
    let blue=vec3f(0.097,0.573,1.071);
    let color=mix(gold,blue,seed);
    let head=pin(1.-u,0.017);
    let sparks=sq(sin(117.*u-3.71*t));
    let glow=(0.153+0.49*strength+0.79*tone+0.39*voice.y)*(0.71+0.31*sparks);
    let pulse=0.91+1.73*pitchLight(12.*pitch);
    let edge=smoothstep(0.,0.13,lengthwise)*(1.-smoothstep(0.731,1.,h));
    let flash=(glow+head*pulse)*edge*u;
    return Stroke(vec2f(x,y)*0.811,drift,color*flash,1.031+3.91*head+0.731*strength);
}
fn hanabiTrace(u:f32,track:u32)->Stroke{
    if track>=44u {return hanabiLantern(u,track-44u);}
    let lane=select(select(4u,2u,track<36u),0u,track<20u);
    let hit=track%4u;
    let age=s.marks[lane][hit];
    let velocity=s.marks[lane+1u][hit];
    let bass=lane==0u;
    let drum=lane==2u;
    let life=select(select(0.231,0.497,drum),0.781,bass);
    let progress=age/life;
    if progress>=1. || velocity<0.001 {
        return Stroke(vec2f(0.),vec2f(1.,0.),vec3f(0.),0.);
    }
    let position=hanabiCenter(lane,hit,age);
    let id=position.z;
    let center=position.xy;
    // Sixteen streaks per strip. Collapse both end vertices to leave
    // a zero-area connection when the next streak starts elsewhere.
    let point=u32(u*512.);
    let ray=min(point/32u,15u);
    let i=f32(min(point-32u*ray,31u));
    let f=i/31.;
    let ordinal=f32(ray+16u*(track/4u));
    let extent=fract(ordinal*0.391317+0.419);
    let jitter=fract(ordinal*0.711431+0.163);
    let a=ordinal*2.39996323+2.71*cos(id);
    let sphere=sqrt(max(0.,1.-sq(2.*extent-1.)));
    var heading=vec2f(cos(a),sin(a));
    var scale=0.621*sphere;
    if drum {
        heading.y*=0.473;
        heading=turn(heading,0.911*cos(2.*id));
        scale=0.41*(0.71+0.29*sphere);
    }else if !bass {
        heading.y=abs(heading.y);
        scale=0.219*(0.59+0.43*jitter);
    }
    let tail=0.371+0.211*jitter;
    let birth=max(0.,progress-tail);
    let ageAlong=mix(birth,progress,f);
    let lift=scale*(0.731+0.631*velocity)*(0.853+0.17*jitter);
    let drag=exp(-3.711*ageAlong);
    let depth=0.419*(jitter-0.5);
    let wind=vec2f(0.091*cos(2.*id),-select(0.173,0.531,bass));
    let flight=heading*lift;
    let p=center+flight*(1.-drag)+wind*sq(ageAlong);
    let slope=3.711*flight*drag+2.*wind*ageAlong;
    let glitter=sq(cos(41.3*ageAlong+7.1*jitter));
    let startColor=0.531+0.491*cos(5.*id+0.931*extent+vec3f(0.,2.091,4.191));
    let coal=vec3f(1.271,0.17,0.037);
    let spark=vec3f(1.719,1.341,0.693);
    let hue=mix(coal,startColor,satur(0.913-0.83*progress+depth));
    let tip=pin(1.-f,0.119);
    let color=mix(hue,spark,0.41*tip+0.23*glitter);
    let fade=1.-smoothstep(0.411,0.991,progress);
    let glow=(0.311+0.671*glitter+1.331*tip)*f*fade*(0.471+velocity);
    let live=i>0. && i<31.;
    let weight=select(0.,satur(velocity+0.371),live);
    return Stroke(p*0.811,slope,weight*color*glow,weight*(0.931+1.119*tip+0.391*glitter));
}

fn hanabiBridge(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let wave=sin(13.71*x+0.931*t-7.13*z);
    let width=1.691*x+z*(0.141*x+wave*0.053);
    let rail=0.129-0.197*x*x+0.037*wave+0.051*s.poise.y;
    let y=-0.631+rail+(1.03-0.17*wave)*note-(0.367+0.119*wave)*z;
    return vec2f(width,y);
}
fn hanabiFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(hanabiBridge(x,z,note),0.891-0.131*z,x*5.741+0.931*z);
}
fn hanabiOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return hanabiBridge(u*2.-1.,k*0.419,0.297*note+scatter);
}

// Embers float above the river in the quiet gaps between impacts.
fn hanabiEmbers(p:vec2f,t:f32)->vec3f{
    let cell=floor(p);
    let seed=seedAt(cell);
    let d=fract(p)-0.5+0.31*(fract(vec2f(39.17,18.71)*seed)-0.5);
    let longAxis=vec2f(d.x*1.417,d.y);
    let radius=length(longAxis);
    let height=0.021+0.017*sin(3.71*seed);
    let lantern=pin(radius,height)+0.19*pin(radius,0.093);
    let open=smoothstep(0.539,0.71,seed)*(1.-smoothstep(0.131,0.289,radius));
    let illumination=0.411+0.311*sin(t*1.311+seed*19.11)+0.51*pitchLight(seed*12.);
    return vec3f(1.29,0.51,0.093)*lantern*open*illumination;
}

@fragment fn hanabi(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,108u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let seed=1.711*edition(113.);
    let depth=p.y+0.291;
    let water=1.-smoothstep(-0.007,0.009,depth);
    let below=max(0.,-depth);
    let reflectance=noise2(p*vec2f(3.911,61.117)+vec2f(0.419*t,0.713*t));
    let wave=sin(127.*depth+5.113*reflectance+4.311*t);
    let drift=vec2f(0.193*(reflectance-0.5),0.053*wave);
    let h=abs(depth)-0.291+below*0.539;
    let v=vec2f(p.x,h)+water*drift;
    let jet=v*vec2f(1.37,1.691)+vec2f(0.133*t+seed,-0.081*t);
    let high=weaveCloud(jet);
    let cloud=weaveCloud(3.37*jet+high+0.091*t);
    let dusk=vec3f(0.191,0.019,0.219);
    let night=vec3f(0.017,0.017,0.073);
    let pink=vec3f(1.397,0.137,0.281);
    let amber=vec3f(1.531,0.471,0.091);
    let cyan=vec3f(0.047,0.411,0.841);
    let violet=mix(dusk,cyan,satur(high*high));
    let steam=pin(h+0.11,0.231);
    let sparks=hanabiGlow(v,0u)+0.59*hanabiGlow(v,2u);
    var c=night+violet*(0.241+1.713*sq(high)*cloud);
    c+=pink*steam*sq(cloud)*(0.361+0.571*s.rhythm.x);
    let light=recordedLight(v*0.811,108u);
    c+=sparks*(0.371+1.13*sq(cloud)+0.331*high);
    c+=light*(2.071+0.611*cloud)+amber*dust(v*21.7,t);
    let rise=vec2f(0.391*sin(1.711*v.x+0.531*t+seed),-0.571*t);
    c+=hanabiEmbers(v*vec2f(5.731,6.71)+rise,t)*1.391;
    let peak=noise2(vec2f(2.731*v.x,10.+seed));
    let ridge=noise2(vec2f(9.131*v.x,0.31+seed));
    let edge=-0.253+0.121*peak+0.041*ridge+0.213*sq(v.x*0.537);
    let spire=1.-smoothstep(-0.011,0.013,h-edge);
    c=mix(c,0.491*night+0.17*violet*peak,spire);
    let city=noise2(vec2f(floor(v.x*67.),seed+1.));
    let pier=pin(h+0.267-0.049*city,0.017);
    let town=mix(amber,cyan,city)*sq(city)*pier;
    let gold=pin(h+0.253,0.041);
    c+=amber*gold*(0.191+0.411*city)*sq(high);
    c+=0.331*violet*pin(h-edge,0.049)*cloud;
    c+=town*(0.41+1.21*s.chord.w)+amber*pin(h+0.267,0.004)*0.571;
    let sheen=0.311+0.391*sq(reflectance)+0.311*wave;
    c*=mix(1.,sheen,water);
    c+=water*violet*sq(reflectance)*0.319;
    return expose(q,c/(1.+0.229*c));
}
