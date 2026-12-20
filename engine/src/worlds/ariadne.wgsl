// Trace two possible paths through a tile. Alternating the sign at
// lattice corners makes the distance agree at every edge. The beads
// need to reverse their sense of travel on the adjacent square too.
fn ariadneCell(p:vec2f,seed:f32)->vec3f{
    let cell=floor(p);
    let q=fract(p);
    let a=abs(q-select(vec2f(0.),vec2f(1.),q.x+q.y>1.));
    let b=abs(q-select(vec2f(0.,1.),vec2f(1.,0.),q.x>q.y));
    let signCell=select(-1.,1.,fract(0.5*(cell.x+cell.y))<0.25);
    let clock=s.orbit.x;
    let phase=seedAt(cell+vec2f(seed,1.27))*TAU;
    let beat=0.317*clock+0.931*s.chord.x-0.743*s.chord.y;
    let k=smoothstep(-0.43,0.43,sin(beat+phase)+0.29*sin(phase*2.31+0.17*clock));
    let d=signCell*mix(length(a)-0.5,0.5-length(b),k);
    let flow=1.37*clock+0.891*s.orbit.y;
    let fa=cos(12.*signCell*atan2(a.y,a.x)-flow);
    let fb=cos(12.*signCell*atan2(b.y,b.x)-flow);
    let bead=smoothstep(0.63,1.,mix(fa,fb,k));
    return vec3f(d,bead,k*(1.-k)*16.*q.x*q.y*(1.-q.x)*(1.-q.y));
}

fn ariadneThread(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let a=x*3.141593+0.33*sin(0.319*t)+0.71*z;
    let d=0.547+0.091*cos(4.*a+0.731*t)+0.113*sin(3.*a-0.47*t);
    let r=d+0.43*note+0.21*z+0.071*s.chord.y;
    return vec2f(1.317*sin(a),-cos(a))*r+0.117*vec2f(cos(3.*a+0.219*t),sin(2.*a));
}
fn ariadneFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(ariadneThread(x,z,note),0.893-0.331*z,1.319*x+1.73*z);
}
fn ariadneOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return ariadneThread(2.*u-1.,k,0.431*note+scatter);
}

@fragment fn ariadne(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,129u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let seed=edition(134.);
    let phase=0.17*t+1.791*seed;
    let turntable=turn(p,0.27*cos(phase));
    let d=length(p);
    let eye=turntable+0.279*vec2f(cos(phase),sin(1.117*phase));
    let lens=pin(length(eye),0.831);
    let drift=vec2f(0.137*t,0.117*sin(phase));
    let rise=0.113*sin(1.71*t+3.73*p.x-2.91*p.y);
    let uv=drift+turn(turntable-0.569*eye*lens,0.373*lens)+vec2f(0.041*sin(3.1*p.y),0.231*rise);
    let cell=ariadneCell(uv*3.91,seed);
    let h=abs(cell.x);
    let pearl=cell.y*pin(cell.x,0.033);
    let rim=pin(h-0.121,0.019);
    let gold=vec3f(1.591,0.63,0.051);
    let leaf=vec3f(0.451,1.317,0.03);
    let ink=vec3f(0.031,0.009,0.071);
    let opal=vec3f(0.091,0.951,1.071);
    let ruby=vec3f(1.21,0.013,0.131);
    let red=mix(ruby,gold,0.5+0.5*sin(phase+2.73*uv.y+3.17*uv.x));
    let green=mix(opal,leaf,0.5+0.5*cos(3.07*uv.x-1.79*uv.y-0.271*t));
    let tile=mix(green,red,smoothstep(-0.13,0.13,cell.x));
    let roll=pin(cell.x-0.047,0.031);
    let wave=front(0u,vec4f(0.57*d),0.271,0.841,clamp(p.x,-1.,1.));
    let lift=front(4u,vec4f(0.47*d),0.231,0.719,clamp(p.y,-1.,1.));
    let strip=pin(h,0.083)*(0.281+0.183*wave+0.311*roll);
    let lace=pin(h-0.171,0.017)*0.117;
    let thread=gold*(0.17+0.437*wave)*rim+tile*(strip+lace+0.061*pin(h-0.33,0.071));
    let fire=vec3f(1.731,0.917,0.291)*pearl*(0.641+0.593*lift);
    let fall=0.271+0.729*pin(d,1.51);
    let c=ink+(thread+fire+green*cell.z*pin(d,0.711)*(0.41+0.971*s.chord.w))*fall;
    return expose(q,c/(1.+0.291*c));
}
