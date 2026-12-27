fn lierneRoll()->f32 {
    return 0.33*sin(0.17*s.orbit.x+2.31*edition(219.))+0.071*s.pose.x;
}
fn lierneFold(x:f32,z:f32,note:f32)->Fold {
    let span=0.77+0.79*z;
    let arc=1.-sq(x);
    let v=vec2f(1.61*x,span*(arc-0.49*x*x)+0.27*note);
    return Fold(turn(v,lierneRoll()),0.51-0.31*z,2.37*x-1.93*z);
}
fn lierneOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    let r=0.493+0.17*k+0.23*note+scatter;
    return turn(vec2f(1.37*r*cos(a),r*sin(a)),lierneRoll());
}

// Look straight up between the arcade walls. A pier is cylindrical
// below the springing line. Above it the same radius grows into a
// conoid. The quadratic intersection locates the first arch along
// each ray, including when the nave passes through a lengthwise turn.
const BAY=1.62;
const PIER=0.119;
struct VaultHit {
    ray:f32, up:f32, point:vec2f,
    bay:f32, fan:bool, wall:bool,
}
fn vaultHit(dir:vec2f,eye:f32,along:f32)->VaultHit {
    let wall=1./max(0.0001,dir.x);
    let far=min(eye+1.,wall);
    let first=floor((along+min(eye,wall)*dir.y)/BAY+0.5);
    let aa=dot(dir,dir);
    let a=aa-(1.-PIER*PIER);
    var limit=far;
    var column=first;
    for(var i=-1;i<=2;i++) {
        let bay=first+f32(i)*sign(dir.y);
        let v=vec2f(-1.,along-BAY*bay);
        let u=dot(v,dir);
        let vv=dot(v,v)-PIER*PIER;
        let pillar=u*u-aa*vv;
        if pillar>=0. && u<0. {
            let depth=vv/(sqrt(pillar)-u);
            if depth<min(eye,limit) {
                column=bay;
                limit=depth;
            }
        }
        if limit<=eye {continue;}
        let base=v+dir*eye;
        let b=dot(base,dir);
        let c=dot(base,base)-PIER*PIER;
        let det=b*b-a*c;
        if det<0. {continue;}
        let denom=sqrt(det)-b;
        if denom>0.00001 {
            let depth=eye+max(0.,c)/denom;
            if depth<limit {
                column=bay;
                limit=depth;
            }
        }
    }
    let point=vec2f(0.,along)+dir*limit;
    return VaultHit(limit,limit-eye,point,column,limit<far,limit==wall);
}
fn vaultRib(d:f32,w:f32,px:f32)->vec3f {
    let width=w+px;
    let step=1.-smoothstep(max(0.,w-px),width,abs(d));
    let light=pin(d+0.37*w,0.31*w+px);
    let shadow=pin(d-0.77*w,0.63*w+px);
    return vec3f(step,light,shadow);
}
// A projecting gold fillet, a rounded moulding and a dark hollow.
// All profiles are in the stone coordinates of the converging ribs.
fn vaultStone(d:f32,px:f32,grain:f32,beat:f32)->vec3f {
    let indigo=vec3f(0.057,0.019,0.11);
    let pale=vec3f(1.47,1.171,0.73);
    let gold=vec3f(1.57,0.69,0.117);
    let blue=vec3f(0.071,0.41,0.77);
    let stone=mix(indigo,blue,0.37*grain);
    let wide=vaultRib(d,0.031,px);
    let core=vaultRib(d,0.009,px);
    let ridges=pin(abs(d)-0.027,0.0037+0.591*px);
    let fade=0.071+0.391*grain;
    let body=mix(stone,pale*(0.071+0.37*wide.y),wide.x);
    let thread=mix(gold,pale,grain)*core.y;
    let face=body*(1.-0.871*wide.z)+gold*ridges*fade+thread*(0.19+0.91*beat);
    return face;
}
// Split each fan into nested lancets. A shorter lierne joins an adjacent
// rib at the pointed head of every lancet.
fn vaultFan(hit:VaultHit,px:f32,grain:f32,sound:vec3f,side:f32)->vec3f {
    let q=vec2f(1.-hit.point.x,hit.point.y-hit.bay*BAY);
    let radius=max(PIER,length(q));
    let a=atan2(q.y,q.x);
    let h=hit.up;
    let section=12.*a/PI;
    let u=fract(section);
    let cell=abs(u-0.5);
    let band=0.5+side*(0.47*a/PI+0.23);
    let note=height(127.*band,0);
    let key=pitchLight(section+6.);
    let beat=0.19+0.37*note+0.39*key+dot(sound,vec3f(0.37,0.39,0.47));
    let rib=radius*PI/12.*(0.5-cell);
    let collar=abs(abs(h-0.071)-0.057);
    let bead=abs(abs(h-0.617)-0.131);
    let lierne=abs(h-0.959+0.181*(1.-sq(1.-2.*cell)));
    let inset=abs((1.-hit.point.x)-0.571*abs(q.y));
    let wing=abs(u-0.5)*radius;
    let web=min(min(rib,collar),min(bead,lierne));
    let fillet=max(wing*0.31,0.031-abs(h-0.593));
    let cut=min(web,fillet);
    let vein=0.031*cos(23.71*h)+0.071*sin(13.71*q.y);
    let frost=vec3f(0.371,0.971,1.39);
    let flame=vec3f(1.57,0.111,0.031);
    let gold=vec3f(1.71,0.891,0.17);
    let glaze=mix(flame,frost,satur(0.31+0.41*key+0.17*side+vein));
    let cellLight=pin(wing,0.041)*pin(h-0.843,0.053);
    let high=pin(h-0.621,0.051)*pin(wing,0.057);
    let normal=normalize(vec3f(q,max(0.,h)));
    let shade=0.47+0.29*normal.z+0.113*normal.y;
    let light=glaze*(cellLight+high)*beat;
    let sideRay=pin(inset,0.023)*pin(h-0.79,0.13);
    let strip=pin(rib,0.004+px);
    var c=vaultStone(cut,px,grain,beat);
    c+=light+gold*sideRay*beat+frost*strip*0.39*beat;
    if h<0. {
        let vertical=PIER*abs(sin(9.*a))*0.217;
        let joint=abs(fract(3.71*h)-0.5)*0.27;
        let flute=vaultStone(min(vertical,joint),1.71*px,grain,beat);
        c=flute+glaze*pin(vertical,0.013)*beat*0.37;
    }
    return c*shade;
}

// The spandrel between four fans has its own star of short ribs
// and a deeply carved rosette. Their spines continue into the next bay.
fn vaultCeiling(p:vec2f,px:f32,grain:f32,sound:vec3f)->vec3f {
    let center=vec2f(p.x,(fract(p.y/BAY)-0.5)*BAY);
    let d=abs(center);
    let r=length(d);
    let a=atan2(d.y,d.x);
    let star=min(abs(d.x*0.83-d.y*0.557),abs(d.y*0.83-d.x*0.557));
    let diamond=abs(d.x+1.27*d.y-0.37);
    let axial=min(d.x,min(d.y,abs(d.y-0.5*BAY)));
    let crown=0.157+0.039*cos(8.*a);
    let boss=abs(r-crown);
    let border=min(star,min(axial,diamond));
    let lattice=min(border,boss);
    let gold=vec3f(1.71,0.791,0.119);
    let blue=vec3f(0.057,0.371,0.79);
    let ivory=vec3f(1.57,1.39,1.11);
    let petals=0.53+0.47*cos(8.*a+1.19*r);
    let light=0.51+0.39*s.chord.y+dot(sound,vec3f(0.53,0.31,0.57));
    let crystal=gold*sq(petals)*light+ivory*pin(r,0.047);
    let relief=vaultStone(lattice,px,grain,light)+blue*pin(border,0.057)*0.51;
    let ring=pin(boss,0.009+0.39*px);
    return mix(crystal,relief,smoothstep(crown-px,crown+px,r))+gold*ring;
}

fn vaultWindow(hit:VaultHit,px:f32,grain:f32,sound:vec3f)->vec3f {
    let p=vec2f(BAY*(fract(hit.point.y/BAY)-0.5),hit.up);
    let x=abs(p.x);
    let arch=length(vec2f(x+0.231,max(0.,p.y+0.117)))-0.871;
    let stone=vaultStone(abs(arch),px,grain,0.51);
    if arch>px {return stone;}
    let rose=p-vec2f(0.,0.139);
    let ring=length(rose);
    let petals=abs(sin(6.*atan2(rose.y,rose.x)))*ring;
    let spoke=min(petals,6.*abs(ring-0.27));
    let oculus=min(0.231*spoke,abs(ring-0.139));
    let rail=abs(fract(p.x*4.71)-0.5)/4.71;
    let crossbar=abs(fract(3.13*p.y)-0.5)/3.13;
    let lamp=select(min(rail,crossbar),oculus,ring<0.27);
    let mullion=min(lamp,abs(ring-0.27));
    let pane=p*vec2f(13.1,11.57);
    let z=fract(pane)-0.5;
    let seam=max(abs(z.x),abs(z.y));
    let enamel=noise2(pane-0.5);
    let hue=0.57*enamel+0.43*sq(sin(17.*p.x+7.31*p.y));
    let outline=1.-0.47*smoothstep(0.37,0.5,seam);
    let blue=vec3f(0.023,0.079,0.691);
    let red=vec3f(1.071,0.031,0.091);
    let ice=vec3f(0.39,1.19,1.47);
    let jewel=mix(mix(blue,red,hue),ice,smoothstep(0.61,0.89,grain));
    let light=0.57+dot(sound,vec3f(0.39,0.51,0.47));
    let rondel=length(z);
    let fleck=pin(rondel-0.317,0.097);
    let glass=(jewel*sq(0.37+grain)+ice*(0.17*fleck*enamel))*light*outline;
    let bars=vaultStone(mullion,px,grain,0.43);
    let window=mix(bars,glass,smoothstep(0.007,0.013+px,mullion));
    return mix(window,stone,smoothstep(-px,px,arch));
}

@fragment fn lierne(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,214u);
    if q.gain<=0. {return vec4f(0.);}
    let p=turn(q.p,-lierneRoll());
    let t=s.orbit.x;
    let eye=1.391+0.173*cos(0.31*t+1.713*edition(219.));
    let along=0.117*t+1.71*edition(219.);
    let lens=0.931+0.029*s.chord.x;
    let dir=vec2f(abs(p.x),p.y)*lens;
    let hit=vaultHit(dir,eye,along);
    let pixelSize=1.37*fieldPixel()*lens*hit.ray;
    let side=select(-1.,1.,p.x>0.);
    let relative=fract(hit.point.y/BAY);
    let stone=weaveCloud(9.31*hit.point-0.57*hit.up);
    let grain=noise3(vec3f(hit.point,hit.up)*37.9);
    let marbling=0.67*stone+0.33*grain;
    let lift=1.-hit.point.x;
    let kick=front(0u,vec4f(0.531*lift),0.27,0.41,side);
    let snare=front(2u,vec4f(1.17*abs(relative-0.5)),0.29,0.43,side);
    let hat=front(4u,vec4f(0.391*abs(hit.up)),0.31,0.29,side);
    let sound=vec3f(kick,snare,hat);
    var c=vec3f(0.);
    if hit.fan {
        c=vaultFan(hit,pixelSize,marbling,sound,side);
        // The last strip of rib merges into the painted spandrel.
        // Carry the stonework across the tangent instead of letting
        // individual samples switch from bright stone to dark glass.
        let band=3.71*pixelSize+0.013;
        if hit.up>1.-band {
            let plane=vaultCeiling(hit.point,pixelSize,marbling,sound);
            c=mix(c,plane,smoothstep(1.-band,1.,hit.up));
        }
        if hit.point.x>1.-band {
            let border=vaultWindow(hit,pixelSize,marbling,sound);
            c=mix(c,border,smoothstep(1.-band,1.,hit.point.x));
        }
    } else if hit.wall {
        c=vaultWindow(hit,pixelSize,marbling,sound);
    } else {
        c=vaultCeiling(hit.point,pixelSize,marbling,sound);
    }
    let glow=pin(relative-0.5,0.131)*pin(hit.up-0.61,0.73);
    c+=vec3f(0.17,0.47,1.21)*glow*(0.11+0.31*hat);
    c+=vec3f(1.31,0.93,0.471)*dust(13.71*p+vec2f(0.,0.41*t),t);
    return expose(q,c);
}
