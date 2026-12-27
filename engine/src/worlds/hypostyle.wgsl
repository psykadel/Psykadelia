// A painted procession inspired by Karnak. The tall open papyrus
// capitals carry a raised clerestory. Advancing one column interval
// replaces each column with its neighbour at exactly the same scale.
fn hypostyleEye()->vec2f {
    let t=s.orbit.x;
    return vec2f(0.21*sin(0.23*t+2.31*edition(169.))+0.11*s.poise.x,0.11*s.poise.y-0.093);
}
fn hypostyleFold(x:f32,z:f32,note:f32)->Fold {
    let h=0.21+0.81*sq(x)+0.61*z;
    let xGate=x*(0.47+h);
    let y=0.091-h+0.53*note+0.057*sin(17.31*x+z*5.);
    return Fold(hypostyleEye()+vec2f(xGate,y),0.47+0.29*abs(x)-0.11*z,2.37*x+2.1*z);
}
fn hypostyleOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let x=2.*u-1.;
    let r=0.17+0.73*abs(x)+0.17*k+0.23*note+scatter;
    return hypostyleEye()+vec2f(x*r,r*0.81);
}

@fragment fn hypostyle(fragment:Pixel)->@location(0) vec4f {
    let q=domain(fragment,164u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let aa=fieldPixel();
    let eye=hypostyleEye();
    let p=q.p-eye;
    let x=abs(p.x);
    let y=p.y;
    let road=max(0.047,max(x,abs(y)*1.11));
    let sun=vec3f(1.73,1.13,0.29);
    let tile=vec3f(0.013,0.19,0.41);
    let bronze=vec3f(0.71,0.27,0.079);
    let ink=vec3f(0.017,0.009,0.057);
    let clay=vec3f(0.61,0.061,0.011);
    let blue=vec3f(0.023,0.79,1.19);
    let mint=vec3f(0.013,0.67,0.41);
    let pace=0.19*t;
    let runway=log2(road/0.79)/0.89-pace;
    let span=aa/road;
    let n=weaveCloud(vec2f(runway,1.71*y/road)*4.1);
    let crack=pin(fract(runway+0.39)-0.5,0.013+span);
    let ceiling=step(0.,y);
    let crossbar=abs(y)/road;
    let wall=1.-smoothstep(0.87,0.89,crossbar);
    let across=p.x/road;
    let tileX=pin(fract(across*3.31)-0.5,0.011+span);
    let face=mix(bronze,tile,ceiling);
    let stars=pin(cos(33.*across)+cos(21.*runway),0.29);
    var c=ink+face*(0.061+0.43*sq(n))+sun*0.13*stars*ceiling;
    c+=bronze*(tileX+crack)*(0.053+0.19*n);
    let lane=0.19+0.21*cos(TAU*runway);
    let frieze=smoothstep(0.21,0.39,y/road)*(1.-smoothstep(0.69,0.77,y/road));
    let grille=pin(fract(6.*runway)-0.5,0.21)*(1.-smoothstep(0.019,0.093,span));
    let windows=frieze*(0.39+1.13*grille)*(0.49+0.29*lane);
    let plaster=ink+clay*(0.11+0.29*sq(n))+sun*windows;
    c=mix(c,plaster,wall);
    let right=0.57*tanh(p.x*2.1);
    let call=front(0u,vec4f(0.41*length(p)),0.21,0.51,right);
    let mist=weaveCloud(vec2f(3.11*p.x-0.29*t,3.31*p.y));
    // Fluted drums, reed bundles, a lotus collar and two bands of
    // chevrons. The width of the profile is limited to the same
    // logarithmic cell at both sides of a column.
    let line=log2(max(x,0.011)/0.79)/0.89-pace;
    let row=round(line);
    let scale=exp2(0.89*(row+pace));
    let u=x/scale-0.79;
    let v=y/scale;
    let pixel=aa/scale;
    let neck=smoothstep(0.39,0.61,v);
    let base=1.-smoothstep(-0.61,-0.53,v);
    let cap=1.-smoothstep(0.61,0.639,v);
    let w=0.137-0.017*v+0.071*neck*cap+0.037*base;
    let d=max(abs(u)-w,abs(v)-0.677);
    let arc=asin(clamp(u/w,-1.,1.));
    let facing=satur(0.53-0.47*sin(arc)+0.17*cos(arc));
    let flute=0.51+0.47*cos(17.*arc);
    let stripe=v+0.029*cos(arc);
    let groove=pin(abs(stripe)-0.34,0.011);
    let seam=pin(fract(stripe*7.3)-0.5,0.037);
    let petal=pin(0.11*cos(11.*arc)+0.73*(stripe-0.53),0.023)*neck;
    let etch=pin(sin(31.*stripe-2.9*abs(sin(7.3*arc))),0.23);
    let inlay=pin(fract(2.7*stripe)-0.5,0.119)*etch;
    let live=height(127.*satur(0.57+0.19*row+0.13*sign(p.x)),0);
    let note=front(2u,vec4f(0.47*abs(stripe+0.37)),0.19,0.37,right);
    let detail=1.-smoothstep(0.011,0.073,pixel);
    let dusted=weaveCloud(vec2f(39.*arc,19.*stripe));
    let gold=bronze*(0.31+0.47*facing+0.31*dusted);
    let shell=mix(gold,tile,0.29+0.41*flute*detail);
    let collar=0.47*groove+detail*(0.61*inlay+petal+0.17*seam);
    let gilding=mix(mint,sun,smoothstep(-0.31,0.37,v));
    let tint=shell*(0.27+sq(facing))*(0.47+0.29*n);
    let pillar=ink+tint+gilding*collar*(0.49+note+0.71*live);
    c=mix(pillar,c,smoothstep(-pixel,pixel,d));
    c+=sun*pin(d,0.006+0.19*pixel)*(0.19+call)*facing;
    // Bars of sun slide through dust above the polished floor.
    let beam=p.x-0.49*y+0.17*sin(0.23*t);
    let shaft=pin(sin(11.7*beam+0.31*t),0.31);
    let veil=pin(beam+0.11,0.53)*(0.053+0.17*shaft+0.11*call);
    c+=mix(sun,blue,0.39)*veil*mist;
    let gate=pin(length(p*vec2f(1.9,1.)),0.19);
    c=mix(c,sun*(0.67+0.41*mist),gate);
    c+=sun*dust(p*19.+vec2f(0.27*t,0.57*t),t)*(0.41+1.71*gate);
    return expose(q,c);
}
