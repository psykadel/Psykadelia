// A passage through twelve hours of night. Low notes pull the oars and
// send a wake astern. The solar disc climbs with the sustained line.
fn barqueAnchor()->vec2f {
    let t=s.orbit.x;
    let dir=select(1.,-1.,u32(edition(50.))%2u==0u);
    return vec2f(dir*(0.247*sin(0.293*t+0.4)+0.053*s.pose.x),
        -0.274+0.027*sin(1.09*t)-0.029*s.tone.x);
}
fn sunGreat()->vec3f {
    let sway=0.041*sin(0.37*s.orbit.x);
    return vec3f(-0.136+sway,0.591+0.089*s.poise.y+0.067*s.feeling.w,0.);
}
fn shipAngle()->vec3f {
    let t=s.orbit.x;
    return vec3f(0.181+0.061*sin(0.313*t),0.407*sin(0.357*t+2.31*edition(50.)),
                 0.037*cos(1.031*t)+0.021*s.pose.x);
}
fn barqueSun()->vec2f {
    let a=shipAngle();
    let center=0.861*pose(sunGreat(),a.x,a.y,a.z);
    return barqueAnchor()+center.xy/(1.-0.249*center.z);
}
fn sailOn(q:Joint,key:vec3u)->Joint{
    let t=s.orbit.x;
    let i=f32(key.y);
    let side=select(-1.,1.,key.z==1u);
    let base=vec3f(-0.135,0.636,0.);
    var j=q;
    if key.x==1u {
        let x=0.461-0.097*i;
        let pivot=vec3f(x,0.096+0.218*x*x+0.021*x,side*0.164);
        j.p-=pivot;
        let arc=0.43*sin(PI*s.wheel.y-0.037*i)+0.143*s.tone.x;
        j=rotateJoint(j,vec3f(0.,0.,0.219+arc));
        j.p+=pivot;
        j.glow=0.66*pitchLight(i)+0.351*s.kit.x;
    } else if key.x>1u {
        j.p-=base;
        if key.x==2u {
            j=rotateJoint(j,vec3f(0.,0.,0.179*t));
            j.glow=0.317+0.41*s.lead.z;
        } else if key.x==3u {
            j=rotateJoint(j,vec3f(0.,0.,-0.173*t));
            j.glow=0.837*pitchLight(i);
        } else {
            let root=vec3f(0.253*side,0.,0.);
            let beat=0.143*sin(t*0.731-i*0.091)+0.229*s.chord.w;
            j.p-=root;
            j=rotateJoint(j,vec3f(-0.191,0.,side*beat));
            j.p+=root;
            j.glow=0.279*pitchLight(3.+i)+0.411*s.kit.z;
        }
        j.p+=sunGreat();
    }
    j.p*=0.861;
    return rotateJoint(j,shipAngle());
}
fn barqueFold(x:f32,z:f32,note:f32)->Fold {
    let t=s.orbit.x;
    let keel=barqueAnchor();
    let u=x*(1.29+0.27*z);
    let wave=sin(6.2*u+4.1*z-0.71*t);
    let bow=0.067*u*u+0.056*wave;
    let p=vec2f(u+0.182*z,0.013-0.67*z+bow);
    let axis=vec2f(0.42*sin(4.87*u+0.43*t),-0.89+0.52*u);
    return Fold(p+keel+axis*note,0.52+0.24*wave,0.33+1.2*x+2.8*z+0.4*wave);
}
fn barqueOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let a=TAU*u;
    let radius=0.226+0.144*k+0.19*note+scatter;
    return barqueSun()+radius*vec2f(cos(a),sin(a));
}

fn sunVessel(p:vec2f,sky:vec3f)->vec3f {
    let v=p-barqueSun();
    let a=atan2(v.y,v.x);
    let h=length(v)/0.861;
    let t=s.orbit.x;
    let autumn=vec3f(1.473,0.763,0.111);
    let flare=vec3f(1.17,0.401,0.061);
    let grain=weaveCloud(v*6.41+vec2f(0.,-0.37*t));
    let rays=sq(cos(21.*a+0.411*t+3.73*grain));
    let halo=pin(h-0.287,0.216+0.081*grain);
    var f=sky+autumn*(0.096+0.603*sq(grain))*halo*(0.39+rays*(0.63+s.lead.z));
    f+=flare*(0.19*pin(h-0.614,0.009)+pin(h-0.341,0.023)*grain);
    f=0.841*inlay(p-barqueAnchor(),45u,f);
    return f+flare*pin(h-0.227,0.029)*0.23;
}

@fragment fn barque(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,45u);
    if q.gain<=0.{return vec4f(0.);}
    let t=s.orbit.x;
    let anchor=barqueAnchor();
    let level=-0.313;
    let y=q.p.y-level;
    let chop=noise2(vec2f(q.p.x*11.+0.73*t,119.*q.p.y-2.7*t))-0.5;
    let ripple=0.012*chop*(1.+0.55*radialWake(q.p.x-anchor.x));
    let water=y<ripple;
    var p=q.p;
    if water {
        let z=ripple-y;
        let wiggle=vec2f(0.085*chop*(1.+3.7*z),ripple*(0.41+2.8*z));
        p=vec2f(p.x,level+z*1.046)+wiggle;
    }
    let horizon=p.y-level;
    let uv=vec2f(p.x+0.054*t,p.y);
    let cloud=weaveCloud(uv*vec2f(1.39,4.8)+19.);
    let lapis=vec3f(0.017,0.117,0.318);
    let teal=vec3f(0.039,0.691,0.684);
    var f=lapis*(0.36+cloud)+teal*pin(horizon,0.39)*cloud;
    f+=vec3f(1.3,0.89,0.51)*(dust(uv*19.,t)+0.72*dust(uv*37.,t*0.61));
    let side=0.5+0.5*sin(3.*uv.x+0.27*t);
    let col=uv.x*2.68;
    let v=abs(fract(col)-0.5);
    let column=0.83*side+0.36;
    let top=horizon-column;
    let edge=max(v-0.093-0.031*pin(top+0.093,0.042),top);
    let portico=0.033+0.053*sq(cos(93.*v));
    let joint=pin(fract(top*8.7)-0.17,0.093);
    let stone=lapis*(0.22+portico*2.13-0.11*joint)
        +vec3f(0.69,0.31,0.061)*(pin(top+0.128,0.012)+0.18*pin(v-0.078,0.009));
    f=mix(f,stone,0.83*(1.-smoothstep(-0.006,0.006,edge)));
    f+=vec3f(0.92,0.38,0.062)*pin(horizon,0.081);
    f=sunVessel(p,f);
    if water {
        let glint=pin(p.x-anchor.x,0.17-0.37*y)*(0.17+0.91*smoothstep(-0.03,0.46,chop));
        f=f*vec3f(0.39,0.487,0.63)*(0.97+chop)+vec3f(0.83,0.39,0.081)*glint;
    }
    return expose(q,f);
}
