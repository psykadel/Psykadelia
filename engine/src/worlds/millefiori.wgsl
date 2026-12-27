// A cross-section through a twisted bundle of coloured glass canes.
// Lay out alternating rows on a log-polar map. There are exactly sixteen
// canes around the angular seam, so the same cut is seen on both sides.
fn millefioriEye()->vec2f {
    let t=s.orbit.x;
    return vec2f(0.41*cos(0.29*t+1.27*edition(152.)),0.19*sin(0.39*t)+0.061*s.poise.y);
}
fn millefioriTwist()->f32 {
    return 0.73+0.47*cos(0.31*s.orbit.x)+0.11*s.poise.x;
}
fn millefioriSpiral(u:f32,k:f32,note:f32)->vec2f {
    let t=s.orbit.x;
    let a=TAU*u+0.31*t+1.73*k;
    let r=exp(-2.31+2.57*u+0.37*k)+0.53*note;
    return millefioriEye()+r*vec2f(cos(a),sin(a));
}
fn millefioriFold(x:f32,z:f32,note:f32)->Fold {
    return Fold(millefioriSpiral(0.5+0.5*x,z,note),0.59-0.31*z,4.13*x+1.91*z);
}
fn millefioriOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    return millefioriEye()+(0.13+0.21*k+0.13*note+scatter)*vec2f(cos(a),sin(a));
}

fn millefioriCut(p:vec2f,key:vec2f,w:f32,t:f32)->vec3f {
    let seed=seedAt(key);
    let axis=TAU*seed+0.31*sin(t*0.51+2.31*key.x);
    let v=turn(p,axis);
    let a=atan2(v.y,v.x);
    let r=length(v);
    let lobes=5.+floor(6.*seed);
    let close=1.-smoothstep(0.017,0.069,w);
    // A spoke gets narrower near each cane's centre. Fade subpixel
    // facets towards their mean without softening the outer glass rim.
    let arc=w*lobes/max(0.017,r);
    let detail=1.-smoothstep(0.19,1.27,arc);
    let band=height(127.*seed,0);
    let flash=front(4u,abs(s.glint-vec4f(seed)),0.19,0.23,0.);
    let wheel=a*lobes+0.39*sin(2.*a+axis)+2.7*r;
    let petal=cos(wheel)*(1.-smoothstep(0.71,2.37,arc));
    let stripe=0.71+0.29*petal;
    let plume=r-0.227-0.13*stripe-0.057*band;
    let rim=r-0.437-0.019*petal;
    let bubble=length(vec2f(0.099*sin(a*lobes*0.5),r-0.159))-0.031;
    let gold=vec3f(1.61,0.71,0.11);
    let iris=vec3f(0.11,0.019,0.67);
    let pink=vec3f(1.37,0.023,0.21);
    let jade=vec3f(0.017,1.19,0.73);
    let blue=vec3f(0.029,0.43,1.41);
    let pearl=vec3f(1.31,1.31,1.21);
    let warm=mix(pink,gold,fract(7.31*seed));
    let cold=mix(blue,jade,fract(9.17*seed));
    let inside=step(0.49,seed);
    let root=mix(warm,cold,inside);
    let opposite=mix(cold,warm,inside);
    let facets=0.5+0.5*cos(2.*wheel+0.47*sin(3.*wheel));
    let facet=0.43+0.43*smoothstep(0.21-0.49*arc,0.31+0.49*arc,facets)+0.31*facets;
    let density=(0.27+0.39*band+0.17*cos(a*2.+axis)*detail)*mix(0.89,facet,detail);
    let glaze=sq(satur(0.39+0.91*dot(p,vec2f(-0.51,0.71))));
    let bevel=max(0.006,w*0.71);
    var color=iris*0.13+opposite*(0.11+glaze);
    let centre=mix(root*sq(stripe),opposite,smoothstep(-0.145-bevel,-0.145+bevel,plume));
    color=mix(color,centre*(0.29+0.43*stripe),1.-smoothstep(-bevel,bevel,plume));
    color=mix(color,gold,1.-smoothstep(0.079-w,0.093+w,r));
    let crest=pin(plume+0.027,bevel)+pin(plume+0.12,bevel);
    let glass=pin(r-0.41,bevel)+pin(r-0.079,bevel);
    let thread=pin(plume,bevel)+1.31*pin(rim,bevel)+0.89*detail*pin(bubble,bevel)+0.47*(crest+glass);
    color=color*(density+glaze)+pearl*(0.31+flash)*thread*close;
    color+=root*pin(r,0.036)*(0.47+band+flash);
    let cut=pin(sin(2.*wheel),0.21)*pin(r-0.391,0.021);
    let chrome=pin(r-0.361+0.021*sin(wheel),0.031)*sq(glaze);
    let facetLight=pin(r-0.041-0.017*petal,0.009);
    let shine=(pin(length(p-vec2f(-0.17,0.29)),0.027)+detail*(cut+facetLight)+chrome)*close;
    color+=root*pin(rim,0.023)*sq(0.51+0.49*cos(wheel-0.47*t))*close;
    let surface=1.-smoothstep(0.43,0.49,r);
    return (color+pearl*shine*(0.51+band))*surface;
}
@fragment fn millefiori(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,147u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=q.p-millefioriEye();
    let r=max(0.001,length(p));
    let a=atan2(p.y,p.x);
    let twist=millefioriTwist();
    let u=log(r);
    let x=3.1*u-0.31*t+0.23*sin(3.*a+u*2.1+t*0.47);
    let y=16.*(a+twist*u)/TAU-0.27*t;
    let v=vec2f(x,y);
    let w=fieldPixel()*3.1/r;
    // Select the nearest centre in a pair of interleaved lattices.
    let grid=vec2f(1.7320508,1.);
    let p0=v-grid*round(v/grid);
    let p1=v-grid*(round(v/grid-0.5)+0.5);
    let local=select(p0,p1,dot(p1,p1)<dot(p0,p0));
    let cell=round((v-local)*vec2f(2./grid.x,2.));
    let key=vec2f(cell.x,cell.y-32.*floor(cell.y/32.));
    let jewel=millefioriCut(local,key,w,t);
    let field=weaveCloud(p*3.7+0.17*t);
    let glare=pin(sin(3.*a+4.7*u-0.41*t),0.31);
    let flare=vec3f(1.43,0.37,0.071)*pin(r,0.071);
    let soil=vec3f(0.057,0.017,0.16)*field;
    let c=soil+flare+jewel*smoothstep(0.091,0.37,r)*(0.73+0.47*field+glare);
    return expose(q,c);
}
