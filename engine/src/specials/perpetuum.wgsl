// Perpetuum. Twenty-four ascending keys of a mechanical scale.
// The two long runs advance eight paces each. The returns take four.
// Looking down the resultant (4, 4, 24h) identifies the top with the
// bottom. The lengths of the local runs never have to change.
const PP_INK=vec3f(0.0071,0.0033,0.018);
const PP_PAPER=vec3f(1.63,1.07,0.51);
const PP_CORAL=vec3f(1.433,0.053,0.181);
const PP_TEAL=vec3f(0.017,0.931,0.821);
const PP_LEMON=vec3f(1.173,0.37,0.013);
const PP_PLUM=vec3f(0.317,0.091,0.967);
const PP_ROOT=0.70710678;

fn ppSignal(i:u32)->vec3f {
    return select(select(PP_TEAL,PP_LEMON,i%4u==1u),select(PP_CORAL,PP_PLUM,i%4u==3u),i%4u>=2u);
}

fn ppOpen(tier:u32)->f32 {
    let t=s.special.y;
    return select(0.,smoothstep(5.79,9.83,t)*(1.-smoothstep(11.67,15.31,t)),tier==0u);
}

struct PerpetuumEye {
    lateral:vec3f,
    up:vec3f,
    depth:vec3f,
    lens:vec2f,
    step:f32,
    yaw:f32,
    tier:u32,
    opening:f32,
}

fn ppEye(tier:u32)->PerpetuumEye {
    let t=s.special.y;
    let opening=ppOpen(tier);
    let angle=PI*0.25-opening*(0.349+0.081*s.pose.x);
    let passage=select(0.,smoothstep(11.37,17.91,t),tier==0u);
    let a=0.701+0.047*cos(t*0.71+0.39*s.special.z)+0.023*s.pose.y+0.239*passage;
    let pitch=a-opening*0.153;
    let d=vec2f(cos(angle),sin(angle));
    let right=vec3f(-d.y,d.x,0.);
    let up=vec3f(-sin(pitch)*d,cos(pitch));
    let z=vec3f(cos(pitch)*d,sin(pitch));
    let step=tan(a)*(4./(24.*PP_ROOT));
    let aspect=s.view.x/s.view.y;
    let bank=PI*0.5*(1.-smoothstep(0.561,1.13,aspect));
    let swap=sq(sin(bank));
    let scale=min(aspect/mix(5.617,4.47,swap),1./mix(4.47,5.617,swap));
    let focus=scale*(0.939+0.051*sin(t*0.437)-0.057*opening);
    let lens=focus*vec2f(s.view.y/s.view.x,1.);
    let roll=bank+0.029*sin(0.67*t)+s.stereo.x*0.031;
    return PerpetuumEye(right,up,z,lens,step,roll,tier,opening);
}

fn ppAnchor(i:u32,h:f32)->vec3f {
    let n=f32(i);
    let x=min(n,8.)-clamp(n-16.,0.,4.);
    let y=clamp(n-8.,0.,8.)-max(n-20.,0.);
    return vec3f(x-5.,y-3.,(n-12.)*h);
}

fn ppNote(i:u32)->vec4f {
    let key=0.047+0.91*f32(i)/23.;
    let live=sampleHistory(key,0.);
    let detail=sampleDetail(key*127.,0);
    let ring=sampleHistory(key,34.)+0.231*detail.y;
    return vec4f(live,ring,detail.z,detail.x);
}

fn ppDrop(note:vec4f)->f32 {
    return -0.117*note.x-0.063*note.z+0.051*note.y;
}

fn ppProject(e:PerpetuumEye,root:vec3f,p:vec3f)->vec4f {
    let q=root+p;
    var u=vec2f(dot(q,e.lateral),dot(q,e.up)+0.649);
    let t=s.special.y;
    let dive=smoothstep(10.91,22.39,t);
    let center=vec2f(0.671,-0.593+0.971*ppOpen(0u));
    let depth0=exp2(2.83*dive);
    let atten=smoothstep(7.57,10.63,t);
    // The eye passes through the empty space inside the first keyboard.
    // A smaller one, initially seen through the gap, grows into its place.
    if e.tier==0u {
        u=(u-center)*depth0+center;
    } else if e.tier==1u {
        let scale=atten*mix(0.243,1.,smoothstep(12.19,19.67,t));
        u=vec2f(-u.x,u.y)*scale+center*(1.-scale);
    } else {
        let scale=smoothstep(16.71,22.39,t)*0.233;
        u=u*scale+vec2f(-0.71,-0.591)*(1.-scale);
    }
    // The front run covers the back run when the loop is shut.
    let lane=-2.*dot(root,e.up);
    let depth=mix(lane,dot(root,e.depth),e.opening)+dot(p,e.depth);
    return vec4f(turn(u,e.yaw)*e.lens,0.179+0.313*f32(e.tier)-0.015*depth,1.);
}

fn ppQuad(v:u32)->vec2f {
    let i=array<u32,6>(0u,1u,2u,2u,1u,3u)[v%6u];
    return vec2f(f32(i%2u),f32(i/2u));
}

// Beat phase turns twice per beat. Each marble reaches its step
// at a different subdivision. Wrap by a full orbit before delaying it.
fn ppTime(i:u32,ago:f32)->f32 {
    return (2.*s.wheel.x+f32(i)*6.25+24.-ago)%24.;
}

fn ppShadow(i:u32,opening:f32)->vec4f {
    var result=vec4f(3.,3.,1.,0.);
    for (var ball=0u;ball<4u;ball++) {
        let step=ppTime(ball,0.);
        let key=u32(step);
        let next=(key+1u)%24u;
        if i!=key && i!=next {continue;}
        let u=fract(step);
        let start=ppAnchor(key,0.).xy;
        let end=ppAnchor(key+1u,0.).xy;
        let lift=u*(1.-u)*4.;
        let gap=select(1.,1.-lift*opening,key==23u);
        let q=(end-start)*select(u,u-1.,i==next);
        result=vec4f(q+vec2f(0.089,0.051)*lift,lift,gap*(1.-0.49*lift)*(1.-smoothstep(0.39,0.87,length(q))));
    }
    return result;
}

struct PerpetuumKey {
    @builtin(position) pos:vec4f,
    @location(0) uv:vec2f,
    @location(1) @interpolate(flat) note:vec4f,
    @location(2) @interpolate(flat) panel:vec4u,
    @location(3) @interpolate(flat) size:vec2f,
    @location(4) @interpolate(flat) shade:vec4f,
}

@vertex fn perpetuumStep(@builtin(vertex_index) v:u32,@builtin(instance_index) index:u32)->PerpetuumKey {
    let i=index%24u;
    let tier=index/24u;
    let eye=ppEye(tier);
    let root=ppAnchor(i,eye.step);
    let note=ppNote(i);
    let part=v/18u;
    let face=(v/6u)%3u;
    let uv=ppQuad(v);
    let shade=ppShadow(i,eye.opening);
    let top=ppDrop(note);
    var width=0.896;
    let thin=select(0.,smoothstep(10.71,16.7,s.special.y),tier==0u);
    var height=(1.51+0.437*note.y+0.31*note.x)*(1.-0.59*thin);
    var lift=-0.249;
    if part==1u {width=0.951;height=0.207;lift=-0.093;}
    if part==2u {width=0.983;height=0.137;lift=0.;}
    let xy=(uv-0.5)*width;
    var p=vec3f(xy,top+lift);
    var size=vec2f(width);
    if face!=0u {
        p.z-=(1.-uv.y)*height;
        p.x=select(xy.x,0.5*width,face==1u);
        p.y=select(0.5*width,xy.x,face==1u);
        size.y=height;
    }
    let tag=vec4u(index,part,face,i/6u+2u*tier);
    return PerpetuumKey(ppProject(eye,root,p),uv,note,tag,size,shade);
}

@fragment fn perpetuumPress(p:PerpetuumKey)->@location(0) vec4f {
    let uv=p.uv;
    let side=p.panel.z;
    let part=p.panel.y;
    let id=p.panel.x%24u;
    let note=p.note;
    let teal=ppSignal(p.panel.w);
    let edge=min(uv,1.-uv)*p.size;
    let corner=min(edge.x,edge.y);
    let aa=max(0.001,0.51*fwidth(corner));
    let gold=PP_PAPER*vec3f(1.,0.717,0.43);
    let sidePan=mix(1.-note.w,note.w,f32(side==2u));
    let tap=sq(p.shade.w);
    let live=note.x*(0.521+0.971*sidePan);
    let rim=pin(corner-0.031,0.017);
    let lacquer=vec3f(0.017,0.009,0.057)+teal*0.091;
    var rgb=PP_INK;
    let foot=max(fwidth(uv),vec2f(0.0001));
    let width=max(0.001,0.57*fwidth(length(uv-0.5)));
    if part==2u {
        let q=uv-0.5;
        let shape=length(q);
        let d=length(q-p.shade.xy);
        let dot0=1.-smoothstep(0.21-width,0.21+width,shape);
        let trim=stroke(shape-0.379,0.013,width);
        let reed=stroke(corner-0.071,0.011,aa);
        let halo=pin(shape-0.21-note.x*0.21,0.031);
        let eye=ppSignal((id+1u)%4u);
        let bronze=gold*(0.287+0.231*uv.x+0.313*uv.y);
        let plate=mix(lacquer,bronze,1.-smoothstep(0.113,0.137,corner));
        let metal=pin(shape-0.157,0.059)+pin(d-0.337,0.071)*tap;
        let point=pin(q.x+0.113,0.093)*pin(q.y+0.097,0.083);
        let jewel=teal*(0.319+1.51*note.x+1.31*metal)+point*PP_PAPER;
        rgb=mix(plate,PP_INK,reed)+gold*(0.53*rim+0.67*trim);
        rgb=mix(rgb,jewel,dot0);
        rgb+=mix(gold,eye,note.z)*(0.197+0.71*note.z+0.431*note.x)*halo;
        let shadow=1.-smoothstep(0.17-0.091*p.shade.z,0.27+0.27*p.shade.z,d);
        rgb*=1.-p.shade.w*(0.93*shadow+0.047);
        rgb+=PP_PAPER*trim*2.71*tap;
        if side!=0u {rgb=gold*(0.071+note.x*0.81+1.71*tap);}
    }
    if part==0u {
        let left=select(0.941,0.513,side==1u);
        let fill=mix(teal,gold,0.37*note.y);
        let age=15.+(1.-uv.y)*57.;
        let key=0.047+0.91*f32(id)/23.;
        let echo=sampleHistory(key,age);
        let line=stroke(corner-0.063,0.013,aa);
        let waist=abs(uv.x-0.5);
        let bell=waist+0.451*abs(uv.y-0.5);
        let tip=dot(foot,vec2f(0.61,0.271));
        let arrow=stroke(bell-0.267,0.013,tip)+0.731*stroke(bell-0.187,0.013,tip);
        let fin=pin(waist-0.261,0.057);
        let folded=stroke(abs(waist-0.191)-0.177,0.011,foot.x);
        let flutes=pin(waist,0.077+0.079*live);
        let flame=pin(bell-0.127*echo,0.103+0.047*live);
        let dry=0.087+0.197*fin+0.079*flutes+0.141*arrow;
        let stripe=0.057*folded+0.191*arrow+0.19*rim+0.297*line;
        let wet=0.71*echo*(flutes+0.61*arrow)+live*(0.117+flame+0.97*fin)+note.z*0.39;
        let shroud=0.37+0.63*smoothstep(0.11,0.67,uv.y);
        rgb=PP_INK+(fill*(dry+wet)*shroud+gold*stripe)*left;
        rgb+=teal*0.81*pin(uv.y-0.97,0.047)*(0.27+tap+live);
    }
    if part==1u {
        rgb=PP_INK+teal*(0.179+tap+0.691*live)*pin(uv.y-0.311,0.091);
    }
    rgb=mix(PP_INK,rgb,smoothstep(0.013-aa,0.013+aa,corner));
    let close=select(0.,smoothstep(12.31,17.89,s.special.y),p.panel.x<24u);
    return vec4f(mix(rgb,PP_INK,close*0.927),1.);
}

struct PerpetuumBall {
    @builtin(position) pos:vec4f,
    @location(0) normal:vec3f,
    @location(1) @interpolate(flat) color:vec3f,
    @location(2) @interpolate(flat) spin:f32,
}

fn ppLeap(eye:PerpetuumEye,step:f32,offset:vec3f)->vec4f {
    let key=u32(step);
    let next=(key+1u)%24u;
    let u=fract(step);
    let first=ppAnchor(key,eye.step);
    let last=ppAnchor(next,eye.step);
    let a=ppNote(key);
    let b=ppNote(next);
    let drop=mix(ppDrop(a),ppDrop(b),u);
    // Sample a note near departure throughout the whole arc. When
    // tempo is understood, one arc takes half a beat.
    let interval=15./clamp(s.orbit.w,0.391,2.);
    let age=u*mix(17.,interval,smoothstep(0.13,0.69,s.rhythm2.w))+1.;
    let launch=sampleHistory(0.047+0.91*f32(key)/23.,age);
    let hop=0.69+0.47*launch+select(0.,0.69*eye.opening,key==23u);
    let exit=select(0.,smoothstep(13.39,17.71,s.special.y),eye.tier==0u);
    let lift=0.367+drop+4.*u*(1.-u)*hop*(1.-exit);
    return ppProject(eye,mix(first,last,u),offset+vec3f(0.,0.,lift));
}

@vertex fn perpetuumOrb(@builtin(vertex_index) v:u32,@builtin(instance_index) index:u32)->PerpetuumBall {
    let i=index%4u;
    let eye=ppEye(index/4u);
    let step=ppTime(i,0.);
    // Orthographic projection makes the silhouette circular. Rasterise
    // the outline with MSAA and restore the front hemisphere per fragment.
    let wedge=v/3u;
    let corner=v%3u;
    let u=f32((wedge+u32(corner==2u))%48u)*(TAU/48.);
    let n=select(vec2f(0.),vec2f(cos(u),sin(u)),corner!=0u);
    let radius=0.371*select(1.,1.-smoothstep(12.57,16.71,s.special.y),eye.tier==0u);
    let world=(eye.lateral*n.x+eye.up*n.y)*radius;
    let spin=step*(TAU/3.)+0.71*f32(i);
    let mirror=select(1.,-1.,eye.tier==1u);
    let normal=vec3f(n.x*mirror,n.y,0.015*radius);
    return PerpetuumBall(ppLeap(eye,step,world),normal,ppSignal(i+2u),spin*mirror);
}

struct PerpetuumGlaze {
    @location(0) color:vec4f,
    @builtin(frag_depth) depth:f32,
}

@fragment fn perpetuumFoil(p:PerpetuumBall)->PerpetuumGlaze {
    let q=p.normal.xy;
    let n=vec3f(q,sqrt(max(0.,1.-dot(q,q))));
    let d=dot(n,normalize(vec3f(-0.49,0.71,0.471)));
    let axis=vec3f(cos(p.spin),0.61,sin(p.spin));
    let way=dot(n,axis);
    let aa=max(0.003,fwidth(way)*0.53);
    let stripe=stroke(abs(way)-0.45,0.023,aa)+stroke(abs(way)-0.621,0.019,aa);
    let hot=smoothstep(0.967,0.987,d);
    let edge=1.-smoothstep(0.29,0.41,n.z);
    let fill=mix(p.color,PP_PAPER,stripe)*(0.071+1.31*sq(smoothstep(-0.39,0.79,d)));
    let gloss=pin(dot(n,normalize(vec3f(0.51,-0.79,0.19)))-1.,0.213);
    let rgb=PP_INK+fill+PP_PAPER*(0.89*hot+0.37*pin(d-0.911,0.063))
        +gloss*mix(PP_TEAL,p.color,0.27);
    let window=pin(n.y+0.091*cos(n.x*4.),0.063);
    let bevel=pin(n.z-0.371,0.093);
    let halo=p.color*(1.73*bevel+0.619*window);
    let color=vec4f(mix(rgb+halo,0.37*p.color,edge),1.);
    return PerpetuumGlaze(color,p.pos.z-p.normal.z*n.z);
}

@vertex fn perpetuumTrace(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->PerpetuumBall {
    let eye=ppEye(i/68u);
    let ball=i%4u;
    let phase=f32((i%68u)/4u)/17.;
    let step=ppTime(ball,0.119+phase*1.07);
    let live=sampleHistory(0.091+0.813*phase,phase*18.);
    let radius=(1.-phase)*(0.081+0.093*live)*select(1.,1.-smoothstep(12.57,16.71,s.special.y),eye.tier==0u);
    let q=ppQuad(v)*2.-1.;
    let p=ppLeap(eye,step,(eye.lateral*q.x+eye.up*q.y)*radius);
    let ink=mix(ppSignal(ball+2u),PP_PAPER,live*0.61);
    return PerpetuumBall(p,vec3f(q,0.),ink,phase);
}

@fragment fn perpetuumPearl(p:PerpetuumBall)->@location(0) vec4f {
    let r=length(p.normal.xy);
    if r>1. { discard; }
    let light=0.37+0.97*pin(r,0.591);
    return vec4f(mix(p.color*light,PP_INK,smoothstep(0.73,1.,r)),1.);
}

@fragment fn perpetuumPrint(pixel:Pixel)->@location(0) vec4f {
    let p=(pixel.uv*2.-1.)*vec2f(s.view.x/s.view.y,1.);
    let t=s.special.y;
    let dusk=vec3f(0.011,0.007,0.043);
    let cobalt=vec3f(0.019,0.093,0.279);
    let wine=vec3f(0.319,0.019,0.136);
    let pigment=mix(cobalt,wine,0.47+0.47*sin(t*0.39+2.17*p.x+1.971*p.y));
    let haze=weaveCloud(p*1.87+vec2f(17.+0.031*t,0.037*t));
    // A reversible field of three rhombi. The floor reads as a row
    // of cubes or a row of hollows as its older notes cross the walls.
    let dive=smoothstep(12.1,18.71,t);
    let length0=length(p);
    let v=turn(p,0.091*cos(0.29*t));
    let q=v*(5.91-1.79*dive)+vec2f(0.11*t,0.37*t);
    let period=vec2f(1.73205,3.);
    let a=(fract(q/period+0.5)-0.5)*period;
    let b=(fract(q/period)-0.5)*period;
    let h=select(a,b,dot(a,a)>dot(b,b));
    let cell=q-h;
    let id=floor(0.5+cell*vec2f(1.154701,0.666667));
    let salt=seedAt(id+17.31);
    let key=0.091+0.819*seedAt(id-3.17);
    let keep=sampleHistory(key,63.+113.*salt);
    let aa=max(0.0041,fwidth(q.y)*0.61);
    let bary=abs(h.x)*0.57735;
    let outer=0.866025-max(abs(h.x),0.5*abs(h.x)+0.866025*abs(h.y));
    let inner=select(abs(h.y+bary),min(abs(h.y+bary),abs(h.x)),h.y>0.);
    let seam=min(inner,outer);
    let top=1.-smoothstep(-aa,aa,h.y+bary);
    let side=smoothstep(-aa,aa,h.x);
    let fade=0.5+0.5*cos(t*0.419+13.71*salt);
    let bright=mix(0.17,0.43,side)*(1.-top)+top*fade;
    let veneer=stroke(seam-0.071,0.013,aa);
    let stair=smoothstep(0.01,0.047,seam)*(0.13+bright+0.79*keep);
    let hue=mix(PP_PLUM,PP_TEAL,0.5+0.5*sin(0.63*id.x+0.33*id.y+t*0.17));
    let etch=mix(hue,PP_PAPER,0.377)*(0.031+0.229*keep);
    let surround=0.29+0.71*smoothstep(0.57,1.47,length0);
    let aura=pin(length(p*vec2f(0.81,1.))-0.71,0.471);
    var rgb=dusk+pigment*aura*haze*haze*0.813;
    rgb+=surround*(hue*stair*(0.041+0.11*keep)+etch*veneer);
    rgb*=0.891+0.247*noise2(p*413.);
    return vec4f(rgb,1.);
}
