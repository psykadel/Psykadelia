// An overhead projection through two slides of immiscible dyes. Tilt the
// plates out of phase so the rims split into colours as drops coalesce.
fn chromatogramFlow(x:f32)->f32 {
    let t=s.orbit.x;
    return 0.29*sin(3.47*x+0.57*t)+0.13*sin(5.13*x-0.71*t);
}
fn chromatogramFold(x:f32,z:f32,note:f32)->Fold {
    let a=3.14159*x;
    let r=0.39+0.47*z+0.31*note+0.13*sin(5.*a+1.39*z+s.orbit.x);
    let p=r*vec2f(cos(a),sin(a));
    return Fold(vec2f(p.x,p.y+chromatogramFlow(p.x)),0.51-0.19*z,4.71*x+3.17*z);
}
fn chromatogramOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    let r=0.41+0.31*k+0.21*note+scatter;
    let x=r*cos(a);
    return vec2f(x,r*sin(a)+chromatogramFlow(x));
}

fn chromatogramPlate(p:vec2f,t:f32,bass:f32)->vec2f {
    let drift=vec2f(0.27*sin(0.49*t),0.19*cos(0.37*t));
    let uv=p+drift;
    let v=uv+vec2f(0.19*cos(3.1*uv.y+0.47*t),0.13*sin(4.37*uv.x-0.31*t));
    // A sum of smooth drops. Sample neighbouring cells so the surface
    // and its slope remain continuous when the centres cross a border.
    let cell=floor(v);
    var ink=0.;
    var hue=0.;
    for(var j=-1;j<=1;j++) {
        for(var i=-1;i<=1;i++) {
            let d=cell+vec2f(f32(i),f32(j));
            let id=seedAt(d);
            let phase=29.*id+0.53*t;
            let center=d+0.5+0.39*vec2f(cos(phase),sin(0.71*phase));
            let r=v-center;
            let size=0.31+0.19*id+0.11*sin(phase*0.47)+0.071*bass;
            let liquid=sq(satur(1.-dot(r,r)/(2.31*sq(size))));
            ink+=liquid;
            hue+=id*liquid;
        }
    }
    return vec2f(ink,hue/max(0.001,ink));
}
@fragment fn chromatogram(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,156u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let angle=edition(161.)*1.97+0.19*sin(0.27*t)+0.093*s.poise.x;
    let p=turn(q.p,angle);
    let lens=0.91+0.11*cos(0.49*t)+0.071*s.poise.z;
    let uv=vec2f(p.x,p.y-0.47*chromatogramFlow(p.x))*lens;
    let bass=front(0u,vec4f(0.39*length(p)),0.21,0.47,0.);
    let air=front(4u,abs(vec4f(0.39*length(p))-s.glint),0.23,0.23,0.);
    let large=chromatogramPlate(uv*1.31,t,bass);
    let small=chromatogramPlate(turn(uv,0.71)*3.11+large.x*0.21,-0.57*t,air);
    let f=large.x+0.13*small.x-0.41;
    let g=small.x-0.57;
    let indigo=vec3f(0.023,0.009,0.083);
    let scarlet=vec3f(1.47,0.011,0.049);
    let amber=vec3f(1.43,0.63,0.017);
    let azure=vec3f(0.037,0.013,1.39);
    let lime=vec3f(0.41,1.31,0.017);
    let mint=vec3f(0.011,1.13,0.73);
    let pearl=vec3f(1.37,1.27,0.91);
    let a=mix(scarlet,amber,sq(sin(0.39*t+large.y*5.7)));
    let b=mix(azure,mint,sq(cos(0.41*t+small.y*3.7)));
    let inside=smoothstep(-0.023,0.031,f);
    let film=smoothstep(-0.037,0.031,g);
    let band=height(127.*satur(abs(p.x)*0.53),0);
    let color=mix(a,b,film);
    let swirl=0.41+0.39*cos(13.*f+3.7*g+0.71*t);
    var c=indigo+b*(0.073+0.29*film)*sq(small.x);
    c=mix(c,color*(0.27+0.39*swirl+0.29*band),inside);
    c+=mix(b,lime,inside)*pin(g,0.047)*(0.37+air+0.49*inside);
    c+=mix(mint,scarlet,film)*pin(f+0.079,0.039)*(0.37+bass);
    c+=pearl*pin(f,0.019)*(0.31+0.71*swirl+0.73*band);
    c+=amber*pin(f-0.069,0.029)*(0.47+0.53*film);
    c+=lime*pin(f-0.11,0.021)*pin(g,0.17);
    return expose(q,c/(1.+0.21*c));
}
