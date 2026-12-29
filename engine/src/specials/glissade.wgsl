// GLISSADE. Follow the blade around eight lobes of a polar rose.
// The last turn slows at the origin so the whole figure can be seen.
const GS_WHITE=vec3f(1.34,1.67,1.91);
const GS_LIGHT=vec3f(0.021,0.813,1.613);
const GS_GREEN=vec3f(0.017,1.47,0.837);
const GS_PINK=vec3f(2.171,0.047,0.347);
const GS_WINE=vec3f(1.371,0.011,0.147);
const GS_GOLD=vec3f(1.87,0.73,0.091);
const GS_END=21.6;

fn gsTrack(t:f32)->vec2f {
    let f=clamp(t,0.,GS_END);
    let q=satur((f-20.881)/(GS_END-20.881));
    let a=TAU*(f+(GS_END-20.881)*q*q*(1.-q))/GS_END;
    let r=3.39*sin(4.*a);
    return turn(vec2f(r,0.),a+1.13+0.071*s.special.z);
}

fn gsForward(t:f32)->vec2f {
    let at=clamp(t,0.,GS_END-0.051);
    return normalize(gsTrack(at+0.021)-gsTrack(at-0.021));
}

fn gsImpulse(band:u32,side:f32)->f32 {
    let age=s.marks[band*2u];
    let drive=s.marks[band*2u+1u]*(1.+0.61*s.side[band]*side);
    let x=(age-0.113)*9.271;
    return dot(smoothstep(vec4f(-0.017),vec4f(0.111),age)/(1.+x*x),drive);
}

fn gsJump(t:f32)->vec3f {
    let u=satur((t-4.671)/0.659);
    let v=satur((t-14.391)/0.731);
    let apex=4.*(u*(1.-u)+v*(1.-v));
    let spin=TAU*(u+2.*v-0.057*(sin(TAU*u)+2.*sin(TAU*v)));
    let flex=pin(t-4.51,0.147)+pin(t-5.461,0.131)
            +pin(t-14.237,0.159)+pin(t-15.271,0.147);
    return vec3f(apex,spin,flex);
}

struct GsView {
    center:vec3f,
    span:vec2f,
    yaw:f32,
    tilt:f32,
    size:f32,
    overhead:f32,
}

fn gsView()->GsView {
    let t=s.special.y;
    let ratio=s.view.x/s.view.y;
    let span=s.view.xy/min(s.view.x,s.view.y);
    let overhead=smoothstep(16.31,23.29,t);
    let track=gsTrack(t);
    let at=vec3f(track.x,0.833+0.286*gsJump(t).x,track.y);
    let zoom=0.699+0.059*cos(0.71*t)-0.059*gsJump(t).x;
    let tilt=mix(0.217+0.089*sin(0.773*t+0.6),1.491,overhead);
    let pan=0.71*sin(0.397*t+0.13*s.special.z)+0.31*cos(0.81*t);
    let size=mix(zoom*min(1.057,1./ratio+0.41),0.231,smoothstep(15.99,22.431,t));
    let yaw=mix(pan,0.29*cos(t*0.41),overhead);
    // Keep following the support foot until the last long turn fits.
    let follow=1.-smoothstep(18.99,23.393,t);
    let center=at*vec3f(follow,1.-overhead,follow);
    return GsView(center,span,yaw,tilt,size,overhead);
}

fn gsRotate(p:vec3f,c:GsView)->vec3f {
    let q=turn(p.xz,c.yaw);
    return vec3f(q.x,turn(vec2f(p.y,q.y),c.tilt));
}

fn gsClip(p:vec3f,c:GsView)->vec4f {
    let q=gsRotate(p-c.center,c);
    let w=1.-0.251*c.size*q.z;
    return vec4f(q.xy*c.size/c.span,0.51-0.223*c.size*q.z,w);
}

struct GsPose {
    base:vec2f,
    forward:vec2f,
    knee:vec3f,
    hip:vec3f,
    flex:f32,
    spin:f32,
    lean:f32,
    arabesque:f32,
    tuck:f32,
    bank:f32,
    leap:f32,
    finish:f32,
}

fn gsPose(t:f32)->GsPose {
    let base=gsTrack(t);
    let j=gsJump(t);
    let finish=smoothstep(19.31,22.11,t);
    let phase=TAU*fract(s.wheel.y/4.);
    let bend=gsImpulse(0u,0.);
    let low=sampleHistory(0.074,0.);
    let arabesque=smoothstep(6.01,7.69,t)*(1.-smoothstep(11.36,13.131,t));
    let wave=0.5+0.5*sin(phase);
    let tuck=smoothstep(0.,0.67,j.x);
    let flex=(0.19+0.233*wave+0.311*bend+0.167*low+0.59*j.z)
             *(1.-0.89*tuck)*(1.-0.51*arabesque)*(1.-0.71*finish);
    let spin=j.y+TAU*2.*smoothstep(20.07,23.67,t);
    let forward=turn(gsForward(t),spin);
    // The support ankle stays on the blade while both long bones
    // rotate. Only a jump can raise the planted foot off the ice.
    let knee=vec3f(0.,vec2f(0.137,0.)+turn(vec2f(0.397,0.),flex));
    let hip=knee+vec3f(0.083,turn(vec2f(0.436,0.),-0.891*flex));
    let lean=0.131+0.291*flex+0.613*arabesque-0.121*tuck-0.171*finish;
    let bank=(0.249*sin(TAU*t/5.4)+0.19*s.stereo.x)*(1.-tuck)*(1.-finish);
    return GsPose(base,forward,knee,hip,flex,spin,lean,arabesque,tuck,bank,
                  j.x*0.59,finish);
}

struct GsJoint { p:vec3f, n:vec3f }

fn gsPitch(a:GsJoint,x:f32)->GsJoint {
    return GsJoint(vec3f(a.p.x,turn(a.p.yz,x)),vec3f(a.n.x,turn(a.n.yz,x)));
}

fn gsYaw(a:GsJoint,x:f32)->GsJoint {
    return GsJoint(vec3f(turn(a.p.xz,x),a.p.y).xzy,vec3f(turn(a.n.xz,x),a.n.y).xzy);
}

fn gsRoll(a:GsJoint,x:f32)->GsJoint {
    return GsJoint(vec3f(turn(a.p.xy,x),a.p.z),vec3f(turn(a.n.xy,x),a.n.z));
}

// Both arms swing forward in flight to reduce rotational inertia.
fn gsArms(p:vec3f,n:vec3f,bone:u32,side:f32,g:GsPose)->GsJoint {
    let phase=TAU*fract(s.wheel.y/4.);
    let chime=sampleHistory(0.823+0.081*side,0.);
    let attack=gsImpulse(2u,side);
    let wave=sin(phase+1.17*side);
    let arc=-0.27+0.33*wave+0.291*attack+0.513*chime;
    let lift=mix(mix(arc,0.873,g.finish),-0.791,g.tuck);
    let reach=mix(0.613*side+0.17*wave+0.131*attack,1.17,g.tuck);
    let shoulder=vec3f(0.163*side,1.419,0.);
    let elbow=vec3f(0.456*side,1.419,0.);
    var a=GsJoint(p-shoulder,n);
    if bone==5u {
        let bend=0.171+0.71*g.tuck+0.37*chime+0.193*attack;
        a=gsYaw(GsJoint(p-elbow,n),side*bend);
        a=gsPitch(a,0.41*g.tuck);
        a.p+=elbow-shoulder;
    }
    a=gsRoll(a,side*lift);
    a=gsYaw(a,side*reach);
    a.p+=shoulder;
    return a;
}

fn gsLeg(p:vec3f,n:vec3f,bone:u32,free:bool,g:GsPose)->GsJoint {
    let side=select(-0.083,0.083,free);
    let center=vec3f(side,0.97,0.);
    let hinge=vec3f(side,0.534,0.);
    let ankle=vec3f(side,0.137,0.);
    if !free {
        if bone==1u {return GsJoint(p+vec3f(0.083,0.,0.),n);}
        let thigh=bone==3u;
        let angle=select(g.flex,-0.891*g.flex,thigh);
        var a=gsPitch(GsJoint(p-hinge,n),angle);
        a.p+=g.knee;
        return a;
    }
    let phase=TAU*fract(s.wheel.y/4.);
    let reach=0.34+0.213*sin(phase)+1.171*g.arabesque+0.191*gsImpulse(1u,0.19);
    let targetLift=mix(mix(reach,0.117,g.finish),0.079,g.tuck);
    let flex=0.61+0.211*cos(phase)-0.411*g.arabesque-0.319*g.tuck;
    // Sum the shin and blade in the thigh's frame. Rotate just
    // enough to keep even the toe pick clear during a deep landing.
    let distal=vec2f(0.397,0.)+turn(vec2f(0.137,-0.181),0.147);
    let leg=vec2f(0.436,0.)+turn(distal,flex);
    let angle=acos(satur((g.hip.y-0.023)/length(leg)))-atan2(leg.y,leg.x);
    let lift=0.5*(targetLift+angle+sqrt(sq(angle-targetLift)+0.002));
    var a=GsJoint(p-center,n);
    if bone<3u {
        a=GsJoint(p-hinge,n);
        if bone==1u {
            a=gsPitch(GsJoint(p-ankle,n),0.147);
            a.p+=ankle-hinge;
        }
        a=gsPitch(a,flex);
        a.p+=hinge-center;
    }
    a=gsPitch(a,lift);
    a=gsRoll(a,0.131-0.19*g.tuck);
    a.p+=g.hip+vec3f(side,0.,0.);
    return a;
}

fn gsBody(p:vec3f,n:vec3f,bone:u32,side:f32,g:GsPose)->GsJoint {
    var a=GsJoint(p,n);
    if bone==4u || bone==5u {a=gsArms(p,n,bone,side,g);}
    if bone==7u {
        let neck=vec3f(0.,1.49,0.);
        a=gsYaw(GsJoint(p-neck,n),0.297*sin(1.77*s.special.y)+0.351*s.stereo.x);
        a=gsPitch(a,-0.74*g.lean-0.137);
        a.p+=neck;
    }
    a.p-=vec3f(0.,0.97,0.);
    if bone==6u {
        let hem=smoothstep(-0.127,0.159,-a.p.y);
        let flare=0.213*gsImpulse(1u,0.)+0.331*g.tuck+0.13*g.arabesque;
        let fold=0.023*sin(g.spin+17.*p.z+13.*p.x);
        a.p+=vec3f(a.p.x*flare,0.261*flare+fold,a.p.z*flare)*hem;
    }
    a=gsRoll(gsPitch(a,g.lean),g.bank);
    a.p+=g.hip;
    return a;
}

struct GsIce {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) n:vec3f,
    @location(1) @interpolate(perspective,centroid) home:vec3f,
    @location(2) @interpolate(flat) id:vec3u,
    @location(3) @interpolate(flat) note:vec4f,
}

fn gsMove(p:vec3f,g:GsPose)->vec3f {
    let f=g.forward;
    return vec3f(p.z*f+p.x*vec2f(f.y,-f.x),p.y).xzy;
}

@vertex fn gsDance(@location(0) point:vec4i,@location(1) normal:vec4f,
                   @location(2) code:vec4u,@builtin(instance_index) image:u32)->GsIce {
    let t=s.special.y;
    let g=gsPose(t);
    let c=gsView();
    let p=vec3f(point.xyz)*(2./32767.);
    let bone=code.y;
    let side=2.*f32(code.z)-1.;
    var a:GsJoint;
    if bone>=1u && bone<=3u {
        a=gsLeg(p,normal.xyz,bone,code.z==1u,g);
    } else {
        a=gsBody(p,normal.xyz,bone,side,g);
    }
    let face=gsRotate(gsMove(a.n,g),c);
    var q=gsMove(a.p,g)+vec3f(g.base.x,g.leap,g.base.y);
    if image>0u {q.y=-q.y;}
    let key=array<f32,8>(0.53,0.081,0.17,0.33,0.719,0.86,0.43,0.659);
    let k=key[bone]+0.061*side;
    let note=vec4f(sampleHistory(k,0.),sampleHistory(k,18.),gsImpulse(bone%3u,side),g.leap);
    return GsIce(gsClip(q,c),face,p,vec3u(code.xy,image),note);
}

@fragment fn gsGlass(a:GsIce)->@location(0) vec4f {
    let n=normalize(a.n);
    let r=reflect(vec3f(0.,0.,-1.),n);
    let rim=sq(1.-abs(n.z));
    let sun=pin(r.x-0.71*r.y+0.271,0.097)+pin(r.y-0.49,0.079);
    let m=a.id.x;
    let note=dot(a.note.xyz,vec3f(0.71,0.413,0.37));
    let lit=0.441+0.34*n.y-0.179*n.x+0.26*note;
    let cold=mix(GS_LIGHT,GS_WHITE,0.39);
    var dye=GS_WHITE;
    if m==7u {dye=GS_WINE;}
    if m==4u {dye=mix(GS_PINK,GS_GOLD,0.173+0.14*sin(a.home.y*71.+r.y*3.));}
    if m==1u {dye=GS_GOLD;}
    if m==0u {dye=vec3f(0.017,0.043,0.151);}
    if m==3u {dye=GS_LIGHT*(1.691+note);}
    let gloss=select(0.591,0.167,m==0u);
    var col=dye*(0.173+lit+0.193*sun)+cold*(gloss*sun+0.319*rim);
    if a.id.z!=0u {
        let frost=0.54+0.41*sin(a.pos.y*0.77+s.special.y*2.3);
        col=vec3f(0.019,0.034,0.107)+col*(0.09+0.167*frost);
    }
    return vec4f(col,1.);
}

struct GsTrack {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) uv:vec2f,
    @location(1) light:vec4f,
    @location(2) vein:vec2f,
}

@vertex fn gsCut(@builtin(vertex_index) i:u32,@builtin(instance_index) line:u32)->GsTrack {
    let c=gsView();
    let t=s.special.y;
    // Keep completed cuts fixed between frames.
    let at=min(t,GS_END*f32(i/2u)/1380.);
    let lag=t-at;
    let xy=gsTrack(at);
    let dir=gsForward(at);
    let side=vec2f(dir.y,-dir.x);
    let k=satur(0.5+xy.x/7.);
    let held=sampleHistory(k,min(223.,lag*60.));
    let note=mix(held,0.16,smoothstep(1.881,3.71,lag));
    let edge=sampleHistory(k,0.);
    let cut=select(0.571,1.,line==1u);
    let scale=0.0181+0.023*note+0.016*edge+0.023*c.overhead;
    let foot=(f32(line)-1.)*(0.041+0.071*c.overhead);
    let u=2.*f32(i%2u)-1.;
    let etched=xy+side*(foot+u*cut*scale);
    // Sound returns to the completed cut from centre to tips.
    // Spread the two marginal scratches into translucent petals.
    let radius=length(xy)/3.39;
    let bloom=smoothstep(20.21,22.71,t-0.69*radius);
    let band=sampleHistory(at/GS_END,0.);
    let tone=sampleHistory(at/GS_END,61.*radius);
    let moire=0.5+0.49*cos(radius*37.-TAU*fract(s.wheel.y/4.));
    let bandWidth=0.021+0.161*sqrt(radius)+0.111*band+0.061*tone;
    let filled=xy+side*bandWidth*(f32(line)-1.+u*0.93);
    let ink=select(bloom,0.,line==1u);
    let spot=mix(etched,filled,ink*smoothstep(0.031,0.24,radius));
    // Three distinct depths prevent coincident ribbons from
    // changing order when the camera is grazing the surface.
    let level=select(0.002+0.001*f32(line),0.007,line==1u);
    let p=gsClip(vec3f(spot.x,level+0.013*at/GS_END,spot.y),c);
    let original=select(mix(GS_LIGHT,GS_GREEN,k),GS_GOLD,line==1u);
    let tint=mix(original,mix(GS_PINK,GS_LIGHT,0.55+0.43*cos(at*0.971)),ink);
    let jump=gsJump(at).x*(1.-smoothstep(0.,0.63,bloom));
    let glow=0.51+0.97*edge+0.76*note+0.37*pin(lag,0.437);
    let light=glow*cut+(0.53*moire+1.171*band+1.291*tone)*ink;
    return GsTrack(p,vec2f(u,at),vec4f(tint*light,jump),vec2f(ink,radius));
}

@fragment fn gsEtch(a:GsTrack)->@location(0) vec4f {
    let x=a.uv.x;
    let r=a.vein.y;
    let leaf=sin(9.41*x+3.31*sin(7.391*r+1.31*x));
    let width=0.141+0.51*fwidth(leaf);
    let frost=0.141*pin(leaf,width)/width;
    let gleam=pin(abs(x)-0.87,0.067);
    let rib=pin(x,0.189);
    let ice=a.light.xyz*(0.139+1.01*pin(x,0.429));
    let bloom=a.light.xyz*(0.081+0.63*rib+0.31*frost+0.43*gleam)
             +GS_WHITE*gleam*(0.23+0.37*pin(r-0.931,0.157));
    if a.light.w>0.013 {discard;}
    return vec4f(mix(ice,bloom,a.vein.x),1.);
}

@vertex fn gsSpray(@builtin(vertex_index) i:u32,@builtin(instance_index) j:u32)->GsTrack {
    let c=gsView();
    let t=s.special.y;
    let id=f32(j);
    let random=seedAt(vec2f(id,0.173));
    let wide=seedAt(vec2f(id+31.,0.291));
    let h=fract(1.63*t+random);
    let delay=h/1.63;
    let at=t-delay;
    let p=gsTrack(at);
    let d=gsForward(at);
    let k=id/255.;
    let note=sampleHistory(k,delay*60.);
    let vel=0.231+note*1.17+0.27*wide;
    let vx=(wide-0.5)*3.29;
    let xz=p+delay*vel*(vx*vec2f(d.y,-d.x)-d);
    let y=2.89*vel*delay-4.91*delay*delay;
    let spot=gsClip(vec3f(xz.x,y,xz.y),c);
    let glow=(1.-smoothstep(0.31,0.79,gsJump(at).x))*smoothstep(0.,0.071,y)
            *(1.-smoothstep(GS_END,GS_END+1.21,t));
    let size=glow*(0.007+0.011*vel)*smoothstep(0.,0.317,at);
    let uv=vec2f(f32(i%2u),f32(i/2u))*2.-1.;
    let clip=vec4f(spot.xy+uv*size*c.size/c.span,spot.zw);
    let col=mix(GS_LIGHT,GS_WHITE,wide)*(0.71+1.19*note);
    return GsTrack(clip,uv,vec4f(col,0.),vec2f(0.));
}

@fragment fn gsSnow(a:GsTrack)->@location(0) vec4f {
    if dot(a.uv,a.uv)>1. {discard;}
    return vec4f(a.light.rgb,1.);
}

@fragment fn gsLake(a:Pixel)->@location(0) vec4f {
    let t=s.special.y;
    let c=gsView();
    let p=(a.uv*2.-1.)*vec2f(1.,-1.)*c.span;
    let k=a.uv.x;
    let u=sampleHistory(k,0.);
    let h=sampleHistory(k,110.*a.uv.y);
    let v=sampleDetail(k*127.,0);
    let beam=u*0.63+0.893*h+0.51*v.y+0.627*v.z;
    let light=mix(GS_LIGHT,GS_GREEN,k);
    let haze=0.41+0.57*noise2(p*vec2f(2.9,1.41)+vec2f(0.081*t,0.));
    let pitch=c.tilt;
    let den=sin(pitch)-0.251*p.y*cos(pitch);
    let horizon=pin(den,0.193);
    let dusk=vec3f(0.021,0.031,0.107);
    let aurora=mix(GS_PINK,light,0.43+0.519*haze);
    var col=dusk+aurora*(0.069+0.113*haze+0.49*beam)*horizon;
    if den>0.007 {
        // Intersect the camera ray with the same plane as the blades.
        let z=-(c.center.y+p.y*cos(pitch)/c.size)/den;
        let xy=p*(1./c.size-0.251*z);
        let q=turn(vec2f(xy.x,z*cos(pitch)-xy.y*sin(pitch)),-c.yaw)+c.center.xz;
        let surf=pin(length(q-gsTrack(t)),0.81);
        let lit=pin(p.y+0.371,0.503)+0.23;
        let ice=noise2(q*vec2f(0.861,8.71));
        let crack=pin(ice-0.513,0.041)*(1.-smoothstep(0.01,0.29,0.003/max(0.007,den)));
        let crystals=0.071*noise2(q*vec2f(1.7,71.))+0.051*crack;
        let glint=(0.19+crystals)*beam*(0.79+0.67*lit);
        col+=light*(glint+crystals*lit*0.771)*smoothstep(0.009,0.171,den);
        col+=mix(GS_PINK,GS_LIGHT,0.53)*surf*0.159;
    }
    return vec4f(col,1.);
}
