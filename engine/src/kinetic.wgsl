// A mechanical sky. Ecliptics swing freely on separate spherical
// shells. Measure width along each sphere to keep adjacent bands
// clear of one another even at the apex of a strike.
fn gimbalBand(i:u32)->Note {
    let u=f32(max(1u,i)-1u)/f32(GIMBAL_COUNT-2u);
    let side=select(-1.,1.,i%2u==1u);
    let q=soloTone(u,side,0.);
    let t=s.orbit.x+0.83*s.solo.z;
    let sector=1.91*u+0.61*t;
    let impact=dot(q.strikes,vec3f(0.51,0.39,0.29));
    let hot=0.39*q.level+0.21*q.mass+0.43*q.lead+0.23*q.attack+impact;
    let cant=0.47+1.27*sin(3.79*u+0.51*t)+0.37*s.chord.x;
    let tilt=0.79*t+1.7*u+0.21*s.rhythm.x+0.19*q.mass+0.11*q.lead;
    let yaw=cant+0.073*q.level+0.213*impact+0.091*q.pan;
    let roll=0.57*t+u*3.17+0.49*sin(sector);
    let r=0.169+0.0391*f32(max(1u,i)-1u);
    let thick=0.018+0.011*sq(cos(3.1*f32(i)+0.49*t))+0.019*hot/(0.57+hot);
    let gold=vec3f(1.461,0.617,0.071);
    let lapis=vec3f(0.071,0.173,0.69);
    let patina=vec3f(0.031,0.61,0.51);
    let enamel=mix(lapis,patina,0.5+0.47*cos(7.*u+0.47*t));
    let tone=select(enamel,gold,(i+u32(s.solo.z))%3u==1u);
    let dye=mix(tone,q.light,0.173+0.131*q.chord);
    let light=hot+0.27*q.chord;
    if i==0u {
        let orb=0.091+0.027*s.rhythm.x+0.019*s.kit.x;
        return Note(vec3f(0.),orb,vec3f(0.091,1.13,1.31),light,vec3f(tilt,cant,roll),0.);
    }
    return Note(vec3f(0.),r,dye,light,vec3f(tilt,yaw,roll),thick);
}

fn gimbalLathe(id:u32,i:u32)->Mirror {
    let q=scoreView[i];
    let j=id/GIMBAL_SIDES;
    let a=TAU*f32(id%GIMBAL_SIDES)/f32(GIMBAL_SIDES);
    let k=f32(j)/f32(GIMBAL_RINGS-1u);
    let b=TAU*fract(k);
    let form=vec2f(cos(b),sin(b));
    let face=sign(form)*pow(abs(form),vec2f(0.59));
    let sphere=i==0u;
    let angle=select(face.y*q.accent/q.size,PI*(k-0.5),sphere);
    let r=select(q.size+0.011*face.x,q.size,sphere);
    let latitude=select(cos(angle),0.,sphere && (j==0u || j==GIMBAL_RINGS-1u));
    let ring=vec3f(cos(a),sin(a),0.);
    let up=vec3f(0.,0.,1.);
    let local=latitude*ring+sin(angle)*up;
    let slope=cos(angle)*up-sin(angle)*ring;
    let gradient=sign(form)*pow(abs(form),vec2f(1.41));
    let crossSection=gradient.x*q.accent*local+gradient.y*0.011*slope;
    let normal=normalize(select(crossSection,local,sphere));
    let p=pose(local*r,q.axis.x,q.axis.y,q.axis.z);
    let n=pose(normal,q.axis.x,q.axis.y,q.axis.z);
    let plate=vec2f(select(face.y,2.,sphere),sin(6.*a));
    return Mirror(solidProject(p),n,p,vec4f(q.color,q.light),plate);
}

fn gimbalFinish(m:Mirror,n:vec3f,metal:vec3f)->vec4f {
    let across=abs(m.surface.x);
    let light=m.light.w;
    let dye=m.light.rgb;
    let gem=across>1.51;
    let trim=smoothstep(0.61,0.839,across);
    let pearl=vec3f(1.47,0.97,0.43);
    let shine=pin(m.surface.y,0.21);
    let dial=shine*(1.-smoothstep(0.23,0.69,across));
    let rim=mix(dye,pearl,0.73*trim+0.43*dial);
    let highlight=metal*(0.271+rim)*(0.53+0.29*light);
    let engraving=pearl*(0.13*dial+0.17*trim);
    let inlay=dye*(0.17+0.49*light);
    let lens=0.51+sq(1.-shellFresnel(m.point,n));
    let core=(0.67+0.73*light)*dye*lens+0.47*metal;
    return vec4f(1.-exp(-select(highlight+engraving+inlay,core,gem)),1.);
}

// Split a spectral ridge into two banks of hexagonal crystals. The left
// and right channels share the same seam but grow separate terminations.
fn quartzBand(i:u32)->Note {
    let u=f32(i/2u)/f32(QUARTZ_COUNT/2u-1u);
    let side=select(-1.,1.,(i&1u)!=0u);
    let x=2.*u-1.;
    let q=soloTone(u,side,0.);
    let t=s.orbit.x+0.61*s.solo.z;
    let pulse=dot(q.strikes,vec3f(0.57,0.41,0.41));
    let bass=0.079*s.rhythm.x;
    let crest=max(0.,q.level-q.mass);
    let heat=0.49*q.level+0.79*crest+0.43*q.attack+0.29*q.lead+0.27*q.chord+pulse;
    let root=vec3f(0.891*soloWidth()*x,0.113*sin(3.*x+0.47*t),0.171*cos(3.1*x+0.39*t));
    let spread=0.17*x+0.091*sin(27.*x+0.79*t);
    let tilt=0.379*sin(4.37*x+1.13*side-0.49*t)+0.11*q.pan;
    let axis=normalize(vec3f(sin(spread),side*cos(spread),sin(tilt)));
    let pitch=0.217*sin(0.531*t)+0.071*s.pose.z;
    let yaw=0.271*sin(0.379*t);
    let roll=soloAxis()+0.097*sin(0.47*t);
    let grain=random(i+913u);
    let height=0.053+0.119*grain+bass+0.73*heat/(1.+0.71*heat);
    let taper=1.-0.51*pow(abs(x),3.);
    let r=height*taper;
    let body=vec3f(0.073,0.97,1.37);
    let violet=vec3f(0.53,0.13,1.31);
    let pink=vec3f(1.31,0.21,0.53);
    let veil=mix(violet,select(body,pink,side<0.),0.53+0.41*cos(7.31*u+t*0.51));
    let mood=u32(s.solo.z)%3u;
    let foil=select(vec3f(1.37,0.51,0.071),vec3f(0.071,1.319,0.67),mood==1u);
    let gem=mix(veil,foil,select(0.,0.311+0.39*grain,mood!=0u));
    let tint=mix(gem,q.light,0.21);
    let angle=0.231*f32(i/2u)+0.73*sin(5.91*x+0.57*t)+0.19*q.lead;
    return Note(pose(root,pitch,yaw,roll),r,tint,heat,pose(axis,pitch,yaw,roll),angle);
}

fn quartzLathe(id:u32,i:u32)->Mirror {
    let q=scoreView[i];
    let ring=id/QUARTZ_SIDES;
    let k=id%QUARTZ_SIDES;
    let base=q.position;
    let a=normalize(cross(q.axis,vec3f(0.,0.,1.)));
    let b=cross(q.axis,a);
    // Adjacent faces share a corner but keep their own flat normals.
    let halfStep=TAU/f32(QUARTZ_SIDES);
    let sector=k/2u;
    let corner=sector+k%2u;
    let angle=q.accent+halfStep*f32(2u*corner%QUARTZ_SIDES);
    let face=q.accent+halfStep*f32(2u*sector+1u);
    let ray=cos(angle)*a+sin(angle)*b;
    let normal=cos(face)*a+sin(face)*b;
    let width=0.83*soloWidth()/f32(QUARTZ_COUNT/2u);
    let radius=width*(0.89+0.31*satur(q.light));
    let height=min(2.31*radius,0.47*q.size);
    let shoulder=q.size-height;
    let crown=radius*cos(halfStep)/height;
    let bevel=min(0.13*radius,0.11*shoulder);
    let dist=array<f32,9>(0.,0.,0.,bevel,shoulder-bevel,shoulder,shoulder,shoulder+bevel,q.size)[ring];
    let r=array<f32,9>(0.,radius-bevel,radius-bevel,radius,radius,radius,radius,radius*(1.-bevel/height),0.)[ring];
    let slope=array<f32,9>(-1.,-1.,-0.57,0.,0.,0.,crown,crown,crown)[ring];
    let n=select(normalize(normal+q.axis*slope),-q.axis,ring<=1u);
    let p=base+dist*q.axis+r*ray;
    let ledge=f32(k%2u)*2.-1.;
    let summit=(dist-shoulder)/height;
    return Mirror(solidProject(p),n,p,vec4f(q.color,q.light),vec2f(ledge,summit));
}

fn quartzFinish(m:Mirror,n:vec3f,metal:vec3f)->vec4f {
    let eye=normalize(vec3f(0.,0.,3.71)-m.point);
    let normal=select(n,-n,dot(n,eye)<0.);
    let incident=-eye;
    let ray=refract(incident,normal,1./1.544);
    let uv=0.5+soloProject(m.point).xy*vec2f(0.5,-0.5);
    let shift=0.29*soloFit()*(ray.xy-incident.xy)*vec2f(1.,-1.);
    let passing=textureSampleLevel(ink,linearClamp,uv+shift,0.).rgb;
    let tint=m.light.rgb;
    let glow=m.light.w;
    let light=(1.-exp(-1.17*passing))*(0.31+1.19*tint);
    let edge=1.-satur(dot(normal,eye));
    let rim=smoothstep(0.77,1.,abs(m.surface.x));
    let bevel=pin(m.surface.y,0.057);
    let face=m.surface.x;
    let growth=m.surface.y;
    // Successive growth fronts leave little terraces in the glass.
    // Let the near edge catch a band of colour from inside the prism.
    let axis=0.43*face+3.41*growth+1.73*normal.z;
    let vein=pin(growth+1.39+0.19*face,0.153);
    let band=vec3f(0.31,0.47,0.73)+0.29*cos(axis+vec3f(0.,2.17,4.39));
    let terrace=0.19*sin(7.13*growth)+0.31*vein;
    let sky=metal*(0.091+0.39*sq(edge)+0.51*rim+0.43*bevel);
    let crystal=tint*(0.079+0.49*glow)*(0.91+0.47*normal.x+terrace);
    let tip=satur(growth+0.63)*(0.29+0.37*glow);
    let polished=sky+crystal+light+tip+band*(0.23+0.71*vein)*sq(1.-face*face);
    return vec4f(1.-exp(-polished),1.);
}

// Branching electrical discharges. Each bend has a permanent place
// along the channel. Vary it smoothly in time to keep fast passages
// connected, including the short return strokes beside the leader.
fn voltaKnot(k:u32)->vec3f {
    return vec3f(random(k),random(k+3571u),random(k+13717u))-0.5;
}
fn voltaField(u:f32,seed:u32,t:f32)->vec3f {
    var point=vec3f(0.);
    var amplitude=1.;
    var x=6.*u;
    for (var k=0u;k<5u;k++) {
        let a=u32(x)+seed*991u+k*211u;
        let phase=0.87*t+1.513*f32(k);
        let wave=mix(voltaKnot(a),voltaKnot(a+1u),fract(x));
        let tangent=wave.yzx*0.67+wave.zxy*0.33;
        point+=amplitude*(cos(phase)*wave+sin(phase)*tangent);
        x*=2.;
        amplitude*=0.667;
    }
    return point;
}
fn volta(i:u32)->Note {
    let j=i/(VOLTA_STEPS+1u);
    let k=i%(VOLTA_STEPS+1u);
    let fork=j>=5u;
    let child=max(5u,j)-5u;
    let l=f32(k)/f32(VOLTA_STEPS);
    let anchor=0.049+0.901*f32(child)/f32(VOLTA_STROKES-6u);
    let root=round(anchor*f32(VOLTA_STEPS))/f32(VOLTA_STEPS);
    let u=select(l,root,fork);
    let x=2.*u-1.;
    let q=soloTone(abs(x),tanh(7.*x),0.);
    let t=s.orbit.x+1.31*s.solo.z;
    let trigger=dot(q.strikes,vec3f(0.49,0.39,0.31));
    let tip=0.47*q.level+0.31*q.attack+0.37*q.lead+0.29*q.chord+trigger;
    let coil=vec3f(0.93*soloWidth()*x,0.17*sin(9.7*u+t),0.27*sin(7.91*u-0.71*t));
    let core=voltaField(u,0u,t);
    let fall=sqrt(satur(sin(PI*u)));
    let spark=0.191+0.23*q.mass+0.11*s.rhythm.x+0.071*trigger;
    var p=coil+fall*(spark*core+vec3f(0.,0.057*q.level,0.079*q.lead));
    let power=0.47+0.51*s.kit.z+tip;
    var light=power;
    var width=2.29+0.37*tip;
    var dye=mix(vec3f(0.57,1.719,1.73),q.light,0.147)+0.49;
    let channel=voltaField(l,j+1u,1.391*t);
    if fork {
        // The fork's root is exactly a sample of the parent, even during
        // an attack. A struck band sends a new crest towards the tip.
        let bearing=select(-1.,1.,(child&1u)!=0u);
        let a=PI*(0.27+0.473*random(child))+0.21*sin(7.91*u+1.57*t);
        let dir=vec3f(cos(a),bearing*sin(a),0.61*cos(1.71*f32(child)+0.39*t));
        let spread=0.147+0.391*random(j+311u)+0.29*tip;
        let branch=spread*l*dir+0.173*sqrt(l)*channel;
        p+=branch;
        let lag=strokes(abs(x),l*0.71);
        let flame=dot(lag.energy,vec3f(0.71,0.79,0.91));
        let edge=1.-smoothstep(0.41,1.,l);
        let hue=select(vec3f(0.31,0.39,1.91),vec3f(1.73,0.71,0.149),child%3u==0u);
        dye=mix(hue,q.light,0.21)+0.39*flame;
        light=(0.49+0.51*power+0.79*flame)*edge;
        width=0.71+0.39*(1.-l)+0.23*flame;
    } else if j>0u {
        p+=fall*0.069*f32(j)*channel;
        dye=mix(vec3f(0.131,0.57,1.71),q.light,0.237);
        width=1.39-0.137*f32(j);
        light*=0.73;
    }
    let pitch=0.41*sin(t*0.59)+0.19*s.chord.x;
    let yaw=0.19*cos(t*0.71);
    let roll=soloAxis()+0.113*sin(t*0.531)+0.051*s.pose.x;
    let point=pose(p,pitch,yaw,roll);
    return tracePoint(point,width,dye,light*clamp(1.+0.57*point.z,0.41,1.67));
}

// Seven fine pens trace three slightly mistuned oscillators. Echoes
// of the lead uncoil as the nib pulls away. The orthogonal displacement
// keeps the outer strands wrapped around the path through a deep turn.
fn cursive(i:u32)->Note {
    let pen=i/(CURSIVE_STEPS+1u);
    let lag=f32(i%(CURSIVE_STEPS+1u))/f32(CURSIVE_STEPS);
    let t=s.orbit.x+1.739*s.solo.z;
    let style=u32(s.solo.z)%4u;
    let tone=vec4f(1.071,1.43,1.51,1.81)[style];
    let ahead=2.17*t-lag*(19.71+1.17*sin(0.541*t));
    let band=0.5-0.49*cos(0.93*ahead);
    let side=sin(0.93*ahead);
    let age=select(lag*111.*s.style.w,0.,pen==0u);
    let q=soloTone(band,side,age);
    let center=0.231*t+0.27*s.chord.x;
    let a=0.97*ahead+0.317*t;
    let b=tone*ahead-center;
    let c=1.57*ahead+0.21*t;
    let d=1.83*c+0.49*t;
    let e=1.37*a;
    let height=0.173+0.047*s.lead.w+0.049*s.chord.y;
    let shape=vec3f(0.731*cos(a)+0.317*sin(d),0.51*sin(b)+height*cos(e),
        0.379*sin(c)+0.33*cos(3.*a));
    let gradient=vec3f(-0.709*sin(a)+0.911*cos(d),0.51*tone*cos(b)-1.329*height*sin(e),
        0.595*cos(c)-0.96*sin(3.*a));
    let tangent=gradient*inverseSqrt(0.019+dot(gradient,gradient));
    let twist=TAU*f32(pen)/f32(CURSIVE_STROKES);
    let angle=twist+1.71*t+ahead*4.1;
    let helix=vec3f(sin(angle),cos(angle),sin(angle*0.73));
    let ripple=helix-tangent*dot(helix,tangent);
    let hit=dot(q.strikes,vec3f(0.47,0.39,0.31));
    let live=0.41*q.level+0.47*q.lead+0.31*q.attack+0.19*q.chord;
    let split=0.031+0.063*lag+0.11*hit+0.073*live;
    let gate=smoothstep(0.,0.037,lag);
    let swell=0.73+0.11*s.rhythm.x+0.11*s.view.w+0.041*live+0.061*hit;
    let pos=shape*swell+split*gate*ripple;
    let pitch=0.53*sin(0.47*t)+0.071*s.pose.z;
    let yaw=0.87*cos(0.39*t)+0.15*s.gesture.y;
    let roll=soloAxis()+0.23*sin(0.87*t);
    let p=pose(pos,pitch,yaw,roll);
    let near=vec3f(0.13,1.13,1.73);
    let far=vec3f(1.67,0.071,0.53);
    let thread=mix(near,far,smoothstep(-0.59,0.59,sin(twist+0.971*t)));
    let gold=vec3f(1.57,0.91,0.39);
    let nib=select(thread,gold,pen==0u);
    let paint=mix(nib,q.light,0.23)+0.79*(1.-gate)+0.37*live;
    let alpha=(1.-smoothstep(0.19,1.,lag))*(0.79+0.51*p.z);
    let flare=0.671+0.79*live+0.91*hit;
    let width=0.71+0.91*(1.-lag)+0.49*live;
    return tracePoint(p,width,paint,1.57*flare*alpha);
}
