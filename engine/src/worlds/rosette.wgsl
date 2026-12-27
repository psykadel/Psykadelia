// A rose window with counter-rotating glass and leadwork. Twelve lancets
// around a six-lobed centre. Fold only the tracery into a twelfth of the
// plane: the light behind it travels unbroken across the whole window.
fn rosettePhase()->f32 {
    return 0.079*s.orbit.x+0.17*s.poise.x+0.19*sin(0.39*s.orbit.x)+1.47*edition(140.);
}
fn rosetteRadius()->f32 {
    return 0.83+0.041*sin(0.31*s.orbit.x)+0.043*s.poise.z;
}
fn rosetteFold(x:f32,z:f32,note:f32)->Fold {
    let a=PI*x;
    let petal=cos(12.*a);
    let r=rosetteRadius()*(0.87-0.18*z+0.067*petal+0.71*note);
    let phi=a+rosettePhase()+0.26*z;
    return Fold(vec2f(cos(phi),sin(phi))*r,0.53-0.29*z,4.1*x-3.*z);
}
fn rosetteOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    let b=a-0.71*rosettePhase();
    let r=0.19+0.15*k+0.047*cos(6.*a)+0.13*note+scatter;
    return vec2f(cos(b),sin(b))*r*rosetteRadius();
}

@fragment fn rosette(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,135u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=q.p/rosetteRadius();
    let r=length(p);
    let a=atan2(p.y,p.x);
    let spin=rosettePhase();
    let sector=(a-spin)*12./TAU;
    let axis=floor(sector+0.5);
    let theta=(sector-axis)*TAU/12.;
    let v=vec2f(cos(theta),abs(sin(theta)))*r;
    let w=fieldPixel();
    let band=height(127.*(0.5-0.49*cos(axis*TAU/12.)),0);
    let lamp=front(0u,vec4f(0.71*r),0.21,0.57,0.);
    let pulse=front(4u,abs(s.glint-vec4f(v.x)),0.21,0.29,0.);
    // Intersect two compass arcs for each pointed pane. Roundels share
    // the spaces above their spring lines. A second rose turns inside.
    let lancet=length(vec2f(v.x-0.59,v.y+0.29))-0.401;
    let gem=v-vec2f(0.754,0.);
    let cut=cos(6.*atan2(gem.y,gem.x));
    let roundel=length(gem)-0.071-0.014*cut;
    let tip=length(v-vec2f(0.46,0.))-0.066;
    let lobe=length(v-vec2f(0.615,0.053))-0.046;
    let bud=v-vec2f(0.84,0.225);
    let border=length(bud)-0.094-0.018*cos(4.*atan2(bud.y,bud.x)-PI/3.);
    let outer=abs(r-0.968)-0.028;
    let frame=min(abs(lancet),min(abs(outer),abs(r-1.032)));
    let inlay=min(min(abs(roundel),abs(tip)),min(abs(lobe),abs(border)));
    let lead=min(min(frame,inlay),abs(r-0.33));
    let spokes=abs(sin(theta*6.))*r;
    let bevel=min(lead,abs(spokes-0.71)*0.11);
    let b=a+0.71*spin;
    let heart=r-(0.247+0.047*cos(6.*b));
    let inner=min(abs(r-0.119),min(abs(heart),0.17*r*abs(sin(6.*b))));
    let seam=select(bevel,min(inner,abs(r-0.33)),r<0.33);
    let shard=weaveCloud(7.*p+vec2f(0.39*t,0.71*sin(0.47*t)));
    let glass=noise2(63.*p+4.3*shard);
    let ripple=sin(71.*r+5.3*shard+0.67*t);
    let lapis=vec3f(0.031,0.083,0.64);
    let ruby=vec3f(0.79,0.009,0.29);
    let turquoise=vec3f(0.012,0.81,0.93);
    let amber=vec3f(1.51,0.63,0.074);
    let pearl=vec3f(1.42,1.17,0.69);
    let stain=0.5+0.5*cos(axis*PI);
    var color=mix(vec3f(0.081,0.013,0.23),lapis,0.39+0.37*ripple);
    if lancet<0. {color=mix(ruby,lapis,stain);}
    if roundel<0. || tip<0. {color=mix(turquoise,amber,stain);}
    if lobe<0. {color=mix(turquoise,pearl,stain);}
    if outer<0. {color=mix(lapis,turquoise,0.53+0.44*cos(96.*theta));}
    if border<0. {color=mix(ruby,turquoise,smoothstep(0.31,0.78,shard));}
    if r<0.33 {
        color=mix(ruby,turquoise,smoothstep(-0.4,0.4,cos(6.*b)));
        if heart>0. {color=lapis;}
        if r<0.119 {color=mix(amber,pearl,pin(r,0.064));}
    }
    let torch=0.57+0.49*cos(3.*a-0.81*t+5.*r+shard);
    let facets=abs(fract(vec2f(21.*r+0.91*shard,theta*13.75))-0.5);
    let crack=pin(abs(facets.x+facets.y-0.5),0.067);
    let burn=(0.17+1.13*sq(shard)+0.43*glass+0.11*ripple)*(1.-0.61*crack);
    let throbs=0.53+0.67*sq(torch)+0.61*lamp+0.31*s.lead.z+band;
    var c=color*burn*throbs*smoothstep(0.005,0.011+w,seam);
    let crest=pin(seam-0.008,0.002+w*0.37);
    let spark=sq(0.53+0.47*sin(13.*a+21.*r+0.97*t));
    c+=amber*(0.19+0.78*spark)*crest;
    let fillet=pin(lancet+0.024,0.003)+pin(heart+0.024,0.003);
    let studs=pin(r-0.967,0.012)*pow(0.5+0.5*cos(theta*96.),5.);
    let star=pin(length(gem)-0.033-0.013*cut,0.006)+pin(length(bud)-0.051,0.006);
    c+=pearl*(0.52*fillet+studs+star)*(0.37+spark+0.63*pulse);
    c+=amber*(1.7+lamp)*pin(r,0.089);
    c+=pearl*(0.17+band+pulse)*pin(inlay,0.003)*spark;
    c+=pearl*pin(r-0.334,0.006)*(0.31+lamp);
    // The surrounding apse is darker. Sunbeams scatter through its ribs.
    let fan=pow(0.5+0.5*cos(36.*theta),5.);
    let rays=0.21+0.67*fan+0.23*noise2(vec2f(v.y*171.,0.31*t));
    let apse=lapis*(0.047+0.14*shard)+mix(ruby,turquoise,0.5+0.49*cos(6.*(a-spin)))*rays*pin(r-1.,0.27);
    c=mix(c,apse,smoothstep(1.03,1.04,r));
    c+=amber*(0.29+spark)*pin(r-1.031,0.006);
    c+=pearl*dust(p*19.-0.17*t,t)*(0.31+lamp);
    return expose(q,c/(1.+0.28*c));
}
