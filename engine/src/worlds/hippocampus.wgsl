// A greeting dance. Each fluted fin carries a wave from front to back.
// Strikes run along the armor and unwind the paired tails below it.
fn seaDance(input:Joint,key:vec3u,partner:u32)->Joint{
    var j=input;
    let p=j.p;
    let side=select(-1.,1.,partner!=0u);
    let t=s.orbit.x;
    let duet=0.391*t+TAU*edition(128.);
    let a=duet+side*0.791;
    if key.x==2u {
        let u=f32(key.z)/255.;
        let tail=vec3f(-0.117,-0.627,0.);
        let bend=0.479*cos(a)+0.29*s.rhythm.y+0.221*sin(a+2.73*u);
        j.p-=tail;
        j=rotateJoint(j,vec3f(0.,0.,u*bend));
        j.p+=tail;
        j.glow=0.11+front(0u,vec4f(0.039+0.611*u),0.31,0.731,side);
    }else if key.x==3u {
        let wave=TAU*fract(s.wheel.x/2.)+3.71*t+19.*p.y+side;
        j.p.z+=max(0.,p.x-0.129)*0.391*sin(wave);
        j.glow=0.291+0.17*sin(wave)+front(4u,vec4f(0.27-p.y),0.27,0.391,side);
    }else if key.x==4u {
        j.p.y+=max(0.,abs(p.z)-0.089)*0.31*cos(4.31*t+side+9.*p.x);
        j.glow=0.29+s.lead.z;
    }else if key.x==1u {
        let neck=vec3f(0.031,0.621,0.);
        j.p-=neck;
        j=rotateJoint(j,vec3f(0.,0.,0.081*sin(a*1.39)-0.131*s.poise.y));
        j.p+=neck;
        j.glow=0.191+0.47*s.lead.y;
    }else{
        let u=satur(0.411+0.71*p.y);
        j.glow=0.51*pitchLight(f32(key.y))+front(2u,vec4f(0.571*u),0.311,0.51,side);
    }
    let greeting=0.5+0.5*cos(duet*0.619);
    let yaw=select(PI,0.,partner!=0u)+0.591*cos(a)+0.073*side;
    let tilt=-0.073+0.087*sin(1.31*a);
    let lean=side*(0.071+0.117*sin(a*1.23));
    j=rotateJoint(j,vec3f(tilt,yaw,lean));
    j.p*=0.773+0.047*side*cos(duet);
    let gap=0.647+0.271*greeting;
    let rise=0.123*sin(duet)+0.071*side*cos(1.27*duet)+0.071*s.poise.y;
    j.p+=vec3f(side*gap,rise,0.17*side*cos(duet));
    return j;
}

fn seaBrocade(x:CarvedCorner,rim:f32,r:vec3f)->vec3f{
    let p=x.local;
    let t=s.orbit.x;
    let gold=vec3f(1.893,0.817,0.177);
    let red=vec3f(1.313,0.079,0.129);
    let jade=vec3f(0.091,1.41,0.871);
    let violet=vec3f(0.317,0.019,0.613);
    let ink=vec3f(0.029,0.023,0.109);
    let pearl=vec3f(0.671,1.317,1.571);
    let play=0.149*sin(t*0.611+4.17*p.y+3.17*p.x);
    let soft=pin(r.y-0.17*r.x-0.471,0.191);
    let gleam=pin(r.z+0.591*r.x-0.731,0.111);
    let enamel=mix(jade,red,0.151+0.691*x.air+play);
    let light=0.229+0.473*rim+0.489*soft+0.571*gleam+0.531*x.aura;
    let wake=0.71*x.aura+0.31*rim+0.19*gleam;
    if x.finish==1u {return gold*light+pearl*0.417*gleam;}
    if x.finish==0u {return ink+pearl*0.31*gleam;}
    if x.finish==3u {return mix(pearl,jade,x.air)*(0.711+1.33*x.aura+0.33*rim);}
    if x.finish==4u {return red*light+gold*wake;}
    if x.finish==5u {return mix(violet,pearl,0.317+0.39*soft)*(light+0.731*wake);}
    if x.finish==7u {return mix(enamel,gold,0.33)*light+pearl*0.19*rim;}
    let stripe=sin(21.11*p.y+8.71*p.x+1.11*r.y);
    let lace=pin(stripe,0.41)*pin(sin(41.*p.x+3.*stripe),0.57);
    return mix(violet,enamel,0.641+0.331*stripe)*light+gold*lace*0.391+pearl*wake*0.391;
}

fn risingKelp(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let a=5.11*x+3.17*z-0.39*t;
    let w=0.27+0.17*z+0.129*sin(2.3*x-0.31*t);
    let leaf=w*sin(a)+0.63*note*cos(1.37*a)+0.091*sin(12.3*x+z-0.61*t);
    return vec2f(leaf,x*(1.041-0.19*z)+0.151*cos(a)+0.291*note);
}
fn hippocampusFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(risingKelp(x,z,note),0.931-0.41*z,3.117*x+2.91*z);
}
fn hippocampusOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return risingKelp(2.*u-1.,k,0.413*note+scatter);
}

@fragment fn hippocampus(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,123u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let v=vec2f(p.x-0.13*p.y,p.y-0.071*t);
    let bg=weaveCloud(v*vec2f(3.71,0.913));
    let sea=vec3f(0.017,0.219,0.267);
    let deep=vec3f(0.021,0.017,0.077);
    let aqua=vec3f(0.091,0.711,0.731);
    let shell=vec3f(1.119,0.531,0.319);
    let mist=noise2(3.79*v+2.91*bg);
    let light=smoothstep(-0.719,1.319,p.y+0.31*mist);
    let rays=noise2(vec2f(7.31*p.x/max(0.291,2.371-p.y)+0.31*mist,0.17*t));
    let strand=pin(sin(13.31*v.x+6.31*bg+2.13*mist),0.271);
    let fronds=pin(sin(97.*p.y+17.31*p.x+21.71*bg),0.37);
    var c=deep+sea*(0.139+sq(bg)+0.67*light)+aqua*sq(rays)*light*0.71;
    c*=1.-(0.73*strand+0.21*fronds)*(1.-light);
    c+=shell*0.17*pin(mist+0.331*rays-0.937,0.031)*light;
    let drift=vec2f(0.217*sin(0.17*t+p.y),-0.19*t);
    let cell=vec2f(4.73*p.x,3.17*p.y-0.671*t);
    let h=seedAt(floor(cell));
    let delta=fract(cell)-0.5+0.19*vec2f(sin(h*TAU+0.61*t),h-0.5);
    let point=delta*vec2f(0.67,1.);
    let bead=pin(length(point)-0.139*h,0.017)*(1.-smoothstep(0.149,0.201,length(point)));
    let glow=smoothstep(0.79,1.,h)*bead*(0.57+2.*point.y-1.31*point.x);
    c+=mix(aqua,shell,bg)*glow;
    c*=0.741;
    c=inlay(p,123u,c);
    c+=shell*0.417*dust((p+1.71*drift)*4.71,t);
    return expose(q,c/(1.+0.29*c));
}
