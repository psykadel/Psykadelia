// Stereo voltage, musical intervals and the history of a live spectrum
// give these strokes different ways of folding through space.
fn tracePoint(p:vec3f,size:f32,color:vec3f,exposure:f32)->Note {
    return Note(p,size,color,exposure,vec3f(0.),0.);
}

// A time axis perpendicular to a mid/side display. Each of twelve pens
// sees the same nine milliseconds from a different angle. The trace
// narrows or expands in mono. Stereo separation twists it off the radius.
fn vectorscope(i:u32)->Note {
    let count=VECTORSCOPE_STEPS;
    let j=i/(count+1u);
    let k=i%(count+1u);
    let x=f32(k)/f32(count);
    let u=2.*x-1.;
    let v=s.solo.z;
    let t=s.orbit.x+v*0.731;
    let a=TAU*f32(j)/f32(VECTORSCOPE_STROKES);
    let side=cos(a);
    let q=soloTone(x,side,0.);
    let neighbours=bands.waveform[max(k,2u)-2u]+bands.waveform[min(k+2u,count)];
    let shoulders=bands.waveform[max(k,5u)-5u]+bands.waveform[min(k+5u,count)];
    let instant=0.39*bands.waveform[k]+0.21*neighbours+0.095*shoulders;
    // Keep one stereo pair of fast pens. Give the rest progressively
    // longer phosphor persistence. Each invocation owns just its own
    // point and can only see its last *submitted* frame. Re-seed after
    // a seek, a gap or a change of instrument.
    let dt=s.solo.w;
    var lr=instant;
    if dt>0. {
        let decay=0.017+0.101*abs(sin(a));
        lr=mix(instant,scorePoints[i].axis.xy,exp(-dt/decay));
    }
    let mid=0.5*(lr.x+lr.y);
    let wide=0.5*(lr.y-lr.x);
    let envelope=1.-sq(sq(u));
    let spring=sin(t*0.49+0.391*s.chord.y);
    let pitch=0.29*s.gesture.y+0.49*q.lead;
    let sweep=t*0.671+u*(1.41+1.21*spring+pitch)*s.style.x;
    let tip=(0.043+0.24*envelope)*(0.73+0.29*s.view.w);
    let level=0.093*q.mass+0.041*q.level+0.031*q.chord+0.05*q.lead;
    let stroke=dot(q.strikes,vec3f(0.13,0.073,0.037));
    let width=0.51+0.49*envelope;
    let radius=tip+width*(0.31*mid+level+stroke);
    let displacement=width*(0.47*wide+0.043*q.pan*q.mass);
    let pair=turn(vec2f(radius,displacement),a+sweep);
    let arch=vec2f(0.19*sin(3.51*u+0.71*t),0.23*cos(2.61*u+0.59*t));
    let yy=pair+arch+vec2f(0.13*s.poise.y,0.);
    let xx=soloWidth()*0.837*u+0.093*wide;
    let yaw=0.271*sin(0.413*t)+0.061*s.stereo.x;
    let spin=soloAxis()+0.113*spring+0.043*s.pose.x;
    let p=pose(vec3f(xx,yy),0.19*s.pose.z,yaw,spin);
    let heat=max(abs(instant.x),abs(instant.y))+q.attack+0.39*q.lead;
    let flame=mix(vec3f(1.47,0.041,0.193),vec3f(1.57,0.59,0.043),satur(0.21+heat));
    let ice=mix(vec3f(0.071,0.531,1.591),vec3f(0.13,1.39,0.93),satur(heat));
    let dye=mix(mix(ice,flame,smoothstep(-0.57,0.57,side)),q.light,0.211);
    let gain=0.43+0.33*q.level+0.51*q.attack+0.37*q.lead+0.23*q.chord+1.31*stroke;
    let depth=clamp(0.79+0.83*p.z,0.31,1.59);
    let line=0.97+0.41*depth+0.21*heat;
    let glow=1.69*depth*gain*smoothstep(0.,0.113,envelope);
    return Note(p,line,dye+0.49*sq(heat),glow,vec3f(lr,0.),0.);
}

// A rose engine. The two gears turn in opposite directions. Choose
// coprime counts to complete the rosette in one pass. The third gear
// turns with the first, steering a smaller bobbin on the press.
fn guilloche(i:u32)->Note {
    let j=i/(GUILLOCHE_STEPS+1u);
    let angle=TAU*f32(i%(GUILLOCHE_STEPS+1u))/f32(GUILLOCHE_STEPS);
    let lag=f32(j)/f32(GUILLOCHE_STROKES-1u);
    let age=lag*19.31*s.style.w;
    let variant=u32(s.solo.z)%4u;
    let t=0.79*s.orbit.x+0.391*s.solo.z;
    let band=0.5-0.49*cos(angle);
    let q=soloTone(band,sin(angle),age);
    let fast=vec4f(8.,7.,11.,9.)[variant];
    let slow=vec4f(3.,2.,4.,5.)[variant];
    let stretch=0.5+0.5*sin(t*0.79+0.71*sin(t*0.31)+0.493*s.chord.y);
    let thread=lag*(0.71+0.89*stretch);
    let pressure=dot(q.strikes,vec3f(0.079,0.051,0.023));
    let shaft=slow*angle+0.59*thread+0.079*s.gesture.y;
    let jewel=fast*angle+0.89*thread+0.43*cos(t)+0.37*s.chord.x;
    let bobbin=4.*slow*angle-1.31*thread+0.71*t;
    let key=0.093*s.tonality.z+0.079*q.mass+0.029*q.level+0.023*q.chord;
    let r=0.377+0.11*lag+key+0.079*s.feeling.z;
    let spring=0.213+0.091*stretch-0.091*lag+0.071*q.lead+pressure;
    let texture=0.047+0.061*stretch+0.031*q.attack;
    let face=turn(vec2f(r,0.),shaft)+turn(vec2f(spring,0.),-jewel);
    let disc=face+s.style.x*turn(vec2f(texture,0.),bobbin);
    let fold=angle*(fast-slow)+thread*2.39-0.73*t;
    let relief=angle*(fast+slow)+0.41*t;
    let z=(0.103+0.113*s.chord.y+0.111*s.rhythm.x)*sin(fold)+0.067*cos(relief);
    let tilt=0.39+0.371*sin(0.391*t)-0.137*s.chord.w;
    let roll=t*0.37+0.093*s.pose.x;
    let scale=0.61+0.19*s.solo.x+0.079*s.dynamics.y+0.13*s.view.w;
    let p=pose(vec3f(disc,z)*scale,tilt,0.47*cos(t*0.71)+0.071*s.pose.z,roll);
    // A narrow glint travels across the pleats as the stereo image moves.
    let glint=sq(pin(sin(fold*0.5+0.47*t+q.pan),0.231));
    let red=vec3f(1.23,0.031,0.149);
    let violet=vec3f(0.43,0.047,1.43);
    let bronze=mix(red,violet,0.27+0.24*cos(angle*slow+t));
    let pale=vec3f(1.67,0.871,0.137);
    let metal=mix(pale,bronze,smoothstep(0.073,0.79,lag+0.237*sin(jewel)));
    let dye=mix(metal,q.light,0.103+0.19*q.lead);
    let base=0.31+0.27*q.level+0.39*q.attack+0.29*q.lead+0.173*q.chord;
    let light=base+0.49*glint+0.79*pressure;
    let touch=0.67+0.49*p.z+0.21*cos(PI*lag);
    let width=0.61+0.17*glint+0.21*sq(2.*lag-1.);
    return tracePoint(p,width,dye+0.47*glint,1.21*light*touch);
}

// The live spectrum is the near edge. Behind it, a little under four
// seconds of sound recede towards a vanishing point. Spend more of the
// rows on the first few beats, where transients are closest together.
fn waterfall(i:u32)->Note {
    let j=i/(WATERFALL_STEPS+1u);
    let band=f32(i%(WATERFALL_STEPS+1u))/f32(WATERFALL_STEPS);
    let v=u32(s.solo.z);
    let x=2.*band-1.;
    let u=select(x,-x,(v&1u)==1u);
    let f=f32(j)/f32(WATERFALL_STROKES-1u);
    let age=(0.47+0.53*f)*f*231.*min(1.,s.style.w);
    let q=soloTone(band,tanh(3.*u),age);
    let t=s.orbit.x+1.419*s.solo.z;
    let crest=max(0.,q.level-0.73*q.mass);
    let strike=dot(q.strikes,vec3f(0.23,0.179,0.093));
    let height=0.293*q.level+0.231*q.mass+0.241*crest+0.27*q.lead+0.067*q.chord;
    let peak=height/(1.+0.49*height)+strike;
    let detail=0.053*q.attack+0.071*q.strikes.z;
    let edge=1.-smoothstep(0.71,1.171,abs(x));
    let lift=0.83+0.23*s.view.w;
    let wind=0.073*sin(3.17*x-0.41*t+4.13*f)*s.style.x;
    let y=-0.59+1.17*f+lift*edge*(peak+detail)+wind;
    let span=soloWidth()*(0.641+0.127*f);
    let yaw=0.247*sin(0.29*t)+0.049*s.poise.x;
    let sweep=0.041*sin(t*0.71)+0.051*s.pose.z;
    let z=0.55-3.11*f+0.071*q.pan*q.mass;
    let field=vec3f(span*u,y,z+0.39);
    let view=pose(field,sweep,yaw,0.);
    let xy=turn(view.xy,soloAxis()+0.057*cos(t*0.31));
    let p=vec3f(xy,view.z-0.39);
    let snow=satur(0.91*crest+0.611*q.lead+0.49*q.attack+1.41*strike);
    let front=vec3f(1.43,0.59,0.089)+vec3f(0.37,0.67,0.79)*snow;
    let near=mix(vec3f(1.39,0.041,0.23),front,satur(0.47+peak-0.47*u));
    let basin=mix(vec3f(0.021,1.21,1.57),vec3f(0.271,0.063,1.47),smoothstep(0.31,0.87,f));
    let tone=mix(near,basin,smoothstep(0.09,0.49,f+0.071*wind));
    let color=mix(tone,q.light,0.157)+0.61*sq(snow);
    let line=select(0.83-0.29*f,1.81,j==0u)+0.19*snow;
    let light=0.49+0.39*q.mass+0.91*snow+0.31*q.chord+0.59*q.lead;
    let mist=(1.-0.531*f)*smoothstep(0.,0.119,1.-abs(x));
    let pulse=select(0.87,1.71,j==0u);
    return tracePoint(p,line,color,mist*light*pulse);
}

// Keep one hoop on the live edge. An attack propagates both towards the
// eye and into the distance. Successive hoops travel along the bent tube
// and go dark at *both* ends before being recycled.
fn hyperspace(i:u32)->Note {
    let j=i/(HYPERSPACE_STEPS+1u);
    let angle=TAU*f32(i%(HYPERSPACE_STEPS+1u))/f32(HYPERSPACE_STEPS);
    let t=s.orbit.x+0.73*s.solo.z;
    let count=f32(HYPERSPACE_STROKES-1u);
    let offset=t*(1.73/count);
    let throat=0.383;
    let f=select(fract(f32(j)/count-offset),throat,j==0u);
    let age=abs(f-throat)*311.*min(1.,s.style.w);
    let u=0.5-0.49*cos(angle);
    let q=soloTone(u,sin(angle),age);
    let travel=t*0.61+5.73*f;
    let centerline=vec2f(0.33*sin(4.39*f-0.39*t),0.211*cos(5.13*f-0.47*t));
    // The camera already follows the pan. A slower lean sets the
    // vanishing point, so a hard pan cannot drag the whole tunnel.
    let bend=vec2f(0.173*s.poise.x,0.071*s.poise.y);
    let orbit=centerline+f*bend;
    let n=vec4f(4.,5.,6.,3.)[u32(s.solo.z)%4u];
    let scallop=0.091*sin((n+1.)*angle+3.1*f-0.61*t);
    let pleat=0.113*cos(n*angle-3.91*f+0.311*t);
    let roll=0.71*f+0.173*t+0.23*sin(travel);
    let twist=angle+roll+0.039*q.pan*q.mass;
    let punch=dot(q.strikes,vec3f(0.131,0.091,0.061));
    let live=0.13*q.level+0.141*q.mass+0.11*q.lead+0.039*q.chord;
    let shape=(scallop+pleat)*(0.91+0.29*s.chord.y)*s.style.x;
    let radial=0.53+shape+0.11*s.rhythm.x+punch+live/(1.+0.59*live);
    let xy=orbit+turn(vec2f(radial,0.),twist);
    let z=2.39-6.471*f+0.073*sin(4.*angle-travel)+0.13*q.attack;
    let p=vec3f(turn(xy,soloAxis()),z);
    let far=smoothstep(0.37,0.79,f);
    let cold=mix(vec3f(0.071,0.211,1.31),vec3f(0.071,1.33,1.13),
        smoothstep(0.091,0.37,f));
    let hot=mix(vec3f(1.39,0.371,0.063),vec3f(1.23,0.051,0.47),far);
    let dye=mix(mix(cold,hot,smoothstep(0.47,0.73,f)),q.light,0.173);
    let heat=0.49*q.attack+0.49*q.lead+0.27*q.level+punch;
    let power=0.73+heat+0.39*q.chord+0.47*q.strikes.z;
    let echo=0.51+0.39*cos(9.31*f-1.27*t+0.39*sin(angle)+0.47*s.gesture.z);
    let mist=smoothstep(0.,0.173,f)*(1.-smoothstep(0.79,1.,f));
    let glint=select(0.29*heat,0.53+0.73*heat,j==0u);
    let exposure=select(0.29+0.67*echo,1.61,j==0u);
    let line=select(1.271-0.73*f,1.71,j==0u)+0.31*heat;
    return tracePoint(p,line,dye+glint,power*mist*exposure);
}

// Wind harp. Each string has a fixed point at either end. Excite
// harmonics separately, with a node at the centre of the second mode
// and two nodes inside the third. Read the stereo image along its length.
fn aeolian(i:u32)->Note {
    let j=i/(AEOLIAN_STEPS+1u);
    let k=i%(AEOLIAN_STEPS+1u);
    let band=f32(j)/f32(AEOLIAN_STROKES-1u);
    let u=2.*band-1.;
    let across=f32(k)/f32(AEOLIAN_STEPS);
    let v=2.*across-1.;
    let angle=PI*across;
    let t=s.orbit.x+0.571*s.solo.z;
    let q=soloTone(band,v,0.);
    let arch=1.-sq(u);
    let bend=4.1*u+0.579*t;
    let head=2.11*u-0.39*t;
    let arc=0.137*sin(1.37*bend)+0.061*arch*sin(9.*u-0.37*t);
    let phase=5.131*u-2.11*t+0.41*sin(head);
    let bass=q.strikes.x;
    let voice=q.lead;
    let a=sin(angle)*sin(phase)*(0.059+0.071*q.mass+0.087*bass);
    let b=sin(2.*angle)*cos(1.71*phase)*(0.041*q.level+0.097*voice+0.067*q.strikes.y);
    let c=sin(3.*angle)*sin(2.17*phase)*(0.013+0.039*q.attack+0.039*q.strikes.z);
    let swing=s.style.x*(a+b+c+0.041*q.pan*q.level*sin(angle));
    let width=soloWidth()*(0.71+0.053*sin(0.47*t));
    let xx=width*u-0.119*v*cos(0.43*t)+swing;
    let height=0.193+0.319*arch+0.11*sin(bend)+0.079*s.rhythm.x;
    let yy=height*v+arc+0.029*sin(3.*angle+0.73*t)*sin(angle);
    let zz=0.37*sin(head)+0.179*sin(bend)*v+0.13*sin(2.*angle)*cos(phase);
    let phi=0.19*sin(0.53*t)+0.091*s.pose.z;
    let yaw=0.27*cos(0.31*t)+0.071*s.poise.x;
    let p=pose(vec3f(xx,yy,zz),phi,yaw,soloAxis()+0.073*sin(0.47*t));
    let gold=vec3f(1.53,0.71,0.073);
    let rose=vec3f(1.31,0.073,0.31);
    let blue=vec3f(0.057,0.491,1.43);
    let green=vec3f(0.171,1.47,0.59);
    let red=mix(rose,gold,satur(0.31+q.level+0.27*sin(bend)));
    let ice=mix(blue,green,satur(0.41+voice+0.31*cos(bend)));
    let tint=mix(red,ice,smoothstep(-0.59,0.41,u+0.39*v+0.17*sin(0.79*t)));
    let dye=mix(tint,q.light,0.19);
    // A glissando moves the centre of the lit portion. Reflections
    // cross the nodes of the idle strings as their neighbours sound.
    let hammer=dot(q.strikes,vec3f(0.831,0.719,0.57));
    let strike=0.49*q.level+0.49*q.attack+0.23*q.chord+0.57*voice+hammer;
    let gliss=0.413*sin(phase*0.31)+0.27*q.pan+0.11*s.gesture.y;
    let echo=0.29*cos(bend)+0.23*sin(bend+1.73*t);
    let glint=sq(pin(v-gliss,0.17+0.09*strike))*strike;
    let flash=sq(pin(v-echo,0.043+0.041*voice))*(0.49+strike);
    let tip=(0.13+0.19*q.chord)*pin(1.-abs(v),0.037);
    let core=0.37*glint+0.47*flash+tip;
    let light=0.39+0.41*strike+1.47*core;
    let depth=0.73+0.53*p.z;
    let end=smoothstep(0.,0.053,1.-abs(v));
    let widthPx=0.79+0.21*depth+0.37*core;
    return tracePoint(p,widthPx,dye+core,1.61*light*depth*end);
}
