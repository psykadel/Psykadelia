// Crossed polars. Slowly changing optical path length reveals colors
// within a single slice of stone. Individual growth tips take the notes.
fn agateAngle()->f32{
    return 0.379*cos(0.197*s.orbit.x+0.793*edition(95.))+0.071*s.poise.x;
}
fn agateJaw(x:f32)->f32{
    let t=s.orbit.x;
    let seed=edition(95.)*1.117;
    let ridge=0.219*sin(2.911*x+0.353*t+seed)+0.079*sin(5.171*x-0.417*t);
    return ridge+0.147*sin(t*0.379+seed)+0.117*s.poise.y;
}
fn agateSeam(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let u=1.591*x;
    let flow=0.171*cos(5.1*x+0.711*t+2.53*z);
    let layer=z*vec2f(0.271*sin(4.37*x+0.817*t),-0.171);
    let p=vec2f(u,agateJaw(u)+flow+0.831*note)+layer;
    return turn(p,agateAngle());
}
fn geodeFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(agateSeam(x,z,note),0.719+0.239*x-0.193*z,3.31*x+1.1*z);
}
fn geodeOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return agateSeam(2.*u-1.,0.41*k,0.37*note+scatter);
}

fn agatePrisms(c:vec3f,p:vec2f,axis:f32,seed:f32,row:f32,px:f32)->vec3f {
    let side=sign(p.y);
    let d=abs(p.y);
    let scale=8.31+6.37*row;
    let u=(p.x+0.219*p.y+0.031*cos(4.3*p.x))*scale+seed+row*17.1;
    let k=floor(u);
    let x=fract(u)-0.5;
    let w=px*scale*1.271;
    let h=seedAt(vec2f(k,13.91*side));
    let pitch=pitchLight(floor(371.+h*12.));
    let frontEdge=front(2u,vec4f(0.361*abs(p.x)),0.213,0.419,side);
    let size=0.551+0.099*row-0.307*h-0.091*pitch-0.117*satur(frontEdge);
    let cut=abs(x-0.091*side)*(0.097+0.113*h);
    let y=d-size;
    let mask=smoothstep(-1.81*px,1.81*px,y-cut)*stroke(x,0.497-w,1.13*w);
    let plane=smoothstep(-0.071-w,0.071+w,x-0.091*side);
    let roof=1.-smoothstep(-3.21*px,3.21*px,y+0.81*cut-0.161);
    let face=side*plane+0.717*roof;
    let lamella=sin(137.*d+9.11*x+h*17.31);
    let path=4.31*h+2.419*face+1.71*y+0.193*lamella;
    let response=sin(vec3f(0.891,1.111,1.349)*path+0.319*axis);
    let stage=sq(sin(2.*axis+3.741*h+1.137*face));
    let dye=response*response*stage;
    let clear=vec3f(0.041,0.169,0.731);
    let tea=vec3f(1.273,0.713,0.191);
    let edge=pin(x-0.091*side,w+0.031)+pin(y-cut,0.007)+pin(abs(x)-0.461,0.029);
    let glint=pin(sin(path*0.619+axis),0.157);
    let shadow=pin(y-0.19,0.177);
    let ice=(clear+dye*(1.381+0.13*lamella))*(0.31+0.57*roof+0.49*shadow);
    let shine=pin(y+0.81*cut-0.161,0.013)*glint;
    let fire=tea*((0.137+0.53*glint+0.31*pitch)*edge+0.571*shine);
    let fog=0.139*pin(y-0.37,0.419);
    return mix(c,ice+fire+fog*dye,mask*(0.817-0.13*row));
}

@fragment fn geode(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,90u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let seed=1.917*edition(95.);
    let p=turn(q.p,-agateAngle());
    let axis=0.379*t+seed+0.317*s.chord.x;
    let grain=weaveCloud(p*vec2f(3.13,5.73)+vec2f(0.037*t,seed));
    let v=vec2f(p.x-0.079*t,p.y-agateJaw(p.x)+0.171*(grain-0.53));
    let px=fieldPixel();
    let d=abs(v.y);
    let blue=vec3f(0.009,0.113,0.351);
    let pink=vec3f(1.211,0.053,0.371);
    let gold=vec3f(1.713,0.719,0.171);
    var c=blue*sq(grain)+0.147*pink*pin(d-0.219,0.117);
    c+=gold*dust(v*47.,t)*0.41;
    c=agatePrisms(c,v,axis,seed,1.,px);
    c=agatePrisms(c,v,axis,seed,0.,px);
    // Alternating broad waxy stripes and translucent fine-scale seams.
    let z=d+0.171*grain+0.097*cos(v.x*7.71+2.1*grain);
    let stripe=sin(34.*z+1.719*cos(14.*z+0.391*axis));
    let thin=0.5+0.5*sin(109.*z-0.377*axis+stripe);
    let phase=6.193*z+0.961*sin(3.31*v.x+3.713*v.y)+axis;
    let color=0.5+0.5*cos(vec3f(0.,1.79,3.91)+phase+1.31*stripe);
    let nacre=vec3f(0.037,0.81,0.87)+0.637*color;
    let ruby=mix(blue,pink,0.61+0.37*stripe);
    let light=0.11+0.89*sq(sin(2.*axis-4.17*z));
    let band=(ruby*0.217+color*color*light)*(0.21+0.73*thin);
    let fine=pin(sin(139.*z+3.31*stripe),0.257);
    let vein=pin(stripe-0.71,0.217);
    c=mix(c,band+nacre*(vein*0.21+fine*0.071),smoothstep(0.51,0.723,z));
    c+=gold*pin(z-0.69,0.019)*0.37+nacre*pin(z-0.67,0.031)*0.291;
    return expose(q,c/(1.+0.31*c));
}
