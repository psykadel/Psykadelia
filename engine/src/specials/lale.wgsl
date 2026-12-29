// Lale. Four pools of floating pigment become a botanical print.
// The rose, tulip, carnation and hyacinth have separate listening ranges.
const LA_NIGHT=vec3f(0.007,0.019,0.047);
const LA_AZURE=vec3f(0.013,0.121,0.551);
const LA_MILK=vec3f(1.397,1.171,0.779);
const LA_GILT=vec3f(1.837,0.797,0.141);
const LA_ROSE=vec3f(1.41,0.037,0.093);
const LA_RUBY=vec3f(0.427,0.011,0.061);
const LA_VIOLET=vec3f(0.431,0.071,1.091);
const LA_JADE=vec3f(0.013,0.751,0.387);
const LA_LAKE=vec3f(0.009,0.131,0.131);

fn laTone(k:f32)->vec4f {
    let detail=sampleDetail(127.*k,0);
    let energy=sampleHistory(k,0.);
    let tail=sampleHistory(k,21.+67.*k);
    return vec4f(energy+0.51*detail.z,tail,energy*(2.*detail.x-1.),sampleHistory(k,111.+107.*k));
}

fn laEar(index:u32)->vec4f {
    var notes=vec4f(0.);
    for(var i=0u;i<8u;i++) {
        let k=(f32(index*8u+i)+0.5)/32.;
        notes+=laTone(k);
    }
    return notes*0.125;
}

fn laWave(kit:u32)->f32 {
    let age=10.31*(s.marks[kit]-0.059);
    return dot(s.marks[kit+1u],1./(1.+age*age));
}

struct LaView {
    halfSize:vec2f,
    narrow:f32,
    dry:f32,
}

fn laTable()->LaView {
    let a=s.view.x/s.view.y;
    let t=s.special.y;
    let portrait=1.-smoothstep(0.53,1.609,a);
    let dry=smoothstep(17.13,23.91,t);
    let scale=max(1.,(1.53-0.677*portrait)/a)*(1.+0.051*dry);
    return LaView(vec2f(a,1.)*scale,portrait,dry);
}

struct LaDrop {
    site:vec2f,
    radius:f32,
    bloom:f32,
    spin:f32,
    sound:vec4f,
    shock:f32,
}

fn laBud(i:u32,c:LaView)->LaDrop {
    let k=f32(i);
    let sound=laEar(i);
    let t=s.special.y;
    let age=t-0.813*k;
    let wait=1.-smoothstep(1.17,10.17,age);
    let bloom=smoothstep(4.317,13.31,age);
    let shock=laWave(min(i,2u)*2u);
    let x=(0.673+0.053*s.stereo.y)*(k-1.5);
    let y=vec4f(0.151,0.337,0.21,0.163)[i];
    let height=c.halfSize.y;
    let narrow=vec2f(vec4f(-0.447,-0.229,0.421,0.329)[i],
        height*vec4f(-0.079,0.519,-0.131,0.436)[i]);
    let place=mix(vec2f(x,y),narrow,c.narrow);
    let wind=0.617*t+k*1.753+0.319*s.special.z;
    let dry=1.-0.671*c.dry;
    let sway=0.039*sin(wind)+0.071*sound.z;
    let dip=0.073*sound.x-0.037*shock;
    let drift=wait*(0.211*sin(wind*0.71)-0.171);
    let site=place+vec2f(sway,dip+drift)*dry;
    let scale=vec4f(0.313,0.317,0.31,0.261)[i]*(1.-0.079*c.narrow);
    let radius=scale*(0.811+0.291*sound.x+0.157*sound.y+0.079*shock+0.057*s.stereo.y);
    // A wide stereo image fans the stems out around the binding.
    let angle=vec4f(0.39,0.109,-0.241,-0.39)[i]*bloom*(0.81+0.83*s.stereo.y);
    return LaDrop(site,radius,bloom,angle-dry*1.71*sway,sound,shock);
}

fn laMask(d:f32)->f32 {
    let w=max(0.0001,0.57*fwidth(d));
    return 1.-smoothstep(-w,w,d);
}

fn laLine(d:f32,width:f32)->f32 {
    let b=0.571*fwidth(d);
    let total=width*width+b*b;
    return width*sqrt(total)/(d*d+total);
}

// Work backwards through the new discs. Subtract their area from
// the ring around each one to find where the old pigment came from.
fn laPush(p:vec2f,d:vec3f)->vec2f {
    let q=p-d.xy;
    return d.xy+q*sqrt(max(0.,1.-sq(d.z)/max(dot(q,q),0.0001)));
}

fn laDisc(i:u32,c:LaView)->vec3f {
    let b=laBud(i,c);
    return vec3f(b.site,b.radius*(0.921-0.399*b.bloom));
}

struct LaWater {
    @builtin(position) pos:vec4f,
    @location(0) q:vec2f,
    @location(1) p:vec2f,
    @location(2) tone:vec4f,
    @location(3) @interpolate(flat) a:vec3f,
    @location(4) @interpolate(flat) b:vec3f,
    @location(5) @interpolate(flat) c:vec3f,
    @location(6) @interpolate(flat) d:vec3f,
}

@vertex fn laRake(@builtin(vertex_index) v:u32)->LaWater {
    let k=f32(v/2u)/127.;
    let q=vec2f(k,f32(v&1u))*2.-1.;
    let c=laTable();
    return LaWater(vec4f(q,1.,1.),q,q*c.halfSize,laTone(k),
        laDisc(0u,c),laDisc(1u,c),laDisc(2u,c),laDisc(3u,c));
}

fn laDeckle(q:vec2f)->f32 {
    let lift=3.131*smoothstep(17.93,23.731,s.special.y)-1.571;
    let wave=0.023*sin(9.*q.x+0.73*s.special.y);
    return lift-q.y-0.31*q.x-wave;
}

@fragment fn laPool(v:LaWater)->@location(0) vec4f {
    let a=v.tone;
    let t=s.special.y;
    let live=a.x+0.43*a.y+0.27*a.w;
    let dry=smoothstep(-0.137,0.137,laDeckle(v.q));
    let bath=laPush(laPush(laPush(laPush(v.p,v.d),v.c),v.b),v.a);
    let curl=turn(bath,(2.171+0.39*sin(0.313*t))*pin(length(bath),0.691));
    let pull=0.273*sin(4.17*curl.x+0.29*t)+0.051*live;
    let flow=vec2f(curl.x,curl.y+pull);
    let stripe=14.91*flow.y+2.17*sin(flow.x*9.+flow.y)+1.31*flow.x+0.217*t;
    let gold=laLine(sin(0.5*stripe),0.069);
    let wash=mix(LA_LAKE*1.53,LA_AZURE*0.671,0.51+0.47*cos(stripe));
    let depth=0.49+0.317*noise2(flow*4.1)+0.231*live;
    let wet=wash*depth+LA_GILT*gold*(0.213+0.197*live);
    let fibre=noise2(v.p*141.)+noise2(v.p*21.);
    let ink=mix(LA_LAKE,LA_AZURE,0.57+0.417*a.z);
    let page=LA_MILK*(0.371+0.091*fibre)+ink*(0.061*live-0.173*gold);
    let goldLeaf=LA_GILT*pin(noise2(57.*v.p)-0.931,0.007)*0.53;
    let vig=1.-0.217*dot(v.q,v.q);
    return vec4f((mix(wet,page,dry)+goldLeaf)*vig,1.);
}

struct LaPetal {
    @builtin(position) pos:vec4f,
    @location(0) p:vec2f,
    @location(1) @interpolate(flat) head:vec4f,
    @location(2) @interpolate(flat) gesture:vec4f,
    @location(3) @interpolate(flat) music:vec4f,
    @location(4) @interpolate(flat) table:vec2f,
    @location(5) @interpolate(flat) kind:u32,
}

// Paint stems first so a tall stalk can pass behind a shorter flower.
@vertex fn laHead(@builtin(vertex_index) v:u32,@builtin(instance_index) layer:u32)->LaPetal {
    let i=layer&3u;
    let c=laTable();
    let b=laBud(i,c);
    let root=0.017*(f32(i)-1.5);
    let span=1.81*b.radius;
    var lo=b.site-span;
    var hi=b.site+span;
    if layer<4u {
        lo=vec2f(min(root,b.site.x)-0.793,-c.halfSize.y);
        hi=vec2f(max(root,b.site.x)+0.793,b.site.y+0.051);
    }
    let size=mix(lo,hi,vec2f(f32(v&1u),f32(v/2u)));
    let head=vec4f(b.site,b.radius,b.bloom);
    let gesture=vec4f(b.spin,b.shock,root,c.narrow);
    return LaPetal(vec4f(size/c.halfSize,0.,1.),size,head,gesture,b.sound,c.halfSize,layer);
}

// A cut leaf curves back over the stem. Its edge follows the motion
// of the youngest notes and the vein holds onto the older ones.
fn laStalk(v:LaPetal,dry:f32)->vec4f {
    let g=v.gesture;
    let stemBase=vec2f(0.,-v.head.z*select(0.671,0.861,v.kind==3u));
    let end=v.head.xy+turn(stemBase,v.gesture.x);
    let root=-0.839*v.table.y;
    let stage=smoothstep(2.1,10.31,s.special.y-0.591*f32(v.kind));
    let u=(v.p.y-root)/max(end.y-root,0.21);
    let f=satur(u);
    let side=select(-1.,1.,v.kind>=2u);
    let live=v.music;
    let bend=sin(PI*f)*((0.137+0.17*s.stereo.y)*side+0.057*live.z)+0.031*sin(TAU*f);
    let x=mix(g.z,end.x,f)+bend;
    let d=v.p.x-x;
    let start=1.-stage;
    let growth=satur((u-start)*3.951);
    let width=0.0091+0.0071*live.x;
    let stem=max(abs(d)-width,max(start-u,u-1.));
    let fresh=mix(LA_JADE,LA_MILK,0.31*live.x);
    let silk=mix(fresh,LA_LAKE,0.79*dry);
    var mask=laMask(stem);
    var dye=silk*mask;
    for(var i=0;i<2;i++) {
        let n=f32(i);
        let direction=side*(1.-2.*n);
        let age=0.039*sin(3.31*f32(v.kind)+0.531);
        let along=(u-0.091-0.179*n+age)/(0.379-0.079*n);
        let t=satur(along);
        let taper=sin(PI*t);
        let shade=0.31+0.23*live.y;
        let lean=t*(0.39+0.093*live.z)*(1.-0.391*g.w);
        let place=direction*(lean*(0.677+shade)-0.091*taper);
        let axis=d-place;
        let teeth=taper*0.011*sin(75.*t);
        let broad=(0.091+teeth+0.023*live.x)*taper*growth*(1.-0.16*g.w);
        let edge=max(abs(axis)-broad,max(-along,along-1.));
        let inside=laMask(edge)*growth;
        let vein=laLine(axis,0.003+0.009*live.y);
        let rim=laLine(edge,0.009);
        let ribs=laLine(sin(47.*t-31.*abs(axis)),0.161);
        let glass=mix(LA_LAKE,LA_JADE,0.49+0.43*sign(axis)*direction);
        let gilt=LA_GILT*(0.91*vein+0.51*rim+0.19*ribs);
        let leaf=glass*(0.93+0.23*live.x)+gilt;
        dye=mix(dye,leaf,inside);
        mask=mix(mask,1.,inside);
    }
    return vec4f(dye,mask);
}

struct LaPaint {
    rgb:vec3f,
    d:f32,
}

// Circle to rose. Drag one filament around the cup of the flower,
// opening successive folds along a five-lobed spiral.
fn laRose(p:vec2f,b:f32,life:vec4f)->LaPaint {
    let r=length(p);
    let h=atan2(p.y,p.x+1.e-7);
    let fold=5.*h+10.31*r+1.79*life.z+0.71*life.x;
    let petal=r*(1.+b*(0.071*cos(fold)+0.031*cos(2.*fold)));
    let ring=8.91*petal+0.411*b*sin(fold);
    let stroke=mix(cos(2.*ring),cos(2.*ring-3.*h+0.713*b*sin(fold)),b);
    let white=laLine(stroke-0.871,0.11);
    let tone=mix(LA_RUBY*0.71,LA_ROSE,0.49+0.47*stroke);
    let core=smoothstep(0.17,0.21,r);
    let button=LA_GILT*(0.61+0.71*life.x+0.431*cos(9.*h))*smoothstep(0.017,0.077,r);
    let ink=mix(button,tone+LA_MILK*white*0.77,core);
    return LaPaint(ink,petal-0.951);
}

// Three narrow upward pulls leave a deep valley between the tips.
fn laTulip(p:vec2f,b:f32,life:vec4f)->LaPaint {
    let x=p.x*(1.+0.213*b);
    let y=p.y;
    let pull=pin(abs(x)-0.701,0.151)*(0.779+0.163*life.x)
        +0.879*pin(x,0.217)-0.317;
    let u=y-b*pull*smoothstep(-0.73,0.99,y);
    let r=length(vec2f(x,u));
    let stripe=sin(13.71*r+0.471*life.y);
    let gild=laLine(r-0.71,0.033);
    let brim=laLine(r-0.859,0.041);
    let lap=laLine(abs(x)-0.31*(u+0.931),0.027);
    let fold=mix(LA_ROSE,LA_RUBY,0.39+0.31*stripe);
    let fissure=laLine(abs(x)-0.27*(u+0.791),0.053);
    let edge=LA_MILK*(0.71*brim+0.69*b*lap)+LA_GILT*gild*0.37;
    let center=pin(x,0.137)*b*pin(u,0.61);
    return LaPaint(fold*(1.-0.671*fissure*b)+edge+center*LA_GILT,r-1.);
}

fn laPink(p:vec2f,b:f32,life:vec4f)->LaPaint {
    let y=p.y+1.;
    let theta=atan2(p.x,y+1.e-7);
    let arc=length(vec2f(p.x,y));
    let fan=0.731+0.051*life.x;
    let flute=cos(21.*theta+0.39*life.z);
    let frill=0.073*flute+0.031*cos(63.*theta);
    let d=max(arc-(1.917+frill),arc*(abs(theta)-fan));
    let r=length(p);
    let edge=mix(r-0.971,d,b);
    let trace=laLine(arc-1.691-frill,0.047);
    let stroke=laLine(flute+0.971,0.113);
    let red=LA_ROSE*(0.671+0.317*life.y);
    let base=mix(LA_GILT,red,0.5+0.47*sin(13.31*r));
    let chalk=mix(LA_ROSE,LA_MILK,0.69+0.31*flute);
    let curl=mix(chalk,LA_RUBY,stroke)+LA_GILT*trace;
    let leaf=mix(LA_JADE,LA_LAKE,0.51+0.471*cos(13.*theta));
    let color=mix(leaf,curl,smoothstep(0.403,0.491,arc+0.093*flute));
    return LaPaint(mix(base,color,b),edge);
}

fn laSpike(p:vec2f,b:f32,life:vec4f)->LaPaint {
    let r=length(p);
    let ridge=0.5+0.5*sin(16.*r);
    let x=p.x-0.107*b*sin(p.y*2.13+0.317*life.x)*smoothstep(-1.21,-0.43,p.y);
    var nearest=LaPaint(LA_JADE,max(abs(x)-0.037,abs(p.y)-1.213));
    for(var i=0;i<2;i++) {
        let side=2.*f32(i)-1.;
        let row=(p.y+1.041)*2.27-0.391*f32(i);
        let band=clamp(floor(row+0.5),0.,5.);
        let y=(row-band)/2.27;
        let reach=0.491-0.057*band;
        let branch=abs(y+0.39*(reach-x*side))-0.029;
        let stem=max(branch,abs(x*side-0.5*reach)-0.5*reach);
        if stem<nearest.d {nearest=LaPaint(LA_JADE,stem);}
        // The lower bells open wider than the ones at the tip.
        let local=vec2f(x-side*reach,y);
        let a=atan2(local.y,local.x+1.e-7);
        let radius=length(local*vec2f(0.749,1.));
        let rim=radius-0.157-0.027*cos(5.*a+0.391*band)-0.023*life.y;
        let heart=pin(radius,0.043);
        let silk=mix(LA_AZURE,LA_VIOLET,0.5+0.417*sin(49.*radius));
        let drip=silk+heart*LA_GILT+LA_MILK*laLine(rim+0.049,0.009);
        if rim<nearest.d {nearest=LaPaint(drip,rim);}
    }
    let blue=mix(LA_AZURE,LA_VIOLET,ridge);
    return LaPaint(mix(blue,nearest.rgb,b),mix(r-0.97,nearest.d,b));
}

@fragment fn laGarden(v:LaPetal)->@location(0) vec4f {
    let music=v.music;
    let b=v.head.w;
    let raw=turn(v.p-v.head.xy,-v.gesture.x)/v.head.z;
    let drift=0.143*s.special.y+f32(v.kind);
    let jitter=vec2f(sin(4.91*raw.y+drift),cos(4.71*raw.x-drift));
    let p=raw+(0.021+0.017*v.gesture.y)*jitter;
    let dry=smoothstep(-0.137,0.137,laDeckle(v.p/v.table));
    if v.kind<4u {return laStalk(v,dry);}
    var paint:LaPaint;
    if v.kind==4u {paint=laRose(p,b,music);}
    else if v.kind==5u {paint=laTulip(p,b,music);}
    else if v.kind==6u {paint=laPink(p,b,music);}
    else {paint=laSpike(p,b,music);}
    let edge=paint.d;
    let ring=laLine(edge+0.079,0.011);
    let trim=laLine(edge,select(0.031,0.017,v.kind==7u));
    let speckle=noise2(61.31*p);
    let thin=0.713+0.277*music.x+0.173*music.y+0.231*speckle;
    let rim=mix(LA_MILK*0.83,LA_NIGHT,dry);
    let gold=LA_GILT*ring*(0.71+0.391*music.w);
    let color=mix(paint.rgb*thin+gold,rim,trim*0.831);
    let weight=laMask(edge-0.017);
    return vec4f(color*weight,weight);
}

struct LaFinish {
    @builtin(position) pos:vec4f,
    @location(0) q:vec2f,
}

@vertex fn laPage(@builtin(vertex_index) v:u32)->LaFinish {
    let p=vec2f(f32(v&1u),f32(v/2u))*2.-1.;
    return LaFinish(vec4f(p,1.,1.),p);
}

// Gather the four cuts into an eight-point clasp. Its azure loops
// part with the two channels and the center listens to the drum.
fn laKnot(p:vec2f,gather:f32)->vec4f {
    let extent=0.211+0.061*s.stereo.y;
    let side=abs(p.x);
    let u=side/extent;
    let ribbon=vec2f(u-0.631,(p.y-0.019*u)*7.91);
    let ring=length(ribbon);
    let thread=laLine(ring-0.371,0.059);
    let loops=laMask(abs(ring-0.421)-0.111)*smoothstep(u-0.13,u+0.11,gather*1.231);
    let bow=mix(LA_AZURE,LA_GILT,thread);
    let bearing=atan2(p.y,p.x+1.e-7);
    let r=length(p);
    let star=(0.069+0.019*cos(8.*bearing))*gather;
    let gold=LA_GILT*laLine(r-star+0.011,0.007);
    let pinhead=pin(r,0.023+0.019*s.kit.x);
    let jewel=gold+LA_LAKE+LA_MILK*pinhead;
    let seal=laMask(r-star);
    return vec4f(mix(bow,jewel,seal),gather*max(loops,seal));
}

@fragment fn laLeaf(v:LaFinish)->@location(0) vec4f {
    let q=v.q;
    let t=s.special.y;
    let d=laDeckle(q);
    let turnPage=pin(d,0.037);
    let dry=smoothstep(-0.171,0.171,d);
    let margin=min((1.-abs(q.x))*s.view.x/s.view.y,1.-abs(q.y));
    let dots=laLine(sin(61.31*(q.y+q.x*s.view.x/s.view.y)+0.311*t),0.33);
    let gilt=laLine(margin-0.047,0.003)+dots*laLine(margin-0.033,0.011);
    let sheet=LA_LAKE+gilt*LA_GILT;
    let rail=dry*laMask(margin-0.061);
    let light=LA_MILK*turnPage;
    let edge=vec4f(sheet*rail+0.59*light,rail+0.311*turnPage*(1.-rail));
    let p=(q+vec2f(0.,0.839))*laTable().halfSize;
    if abs(p.x)>0.41 || abs(p.y)>0.119 {return edge;}
    let gather=smoothstep(9.17,12.17,t);
    let knot=laKnot(p,gather);
    return mix(edge,vec4f(knot.rgb,1.),knot.a);
}
