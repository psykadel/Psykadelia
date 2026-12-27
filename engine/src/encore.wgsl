// A moon jelly. The two sides of the bell can contract at slightly
// different times, steering the animal (A. aurita turning kinematics,
// doi:10.1088/1748-3190/ad1db8). The radial canals, scalloped lip and
// tentacle roots must agree even when only one speaker is playing.
fn aureliaStroke(side:f32,t:f32)->f32 {
    let bias=side*clamp(s.stereo.x,-1.,1.);
    let lag=0.031*(1.-bias);
    let age=s.marks[0]-vec4f(lag);
    let spring=smoothstep(vec4f(0.),vec4f(0.157),age)
        -smoothstep(vec4f(0.179),vec4f(0.671),age);
    let thrust=dot(spring,s.marks[1]*s.marks[1]);
    let swim=0.5+0.5*sin(2.49*t+0.49*bias+0.21*side);
    return satur(0.13+0.43*swim+0.61*thrust+0.17*bias+0.137*s.rhythm.x);
}
fn aureliaDome(a:f32,f:f32,t:f32)->vec3f {
    let b=1.919*f;
    let flex=aureliaStroke(cos(a),t);
    let scallop=0.051*sin(8.*a)*f*f*f;
    let radius=(0.649-0.146*flex)*sin(b)*(1.+scallop)-0.089*flex*sq(sq(f))*f;
    let rise=0.303+0.317*cos(b)+0.131*flex*(1.-f)+0.037*sq(sq(f))*cos(16.*a);
    return vec3f(radius*cos(a),rise,radius*sin(a));
}
fn aurelia(i:u32)->Note {
    let j=i/(AURELIA_STEPS+1u);
    let f=f32(i%(AURELIA_STEPS+1u))/f32(AURELIA_STEPS);
    let v=u32(s.solo.z);
    let t=s.orbit.x+0.371*s.solo.z;
    let rib=j<40u;
    let lip=j>=40u && j<48u;
    let silk=j>=48u && j<80u;
    let arm=j>=80u;
    var a=TAU*f32(j)/40.;
    var p=vec3f(0.);
    var width=0.719;
    var level=0.389;
    var age=0.;
    var band=f;
    let mint=vec3f(0.043,1.27,1.19);
    let iris=vec3f(0.41,0.089,1.31);
    let pearl=vec3f(1.37,0.67,0.39);
    var dye=mint;
    if rib {
        p=aureliaDome(a,f,t);
        level=(0.37+0.29*f)*smoothstep(0.,0.219,f)*select(0.71,1.43,j%5u==0u);
        dye=mix(iris,mint,smoothstep(0.09,0.671,f));
    } else if lip {
        a=TAU*fract(f);
        let edge=f32(j-40u)/7.;
        let b=1.-0.53*sq(1.-edge);
        p=aureliaDome(a,b,t);
        band=0.5+0.5*sin(a);
        width=0.61+0.79*edge;
        level=0.379+0.51*edge;
        dye=mix(iris,mint,edge);
    } else if silk {
        a=TAU*f32(j-48u)/32.;
        let tip=aureliaDome(a,1.,t);
        let phase=a+4.37*f-1.91*t;
        let curl=vec2f(cos(phase),sin(phase));
        let wake=turn(curl,0.79*phase);
        let span=0.85-0.173*cos(7.*a)-0.091*sin(a);
        let wave=0.177*sin(3.03*f-1.31*t+0.41*sin(a));
        let flow=tip.xz*(1.-0.37*f)+f*(0.093*curl+0.113*wake+vec2f(wave,0.));
        p=vec3f(flow.x,tip.y-span*f,flow.y);
        age=57.*f;
        width=0.831-0.34*f;
        level=(0.931-0.51*f)*(1.-smoothstep(0.89,1.,f));
        dye=mix(mint,iris,f);
    } else {
        a=TAU*f32((j-80u)/4u)/4.;
        let b=f32(j%4u)/3.-0.5;
        let twist=a+4.51*f+1.37*t;
        let radius=0.137+0.051*sin(17.*f+t+a)+b*(0.117+0.039*sin(49.*f-t));
        let x=radius*cos(twist)+0.189*f*f*sin(3.03*f-1.31*t);
        p=vec3f(x,0.371-0.947*f+0.071*b*sin(41.*f-t),radius*sin(twist));
        age=23.*f;
        width=0.71+0.57*abs(b);
        level=0.489*(1.-smoothstep(0.931,1.,f));
        dye=mix(iris,pearl,sq(0.5+b));
    }
    let side=cos(a);
    let q=soloTone(band,side,age);
    let beat=dot(q.strikes,vec3f(0.43,0.31,0.27));
    let heat=0.57*q.level+0.39*q.attack+0.43*q.lead+0.31*q.chord+beat;
    let shade=0.5+0.5*sin(19.*f-2.49*t+0.779*a);
    let trail=select(0.,smoothstep(0.,0.137,f),silk || arm);
    p.x+=trail*(0.013*q.pan+0.021*heat);
    // Carry the local pitch along a canal. Neither pole nor lip
    // moves independently of its neighbours on a sharp attack.
    if rib {
        let curl=sin(PI*f);
        p+=vec3f(cos(a),0.29,sin(a))*(0.037*q.mass*curl);
        width+=curl*(0.19+0.51*q.level);
    }
    let flex=aureliaStroke(0.,t);
    let pitch=0.319*sin(0.427*t)+0.171*s.chord.y;
    let roll=0.27*sin(0.79*t)+0.17*s.stereo.x+0.17*s.pose.x;
    let steer=0.63*sin(0.31*t)+0.37*s.poise.x;
    let rise=0.079*flex+0.041*sin(2.49*t-0.79);
    let floatX=0.119*sin(0.511*t+0.37);
    let pos=pose(p,pitch,steer,roll)*(0.73+0.201*s.solo.x)+vec3f(floatX,rise,0.);
    let glare=0.57*heat+0.43*shade*trail+0.33*q.attack;
    let hue=select(dye,dye.brg,v%3u==2u);
    let color=mix(hue,q.light,0.171)+vec3f(0.39,0.29,0.51)*glare;
    let depth=clamp(0.731+0.83*pos.z,0.29,1.49);
    let power=level*(0.71+1.79*heat+0.43*shade*trail)*depth;
    return tracePoint(pos,width+0.41*heat,color,power);
}

// A pinned music box. Each tooth shows a live pitch. A pin picks up
// the note as it crosses the comb and carries it away on the rotating
// barrel. Twenty pins per track turn in exactly 240 spectrum rows.
const BOX_TRACKS=57u;
const BOX_SECTORS=32u;
const BOX_AXIS=0.207;
const BOX_RADIUS=0.317;
fn drumRay(a:f32)->vec3f {
    return vec3f(0.,sin(a),cos(a));
}
fn drumSpan()->f32 {
    return 0.681*min(soloWidth(),2.071);
}
fn cylinderBand(i:u32)->Note {
    let gold=vec3f(1.37,0.649,0.131);
    if i<=BOX_SECTORS {
        return Note(vec3f(0.,BOX_AXIS,0.),BOX_RADIUS,gold,0.51,vec3f(1.,0.,0.),0.);
    }
    let id=i-BOX_SECTORS-1u;
    let col=id%BOX_TRACKS;
    let u=f32(col)/f32(BOX_TRACKS-1u);
    let x=2.*u-1.;
    let stock=select(u,1.-u,(u32(s.solo.z)&1u)!=0u);
    let across=tanh(5.31*x);
    let place=x*drumSpan();
    if id<BOX_TRACKS {
        let q=soloTone(stock,across,0.);
        let kick=dot(q.strikes,vec3f(0.47,0.31,0.19));
        let note=0.61*q.level+0.29*q.mass+0.47*q.attack+0.33*q.lead+0.29*q.chord+kick;
        let hue=vec3f(0.17,0.73,1.47);
        let pearl=vec3f(0.91,1.07,1.19);
        let metal=select(pearl,gold,(col+2u)%7u<2u);
        let coat=mix(metal,mix(hue,q.light,0.31),satur(0.171+0.47*note));
        let height=note/(1.+note);
        let start=vec3f(place,-0.537,0.451);
        let spring=drumRay(-0.671+0.53*height);
        let tip=vec3f(place,BOX_AXIS,0.)+spring*(0.357+0.143*height);
        return Note(start,0.721*drumSpan()/f32(BOX_TRACKS),coat,note,tip-start,0.);
    }

    let j=id/BOX_TRACKS-1u;
    let step=12u*j+u32(s.transport.x)%12u;
    let age=f32(step)+s.transport.y;
    let theta=TAU*age/240.-0.671;
    let axis=drumRay(theta);
    let base=vec3f(place,BOX_AXIS,0.)+(BOX_RADIUS-0.003)*axis;
    // All taps sit on whole history rows. Keep a short attack between
    // teeth visible by taking the peak over their intervening interval.
    var energy=0.;
    if step<149u {
        for (var k=0u;k<12u;k+=2u) {
            let r=row(1+i32(step+k));
            let m=sampleDetail(stock*127.,r);
            let level=height(stock*127.,r);
            let pan=1.+0.71*across*(2.*m.x-1.);
            energy=max(energy,pan*(0.67*level+0.53*m.w+0.51*m.z));
        }
    }
    let cut=smoothstep(0.013,0.41,energy)*(1.-smoothstep(109.,147.,age));
    let lift=(0.029+0.217*energy/(1.+energy))*cut*smoothstep(0.,5.,age);
    let jewel=vec3f(1.51,0.059,0.237);
    let shade=mix(gold,jewel,smoothstep(0.37,1.21,energy));
    let size=min(0.0141,0.573*drumSpan()/f32(BOX_TRACKS));
    return Note(base,size,shade,energy,axis,lift);
}

fn cylinderLathe(id:u32,i:u32)->Mirror {
    let q=scoreView[i];
    let j=id/CYLINDER_SIDES;
    let k=id%CYLINDER_SIDES;
    let h=f32(j)/f32(CYLINDER_RINGS-1u);
    let span=drumSpan();
    let x=vec3f(1.,0.,0.);
    let turnAngle=TAU*(s.transport.x+s.transport.y)/240.-0.671;
    var pos=vec3f(0.);
    var normal=vec3f(0.);
    var uv=vec2f(0.);
    if i<BOX_SECTORS {
        // Each of the first 32 instances sweeps a short sector of
        // one closed drum. End caps and raised brass lips turn with it.
        let a=TAU*(f32(i)+h)/f32(BOX_SECTORS)+turnAngle;
        let rim=drumRay(a);
        let sgn=select(-1.,1.,k>=4u);
        let ix=min(k,7u-k);
        let extra=vec4f(0.149,0.137,0.113,0.041)[ix];
        let r=vec4f(0.,0.307,0.341,BOX_RADIUS)[ix];
        let axial=vec4f(1.,0.97,0.137,0.)[ix];
        let wide=sgn*(span+extra);
        let ray=select(1.,0.,ix==0u);
        pos=q.position+x*wide+rim*r;
        normal=normalize(x*sgn*axial+rim*ray);
        uv=vec2f(wide,r);
    } else if i<=BOX_SECTORS+BOX_TRACKS {
        let bridge=i==BOX_SECTORS;
        let block=select(q.axis,2.*(span+0.067)*x,bridge);
        let start=select(q.position,vec3f(-span-0.067,-0.537,0.451),bridge);
        let across=select(x,vec3f(0.,1.,0.),bridge);
        let up=normalize(cross(across,block));
        let axis=normalize(block);
        let face=k/2u;
        let edge=select(-1.,1.,k%2u!=0u);
        let sides=array<vec2f,4>(vec2f(0.,1.),vec2f(1.,0.),vec2f(0.,-1.),vec2f(-1.,0.));
        let side=sides[face];
        let corner=side+edge*vec2f(side.y,-side.x);
        let taper=select(1.,0.903,j==1u || j==4u);
        let point=vec2f(corner)*taper*select(1.,0.,j==0u || j==5u);
        let ff=select(0.27,0.91,bridge);
        let u=select(0.,1.,j>=3u);
        let d=select(0.,0.017,j==2u || j==3u);
        let widths=select(vec2f(q.size,0.0093),vec2f(0.051,0.041),bridge);
        pos=start+block*u+(1.-2.*u)*d*axis+point.x*widths.x*across+point.y*widths.y*up;
        let n=across*side.x+up*side.y;
        normal=normalize(select(n+ff*(2.*u-1.)*axis,n,d>0.));
        if j==0u || j==5u {normal=(2.*u-1.)*axis;}
        uv=vec2f(point.x,select(3.,5.,bridge)+u);
    } else {
        let a=TAU*f32(k)/f32(CYLINDER_SIDES);
        let outward=cos(a)*x+sin(a)*cross(q.axis,x);
        let height=vec4f(0.,0.061,0.69,0.93)[min(j,3u)];
        let reach=select(height,1.,j>=4u);
        let r=select(select(1.,0.71,j==4u),0.,j==5u);
        let face=select(select(0.,0.47,j==3u),1.,j>=4u);
        pos=q.position+q.axis*(reach*q.accent)+outward*(r*q.size);
        normal=normalize(mix(outward,q.axis,face));
        uv=vec2f(r,1.+reach);
    }
    let t=0.371*s.solo.z+s.orbit.x;
    let pitch=0.103+0.191*sin(0.51*t)+0.071*s.pose.y;
    let yaw=0.39*cos(0.47*t)+0.047*s.poise.x;
    let roll=soloAxis()+0.151*sin(0.331*t)+0.071*s.pose.x;
    let p=pose(pos,pitch,yaw,roll)*(0.671+0.257*s.solo.x);
    let n=pose(normal,pitch,yaw,roll);
    return Mirror(solidProject(p),n,p,vec4f(q.color,q.light),uv);
}
fn cylinderFinish(m:Mirror,n:vec3f,metal:vec3f)->vec4f {
    let u=m.surface.x;
    let r=m.surface.y;
    let heat=m.light.a;
    let shade=m.light.rgb;
    let gold=vec3f(1.43,0.679,0.179);
    let rim=sq(shellFresnel(m.point,n));
    let engraved=abs(u)-drumSpan();
    let edge=fwidth(engraved)+0.003;
    var color=vec3f(0.);
    if r<0.5 {
        let lining=pin(engraved-0.031,edge)+pin(engraved-0.047,edge);
        let hub=pin(r-0.173,0.011)+pin(r-0.261,0.007);
        let brass=satur(smoothstep(0.063,0.083,engraved)+0.81*lining);
        let night=vec3f(0.029,0.131,0.371);
        let lacquer=mix(night,gold,brass);
        color=lacquer*(metal*(0.21+0.21*brass)+0.071+0.43*hub)+0.071*metal*rim;
    } else if r<2.5 {
        let gleam=smoothstep(1.51,2.,r);
        color=shade*(0.17+0.71*metal+gleam*(0.53+heat));
    } else if r<4.5 {
        let edgeLight=0.093+0.237*sq(u)+0.37*rim;
        let ring=pin(3.893-r,0.027);
        let tip=pin(3.97-r,0.139);
        let bright=vec3f(0.037,1.03,1.39);
        let flame=mix(bright,vec3f(1.61,0.113,0.31),smoothstep(0.59,1.39,heat));
        let activeTooth=1.-exp(-1.71*heat);
        let gleam=flame*(0.41+2.31*tip)*activeTooth;
        let nickel=shade*((0.129+edgeLight)*metal+0.093);
        color=nickel+gleam+gold*ring*(0.37+0.91*activeTooth);
    } else {
        // Two slotted fasteners and a pair of engraved waves run
        // along the stationary bridge at the foot of the comb.
        let along=2.*(r-5.)-1.;
        let local=vec2f((abs(along)-0.907)*(drumSpan()+0.067),u*0.051);
        let d=length(local);
        let screw=1.-smoothstep(0.019,0.031,d);
        let slot=1.-pin(local.y+0.43*local.x,0.0041)*(1.-smoothstep(0.013,0.019,d));
        let collar=pin(d-0.029,0.0031);
        let scroll=0.39*sin(along*11.*PI);
        let line=pin(abs(u)-abs(scroll),0.179)*(1.-smoothstep(0.77,0.83,abs(along)));
        let rail=gold*(0.091+0.391*metal+0.81*pin(abs(u)-0.73,0.13));
        let cap=vec3f(0.371,0.513,0.71)*(0.39+0.51*metal)*slot;
        color=mix(rail+gold*(line*0.41+collar),cap,screw);
    }
    return vec4f(1.-exp(-color),1.);
}

// A skin of sparks goes from a sphere to two or three interlocking
// sheets and back, with the other side facing out. Bednorz & Bednorz,
// Analytic sphere eversion using ruled surfaces (arXiv:1711.10466),
// equations 4, 7, 8, 12 and 15. Keep cos(latitude)^n factored out
// until after the inversion. Neither pole has to go to infinity.
fn turnSkin(phi:f32,lat:f32,progress:f32,three:bool)->vec3f {
    let n=select(2.,3.,three);
    let k=(n-1.)/(2.*n);
    let x=abs(progress);
    let t=1.5*clamp(progress/0.43,-1.,1.);
    let p=1.-smoothstep(0.43,0.58,x);
    let qt=t*(1.-p)/1.5;
    let xi=1.-smoothstep(0.58,0.771,x);
    let gamma=1.292*xi;
    let alpha=0.25*sq(gamma);
    let winding=1.-smoothstep(0.771,0.981,x);
    let c=max(0.,cos(lat));
    let sn=sin(lat);
    let cn=c*c*select(1.,c,three);
    let h=1.17*sn;
    let phase=n*phi;
    let twist=vec2f(t*mix(1.,cn,winding),winding*h);
    let root=turn(twist,phi)+cn*p*vec2f(sin(phase-phi),cos(phase-phi));
    let r2=dot(root,root);
    let d=r2+xi*cn*cn;
    let u=c*pow(d,k);
    let z0=(h*(sin(phase)-qt)-cn*t/n*cos(phase))*cn;
    let z1=-t*pow(1.5,2.*k)*sn;
    let z=mix(z1,z0,winding)/d;
    let v=alpha*u*u;
    let scale=v+r2;
    let offset=gamma*z;
    let e=exp(offset);
    // Evaluate (exp(x)-1)/x continuously through gamma = 0.
    var slope=1.+offset*(0.5+offset*(1./6.+offset/24.));
    if abs(offset)>0.031 {slope=(e-1.)/offset;}
    let rise=z*slope*(v-r2)+0.5*gamma*(u*u-r2)/(alpha+1.);
    return vec3f(root*u*e,rise)/scale;
}

fn eversion(i:u32)->Note {
    let x=f32(i%EVERSION_COLUMNS)/f32(EVERSION_COLUMNS);
    let y=(f32(i/EVERSION_COLUMNS)+0.5)/f32(EVERSION_ROWS);
    let lat=PI*(y-0.5);
    let v=u32(s.solo.z);
    let three=(v&1u)!=0u;
    let t=s.orbit.x+0.611*s.solo.z;
    let phi=TAU*x+0.29*t+0.47*cos(2.*lat)*sin(0.43*t);
    let u=0.5-0.5*cos(lat+0.5*PI);
    let side=cos(phi);
    let q=soloTone(u,side,0.);
    let level=0.61*q.level+0.47*q.attack+0.37*q.lead+0.29*q.chord;
    let stroke=dot(q.strikes,vec3f(0.37,0.29,0.23));
    let heat=level+stroke;
    let time=clamp((s.solo.w-0.5)/0.409,-1.,1.);
    let progress=select(time,-time,(v&4u)!=0u);
    let skin=turnSkin(phi,lat,progress,three);
    let outside=smoothstep(0.47,0.911,abs(progress));
    let center=0.271*(1.-smoothstep(0.24,0.47,abs(progress)));
    let width=mix(0.573,0.811,outside);
    let scale=width*(0.941+0.171*s.rhythm.x+0.11*s.kit.x);
    // A shear and a twist in world space. Points that coincide in the
    // halfway surface still coincide during a strong percussive accent.
    let curl=skin.z*(0.37*s.chord.y+0.39*s.pose.x);
    let wave=0.119*sin(3.91*skin.z+1.17*t)*s.feeling.z;
    let sheet=vec3f(turn(skin.xy,curl)+vec2f(wave,0.),skin.z-center);
    let pitch=0.61+0.37*cos(0.43*t);
    let yaw=0.57*cos(0.31*t)+0.27*s.poise.x;
    let roll=0.19*t+0.13*s.pose.x;
    // Round off very long lobes before perspective can take a tip
    // out of view. The radial map is strictly increasing.
    let r2=dot(sheet,sheet)*sq(scale/0.913);
    let fit=pow(1.+sq(sq(r2)),-0.125);
    let pos=pose(sheet,pitch,yaw,roll)*(scale*fit);
    let surge=0.5+0.5*sin(21.*lat-1.317*t+0.71*q.pan+3.*phi);
    let size=1.19+0.53*heat+0.29*surge;
    let power=(0.71+0.61*surge+1.91*heat)*smoothstep(0.,0.29,cos(lat));
    return Note(pos,size,q.light,power,vec3f(0.),0.);
}

// Use the deformed neighbourhood for both the streak and its facing.
// Opposite colours show the orientation change through the crossing.
fn eversionInk(i:u32,q:Note)->Note {
    let j=i%EVERSION_COLUMNS;
    let row=i-j;
    let a=scoreView[row+(j+EVERSION_COLUMNS-1u)%EVERSION_COLUMNS].position;
    let b=scoreView[row+(j+1u)%EVERSION_COLUMNS].position;
    let c=scoreView[max(i,EVERSION_COLUMNS+j)-EVERSION_COLUMNS].position;
    let d=scoreView[min(i+EVERSION_COLUMNS,EVERSION_COUNT-EVERSION_COLUMNS+j)].position;
    let along=b-a;
    let normal=cross(along,d-c);
    let eye=normalize(vec3f(0.,0.,3.71)-q.position);
    let side=dot(normal,eye)*inverseSqrt(max(1e-18,dot(normal,normal)));
    let blue=vec3f(0.039,0.71,1.31);
    let fire=vec3f(1.63,0.19,0.071);
    let col=mix(blue,fire,smoothstep(-0.29,0.29,side));
    let rim=sq(1.-abs(side));
    let dye=mix(col,q.color,0.217)+rim*vec3f(0.29,0.413,0.51);
    let depth=clamp(0.81+0.93*q.position.z,0.23,1.43);
    return Note(q.position,q.size,dye,q.light*depth,along,0.29);
}
