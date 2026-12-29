// Scalata. Alternate strips of two different prints meet at a
// ridge. As the folds turn, the f-holes of a cello become the
// necks of two swans. The last turn reveals only half the sheet.
const SC_INK=vec3f(0.009,0.007,0.023);
const SC_PLUM=vec3f(0.181,0.011,0.061);
const SC_VARNISH=vec3f(1.317,0.081,0.023);
const SC_COPPER=vec3f(1.721,0.489,0.041);
const SC_GOLD=vec3f(1.717,1.13,0.361);
const SC_CREAM=vec3f(1.477,1.311,0.931);
const SC_BLUE=vec3f(0.019,0.071,0.311);
const SC_LAKE=vec3f(0.051,0.59,0.91);
const SC_MINT=vec3f(0.37,1.371,1.173);

struct ScPage {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) point:vec2f,
    @location(1) @interpolate(perspective,centroid) crease:vec4f,
    @location(2) @interpolate(perspective,centroid) score:vec4f,
    @location(3) @interpolate(perspective,centroid) hand:vec4f,
    @location(4) @interpolate(flat) stage:vec4f,
}

fn scChime(ages:vec4f,weight:vec4f,delay:f32)->f32 {
    let x=13.91*(ages-delay);
    return dot(weight,vec4f(1.)/(1.+x*x));
}

@vertex fn scPleat(@builtin(vertex_index) i:u32,@builtin(instance_index) j:u32)->ScPage {
    let t=s.special.y;
    let ratio=s.view.x/s.view.y;
    let leaf=f32(j/2u);
    let verso=j%2u>0u;
    let f=f32(i%2u);
    let v=f32(i/2u)/64.;
    let key=(leaf+0.5)/48.;
    let u=(leaf+f)/48.;
    let lag=3.+(1.-v)*136.;
    let now=sampleHistory(key,0.);
    let past=sampleHistory(key,lag);
    let detail=sampleDetail(key*127.,0);
    let pan=(detail.x-0.5)*now;
    let bass=scChime(s.marks[0],s.marks[1],0.41*(1.-v));
    let tap=scChime(s.marks[2],s.marks[3],0.237*key);
    let mist=scChime(s.marks[4],s.marks[5],v*0.391);
    let phase=TAU*fract(s.wheel.y/8.);
    let song=0.371*now+0.43*past+0.137*bass+0.27*detail.z;
    let fan=sin(17.*key-3.17*v+phase);
    let push=0.439*fan+0.531*song+0.317*pan+0.183*detail.y;
    let turnOver=smoothstep(4.531,7.79,t-3.97*key+push);
    let returnTrip=smoothstep(16.13,19.41,t+push-5.931*key);
    let oneSide=select(0.,1.,key<0.5);
    let weight=turnOver*(1.-returnTrip*oneSide);
    // The camera sees a fraction of each side of the V. The ridge
    // is shared, even while its projected position varies with height.
    let ridge=1.-weight;
    let x=(leaf+select(ridge*f,mix(ridge,1.,f),verso))/48.;
    let q=vec2f(2.*u-1.,2.*v-1.);
    let xy=vec2f(2.*x-1.,q.y);
    let wide=smoothstep(0.,3.391,t)*(1.-smoothstep(3.891,8.21,t));
    let align=smoothstep(9.09,12.51,t)*(1.-smoothstep(15.87,20.13,t));
    let scale=mix(1.017,2.493,wide)+0.149*align;
    let height=max(scale,(1.217+0.297*smoothstep(3.61,7.91,t))/ratio);
    let shift=vec2f(0.,0.421*wide);
    let shear=0.017*song*fan+0.027*pan+0.013*detail.y*(1.-2.*key);
    let point=q*height*vec2f(ratio,1.)+shift+vec2f(0.,shear);
    let score=vec4f(now,past,detail.z,pan);
    let hand=vec4f(bass,tap,mist,detail.y);
    let crease=vec4f(f,select(0.,1.,verso),weight,song);
    let stage=vec4f(height,2.*height/s.view.y,phase,key);
    return ScPage(vec4f(xy,0.5,1.),point,crease,score,hand,stage);
}

fn scInk(d:f32,aa:f32)->f32 {
    return 1.-smoothstep(-aa,aa,d);
}

// A quadratic arc with two projected corrections. Small mirrored
// arcs share their endpoints so the silhouette remains continuous.
fn scArc(p:vec2f,a:vec2f,b:vec2f,c:vec2f,r:f32,w:f32)->f32 {
    let k=b-a;
    let m=a+c-2.*b;
    let l=p-a;
    let e=c-a;
    var t=satur(dot(l,e)/max(0.0001,dot(e,e)));
    for(var j=0;j<2;j++) {
        let d=t*(2.*k+t*m)-l;
        let v=2.*(k+m*t);
        t=satur(t-dot(d,v)/max(0.001,dot(v,v)));
    }
    return length(t*(2.*k+t*m)-l)-mix(r,w,t);
}

// The hook is shared by the upper eye of the f and the head of
// the bird. Keep the joint of the two arcs tangent as the neck bows.
fn scHook(p:vec2f,lake:f32,bow:f32)->vec4f {
    let eye=vec2f(0.237,0.311)+lake*vec2f(-0.031,0.073)+vec2f(bow,-0.91*bow);
    let joint=vec2f(0.477,0.271)+lake*vec2f(0.013,0.017);
    let foot=vec2f(0.391,-0.191);
    let r=mix(0.043,0.051,lake);
    let taper=mix(0.017,0.089,lake);
    let angle=vec2f(0.391,0.453)+lake*vec2f(-0.011,0.126);
    let neck=scArc(p,eye,angle,joint,mix(0.017,0.059,lake),r);
    let shoulder=scArc(p,joint,vec2f(0.553,0.101),foot,r,taper);
    let base=vec2f(0.571,-0.327);
    let heel=scArc(p,foot,vec2f(0.331,-0.399),base,taper,mix(0.019,0.153,lake));
    let d=min(neck,min(shoulder,heel));
    return vec4f(d,eye,neck);
}

fn scHole(p:vec2f)->f32 {
    let q=scHook(p,0.,0.);
    let top=length(p-q.yz)-0.051;
    let lower=length(p-vec2f(0.571,-0.327))-0.057;
    let cut=taperedStroke(p,vec2f(0.377,-0.059),vec2f(0.557,-0.013),0.,0.013);
    return min(min(q.x,cut),min(top,lower));
}

fn scInstrument(p:vec2f)->f32 {
    let bottom=oval(p-vec2f(0.,-0.713),vec2f(0.921,0.753));
    let top=oval(p-vec2f(0.,1.011),vec2f(0.759,0.693));
    let middle=max(p.x-0.599,abs(p.y-0.21)-0.653);
    let cBout=oval(p-vec2f(0.817,0.19),vec2f(0.271,0.397));
    let frame=max(roundJoin(min(bottom,top),middle,0.137),-cBout);
    let notch=abs(p.y-0.191);
    let lip=0.713-0.891*abs(notch-0.379);
    let peak=max(abs(notch-0.379)-0.093,p.x-lip);
    return roundJoin(frame,peak,0.041);
}

fn scBelly(q:vec2f,page:ScPage,aa:f32)->vec3f {
    let t=s.special.y;
    let p=vec2f(abs(q.x),q.y);
    let strength=page.crease.w;
    let tap=page.hand.y;
    let d=scInstrument(p);
    let low=pin(q.y+0.49,0.739);
    let shell=scInk(d,aa);
    let waist=pin(q.y-0.21,0.391);
    let r=length(q-vec2f(0.,0.471));
    let a=atan2(q.y-0.471,q.x+0.00001);
    let ray=0.5+0.5*cos(35.*a+0.53*sin(5.*a+s.special.z)+0.271*t);
    let satin=pin(abs(q.x)-1.091+0.079*ray,0.139);
    let sound=pin(fract(5.97*r-0.137*t)-0.5,0.039);
    let arch=pin(r-1.137-0.171*strength,0.037);
    let sparks=page.score.y+page.score.z;
    let ground=SC_PLUM*(0.241+0.41*ray+0.251*satin);
    let sun=SC_COPPER*(0.051+0.171*ray+0.431*strength);
    let foil=SC_GOLD*(0.041+0.631*strength+0.391*tap)*(0.177*sound+arch);
    var color=SC_INK+ground+sun*scInk(r-1.371,aa)+foil;
    let pinWidth=0.019+0.007*sin(t*1.33);
    let endPin=scInk(max(p.x-pinWidth,abs(p.y+1.541)-0.311),aa);
    color=mix(color,SC_GOLD*0.37,endPin);
    if p.x<0.971 && p.y<1.719 {
        let curl=sin(9.31*q.y-4.71*q.x);
        let phase=0.039*curl+0.091*sin(3.31*q.x+1.713*q.y);
        let grain=noise2(vec2f(107.*q.x+phase,2.971*q.y));
        let tiger=0.5+0.5*sin(57.1*(q.y+phase)+1.37*grain);
        let shoulder=pin(p.x-0.317+0.053*curl,0.219);
        let flame=0.171*low+0.117*waist+0.193*tiger+0.111*grain;
        let wood=mix(SC_PLUM,SC_VARNISH,0.21+0.57*flame);
        let varnish=SC_COPPER*(0.051+0.31*shoulder)*(0.21+0.57*flame);
        let line=scInk(abs(d+0.041)-0.007,aa)+scInk(abs(d+0.059)-0.003,aa);
        let shade=0.239+0.731*smoothstep(0.,0.191,-d);
        let light=0.519+0.793*strength+0.179*sparks;
        let ribs=(wood*shade+varnish)*light*(1.-0.677*line);
        let bearing=atan2(p.y-0.091,max(0.001,p.x));
        let pearl=pin(fract(31.*bearing+0.39*p.x)-0.5,0.117);
        let inlay=pin(d+0.091,0.009)*pearl*(0.091+0.611*strength);
        let edge=scInk(abs(d+0.011)-0.009,aa);
        let hole=scHole(p);
        let face=mix(ribs,SC_INK,scInk(hole,aa));
        let purfle=pin(hole-0.007,0.006);
        color=mix(color,face+SC_GOLD*(0.39*edge+0.17*purfle+inlay)*light,shell);
    }
    if p.x<0.419 {
        let board=max(p.x-(0.181-0.049*q.y),abs(p.y-1.317)-1.063);
        let tail=0.071+0.093*smoothstep(-1.17,-0.471,q.y);
        let cord=max(p.x-tail,abs(q.y+0.939)-0.439);
        let scrollAngle=atan2(q.y-2.571,q.x+0.0001);
        let knob=length(q-vec2f(0.,2.571));
        let cutout=pin(knob-0.041-0.011*(scrollAngle+PI),0.011);
        let scroll=max(p.x-0.081,abs(p.y-2.401)-0.191);
        let box=min(scroll,knob-0.141);
        let peg=oval(vec2f(p.x-0.179,abs(q.y-2.361)-0.073),vec2f(0.071,0.039));
        let stem=max(p.x-0.171,abs(abs(q.y-2.361)-0.073)-0.009);
        let pins=scInk(min(peg,stem),aa);
        color=mix(color,SC_INK+SC_GOLD*0.71*pin(min(stem,peg),0.013),pins);
        color=mix(color,SC_COPPER*0.29+SC_GOLD*cutout+SC_PLUM*0.51,scInk(box,aa));
        let ebony=SC_INK+SC_PLUM*0.19+SC_GOLD*0.39*pin(min(board,cord)+0.013,0.004);
        color=mix(color,ebony,scInk(min(board,cord),aa));

        let base=0.117*sq(p.x/0.217);
        let bridge=max(p.x-0.217,abs(p.y+0.103+base*0.49)-0.063);
        let notch=length(vec2f(p.x,p.y+0.201))-0.131;
        let slot=length(vec2f(p.x-0.159,p.y+0.103))-0.031;
        color=mix(color,SC_GOLD*0.739,scInk(max(bridge,-min(notch,slot)),aa));
        // The same string fans out from the nut to the bridge
        // and tapers into one of the four fine tuners.
        let broad=mix(0.031,0.093,smoothstep(0.,1.,(2.39-q.y)/2.47));
        let gap=mix(0.071,broad,smoothstep(-0.529,-0.093,q.y));
        let string=clamp(round(q.x/gap+1.5),0.,3.);
        let finger=sampleHistory(0.193+0.081*string,0.);
        let node=sin(PI*satur((q.y+0.073)/2.371));
        let vibrate=0.011*node*finger*sin(q.y*13.+TAU*fract(s.wheel.y));
        let align=q.x-gap*(string-1.5)-vibrate;
        let wire=max(abs(align)-0.0043,abs(q.y-0.851)-1.391);
        color=mix(color,SC_CREAM*(0.49+finger),scInk(wire,aa));
        let rivet=length(vec2f(align,q.y+0.531))-0.019;
        color=mix(color,SC_GOLD,scInk(rivet,aa));
        color+=SC_GOLD*pin(wire,0.019)*finger*0.471;
    }
    return color;
}

fn scBow(q:vec2f,page:ScPage,aa:f32,paint:vec3f)->vec3f {
    let beat=TAU*fract(s.wheel.y/4.);
    let draw=0.753*sin(beat+0.391*s.special.y)+0.193*s.stereo.x;
    let contact=vec2f(0.077*s.stereo.x,0.079+0.037*s.pose.y);
    let angle=0.071+0.117*s.pose.x+0.031*cos(beat)-0.147*s.stereo.y;
    let p=turn(q-contact,-angle)-vec2f(draw,0.);
    let hair=max(abs(p.x)-1.631,abs(p.y)-0.017);
    let stick=max(abs(p.x)-1.669,abs(p.y-0.051-0.017*p.x*p.x)-0.013);
    let frog=max(abs(p.x-1.533)-0.139,abs(p.y-0.039)-0.057);
    let tip=max(abs(p.y-0.043)-0.057,abs(p.x+1.631+0.37*p.y)-0.039);
    let heat=page.hand.x+page.score.x+page.hand.z;
    let dusting=SC_GOLD*pin(p.y,0.073)*pin(q.x,0.193)*(0.29+0.67*heat);
    let white=mix(SC_GOLD,SC_CREAM,0.541)*min(1.3,0.631+0.47*heat);
    let wood=min(stick,min(tip,frog));
    let resin=SC_PLUM+SC_COPPER*0.79*pin(wood+0.003,0.011);
    let bow=mix(paint+dusting,white,scInk(hair,aa));
    let inset=length(p-vec2f(1.517,0.041))-0.023;
    return mix(bow,resin,scInk(wood,aa))+SC_CREAM*0.79*scInk(inset,aa);
}

// Overlapping engraved feathers. Their long barbs lift as the
// front crosses, then a second set glints in the reflection.
fn scPlume(p:vec2f,power:f32,aa:f32)->vec2f {
    let a=turn(p-vec2f(0.879,-0.291),-0.239-0.21*power);
    let hull=oval(a,vec2f(0.489,0.241));
    let edge=satur(a.x+0.47);
    let sector=atan2(a.y+0.427,a.x+0.491);
    let band=fract(sector*13.77+0.793*length(a));
    let feather=pin(band-0.5,0.177);
    let rib=pin(band-0.133,0.059);
    let scallop=0.023*edge*feather;
    let shape=hull-scallop;
    let line=scInk(abs(shape+0.031)-0.007,aa);
    let scalloping=pin(fract(7.77*a.y+2.1*edge+0.091*feather)-0.5,0.167);
    return vec2f(shape,0.341*feather+0.379*rib+0.191*line+0.219*scalloping);
}

fn scSwan(q:vec2f,page:ScPage,aa:f32)->vec3f {
    let y=q.y;
    let t=s.special.y;
    let note=page.score.x;
    let old=page.score.y;
    let beat=page.stage.z;
    let strength=page.crease.w;
    let lake=1.-smoothstep(-0.433,-0.419,y);
    let grain=noise2(q*vec2f(3.31,43.)+vec2f(-0.311*t,t));
    let flicker=0.5+0.5*cos(109.*y+grain*6.1-1.911*t);
    let water=sq(lake)*(0.041+strength*0.081+0.043*page.hand.x+0.077*page.hand.w);
    let p=vec2f(abs(q.x+water*(grain-0.5)*3.),abs(q.y+0.423)-0.423+water*(flicker-0.39));
    let lunar=length(vec2f(p.x,p.y-0.139));
    let r=0.569+0.039*s.pose.z;
    let disk=scInk(lunar-r,aa);
    let halo=pin(lunar-r,0.013);
    let dark=SC_INK+SC_BLUE*(0.379+0.69*strength);
    let light=SC_LAKE*(0.219+0.47*strength)+SC_MINT*(0.19*old+0.173*grain);
    let moon=mix(dark,light,disk)+SC_CREAM*(0.397+0.491*note)*halo;
    let waves=pin(fract(11.7*lunar-0.371*t)-0.5,0.093);
    let rays=SC_LAKE*waves*pin(lunar-r,0.191)*(0.17+0.29*page.hand.y);
    let star=dust(q*15.,0.71*t);
    var color=moon+rays+SC_CREAM*star*(1.-disk);
    let delay=select(0.,1.071,q.x>0.);
    let turnHead=0.5+0.5*sin(0.639*t+delay+beat);
    let bow=0.069*turnHead+0.027*s.stereo.y;
    let hook=scHook(p,1.,bow);
    let h=turn(p-hook.yz,-0.19);
    let head=oval(h,vec2f(0.103,0.073));
    let beak=taperedStroke(h,vec2f(-0.059,-0.011),vec2f(-0.191,-0.057),0.043,0.009);
    let eye=length(h+vec2f(0.039,-0.009))-0.018;
    let mask=taperedStroke(h,vec2f(-0.081,-0.017),vec2f(-0.027,0.017),0.019,0.017);
    let flick=page.hand.z+0.549*page.score.z;
    let wake=0.017*sin(0.891*t+beat+delay);
    let body=oval(p-vec2f(0.831,-0.357+wake),vec2f(0.563,0.211));
    let high=0.301+0.419*page.hand.x+0.17*flick+0.33*s.stereo.y;
    let wing=scPlume(p-vec2f(0.,wake+0.131*high),high,aa);
    let outline=roundJoin(min(body,head),hook.x,0.031);
    let bird=min(outline,wing.x);
    let shell=0.5+0.5*sin(19.51*p.y+7.71*p.x);
    let vein=pin(fract(13.*p.y-1.73*p.x+0.391*shell)-0.5,0.17);
    let feather=0.541+0.079*shell+0.213*vein+0.133*grain;
    let plumage=mix(SC_LAKE,SC_CREAM,0.731)*feather;
    let cover=scInk(wing.x,aa)*smoothstep(0.021,0.091,hook.x);
    let featherLight=mix(SC_LAKE,SC_MINT,0.531+0.27*note);
    let inlay=mix(plumage,featherLight*(0.239+wing.y+0.613*strength),cover);
    let rim=scInk(abs(bird+0.011)-0.007,aa);
    let contrast=0.591+0.571*strength+0.33*old;
    let silhouette=inlay*contrast+SC_CREAM*rim*0.347;
    color=mix(color,silhouette,scInk(bird,aa));
    let point=mix(SC_COPPER,SC_GOLD,satur(h.x+0.39+0.49*note));
    color=mix(color,point,scInk(beak,aa));
    color=mix(color,SC_INK,scInk(min(eye,mask),aa));
    color+=SC_CREAM*pin(eye+0.018,0.004)*0.41;
    let reflection=SC_BLUE*0.21+color*(0.151+0.291*flicker+0.039*note);
    let swell=pin(y+0.423,0.019);
    let split=0.37*s.stereo.y+0.09*page.hand.w;
    let glints=SC_MINT*pin(p.x-split,0.33)*(0.411*flicker+0.27*old)*grain;
    return mix(color,reflection+glints,lake)+SC_CREAM*0.431*swell;
}

@fragment fn scPrint(p:ScPage)->@location(0) vec4f {
    let lake=p.crease.y>0.;
    let weight=p.crease.z;
    let visible=select(1.-weight,weight,lake);
    let aa=p.stage.y*0.793/max(0.183,visible);
    let hand=p.crease.x;
    let q=p.point;
    var color=vec3f(0.);
    if lake {color=scSwan(q,p,aa);}
    else {color=scBow(q,p,aa,scBelly(q,p,aa));}
    let ridges=select(hand,1.-hand,lake);
    let foil=4.*weight*(1.-weight);
    let shine=pin(1.-ridges,0.039);
    let relief=0.093*p.crease.w+foil;
    let pleat=0.97-(1.-ridges)*relief*0.49;
    let paper=0.917+0.113*noise2(137.*q);
    let tint=select(SC_GOLD,SC_MINT,lake);
    let flash=0.117*p.score.z+0.219*p.crease.w+0.391*p.hand.w;
    return vec4f(color*pleat*paper+tint*(flash+0.39*foil)*shine,1.);
}
