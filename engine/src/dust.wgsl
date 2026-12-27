// Points of light in moving fields. The velocity of a point includes
// its motion towards the eye. The streak is a small line exposure in
// pixels. Integrate both ends so even a point at rest has a round core.
struct Speck {
    @builtin(position) clip:vec4f,
    @location(0) dye:vec3f,
    @location(1) local:vec2f,
    @location(2) reach:f32,
}

@vertex fn dustPoint(@builtin(vertex_index) v:u32,@builtin(instance_index) id:u32)->Speck {
    var n=scoreView[id];
    if u32(s.solo.y)==EVERSION {n=eversionInk(id,n);}
    let p=soloProject(n.position);
    let distance=3.71-n.position.z;
    let scale=3.71*s.framing.z/distance;
    let d=(n.axis.xy+n.axis.z*n.position.xy/distance)*scale;
    let speed=length(d);
    let tangent=select(vec2f(1.,0.),d/max(0.00001,speed),speed>0.00001);
    let normal=vec2f(-tangent.y,tangent.x);
    let h=min(s.view.x,s.view.y);
    let radius=n.size*scale*clamp(h/1080.,0.39,2.57);
    let width=sqrt(sq(radius)+0.35);
    let reach=min(7.5,0.25*h*n.accent*speed/width);
    let square=vec2f(f32(v&1u),f32(v>>1u))*2.-1.;
    let local=square*vec2f(3.71+reach,3.71);
    let at=p.xy+2.*width*(tangent*local.x+normal*local.y)/s.view.xy;
    let power=radius/width*inverseSqrt(1.+0.39*reach);
    return Speck(vec4f(at,0.,1.),n.color*n.light*power,local,reach);
}

@fragment fn dustGlow(spark:Speck)->@location(0) vec4f {
    let r2=sq(max(0.,abs(spark.local.x)-spark.reach))+sq(spark.local.y);
    let core=exp2(-1.63*r2);
    let halo=exp2(-0.43*r2);
    let gain=core+0.19*halo*s.style.z;
    let light=spark.dye*gain;
    let shade=1.-exp(-0.47*max(light.r,max(light.g,light.b)));
    return vec4f(1.-exp(-light),shade)*s.solo.x;
}

// Two opposing banks of jets. Freeze the launch energy in the
// original 60 Hz spectrum row so that each droplet follows one
// parabola to the end, even across a wrap of the history.
fn fountain(i:u32)->Note {
    let j=i/FOUNTAIN_COLUMNS;
    let column=i%FOUNTAIN_COLUMNS;
    let side=select(-1.,1.,column%2u==1u);
    let u=(f32(column/2u)+0.5)*2./f32(FOUNTAIN_COLUMNS);
    let realTime=j<4u;
    let step=max(4u,j)-4u;
    let age=select(max(0.0001,f32(step)+s.transport.y),0.,realTime);
    let seed=u32(row(i32(step)+1))*FOUNTAIN_COLUMNS+column;
    let q=soloTone(u,side,age);
    // Keep gravity upright even on a tall display.
    let w=clamp(s.view.x/s.view.y,1.,2.39);
    let height=clamp(s.view.y/s.view.x,1.,1.93);
    let t=(age+0.61*random(seed))/60.;
    let angle=TAU*u+2.37*s.solo.z;
    let root=vec3f(w*side*(0.151+0.243*u),-0.671+0.049*cos(u*PI),0.17*sin(angle));
    let jet=0.51*q.mass+0.91*q.level+0.53*q.attack;
    let vx=w*side*((u-0.431)*1.071+0.031*cos(angle));
    let vy=1.71+1.971*(1.-exp(-1.57*jet));
    let vz=0.49*sin(angle+0.317)+0.11*side;
    let nozzle=vec3f(vx,vy,vz);
    let fall=vec3f(0.,-5.03,0.);
    var p=root+t*nozzle+0.5*t*t*fall;
    var velocity=nozzle+t*fall;
    let drum=dot(q.strikes,vec3f(0.69,0.53,0.51));
    let base=vec3f(0.07,1.21,1.57);
    let fire=vec3f(1.71,0.37,0.07);
    let shade=mix(select(base,fire,side>0.),q.light,0.221+0.23*u);
    let bubble=q.attack+0.69*drum+0.31*q.lead;
    let dye=shade+vec3f(0.41,0.61,0.577)*(0.39*jet+0.31*q.chord+bubble);
    let falloff=smoothstep(-0.93,-0.57,p.y)*(1.-smoothstep(1.19,1.41,t));
    let brightness=(0.31+0.79*jet+0.37*bubble+0.21*s.rhythm.x)*falloff;
    var width=0.91+0.23*random(seed+171u)+0.29*bubble;
    var light=brightness;
    if realTime {
        let h=f32(j)/3.;
        let spout=0.031+0.061*s.rhythm.x+0.131*jet+0.071*drum+0.079*q.lead;
        p=root+h*vec3f(0.,spout,0.);
        velocity=vec3f(0.,spout*11.,0.);
        light=0.73+jet+bubble+0.61*drum;
        width=1.73-0.31*h;
    }
    let tilt=0.131*sin(0.37*s.orbit.x);
    let yaw=0.19*cos(0.31*s.orbit.x+s.solo.z);
    let scale=vec3f(1.,height,1.);
    return Note(pose(p*scale,tilt,yaw,0.),width,dye,light,pose(velocity*scale,tilt,yaw,0.),0.011);
}

// A Chladni figure. Exchange two standing waves on a square plate.
// The two coordinates of the slope give the direction towards a node.
// Limit the distance a grain can travel near a crossing of two lines.
fn resonance(p:vec2f, modes:vec2f, weight:f32)->vec3f {
    let k=PI*modes;
    let a=k*p;
    let b=k.yx*p;
    let c=cos(a);
    let d=cos(b);
    let za=c.x*c.y;
    let zb=d.x*d.y;
    let slope=weight*k.yx*sin(b)*d.yx-k*sin(a)*c.yx;
    return vec3f(za-weight*zb,slope);
}

fn cymatics(i:u32)->Note {
    let jitter=vec2f(random(i+31u),random(i+491u));
    let cell=vec2f(f32(i%CYMATICS_COLUMNS),f32(i/CYMATICS_COLUMNS));
    let origin=(cell+jitter)/vec2f(f32(CYMATICS_COLUMNS),f32(CYMATICS_ROWS));
    let offset=2.*origin-1.;
    let phase=s.orbit.x+2.13*s.solo.z;
    let r=length(offset);
    let u=satur(0.81*r);
    let q=soloTone(u,tanh(5.*offset.x),0.);
    let variation=u32(s.solo.z)%4u;
    let a=vec4f(3.,2.,1.,3.)[variation];
    let b=vec4f(7.,5.,5.,5.)[variation];
    let weight=1.+0.197*sin(0.61*phase)+0.133*s.chord.x;
    let blend=smoothstep(-0.31,0.53,sin(0.37*phase)+0.19*s.chord.y);
    var grain=origin;
    var height=0.;
    for (var j=0;j<2;j++) {
        let first=resonance(grain,vec2f(a,b),weight);
        let second=resonance(grain,vec2f(a+1.,select(b-1.,b+1.,variation==3u)),weight);
        let f=mix(first,second,blend);
        if j==0 {height=f.x;}
        grain-=0.83*f.x*f.yz/(dot(f.yz,f.yz)+23.);
    }
    let strike=dot(q.strikes,vec3f(0.81,0.53,0.67));
    let release=0.29*q.attack+0.17*strike+0.29*s.kit.y;
    let bed=mix(grain,origin,satur(release));
    let rise=0.029+0.079*q.level+0.11*q.lead+0.071*strike;
    let wave=0.079*sin(5.31*r-2.17*phase)+0.047*s.rhythm.x;
    let pos=vec3f((bed-0.5)*1.49,wave+rise*height);
    let tilt=0.61*sin(0.37*phase)+0.19*s.pose.z;
    let yaw=0.57*cos(0.31*phase);
    let roll=0.15*phase+0.19*sin(0.39*phase);
    let p=pose(pos,tilt,yaw,roll);
    let frost=vec3f(0.49,1.319,1.73);
    let gold=vec3f(1.61,0.71,0.117);
    let inlay=0.431*q.chord+0.57*sq(sin(5.71*u-1.67*phase))+0.41*s.kit.z;
    let dye=mix(mix(frost,gold,satur(inlay)),q.light,0.27);
    let light=0.563+0.59*q.level+0.31*q.lead+0.31*strike+0.39*release;
    let radius=1.13+0.57*random(i+73u)+0.19*s.kit.z;
    return Note(p,radius,dye,light*(1.+0.57*p.z),vec3f(0.),0.);
}

// The bass lives in the golden bulge. Pairs of arms carry bass to
// treble in opposite stereo channels. An older generation of stars
// drifts out of the bright blue lanes to leave a pink wake.
fn pinwheel(i:u32)->Note {
    let line=i/PINWHEEL_COLUMNS;
    let column=i%PINWHEEL_COLUMNS;
    let u=(f32(column)+random(i+863u))/f32(PINWHEEL_COLUMNS);
    let arms=select(2u,4u,u32(s.solo.z)%3u==1u);
    let arm=line%arms;
    let side=select(-1.,1.,arm%2u==1u);
    let lag=f32(line)/f32(PINWHEEL_ROWS);
    let age=63.*sq(max(0.,lag-0.21))*s.style.w;
    let q=soloTone(u,side,age);
    let bend=random(i)+random(i+719u)+random(i+991u)-1.5;
    let rise=random(i+211u)+random(i+997u)-1.;
    let bass=1.-smoothstep(0.17,0.39,u);
    let bar=select(4.17,3.17,arms==4u);
    let spin=0.39*s.orbit.x+0.13*s.orbit.y+0.071*s.solo.z;
    let origin=TAU*f32(arm)/f32(arms);
    let radius=0.019+1.13*pow(u,1.17);
    let dispersal=0.23+0.71*lag+0.71*bass+0.27*q.attack;
    let angle=origin+spin+bar*log(0.131+radius)+dispersal*bend+0.0047*age+0.49*q.mass+0.31*q.lead;
    let swell=0.57*q.mass+0.41*q.level+0.29*q.lead;
    let blow=dot(q.strikes,vec3f(0.71,0.51,0.47));
    let wave=0.063*sin(3.*angle-2.31*spin)+0.11*blow+0.049*q.level;
    let thickness=0.067+0.21*bass+0.19*swell+0.21*q.attack;
    let r=radius*(1.+0.071*s.rhythm.x+0.047*q.mass+0.057*blow);
    let point=vec3f(r*cos(angle),wave+rise*thickness,r*sin(angle));
    let velocity=vec3f(-point.z,0.,point.x);
    let tilt=0.71+0.41*sin(spin*0.71)+0.11*s.pose.z;
    let roll=soloAxis()+0.31*cos(spin*0.59);
    let size=0.663+0.31*smoothstep(1.,1.67,soloWidth())-0.089*smoothstep(0.73,1.17,tilt);
    let p=pose(point,tilt,0.,roll)*size;
    let core=vec3f(1.73,0.79,0.17);
    let vapor=vec3f(0.43,0.79,1.69);
    let nebula=vec3f(1.73,0.197,0.31);
    let hot=smoothstep(0.11,0.69,bend+0.27*q.chord);
    let tint=mix(mix(vapor,nebula,hot),core,bass);
    let dye=mix(tint,q.light,0.27)+vec3f(0.37,0.39,0.53)*q.lead;
    let flare=(0.613+0.97*swell+0.87*q.attack+0.79*blow)*(1.19-0.39*lag);
    let light=flare*clamp(1.+0.67*p.z,0.47,1.57);
    let width=1.03+1.317*sq(random(i+1013u))+0.57*q.attack+0.21*s.kit.z;
    return Note(p,width,dye,light,pose(velocity,tilt,0.,roll),0.0071);
}

// A turn travels from one end of the flock to the other. Take the
// cant of each section from the lead that reached it, and open that
// section from its own pair of live frequency bins. The volume folds
// back through itself and flashes from the lit side to the underside.
fn starlings(i:u32)->Note {
    let cell=i%STARLINGS_COLUMNS;
    let x=(f32(cell)+random(i+233u))*2./f32(STARLINGS_COLUMNS)-1.;
    let level=random(i+139u);
    let u=abs(x);
    let q=soloTone(u,tanh(7.*x),0.);
    let t=s.orbit.x+0.73*s.solo.z;
    let direction=select(-1.,1.,u32(s.solo.z)%2u==0u);
    let phase=0.67*t-4.119*x;
    let bend=0.73*t+3.71*x;
    let call=phraseAt(21.*(direction*x+1.));
    let cue=call.y*(0.33*call.z+0.13*call.w);
    let flight=0.63*soloWidth();
    let lead=vec3f(x+0.31*sin(phase),0.327*sin(bend)+0.171*sin(phase),0.31*cos(phase));
    let leader=vec3f(lead.x*flight,lead.y+cue,lead.z);
    let bearing=vec3f((1.-1.277*cos(phase))*flight,
        1.213*cos(bend)-0.704*cos(phase),1.277*sin(phase));
    let a=TAU*random(i+931u)+1.31*x+t*0.47;
    let r=sqrt(level)*pow(1.-sq(u),0.437);
    let disturbance=dot(q.strikes,vec3f(0.67,0.53,0.47));
    let deflect=0.13*q.mass+0.031*q.level+0.079*q.lead+0.057*disturbance;
    let bulk=0.271+deflect+0.091*cos(3.*x+t)+0.047*s.rhythm.x;
    let bank=0.49*t+1.71*sin(4.31*x+t*0.531)+1.73*cue+0.31*s.chord.y;
    let sx=r*cos(a)*bulk;
    let sy=r*sin(a)*0.41*bulk+0.197*sin(2.53*x+0.41*t)*sin(7.91*sx);
    let offset=vec3f(0.37*sx,turn(vec2f(sx,sy),bank));
    let tilt=0.21*sin(0.511*t);
    let yaw=0.131*cos(0.49*t);
    let roll=soloAxis()+0.071*s.pose.x;
    let p=pose(leader+offset,tilt,yaw,roll);
    let v=pose(bearing,tilt,yaw,roll);
    let vector=v*inverseSqrt(max(0.019,dot(v,v)));
    let amber=vec3f(1.67,0.83,0.131);
    let blue=vec3f(0.411,0.89,1.37);
    let orientation=smoothstep(-0.51,0.49,cos(bank)+0.39*sin(bank+a));
    let wing=mix(amber,blue,orientation);
    let iridescence=vec3f(1.43,0.13,0.479);
    let tint=mix(wing,iridescence,smoothstep(0.091,0.23,sx));
    let light=mix(tint,q.light,0.21)+0.31*q.chord;
    let glint=pin(cos(bank+0.391*sin(a)),0.117)*0.39;
    let speed=0.39+glint+0.67*q.level+0.39*q.attack+0.53*disturbance+0.41*q.lead;
    let power=speed*(0.83+0.51*p.z);
    let width=0.81+0.53*random(i+7u)+0.29*s.kit.z;
    return Note(p,width,light,power,vector,0.0073);
}
