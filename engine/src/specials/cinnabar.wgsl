// Cinnabar. One loaded brush for mountain washes, articulating bamboo
// and the swallows that lift out of its leaves. Draw every mark anew
// from the spectrum rather than feeding the paper back into itself.
struct CinnabarSheet {
    @builtin(position) pos:vec4f,
    @location(0) q:vec2f,
    @location(1) ridge:vec4f,
}

struct CinnabarMark {
    @builtin(position) pos:vec4f,
    @location(0) print:vec3f,
    @location(1) pigment:vec4f,
    @location(2) nib:vec2f,
}

fn cinnabarFormat()->vec2f {
    let aspect=s.view.x/s.view.y;
    return vec2f(aspect,1.)/min(1.,aspect/0.94);
}

fn cinnabarMountain(x:f32,layer:f32)->f32 {
    let ridge=vec2f(x,13.79*layer+s.special.z);
    let crag=weaveCloud(ridge);
    let shoulder=abs(2.*noise2(ridge*2.+13.)-1.);
    return 0.89*crag+0.131*shoulder+0.031*noise2(ridge*23.);
}

@vertex fn cinnabarRange(@builtin(vertex_index) i:u32)->CinnabarSheet {
    let uv=vec2f(f32(i/2u)/256.-1.,2.*f32(i%2u)-1.);
    let q=uv*cinnabarFormat();
    let t=s.special.y;
    let u=0.5+0.48*uv.x;
    let pitch=vec3f(sampleHistory(u,89.),sampleHistory(u,145.),sampleHistory(u,203.));
    let wind=t*0.057+s.stereo.x*0.051;
    let river=0.13*cos(q.x*1.31+t*0.27);
    let a=0.89*cinnabarMountain(q.x*0.91+wind*0.71,1.)-0.297+0.19*pitch.z;
    let b=1.13*cinnabarMountain(q.x*0.67+wind,2.)-0.77+0.19*pitch.y;
    let c=1.21*cinnabarMountain(q.x*0.71+wind*1.41,3.)-1.093+0.18*pitch.x;
    let d=0.73*cinnabarMountain(q.x*0.47+wind*1.71,4.)-1.21+0.11*abs(q.x);
    return CinnabarSheet(vec4f(uv,0.,1.),q,vec4f(a,b,c,d)+river);
}

@fragment fn cinnabarPaper(p:CinnabarSheet)->@location(0) vec4f {
    let q=p.q;
    let t=s.special.y;
    let fibre=noise2(p.pos.xy*0.37)-0.5;
    let wash=weaveCloud(q*vec2f(3.7,2.1));
    let key=smoothstep(3.,12.,t)*(1.-smoothstep(17.,23.,t));
    let silk=mix(vec3f(0.91,0.757,0.511),vec3f(0.613,0.781,0.746),key);
    var page=silk*(0.83+0.24*wash)+vec3f(0.11,0.086,0.056)*pin(q.y-0.31,0.47);
    let hills=vec3f(0.029,0.08,0.087);
    let white=vec3f(0.431,0.491,0.411);
    let scratch=noise2(q*vec2f(74.,9.)+wash*3.);
    let gap=p.ridge-q.y+0.013*fibre+0.019*(scratch-0.5);
    let softness=max(fwidth(gap)*0.89,vec4f(0.003));
    let inside=smoothstep(-softness,softness,gap);
    let drip=(0.36+0.47*wash+0.23*scratch);
    let ink=inside*vec4f(0.271,0.47,0.53,0.61)*drip;
    let mist=vec4f(1.)/(1.+gap*vec4f(2.967,2.39,1.83,1.9)*max(gap,vec4f(0.)));
    let ridge=ink*mist;
    page=mix(page,hills,ridge.x);
    page=mix(page,white,0.27*pin(q.y+0.13+0.31*wash,0.107));
    page=mix(page,hills,ridge.y);
    page=mix(page,white,0.39*pin(q.y+0.49+0.23*wash,0.117));
    page=mix(page,hills*0.63,ridge.z);
    page=mix(page,white,0.29*pin(q.y+0.91+0.19*wash,0.129));
    page=mix(page,hills*0.31,ridge.w);
    let mistAtFoot=smoothstep(-1.16,-0.69,q.y);
    page=mix(page,mix(silk,hills,0.53+0.31*scratch),0.31*(1.-mistAtFoot));
    let ground=1.+0.131*fibre+0.039*(noise2(p.pos.xy*vec2f(0.073,0.37))-0.5);
    let age=1.-0.109*dot(q,q)/(1.+0.221*dot(q,q));
    return vec4f(page*ground*age,1.);
}

fn cinnabarPoint(a:vec2f,b:vec2f,c:vec2f,u:f32)->vec2f {
    return mix(mix(a,b,u),mix(b,c,u),u);
}

// A moving quadratic nib. Keep some room beyond the contour for
// broken hairs, fine ink bleed and analytic coverage of very thin tips.
fn cinnabarStroke(a:vec2f,b:vec2f,c:vec2f,r:f32,
                  u:f32,edge:f32,color:vec4f,nib:vec2f)->CinnabarMark {
    let px=2.*cinnabarFormat().y*max(1./s.view.y,sqrt(s.view.x/s.view.y/1280000.));
    let tangent=mix(b-a,c-b,u);
    let normal=vec2f(-tangent.y,tangent.x)/max(length(tangent),0.00001);
    let rad=max(0.,r);
    let side=edge*(rad*1.39+px*1.71);
    let wound=cinnabarPoint(a,b,c,u)+normal*side;
    return CinnabarMark(vec4f(wound/cinnabarFormat(),0.,1.),vec3f(u,side,rad),color,nib);
}

fn cinnabarTip(u:f32)->f32 {
    return sqrt(max(0.,4.*u*(1.-u)))*(1.41-1.09*u);
}

@fragment fn cinnabarInk(p:CinnabarMark)->@location(0) vec4f {
    let u=p.print.x;
    let x=p.print.y;
    let width=p.print.z;
    let px=max(0.00001,fwidth(x)*0.79);
    let d=x/max(px,width);
    let brush=vec2f(4.67*u+p.nib.x,14.31*d+0.31*sin(12.*u+p.nib.x));
    let groove=noise2(brush);
    let fibre=noise2(p.pos.xy*0.437);
    let dry=p.nib.y;
    let split=smoothstep(0.59,0.94,0.79*groove+0.21*fibre);
    let edge=width*(1.+0.27*(groove-0.53)+0.21*(fibre-0.5));
    let cover=1.-smoothstep(-px,px,abs(x)-edge);
    let pool=0.83+0.13*fibre+0.19*sq(d);
    let opacity=cover*satur(width/px)*(1.-dry*split)*p.pigment.a;
    let alpha=satur(opacity*pool);
    let deposit=0.71+0.49*groove+0.23*(fibre-0.5)-0.17*sq(d);
    return vec4f(p.pigment.rgb*max(0.31,deposit)*alpha,alpha);
}

fn cinnabarEmpty()->CinnabarMark {
    return CinnabarMark(vec4f(3.,3.,0.,1.),vec3f(0.),vec4f(0.),vec2f(0.));
}
const CINNABAR_RED=vec3f(0.91,0.021,0.004);
const CINNABAR_BLACK=vec3f(0.002,0.004,0.006);

// An impulse starts with zero displacement. The heavier roots and
// lighter twigs peak at different times. The ink responds immediately.
fn cinnabarGust(age:vec4f,power:vec4f,rate:f32)->f32 {
    let elapsed=age*rate;
    let k=elapsed*elapsed;
    return min(1.17,dot(power,4.*k/((1.+k)*(1.+k))));
}

// The joints belong to the plant. Use the very same function at the
// end of one internode and the start of the next, even in a gust.
fn cinnabarJoint(stalk:u32,joint:u32)->vec2f {
    let r=random(167u*stalk+418u);
    let side=select(-1.,1.,stalk%2u==1u);
    let age=s.special.y;
    let depth=f32(stalk)/9.;
    let format=cinnabarFormat();
    let span=min(2.17,format.x);
    let origin=array<f32,10>(0.71,0.43,0.63,0.87,0.93,0.61,0.57,0.94,0.91,0.83);
    let slope=array<f32,10>(0.21,-0.23,-0.18,-0.11,-0.38,0.136,-0.31,0.25,0.25,-0.36);
    let y=(f32(joint)-4.11+0.53*(r-0.5))*0.308*format.y;
    let rise=0.5+0.5*y/format.y;
    let wind=0.123*sin(0.361*age+3.71*r+s.special.z)+0.059*s.stereo.x+0.043*s.poise.y;
    let sway=wind*rise+0.033*cos(1.91*y+age*0.37+r*TAU);
    let flex=sq(rise)*(0.041*sin(1.83*age+2.13*r)+0.039*cinnabarGust(s.marks[0],s.marks[1],6.79+3.07*r));
    let root=origin[stalk]*side*span;
    let x=root+slope[stalk]*y+span*(sway+flex+0.071*(depth-0.5));
    return vec2f(x,y);
}

// Five strokes begin as one. A pointed leaf divides into two tail
// streamers, a breast and a pair of wings, makes a circuit through
// the mountain pass, then folds back onto the same stem.
fn cinnabarRelease(kind:u32,part:u32,a:vec2f,b:vec2f,c:vec2f,weight:f32,
                   ink:vec4f,note:f32,echo:f32,u:f32,edge:f32)->CinnabarMark {
    let t=s.special.y;
    let r=random(kind+991u);
    let seed=random(kind+1443u);
    let when=1.21+5.19*r;
    let leave=smoothstep(when,when+3.7,t);
    let come=smoothstep(15.17+4.*seed,20.91+3.61*seed,t);
    let air=leave*(1.-come);
    let open=smoothstep(0.113,0.73,air);
    if part<11u && open==0. {return cinnabarEmpty();}
    let theta=0.531*t+r*TAU+0.57*seed;
    let trail=0.041*sin(theta*4.+0.5*t);
    let span=min(cinnabarFormat().x,1.59);
    let size=vec2f((0.51+0.31*seed)*span,0.41+0.43*seed);
    let path=size*vec2f(cos(theta),sin(theta+trail));
    let base=mix(b,path,air);
    let flight=atan2(size.y*cos(theta),-size.x*sin(theta));
    let angle=flight+0.19*sin(t*3.+seed*TAU);
    let flap=sin(11.91*t+theta*2.);
    let scale=0.063+0.043*seed+0.029*echo-0.033*path.y;
    let side=select(-1.,1.,part%2u==0u);
    var start=vec2f(0.49,0.);
    var control=vec2f(0.053,0.021);
    var tip=vec2f(-0.41,0.);
    var width=0.107;
    if part==7u || part==8u {
        let lift=side*(0.73+0.19*cos(t*0.71+TAU*seed)+0.19*note);
        start=vec2f(0.17,0.);
        control=vec2f(0.21,0.53*lift+0.31*flap);
        tip=vec2f(-0.53,lift+0.53*flap);
        width=0.12;
    } else if part==9u || part==10u {
        start=vec2f(-0.13,0.);
        control=vec2f(-0.43,side*0.053);
        tip=vec2f(-0.83,side*(0.19+0.11*note));
        width=0.067;
    }
    let tail=turn(tip,angle)*scale;
    let x=mix(a,base+turn(start,angle)*scale,open);
    let y=mix(b,base+turn(control,angle)*scale,open);
    let z=mix(c,base+tail,open);
    let pigment=mix(CINNABAR_BLACK,CINNABAR_RED,0.29+0.71*r);
    let bird=vec4f(pigment,0.57+0.47*note);
    let alpha=select(open,1.,part==11u);
    let load=mix(ink,bird,open)*vec4f(1.,1.,1.,alpha);
    return cinnabarStroke(x,y,z,mix(weight,scale*width,open)*cinnabarTip(u),u,edge,
                           load,vec2f(seed*87.,0.47));
}

@vertex fn cinnabarBamboo(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->CinnabarMark {
    let stalk=i/96u;
    let joint=i/12u%8u;
    let part=i%12u;
    let kind=i/12u;
    let grain=random(31u*kind+11u);
    let depth=f32(stalk)/9.;
    let u=f32(v/2u)/6.;
    let edge=f32(v%2u)*2.-1.;
    let a=cinnabarJoint(stalk,joint);
    let b=cinnabarJoint(stalk,joint+1u);
    let t=s.special.y;
    let side=select(-1.,1.,a.x>0.);
    let pitch=satur(0.5+0.471*b.y/cinnabarFormat().y+(grain-0.5)*0.073);
    let space=sampleDetail(pitch*127.,0);
    let gain=1.+0.83*(space.x*2.-1.)*side;
    let ink=satur(1.41*sampleHistory(pitch,0.)*gain+0.31*space.z);
    let tail=sampleHistory(pitch,29.+23.*grain);
    let note=0.61*ink+0.39*tail;
    // Difference energy fans pairs of leaves away from their twig.
    // A centered, in-phase note keeps the pair close together.
    let split=space.y*satur(1.39*ink+0.37*tail);
    let body=0.009+0.036*sq(depth);
    let width=body*(1.-0.29*pitch)*(1.+0.29*ink);
    let old=vec3f(0.017,0.071,0.069);
    let dye=mix(old,CINNABAR_BLACK,smoothstep(0.19,0.81,depth));
    let value=satur(0.18+0.92*sq(depth)+0.13*note);
    let color=vec4f(dye,value);
    let hairs=vec2f(319.*grain,0.93-0.39*ink);
    if part==0u {
        let size=width*(1.061-0.149*sin(PI*u)+0.041*sin(7.1*u+grain*TAU));
        let drag=(a+b)*0.5+vec2f(0.013*(grain-0.5),0.);
        return cinnabarStroke(mix(a,b,0.013),drag,mix(b,a,0.015),size,u,edge,color,hairs);
    }
    if part==1u {
        let across=normalize(vec2f(b.y-a.y,a.x-b.x))*width;
        let cap=0.011*(0.49+depth)*cinnabarTip(u);
        return cinnabarStroke(b-1.61*across,b-vec2f(0.,0.031),
              b+1.59*across,cap,u,edge,vec4f(dye,satur(1.39*value)),hairs);
    }
    if grain<0.19 || joint==7u {return cinnabarEmpty();}
    let forward=select(-side,side,random(kind+74u)<0.39);
    let toss=0.091*sin(1.74*t+38.*grain)+0.23*cinnabarGust(s.marks[2],s.marks[3],10.7+3.7*grain);
    let scale=0.57+0.43*depth;
    let rake=(grain-0.51)*1.24+toss+0.081*ink;
    let out=vec2f(forward*cos(rake),sin(rake))*scale;
    let end=b+out*(0.28+0.21*grain+0.041*note);
    let control=b+0.51*(end-b)+vec2f(0.,0.081*scale);
    if part==2u {
        let twig=(1.-u*0.94)*(0.0067+width*0.11);
        return cinnabarStroke(b,control,end,twig,u,edge,color,hairs);
    }
    let bird=part>=7u && random(kind+951u)>0.51;
    let key=select(part,7u,bird);
    if bird && part<11u && (t<1.21 || t>24.52) {return cinnabarEmpty();}
    let seed=random(12u*kind+key+467u);
    let h=f32(key-3u)/select(8.,4.,bird);
    let start=cinnabarPoint(b,control,end,0.17+h*0.83);
    let bladePitch=satur(pitch+0.131*(seed-0.5));
    let rush=sampleHistory(bladePitch,0.)*gain;
    let wave=sampleHistory(bladePitch,21.+39.*h);
    let live=satur(rush+0.43*note);
    let swept=0.23*sin(1.14*t+4.63*h+grain*TAU)+0.35*s.gesture.y;
    let ear=0.13+0.71*seed+0.24*split;
    let open=select(-ear-0.29,ear-0.16,key%2u==0u);
    let aim=rake+open+swept+0.29*(live-wave)-0.119*tail;
    let dir=vec2f(forward*cos(aim),sin(aim));
    let tip=start+dir*scale*(0.173+0.19*seed+0.091*live);
    let mid=mix(start,tip,0.53)+vec2f(0.061*s.poise.x,0.057+0.043*wave)*scale;
    let weight=(0.009+0.017*depth)*(0.41+0.83*seed+0.41*live);
    let dark=mix(dye,CINNABAR_BLACK,0.39);
    let accent=0.13*sq(ink)*smoothstep(0.7,0.96,seed);
    let leaf=mix(dark,CINNABAR_RED,accent)+vec3f(0.004,0.11,0.13)*split;
    if bird {
        let paint=vec4f(mix(vec3f(0.079,0.004,0.009),CINNABAR_RED,live),value+0.21);
        return cinnabarRelease(kind,part,start,mid,tip,weight,paint,live,wave,u,edge);
    }
    return cinnabarStroke(start,mid,tip,weight*cinnabarTip(u),u,edge,
        vec4f(leaf,satur(value+0.27*live+0.229*wave)),vec2f(seed*37.,0.73));
}

// Project a beating wing into the plane of the scroll. Lift from
// the shoulder. Let the wrist lag on the upstroke and open into a
// glide at the top, with separate primaries and coverts.
fn cinnabarWing(x:f32,y:f32,side:f32,phase:f32,drive:f32,roll:f32)->vec2f {
    let span=max(y-0.407,0.);
    let root=y-span;
    let lift=drive*(0.57*sin(phase)+0.14)+0.13;
    let wrist=drive*(0.79*sin(phase-0.79)+0.11)+0.063;
    let z=root*sin(lift)+span*sin(wrist);
    let h=side*(root*cos(lift)+span*cos(wrist));
    return vec2f(x-0.29*z,h*cos(roll)-z*sin(roll));
}

fn cinnabarSwoop(t:f32)->f32 {
    return smoothstep(1.29,8.67,t)*(1.-smoothstep(15.19,23.71,t));
}

@vertex fn cinnabarFlight(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->CinnabarMark {
    let t=s.special.y;
    let edition=s.special.z;
    let u=f32(v/2u)/12.;
    let edge=f32(v%2u)*2.-1.;
    let pulse=s.wheel.x*PI+1.47*t;
    let full=cinnabarSwoop(t);
    let seed=random(i+4781u);
    let size=0.281+0.461*full+0.053*cos(0.87*t+0.67)+0.039*s.lead.z;
    let zoom=size*min(1.,cinnabarFormat().x/1.23);
    let moving=(0.051*t-0.59)*min(1.,cinnabarFormat().x/1.53);
    let center=vec2f(moving*(1.-0.51*full)+0.163*sin(t*0.629)+0.071*s.stereo.x,
                     0.171*sin(0.49*t+0.914)+0.037*s.gesture.y);
    let direction=0.279+0.309*sin(0.373*t+1.41)+0.083*s.gesture.y;
    let roll=0.41*cos(0.573*t+0.19*edition)+s.stereo.x*0.13;
    let beat=cinnabarGust(s.marks[0],s.marks[1],9.41);
    let drive=0.37+0.36*s.rhythm.y+0.39*beat+0.19*s.diction.y;
    let gold=vec3f(1.21,0.619,0.11);
    let garnet=vec3f(0.27,0.0013,0.002);
    let scarlet=vec3f(1.19,0.035,0.003);
    let tint=mix(garnet,scarlet,0.19+0.71*seed);
    var dye=tint;
    var a=vec2f(0.);
    var b=a;
    var c=a;
    var width=0.07;
    var dry=0.47;
    if i>=144u {
        // A tip sheds wet ink at a definite point in the past. Sample
        // that same historical instant as the droplets travel away.
        let side=select(-1.,1.,i%2u==0u);
        let h=0.49+0.51*seed;
        let pitch=0.51+side*(0.021+h*0.453);
        let age=fract(t*1.17+random(i+531u));
        let lag=age*51.28;
        let burst=detailHistory(pitch,lag);
        let load=sampleHistory(pitch,lag)+0.71*burst.z;
        let wet=satur(load*1.59-0.061);
        let pressure=wet*(1.-smoothstep(0.29,1.,age))*smoothstep(0.,0.071,age);
        if pressure<0.021 {return cinnabarEmpty();}
        let bead=random(i+673u);
        let birth=cinnabarWing(-0.319,0.21+0.79*h,side,pulse-0.33*h,drive,roll);
        let wind=vec2f(-1.43*age,age*(0.31+1.19*(bead-0.5))*side-0.23*age*age);
        let rad=0.006+0.011*sq(bead);
        let centerline=birth+wind;
        a=centerline-vec2f(0.73*rad,0.);
        b=centerline;
        c=centerline+vec2f(rad*(1.79+3.41*burst.z),0.);
        width=rad*cinnabarTip(u)*sqrt(pressure);
        let fleck=mix(garnet,gold,0.41*bead+0.39*wet);
        return cinnabarStroke(center+zoom*turn(a,direction),center+zoom*turn(b,direction),
            center+zoom*turn(c,direction),width*zoom,u,edge,vec4f(fleck,pressure),vec2f(21.*bead,0.17));
    }
    if i<16u {
        // A spread tail in the glide, two long streamers in the turn.
        let side=select(1.,-1.,i<8u);
        let h=f32(i%8u)/7.;
        let gain=sampleHistory(0.071+0.163*h,0.);
        let drag=sampleHistory(0.071+0.163*h,21.+48.*h);
        let fan=0.159+0.091*s.rhythm.x+0.086*gain;
        let len=0.421+sq(h*h*h)*(0.53+0.17*drag);
        let ripple=0.061*sin(1.71*t)+0.071*s.gesture.y;
        a=vec2f(-0.107,side*0.034*h);
        b=vec2f(-0.38-0.19*h,side*0.103*h-ripple);
        c=vec2f(-len,side*fan*h+ripple);
        width=(0.037+0.011*gain)*cinnabarTip(u);
        dye=mix(garnet,tint,0.33+0.47*gain);
        if i%8u==7u {dye=mix(CINNABAR_BLACK,garnet,0.11+0.39*gain);}
    } else if i<118u {
        let side=select(-1.,1.,i%2u==0u);
        let k=i-16u;
        let index=select((k/2u)%14u,6u+((max(k,84u)-84u)/2u)%8u,k>=84u);
        let h=f32(index)/13.;
        let pitch=0.51+side*(0.021+h*0.453);
        let space=sampleDetail(pitch*127.,0);
        let live=satur(sampleHistory(pitch,0.)*(1.37+side*(space.x*2.-1.))+0.31*space.z);
        let drag=sampleHistory(pitch,3.+43.*h);
        let lag=pulse-0.33*h;
        let spread=0.091*live+0.065*drag+0.061*space.y*live;
        let tuft=random(index+871u);
        let tipX=-0.231-0.108*(1.-sq(2.*h-1.))-0.017*h+0.067*drag
            +0.056*(tuft-0.5);
        let tipY=0.151+(0.819+spread)*h+0.021*tuft;
        a=cinnabarWing(0.093+h*0.066,0.053,side,lag,drive,roll);
        b=cinnabarWing(-0.073+0.233*h+0.087*spread,0.247+0.397*h,side,lag,drive,roll);
        c=cinnabarWing(tipX,tipY,side,lag,drive,roll);
        width=(0.091-0.028*h+0.013*live)*mix(cinnabarTip(u),sqrt(max(0.,4.*u*(1.-u))),0.61);
        let rootTone=mix(CINNABAR_BLACK,garnet,0.21+0.41*seed);
        dye=mix(tint,rootTone,smoothstep(0.39,0.99,u));
        if k>=28u && k<56u {
            let base=mix(a,b,0.11);
            c=mix(b,c,0.47+0.23*drag+0.13*tuft);
            b+=vec2f(0.039,0.);
            a=base;
            width*=0.67;
            dye=mix(tint,scarlet,0.31+0.61*live);
            dye*=0.39+0.71*abs(sin(4.79*u-1.53*drag));
            dye=mix(dye,gold,0.53*live*space.y);
            dry=0.81;
        }
        if k>=56u && k<84u {
            // Shafts catch reflected light below the body of the brush.
            let base=mix(a,b,0.41);
            a=base;
            width=(0.0043+0.009*live)*cinnabarTip(u);
            dye=mix(CINNABAR_BLACK,CINNABAR_RED,0.093+0.77*sq(u)+0.17*seed);
        }
        if k>=84u {
            a=mix(b,c,0.19+0.071*drag);
            b=mix(a,c,0.41);
            c=mix(b,c,0.51);
            width=(0.009+0.013*live)*cinnabarTip(u);
            dye=mix(CINNABAR_RED,gold,0.091+0.94*live+0.071*seed);
            dry=0.87;
        }
        if k>=100u {
            a=cinnabarWing(0.139,0.031,side,pulse,drive,roll);
            b=cinnabarWing(0.301,0.579,side,pulse-0.21,drive,roll);
            c=cinnabarWing(-0.241,1.01+spread,side,pulse-0.33,drive,roll);
            width=0.081*cinnabarTip(u);
            dye=mix(CINNABAR_RED,garnet,sq(u));
            dry=0.51;
        }
    } else {
        dry=0.34;
        let rounded=sqrt(max(0.,4.*u*(1.-u)));
        if i<122u {
            // Underwash, throat, dark cap and long stroke of the back.
            switch i {
                case 118u: {
                    a=vec2f(-0.337,0.); b=vec2f(0.08,-0.019); c=vec2f(0.38,0.);
                    dye=mix(CINNABAR_BLACK,garnet,0.17+0.47*sq(1.-u));
                    width=0.117*rounded*(0.51+0.87*u);
                }
                case 119u: {
                    a=vec2f(0.18,-0.011); b=vec2f(0.339,0.); c=vec2f(0.45,0.);
                    dye=mix(CINNABAR_BLACK,garnet,0.77); width=0.077*rounded;
                }
                case 120u: {
                    a=vec2f(0.469,0.); b=vec2f(0.32,0.03); c=vec2f(-0.319,0.013);
                    dye=mix(garnet,CINNABAR_BLACK,smoothstep(0.11,0.39,u)); width=0.079*cinnabarTip(u);
                }
                default: {
                    a=vec2f(0.459,-0.009); b=vec2f(0.317,-0.13); c=vec2f(0.067,-0.113);
                    dye=mix(scarlet,gold,sq(u)*0.41); width=0.024*cinnabarTip(u);
                }
            }
        } else if i<138u {
            let h=f32(i-122u)/15.-0.5;
            let key=0.49+0.251*h;
            let here=sampleHistory(key,0.);
            let there=sampleHistory(key,64.*seed);
            a=vec2f(0.193+0.091*seed,0.11*h);
            b=vec2f(0.031,0.241*h-0.01);
            c=vec2f(-0.291+0.13*seed,0.071*h-0.021);
            width=(0.007+0.021*seed)*cinnabarTip(u);
            dye=mix(garnet,CINNABAR_RED,satur(0.91*here+0.71*there+0.671*seed));
            dye=mix(dye,CINNABAR_BLACK,0.59*sq(u));
            dry=0.91;
        } else {
            switch i {
                case 138u: {
                    // The far wing folds into a dark collar.
                    a=vec2f(0.209,-0.096); b=vec2f(0.269,-0.061); c=vec2f(0.167,0.09);
                    dye=CINNABAR_BLACK; width=0.031*cinnabarTip(u);
                }
                case 139u: {
                    a=vec2f(0.443,0.017); b=vec2f(0.32,0.067); c=vec2f(0.172,0.043);
                    dye=mix(gold,CINNABAR_RED,0.79); width=0.024*cinnabarTip(u);
                }
                case 140u: {
                    a=vec2f(0.398,-0.016); b=vec2f(0.331,-0.041); c=vec2f(0.224,0.009);
                    dye=CINNABAR_BLACK; width=0.016*cinnabarTip(u);
                }
                case 141u: {
                    a=vec2f(0.42,0.001); b=vec2f(0.479,0.006); c=vec2f(0.519,-0.016);
                    dye=CINNABAR_BLACK; width=0.024*(1.-u);
                }
                case 142u: {
                    a=vec2f(0.341,-0.019); b=vec2f(0.36,-0.016); c=vec2f(0.383,-0.019);
                    dye=CINNABAR_BLACK; width=0.021*rounded; dry=0.;
                }
                default: {
                    a=vec2f(0.359,-0.012); b=vec2f(0.366,-0.01); c=vec2f(0.372,-0.012);
                    dye=gold; width=0.006*rounded; dry=0.;
                }
            }
        }
    }
    let root=center+zoom*turn(a,direction);
    let arc=center+zoom*turn(b,direction);
    let tip=center+zoom*turn(c,direction);
    return cinnabarStroke(root,arc,tip,width*zoom,u,edge,vec4f(dye,1.),vec2f(739.*seed,dry));
}
