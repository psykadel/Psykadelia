// A leaf at the scale of a droplet. Warp the view through a cap of
// water before drawing the veins, so even a moving highlight can reveal
// the same little patch of cells beneath the lens.
fn dewpointSlope()->f32 {
    return 0.43+0.27*sin(0.21*s.orbit.x+1.37*edition(170.))+0.093*s.poise.x;
}
fn dewpointRib(x:f32)->f32 {
    return 0.13*sin(2.71*x+0.31*s.orbit.x)+0.037*x;
}
fn dewpointFold(x:f32,z:f32,note:f32)->Fold {
    let u=x*1.81+0.51*z;
    let lift=0.31+0.27*sin(4.11*x-0.79*s.orbit.x);
    let y=dewpointRib(u)-z*(0.31+lift)+0.61*note;
    return Fold(turn(vec2f(u,y),dewpointSlope()),0.61-0.31*z,u*2.37+3.3*z);
}
fn dewpointOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let x=1.83*(2.*u-1.);
    let y=dewpointRib(x)+0.37+0.21*k+scatter+0.31*note;
    return turn(vec2f(x,y),dewpointSlope());
}

fn dewpointBlade(p:vec2f,t:f32,aa:f32)->vec3f {
    let indigo=vec3f(0.063,0.007,0.119);
    let teal=vec3f(0.003,0.33,0.13);
    let sage=vec3f(0.47,1.07,0.061);
    let berry=vec3f(0.67,0.019,0.19);
    let lemon=vec3f(1.37,0.91,0.071);
    let top=p.y-dewpointRib(p.x);
    let y=abs(top);
    // The two sides attach half a division apart. Smaller veins leave
    // each branch obliquely and curve away towards the next branch.
    let u=p.x-0.69*y-0.39*y*y;
    let fork=u*2.41+0.13*sin(6.71*u+1.39*top)+0.19*sign(top);
    let h=fract(fork)-0.5;
    let rib=pin(h,0.023+0.031*pin(y,0.31));
    let cells=weaveCloud(vec2f(7.31*p.x,13.11*top)+0.31*h*h);
    let run=y+0.21*abs(h)+0.13*h*h-0.13*cells;
    let trace=abs(fract(11.3*run)-0.5);
    let capillary=pin(trace,0.079)*pin(h,0.37)*(1.-smoothstep(0.011,0.031,aa));
    let field=weaveCloud(p*2.93+0.31*cells);
    let pore=weaveCloud(vec2f(37.*u,47.*run));
    let line=pin(pore-0.57,0.051);
    let tone=0.47+0.39*sin(2.37*u+4.71*field+0.31*t+s.chord.x);
    let groove=0.13*line+0.43*cells+0.37*pore;
    let wash=front(0u,vec4f(0.41*abs(u)+0.53*y),0.21,0.53,tanh(u));
    let note=height(123.*satur(abs(u)*0.51),0);
    let life=mix(teal,berry,smoothstep(0.31,0.93,tone));
    let tip=mix(sage,lemon,tone);
    let arch=pin(h-0.17,0.21)*pin(y-0.39,0.63);
    var c=indigo*0.43+life*sq(groove)*1.37+tip*arch*sq(field)*cells;
    c+=tip*(rib+0.47*capillary)*(0.19+0.27*sq(pore)+0.61*wash+0.43*note);
    let shaft=pin(y,0.029);
    c=mix(c,teal*0.41+lemon*(0.29+0.31*field+0.37*note),shaft);
    c+=sage*pin(y-0.019,0.006)*0.39;
    return c;
}

@fragment fn dewpoint(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,165u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let aa=fieldPixel();
    let p=turn(q.p,-dewpointSlope());
    let grid=p*2.37+0.5;
    let cell=floor(grid);
    let key=seedAt(cell);
    let centre=0.19*vec2f(sin(47.*key),cos(29.*key));
    let bead=(fract(grid)-0.5-centre)/2.37;
    let breadth=0.013+0.097*sq(key);
    let roll=0.31*sin(0.41*t)+0.13;
    let big=p-vec2f(roll,dewpointRib(roll)+0.37+0.039*s.poise.y);
    let r=0.251+0.019*cos(0.79*t)+0.011*s.pose.z;
    // Drain the tiny bead into the rolling one as the two touch.
    // Use their centre distance, constant over the entire droplet.
    let air=length(big-bead)-r;
    let scale=smoothstep(0.043,0.11+breadth,air);
    let radiusSmall=max(0.001,scale*breadth);
    let hero=length(big)-r<length(bead)-radiusSmall;
    let radius=select(radiusSmall,r,hero);
    let fill=select(smoothstep(0.,0.37,scale),1.,hero);
    let uv=select(bead,big,hero)/radius;
    let h=length(uv);
    let d=(h-1.)*radius;
    let under=(1.-smoothstep(-aa,aa,d))*fill;
    let cap=sqrt(max(0.,1.-min(1.,dot(uv,uv))));
    let refract=uv*radius*(0.21+0.47*cap);
    let surface=p-refract*under;
    var c=dewpointBlade(surface,t,aa);
    let sky=vec3f(0.31,0.81,1.27);
    let sun=vec3f(1.71,1.49,0.83);
    let light=turn(vec2f(-0.61,0.79),-dewpointSlope());
    let n=dot(uv,light);
    let rim=pin(d,0.007)*fill;
    let shade=pin(length(uv+0.17*light)-1.,0.19)*fill;
    let glint=pin(length(uv-0.51*light),0.13);
    let caustic=pin(h-0.81,0.081)*sq(max(-n,0.));
    let chime=front(4u,vec4f(0.41*length(p)),0.31,0.23,tanh(p.x));
    c*=1.-0.79*shade*(1.-under);
    let inside=c*(0.41+0.41*cap)+sky*0.37*sq(max(n,0.));
    c=mix(c,inside,under)+sky*rim*0.19;
    c+=sun*(0.91*glint+caustic)*(0.93+chime)*under;
    c+=sun*pin(length(uv-0.69*light-vec2f(0.21,0.13)),0.049)*under;
    return expose(q,c);
}
