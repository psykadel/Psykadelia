// Each pass of the shuttle leaves a spectral trace in the woven field.
// Thirty rows of eight samples span the history exactly. This keeps
// the dye on its own thread as the cloth leaves the breast beam.
fn jacquardReed()->f32 {
    return -0.127+0.107*sq(cos(PI*s.wheel.y));
}
fn jacquardCast()->f32 {
    return 1.31*cos(PI*s.wheel.y);
}
fn jacquardFold(x:f32,z:f32,note:f32)->Fold {
    let u=x*1.77;
    let draw=0.21+0.31*z;
    let y=0.67-draw*abs(u-jacquardCast())*0.39+0.41*note+0.51*z;
    return Fold(vec2f(u,y),0.51-0.31*z,1.91*x+1.73*z);
}
fn jacquardOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let x=3.57*(u-0.5);
    let d=abs(x-jacquardCast());
    return vec2f(x,jacquardReed()-0.11-0.071*d-0.241*k+0.137*note+scatter);
}

fn jacquardCard(x:f32,y:f32)->f32 {
    // The punched flower repeats twice in four seconds.
    let cell=fract(vec2f(x/30.,y/15.)+0.5)-0.5;
    let v=vec2f(cell.x,cell.y*0.79);
    let r=length(v);
    let theta=atan2(v.y,v.x);
    let row=0.221+0.091*cos(6.*theta+0.239*edition(205.));
    let rose=abs(r-row)-0.049;
    let leaves=abs(abs(cell.x)+0.71*abs(cell.y)-0.543)-0.033;
    let design=min(rose,min(leaves,r-0.087));
    return 1.-step(0.,design);
}
fn jacquardCloth(v:vec2f,beat:f32,crack:f32,aa:f32)->vec3f {
    let blue=vec3f(0.017,0.093,0.31);
    let ink=vec3f(0.011,0.009,0.033);
    let sky=vec3f(0.071,0.53,0.87);
    let teal=vec3f(0.013,0.67,0.49);
    let scarlet=vec3f(0.91,0.047,0.039);
    let gold=vec3f(1.73,0.73,0.091);
    let pearl=vec3f(1.49,1.13,0.61);
    let cursor=(s.transport.x+s.transport.y)*s.transport.w/8.;
    let cell=vec2f(v.x,-v.y*29.71-cursor);
    let loc=floor(cell)+0.5;
    let age=(loc.y+cursor)*8.;
    let u=0.5+0.49*sin(0.041*loc.x);
    let band=sampleHistory(u,clamp(age,0.,237.));
    let id=seedAt(vec2f(loc.x,(loc.y+60.)%30.));
    let tone=0.5+0.47*sin(loc.x*0.171+0.131*edition(205.));
    let petal=jacquardCard(loc.x,loc.y);
    let weave=fract(0.5*(loc.x+loc.y));
    let frontYarn=select(petal,1.-petal,weave>0.27);
    let local=abs(cell-loc);
    let along=mix(local.x,local.y,frontYarn);
    let across=mix(local.y,local.x,frontYarn);
    let high=0.61+0.39*cos(along*TAU);
    let low=0.61+0.39*cos(across*TAU);
    let line=pin(along-0.119,0.041+11.3*aa);
    let yarn=high*(0.61+0.41*low)+0.37*line;
    let face=mix(blue,teal,tone)*(0.21+0.31*id+0.67*band);
    let back=mix(scarlet,gold,tone)*(0.57+0.41*id+0.57*beat);
    let fabric=mix(face,back,petal);
    let fibre=mix(ink,fabric,yarn);
    let glint=mix(sky,pearl,petal)*sq(band)*(0.39+0.47*crack);
    // Let each strand turn under the one beside it. Fade into the
    // same dark gap on both sides of a change in the dye or the shed.
    let lip=max(local.x,local.y);
    let gap=smoothstep(0.5-min(0.23,49.*aa),0.5,lip);
    return mix(fibre+glint*high,ink,gap)+gold*pin(v.y,0.017)*crack;
}

fn jacquardShuttle(p:vec2f,aa:f32,fire:f32,behind:vec3f)->vec3f {
    let ink=vec3f(0.007,0.011,0.039);
    let wood=vec3f(0.53,0.061,0.017);
    let gold=vec3f(1.39,0.53,0.071);
    let white=vec3f(1.57,1.47,1.23);
    let width=abs(p.x);
    let edge=max(abs(p.y)-0.093+0.079*sq(width/0.47),width-0.471);
    let inner=max(abs(p.x)-0.213,abs(p.y)-0.051);
    let ring=length(vec2f(width-0.317,p.y))-0.019;
    let grain=weaveCloud(p*vec2f(7.31,117.31));
    let bay=wood*(0.71+grain)+gold*pin(edge+0.021,0.007)*grain;
    var c=mix(bay,behind,smoothstep(-aa,aa,edge));
    let wound=0.57+0.41*cos(319.*p.x);
    let spool=0.21+wound*pin(p.y-0.013,0.021);
    let barrel=max(width-0.161,abs(p.y)-0.043);
    let coil=mix(gold,white,fire)*spool;
    let shadow=mix(coil,ink,smoothstep(-aa,aa,barrel));
    c=mix(shadow,c,smoothstep(-aa,aa,inner));
    c=mix(ink,c,smoothstep(-aa,aa,ring));
    c+=gold*pin(ring,0.007)*(0.53+fire);
    c+=white*pin(edge,0.004)*(0.23+fire)*grain;
    return c;
}

@fragment fn jacquard(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,200u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=q.p;
    let aa=fieldPixel();
    let ink=vec3f(0.009,0.007,0.019);
    let rose=vec3f(0.391,0.017,0.071);
    let plum=vec3f(0.093,0.031,0.13);
    let gold=vec3f(1.73,0.63,0.093);
    let white=vec3f(1.41,1.31,1.13);
    let silk=vec3f(0.017,0.79,1.13);
    let pan=tanh(p.x);
    let shift=jacquardCast();
    let reed=jacquardReed();
    let hit=front(0u,vec4f(0.43*abs(p.x)),0.27,0.39,pan);
    let snap=front(2u,vec4f(0.51*abs(p.y-reed)),0.23,0.31,pan);
    let wash=front(4u,vec4f(0.37*abs(p.x-shift)),0.21,0.29,pan);
    let wind=0.49+0.47*cos(3.71*p.x+0.47*t);
    let size=32.*(1.+0.13*p.y);
    let u=p.x*size+0.49;
    let index=floor(u);
    let f=0.5+0.49*sin(0.041*(index+0.5));
    let note=height(127.*f,0);
    let id=seedAt(vec2f(index,123.));
    let pick=cos(PI*s.wheel.y+PI*index);
    let shed=smoothstep(-0.43,0.43,pick);
    let bend=0.29*pick*sin(3.71*(p.y+0.261));
    let thread=fract(u)-0.5;
    let seam=1.-smoothstep(0.5-min(0.21,47.*aa),0.5,abs(thread));
    let yarn=pin(thread-bend,0.081+7.*aa)*seam;
    let haze=weaveCloud(3.31*p+vec2f(0.17*t,0.));
    let raw=weaveCloud(57.71*p);
    let fire=0.21+0.53*id+0.31*hit;
    let tone=pitchLight(17.+abs(index));
    let colour=mix(silk,gold,0.5+0.47*cos(index*0.71));
    let wet=colour*(0.091+0.61*note+0.29*tone+0.27*wash);
    let weft=wet*(0.53+raw)*yarn;
    var c=ink+mix(rose,plum,wind)*sq(haze)+weft;
    let punch=vec2f(p.x*11.31,p.y*9.71+0.625*s.wheel.x);
    let tile=abs(fract(punch)-0.5);
    let hole=length(tile)-0.197;
    let join=1.-smoothstep(0.5-min(0.137,23.*aa),0.5,max(tile.x,tile.y));
    let card=jacquardCard(floor(punch.x),floor(punch.y))*join;
    let head=1.-smoothstep(0.373,0.481,p.y);
    let board=mix(ink,rose*raw,smoothstep(-0.037,0.037,hole)*card);
    let box=board+gold*pin(hole,0.053)*card*fire+wet*yarn;
    c=mix(box,c,head);
    let center=p.y-reed-0.221;
    let slot=vec2f(p.x-shift,center);
    let width=pin(center,0.119);
    let shaft=pin(center-0.023*sin((p.x-shift)*4.31),0.003);
    c+=white*shaft*(0.23+snap);
    c=jacquardShuttle(slot,aa,0.11+0.47*wash,c);
    c+=weft*width*shed;
    let beam=abs(p.y-reed)-0.037;
    let slat=ink+rose*sq(raw)+gold*yarn*0.27;
    c=mix(slat,c,smoothstep(-aa,aa,beam));
    c+=gold*pin(beam,0.007)*(0.21+snap);
    if p.y< -0.223 {
        let cloth=jacquardCloth(vec2f(u,p.y+0.223),hit,snap,aa);
        c=mix(c,cloth,smoothstep(0.223,0.271,-p.y));
    }
    c+=white*dust(17.*p+vec2f(0.071*t,-0.039*t),t)*pin(center,0.23)*(0.23+wash);
    return expose(q,c);
}
