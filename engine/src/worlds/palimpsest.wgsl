// Under violet light, a second hand appears beneath the writing on
// a reused sheet of vellum. Neither hand spells words. Their invented
// marks are a score of stems, joins, rings and breath marks.
fn palimpsestTilt()->f32 {
    return -0.157+0.093*sin(0.27*s.orbit.x+edition(197.));
}
fn palimpsestBeam()->f32 {
    return 0.97*sin(0.29*s.orbit.x+1.33*edition(197.))+0.27*s.pose.x;
}
fn palimpsestFold(x:f32,z:f32,note:f32)->Fold {
    let beam=palimpsestBeam();
    let y=1.17*x;
    let u=beam+0.43*y+0.43*note-0.61*z;
    return Fold(turn(vec2f(u,y),palimpsestTilt()),0.47-0.21*z,4.39*x+1.37*z);
}
fn palimpsestOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let y=2.13*(u-0.5);
    let x=palimpsestBeam()+0.43*y+0.31*k+0.19*note+scatter;
    return turn(vec2f(x,y),palimpsestTilt());
}

fn palimpsestHand(p:vec2f,aa:f32,seed:f32)->vec2f {
    let line=floor(p.y);
    let x=p.x+0.39*line;
    let pos=vec2f(floor(x),line);
    let id=seedAt(pos+seed);
    let stem=seedAt(pos-seed*0.37);
    let start=seedAt(pos+vec2f(-1.,0.)-seed*0.37);
    let nib=fract(vec3f(31.7,91.1,71.3)*id);
    let v=fract(vec2f(x,p.y))-0.5;
    let y=v.y+0.097;
    let baseline=0.21*(mix(start,stem,v.x+0.5)-0.5);
    let join=abs(y-baseline)-0.023;
    let u=v.x-(0.091+0.37*nib.x)*y;
    let arc=cos((5.31+6.17*nib.y)*y+7.31*nib.z);
    let quill=abs(u+0.071+0.19*arc)-0.071+0.093*y;
    let lengthwise=abs(y-0.31*id+0.11)-0.091-0.21*stem;
    let tall=max(quill,lengthwise);
    let v1=turn(v,1.39*nib.z-0.71);
    let bowl=length(vec2f(0.61*v1.x+0.057-0.13*stem,v1.y-0.13*nib.y));
    let looped=abs(bowl-0.057-0.13*nib.x)-0.041;
    let loopMark=select(1.,looped,stem>0.71);
    let tail=taperedStroke(v,vec2f(-0.17,-0.11),vec2f(0.37,0.53*nib.z-0.17),0.071,0.009);
    let tick=taperedStroke(v,vec2f(-0.29,0.13*nib.x),vec2f(0.19,0.31),0.049,0.013);
    let split=select(0.43,tick,id>0.53);
    let dot=length(v-vec2f(0.13-0.31*nib.z,-0.31))-0.053;
    let down=select(0.41,dot,stem<0.43);
    let bridge=select(join,tail,nib.y<0.61);
    let letter=min(min(tall,loopMark),min(bridge,min(split,down)));
    let edge=1.-smoothstep(0.41,0.5,max(abs(v.x),abs(v.y)));
    let mark=(1.-smoothstep(-aa,aa,letter))*edge;
    let word=seedAt(floor(vec2f(x/5.,line))+seed);
    let pen=select(0.,mark,word>0.17 && id>0.091);
    return vec2f(pen,word);
}

fn palimpsestDial(v:vec2f,aa:f32,t:f32)->vec2f {
    let r=length(v);
    let a=atan2(v.y,v.x);
    let curve=abs(sin(17.*a+1.31*log(0.031+r)))*r;
    let rays=pin(curve,aa+0.009)*pin(r-0.351,0.11);
    let ticks=pin(sin(71.*a),0.27)*pin(r-0.49,0.017);
    let border=pin(r-0.51,0.009)+pin(r-0.541,0.003+aa)+ticks;
    let star=abs(fract(a*6./PI)-0.5);
    let crown=pin(r-0.277+0.31*star,0.009+aa);
    var rings=0.;
    var planets=pin(r,0.039);
    for(var i=0;i<4;i++) {
        let n=f32(i);
        let w=0.247+0.061*n;
        let x=turn(v,0.471*n);
        let ellipse=vec2f(x.x,x.y*(1.31+0.11*n));
        let trace=length(ellipse);
        let phase=t*0.67/(1.+n)+n*2.71;
        let planet=ellipse-w*vec2f(cos(phase),sin(phase));
        let d=length(planet);
        rings+=pin(trace-w,aa+0.002);
        planets+=pin(d,0.027)+pin(d-0.039,aa+0.003);
    }
    return vec2f(crown+border+0.61*rays+0.79*rings,planets);
}

@fragment fn palimpsest(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,192u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let aa=fieldPixel();
    let p=turn(q.p,-palimpsestTilt());
    let drift=0.21*sin(0.17*t+2.31*edition(197.));
    let curve=p.y+0.11*sq(p.x);
    let page=vec2f(p.x,curve+drift);
    let pan=tanh(p.x);
    let slip=p.x-0.43*p.y-palimpsestBeam();
    let width=0.31+0.13*s.lead.z;
    let reveal=pin(slip,width);
    let pulse=front(0u,vec4f(0.61*abs(slip)),0.27,0.47,pan);
    let flash=front(4u,vec4f(0.51*abs(p.y)),0.23,0.23,pan);
    let ink=vec3f(0.017,0.003,0.009);
    let red=vec3f(0.71,0.019,0.011);
    let blue=vec3f(0.009,0.043,0.29);
    let iris=vec3f(0.29,0.047,0.79);
    let shine=vec3f(0.13,1.13,1.61);
    let ivory=vec3f(1.53,1.31,0.79);
    let gold=vec3f(1.43,0.63,0.039);
    let vellum=vec3f(0.69,0.31,0.103);
    let coarse=weaveCloud(3.71*page);
    let paper=weaveCloud(vec2f(43.,93.)*page+coarse);
    let stain=weaveCloud(11.73*page+0.71*coarse);
    let texture=0.13+0.31*coarse+0.37*paper+0.19*stain;
    let holes=pin(stain-0.71,0.039);
    let fibre=page+0.009*vec2f(coarse,stain);
    let newer=palimpsestHand(fibre*vec2f(11.7,6.17),aa*7.,11.71);
    let old=palimpsestHand(turn(fibre,1.419)*vec2f(13.37,8.37),aa*9.,3.71);
    let start=vec2f(-0.47+0.17*drift,0.11);
    let detail=page-start;
    let stamp=length(detail);
    let dial=palimpsestDial(detail,aa,t);
    let cutout=smoothstep(0.57,0.61,stamp);
    let rules=pin(fract(page.y*6.17)-0.31,0.029+aa*3.71);
    let margin=abs(page.x)-1.239;
    let edge=1.-smoothstep(-aa,aa,margin);
    let lamps=height(127.*satur(0.53+page.y*0.43),0);
    let side=mix(ink,red,smoothstep(0.91,0.97,newer.y));
    let strength=0.23+0.71*lamps+0.39*pulse;
    let under=blue+iris*texture*strength+shine*old.x*(0.37+lamps+flash)*(0.43+0.57*cutout);
    var c=vellum*sq(texture)*(1.37+0.51*strength);
    c*=1.-(0.37*holes+0.31*rules*cutout);
    c=mix(c,side,newer.x*cutout*edge*(0.71+0.29*paper));
    c=mix(c,ink+red*0.17,0.71*(1.-cutout));
    c=mix(c,under,reveal);
    let highlight=front(2u,vec4f(0.57*stamp),0.27,0.37,pan);
    let ornate=mix(gold,ivory,0.41*satur(dial.x));
    c+=ornate*dial.x*texture*(0.71+highlight+0.39*reveal);
    c+=gold*dial.y*(0.71+strength+highlight)+ivory*pin(stamp-0.557,0.007)*texture;
    let foil=pin(margin,0.007)+pin(margin-0.031,0.003+aa);
    let twist=margin-0.13-0.063*cos(13.31*page.y);
    let other=margin-0.13+0.063*cos(13.31*page.y);
    let leaf=pin(twist,0.013)+pin(other,0.013);
    c+=gold*(foil+0.39*leaf)*texture*(0.43+flash);
    c+=shine*dust(page*19.71-vec2f(0.,0.37*t),t)*reveal;
    return expose(q,c);
}
