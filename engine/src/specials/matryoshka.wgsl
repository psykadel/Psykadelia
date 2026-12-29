// MATRYOSHKA. Four hollow turnings, each with a higher singing part.
// The cat, owl and leveret take the stage one shell at a time.
const MT_INK=vec3f(0.007,0.003,0.013);
const MT_LAKE=vec3f(0.011,0.047,0.121);
const MT_CHERRY=vec3f(0.91,0.013,0.037);
const MT_RED=vec3f(1.391,0.043,0.119);
const MT_AMBER=vec3f(1.751,0.547,0.023);
const MT_GOLD=vec3f(2.011,1.174,0.19);
const MT_LINDEN=vec3f(1.391,0.67,0.281);
const MT_MILK=vec3f(1.831,1.471,0.991);
const MT_ROSE=vec3f(1.271,0.139,0.19);
const MT_TURQ=vec3f(0.017,0.67,0.713);
const MT_LEAF=vec3f(0.039,0.69,0.371);

struct MtSong {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) point:vec3f,
    @location(1) @interpolate(perspective,centroid) normal:vec3f,
    @location(2) @interpolate(perspective,centroid) eye:vec3f,
    @location(3) @interpolate(perspective,centroid) wood:f32,
    @location(4) @interpolate(flat) code:vec2u,
    @location(5) @interpolate(flat) sound:vec4f,
    @location(6) @interpolate(flat) face:vec4f,
    @location(7) @interpolate(linear,centroid) stage:f32,
}

struct MtCamera {
    look:vec2f, lens:vec2f, group:f32, tall:f32,
}

fn mtView()->MtCamera {
    let t=s.special.y;
    let a=s.view.x/s.view.y;
    let portrait=1.-smoothstep(0.683,1.039,a);
    let group=smoothstep(17.891,21.823,t);
    // Follow each smaller soloist, then see the singers side by side.
    let h=smoothstep(3.57,6.24,t)+smoothstep(9.07,11.74,t)+smoothstep(14.57,17.24,t);
    let scale=pow(0.73,h);
    let lens=mix(min(0.771,1.361*a)/scale,
                 mix(min(0.733,0.431*a),min(0.499,0.779*a),portrait),group);
    let solo=vec2f(0.331*smoothstep(14.41,16.17,t),0.031*scale);
    let look=mix(solo,vec2f(-0.157,0.037)*(1.-portrait),group);
    return MtCamera(look,lens*vec2f(1./a,1.),group,portrait);
}

fn mtFall(j:u32,pan:f32)->f32 {
    let gain=vec4f(1.)+s.side[j]*pan;
    return satur(dot(gain*s.marks[2u*j+1u],exp(-8.31*s.marks[2u*j])));
}

fn mtSwing(v:vec3f,angles:vec3f)->vec3f {
    let yaw=turn(v.xz,angles.y);
    let pitch=turn(vec2f(v.y,yaw.y),angles.x);
    return vec3f(turn(vec2f(yaw.x,pitch.x),angles.z),pitch.y);
}

@vertex fn mtTurn(@location(0) raw:vec4i,@location(1) normal:vec4f,
                  @location(2) code:vec4u,@builtin(instance_index) id:u32)->MtSong {
    let t=s.special.y;
    // A shut doll completely encloses every smaller one.
    // Only bring the next shell on stage as the lid starts moving.
    if id>0u && t<1.89+5.5*(f32(id)-1.) {
        var hidden:MtSong;
        hidden.pos=vec4f(0.,0.,2.,1.);
        return hidden;
    }
    let c=mtView();
    let p=vec3f(raw.xyz)*(2./32767.);
    let hood=code.y==1u;
    let n=f32(id);
    let scale=pow(0.73,n);
    let reg=0.25*n+0.122;
    let k=reg*127.;
    let held=sampleHistory(reg,0.)+0.711*sampleHistory(reg-0.051,0.)+
             0.689*sampleHistory(reg+0.057,0.);
    let detail=sampleDetail(k,0);
    let direction=select(-1.,1.,(id&1u)==1u);
    let kick=mtFall(0u,0.331*direction);
    let drum=mtFall(1u,0.317*direction);
    let bell=mtFall(2u,0.41*direction);
    let voice=satur(0.491*held+0.431*detail.z);
    let answer=mix(kick,bell,n/3.);
    let wheel=TAU*fract(s.wheel.y/4.)-n*0.71+0.539*s.special.z;
    let sway=sin(wheel+0.37*direction);
    let look=2.*(detail.x-0.5)*voice;
    let start=t-2.-n*5.5;
    let lid=select(1.,0.,id==3u);
    let lift=smoothstep(0.,1.31,start);
    let place=smoothstep(1.33,2.66,start);
    let shut=smoothstep(2.69,3.89,start);
    let open=(lift-shut)*lid;
    let solo=smoothstep(-3.89,-2.71,start)*(1.-smoothstep(-0.53,-0.11,start)*lid);
    let dance=solo+shut*lid;
    let size=0.913+0.109*answer+0.061*drum;
    let split=select(-1.,1.,hood)*open*size;
    let nod=select(0.,1.,hood)*dance*0.079*answer;
    // Keep the common axis until the lip clears the next crown.
    // A horizontal move precedes closing so there is a free path back.
    let spin=direction*TAU*(0.31*lift+0.36*place+0.33*shut)*lid;
    let tilt=0.083*sway+0.039*direction*drum;
    let angles=vec3f(dance*(-0.049+0.057*answer+0.031*cos(wheel)),
        spin+0.171*sin(0.83*t+1.73*n)+0.133*look+0.163*direction*bell,
        tilt*dance);
    let parked=array<f32,4>(-1.515,1.313,-0.421,0.331)[id];
    let horizontal=select(place,smoothstep(14.37,15.67,t),id==3u);
    let four=vec2f(parked*horizontal,(scale-1.039)*select(shut,smoothstep(18.71,21.47,t),id==3u));
    let pair=array<vec2f,4>(vec2f(-0.513,0.571),vec2f(0.691,0.361),
                               vec2f(-0.323,-1.093),vec2f(0.497,-0.929))[id];
    let row=mix(four,pair,c.tall*smoothstep(18.43,21.51,t));
    let hop=(0.081*kick+0.039*drum)*dance;
    let center=row+scale*vec2f(0.,split+hop+nod)-c.look;
    let v=mtSwing(p,angles)*scale+vec3f(center,0.);
    let depth=1.-v.z/9.73;
    let clip=vec4f(v.xy*c.lens,depth-0.231,depth);
    let eye=vec3f(0.,0.,9.73)-v;
    let axis=mtSwing(normal.xyz,angles);
    let wood=dot(normal.xyz,p);
    return MtSong(clip,p,axis,eye,wood,vec2u(id,code.y),
                   vec4f(voice,kick,drum,bell),vec4f(look,sway,detail.y,open),0.5+0.5*clip.x/clip.w);
}

fn mtEdge(d:f32,e:f32)->f32 {
    return 1.-smoothstep(-e,e,d);
}

fn mtCluster(p:vec2f,e:f32,n:f32,v:f32,hue:vec3f,base:vec3f)->vec3f {
    let r=length(p);
    let a=atan2(p.y,p.x+0.00001)*n;
    let lobes=0.699+0.183*cos(a)+0.091*v;
    let bud=mtEdge(r-lobes,e);
    let curl=pin(r-0.891*lobes,0.041);
    let shadow=mtEdge(r-lobes+0.137,e);
    let streak=pin(sin(a*0.5),0.131);
    let tips=mix(hue,hue*0.36,0.413*shadow)+MT_LINDEN*(0.329*curl+0.27*streak);
    let dotRing=mtEdge(abs(r-0.311)-0.029,e);
    let pollen=mtEdge(r-0.173-0.061*v,e);
    let inner=mix(tips,MT_GOLD*(1.+0.37*v),dotRing+pollen);
    return mix(base,inner,bud);
}

fn mtPortrait(q:vec2f,id:u32,song:vec4f,face:vec4f,e:f32,scarf:vec3f)->vec3f {
    let h=abs(q.x);
    let mirror=vec2f(h,q.y);
    let direction=sign(q.x);
    let cat=id==1u;
    let owl=id==2u;
    let rabbit=id==3u;
    let voice=song.x;
    let key=song.w;
    var paint=scarf;
    let cheek=oval(q,select(vec2f(0.341,0.319),vec2f(0.307,0.237),rabbit));
    let edge=mtEdge(cheek-0.019,e);
    paint=mix(paint,MT_GOLD,edge);
    paint=mix(paint,MT_INK,mtEdge(cheek-0.006,e));
    var skin=MT_LINDEN+vec3f(0.331,0.369,0.223);
    if cat {
        let tuft=max(abs(h-0.279)+0.423*(q.y-0.371),0.109-q.y);
        paint=mix(paint,MT_AMBER,mtEdge(tuft,e));
        paint=mix(paint,MT_ROSE,mtEdge(tuft+0.017,e));
        skin=mix(MT_AMBER,MT_MILK,mtEdge(q.y+0.093-1.193*h+0.057*sin(13.*h),e));
        let tabby=sin(61.*q.x);
        skin=mix(skin,MT_INK,0.731*mtEdge(abs(tabby)+2.97*(0.13-q.y),e*17.));
    } else if owl {
        let mask=oval(mirror-vec2f(0.119,0.031),vec2f(0.179,0.197));
        skin=mix(MT_LAKE,MT_GOLD,mtEdge(mask,e));
        skin=mix(skin,MT_MILK,mtEdge(mask+0.019,e));
        let feather=sq(sin(q.x*51.));
        skin+=MT_GOLD*0.411*feather*mtEdge(abs(q.y+0.21+0.037*cos(19.*q.x))-0.021,e);
    } else if rabbit {
        let ear=turn(mirror-vec2f(0.181,0.284),0.39+0.071*song.w);
        paint=mix(paint,MT_MILK,mtEdge(oval(ear,vec2f(0.096,0.174)),e));
        paint=mix(paint,MT_ROSE,mtEdge(oval(ear,vec2f(0.057,0.139)),e));
        skin=MT_MILK;
    } else {
        let hair=0.237-1.17*h*h-0.053*sin(10.37*q.x+0.38);
        let strands=sq(sin(143.*(q.x+0.37*q.y*q.y)));
        skin=mix(skin,MT_INK+MT_AMBER*(0.103+0.173*strands),mtEdge(hair-q.y,e));
    }
    let blush=length((mirror-vec2f(0.208,-0.083))*vec2f(1.,1.27));
    skin=mix(skin,MT_ROSE,0.817*mtEdge(blush-0.073-0.011*voice,e+0.021));
    skin+=0.63*MT_MILK*mtEdge(length(mirror-vec2f(0.228,-0.067))-0.013,e);
    let centre=select(0.117,0.137,owl);
    let glance=face.x*direction*0.019;
    let beat=abs(sin(0.879*s.special.y+f32(id)*0.91+0.49));
    let blink=smoothstep(0.021,0.123,beat);
    let o=mirror-vec2f(centre,0.033);
    let eye=o;
    let socket=select(vec2f(0.061,0.057),vec2f(0.119,0.127),owl);
    let outline=oval(eye,socket);
    let brow=abs(o.y-0.113-0.017*key+4.1*o.x*o.x);
    let lash=abs(o.y-0.319*o.x-0.023*blink);
    if !owl {
        skin=mix(skin,MT_INK,mtEdge(max(abs(o.x)-0.069,brow-0.009),e));
        skin=mix(skin,MT_INK,mtEdge(max(abs(o.x-0.057)-0.033,lash-0.006),e));
    }
    let closed=skin;
    skin=mix(skin,MT_INK,mtEdge(outline-0.011,e));
    skin=mix(skin,MT_MILK,mtEdge(outline,e));
    let iris=eye-vec2f(glance,-0.007);
    let radius=select(0.043,0.081,owl);
    skin=mix(skin,select(MT_TURQ*0.43,MT_AMBER,owl),mtEdge(length(iris)-radius,e));
    let pupil=oval(iris,vec2f(radius*select(0.721,0.249,cat),radius*0.831));
    skin=mix(skin,MT_INK,mtEdge(pupil,e));
    let glint=length(iris-vec2f(-0.014*direction,0.023));
    skin+=MT_MILK*(1.+0.73*key)*mtEdge(glint-0.013-0.006*key,e);
    // The lid slides over an intact iris, leaving a crescent
    // of black liner when it closes.
    let lid=o.y-0.007+2.37*o.x*o.x-blink*(socket.y+0.031);
    let line=mtEdge(max(abs(o.x)-socket.x,abs(lid)-0.009),e);
    skin=mix(skin,closed,mtEdge(-lid,e));
    skin=mix(skin,closed,mtEdge(o.y+blink*(socket.y+0.031),e));
    skin=mix(skin,MT_INK,line*(1.-smoothstep(0.63,1.,blink)));
    let nose=vec2f(h,q.y+0.061);
    if owl {
        let bill=max(nose.y+0.011,1.717*h-nose.y-0.123-0.047*voice);
        skin=mix(skin,MT_GOLD,mtEdge(bill,e));
        skin=mix(skin,MT_INK,mtEdge(abs(nose.y+0.061)-0.016*voice,e)*mtEdge(bill,e));
    } else {
        if rabbit || cat {
            let whisk=abs(sin((nose.y+h*0.16+0.031)*89.));
            skin=mix(skin,MT_INK,0.79*mtEdge(whisk-0.241,e*39.)*
                      mtEdge(oval(nose-vec2f(0.189,-0.043),vec2f(0.121,0.041)),e));
            skin=mix(skin,select(MT_INK,MT_ROSE*0.519,rabbit),mtEdge(max(nose.y,1.241*h-nose.y-0.047),e));
        } else {
            skin=mix(skin,MT_CHERRY*0.419,mtEdge(length(nose)-0.019,e));
        }
        let mouth=vec2f(q.x,q.y+select(0.159,0.127,rabbit)+0.027*voice-3.431*h*h);
        let lip=oval(mouth,vec2f(0.061+0.017*song.z,0.012+0.046*voice));
        skin=mix(skin,MT_ROSE,mtEdge(lip-0.013,e));
        skin=mix(skin,MT_INK,mtEdge(lip,e));
        skin+=MT_RED*mtEdge(lip,e)*smoothstep(0.009,0.046,-mouth.y);
    }
    return mix(paint,skin,mtEdge(cheek,e));
}

@fragment fn mtVarnish(p:MtSong)->@location(0) vec4f {
    let id=p.code.x;
    let n=f32(id);
    let top=p.code.y==1u;
    let q=p.point;
    let a=atan2(q.x,q.z+0.00001);
    let x=0.421*a;
    let y=q.y;
    let w=abs(x);
    let e=clamp(length(fwidth(q))*0.47,0.0021,0.039);
    let t=s.special.y;
    // The row of footlights throws the same register onto
    // each piece it crosses, even during a close-up.
    let key=satur(p.stage);
    let note=sampleHistory(key,0.);
    let old=sampleHistory(key,2.+103.*abs(y));
    let hit=sampleDetail(127.*key,0);
    let energy=0.79*note+0.61*old+0.57*hit.z;
    let stereo=hit.y*note+0.239*s.stereo.y;
    let silk=array<vec3f,4>(MT_CHERRY,MT_TURQ*0.63,vec3f(0.253,0.027,0.771),MT_ROSE)[id];
    let enamel=array<vec3f,4>(MT_LAKE,MT_CHERRY*0.619,MT_TURQ*0.391,MT_LEAF*0.351)[id];
    let flower=array<vec3f,4>(MT_RED,MT_TURQ,MT_AMBER,MT_ROSE)[id];
    var paint=select(enamel,silk,top);
    if top {
        let spot=vec2f(x,y-select(0.611,0.559,id==3u));
        let fringe=sin(a*19.+4.01*y);
        paint+=MT_GOLD*pin(fringe,0.19)*0.291;
        let berry=vec2f(fract(a*7./TAU+0.5)-0.5,2.641*(y-0.437));
        paint=mtCluster(berry*2.87,e*3.,6.,note,MT_GOLD,paint);
        if w<0.443 && y>0.179 {
            paint=mtPortrait(spot,id,p.sound,p.face,e,paint);
        }
        let collar=abs(y-0.099-0.243*w);
        paint=mix(paint,MT_GOLD,mtEdge(collar-0.014,e)*mtEdge(w-0.451,e));
        paint=mtCluster((vec2f(x,y)-vec2f(0.,0.139))*8.1,e*8.1,7.,energy,MT_TURQ,paint);
    } else {
        let centre=vec2f(x,y+0.463);
        let field=oval(centre,vec2f(0.421,0.407));
        paint=mix(paint,MT_GOLD,mtEdge(field-0.011,e));
        paint=mix(paint,MT_LINDEN*0.221,mtEdge(field,e));
        paint=mix(paint,MT_MILK*0.69,mtEdge(field+0.023,e));
        let vine=vec2f(w,y+0.391);
        let stem=vine.x-0.149-0.089*sin(9.73*vine.y+energy);
        paint=mix(paint,MT_LEAF*0.331,mtEdge(abs(stem)-0.011,e)*mtEdge(field+0.033,e));
        let leaf=turn(vine-vec2f(0.171,-0.231),0.61);
        paint=mix(paint,MT_LEAF,mtEdge(oval(leaf,vec2f(0.061,0.121)),e));
        let small=turn(vine-vec2f(0.211,0.089),-0.371-0.71*p.face.y);
        paint=mtCluster(small*7.9,e*7.9,5.,energy,MT_TURQ*0.671,paint);
        let rosette=turn(centre,0.417*p.face.y+0.71*energy+n);
        paint=mtCluster(rosette*4.17,e*4.17,n+6.,energy,flower,paint);
        let side=vec2f(fract(a*9./TAU-0.5)-0.5,(y+0.519)*2.21);
        if w>0.553 {paint=mtCluster(side*2.39,e*3.1,8.,energy,MT_LINDEN,paint);}
    }
    // Twin lines of gold leaf over the socket and the turned foot.
    let band=min(abs(abs(y)-0.023),abs(y+0.917));
    let leaf=MT_GOLD*(0.63+0.571*energy);
    paint=mix(paint,leaf,mtEdge(band-0.013,e));
    let dotRing=length(vec2f(0.027*sin(a*24.),abs(y)-0.059));
    paint=mix(paint,leaf,mtEdge(dotRing-0.011,e));
    let grain=0.79+0.16*sin(137.*y+2.81*sin(a*7.+5.31*y));
    let interior=MT_LINDEN*grain*(0.29+0.47*abs(y));
    paint=mix(interior,paint,smoothstep(-0.031,0.171,p.wood));
    let normal=normalize(p.normal);
    let view=normalize(p.eye);
    let l=normalize(vec3f(-0.611,0.937,0.839));
    let shade=0.173+0.793*satur(dot(normal,l));
    let reflected=reflect(-view,normal);
    let rim=1.-satur(dot(normal,view));
    let keyLight=vec2f(reflected.x+0.739-0.097*stereo,reflected.y-0.371);
    let window=pin(keyLight.x,0.103)*pin(keyLight.y,0.133)*satur(reflected.z*9.);
    let strip=pin(reflected.x-0.79,0.081)*pin(reflected.y-0.16,0.481);
    let glow=0.113+0.191*energy+0.041*p.sound.y;
    let light=0.641*window*MT_MILK+strip*MT_TURQ*(0.17+0.23*p.face.z+0.57*stereo);
    let lacquer=sq(sq(rim))*mix(MT_GOLD,MT_TURQ,satur(q.x*2.+0.5))*glow;
    return vec4f(paint*(shade+glow)+light+lacquer,1.);
}

@fragment fn mtStage(p:Pixel)->@location(0) vec4f {
    let q=p.uv-0.5;
    let x=q.x*s.view.x/s.view.y;
    let y=q.y;
    let t=s.special.y;
    let tone=sampleHistory(p.uv.x,0.);
    let lag=sampleHistory(p.uv.x,3.+abs(y-0.43)*159.);
    let stroke=sampleDetail(p.uv.x*127.,0);
    let note=0.539*tone+0.871*lag+0.33*stroke.z;
    let wing=abs(x)-0.217*sq(y-0.57);
    let stereo=0.31*s.stereo.y+0.87*stroke.y*tone;
    let gather=wing*53.43+0.571*note+1.31*sin(9.91*wing+0.43*t+stereo);
    let fold=0.5+0.5*sin(gather);
    let edge=smoothstep(0.11,0.441,wing);
    let velvet=mix(MT_LAKE,MT_CHERRY*0.831,edge)*(0.077+0.39*sq(fold));
    let beam=pin(x,0.51)*pin(y+0.173,0.51);
    let slit=pin(sin(0.5*gather),0.131);
    let fan=0.091*beam+0.071*slit;
    let flare=pin(y-0.427,0.031+0.061*tone);
    let satin=mix(MT_AMBER,MT_ROSE,satur(0.19+stereo));
    let curtain=velvet*(0.37+0.71*note)+satin*fan*(0.161+0.61*note)+MT_TURQ*stereo*slit*0.137;
    let star=vec2f(fract(gather/TAU)-0.5,fract(y*7.3-abs(x)+t*0.053)-0.5);
    let lozenge=mtEdge(abs(star.x)+abs(star.y)-0.041-0.041*note,0.029);
    let light=lozenge*(0.019+0.177*lag)+flare*(0.071+0.061*note);
    return vec4f(curtain*pin(y,0.43)+MT_GOLD*light,1.);
}
