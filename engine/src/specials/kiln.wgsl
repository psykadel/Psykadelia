// Kiln. A set of twelve thrown rings, each listening to a different
// register. The painted exterior of a bottle opens into the well of a
// dish. Both sides keep a continuous glaze when the rings part.
const KL_BLUE=vec3f(0.006,0.071,0.471);
const KL_GREEN=vec3f(0.009,0.579,0.477);
const KL_RED=vec3f(1.213,0.051,0.011);
const KL_MILK=vec3f(1.247,1.163,0.971);
const KL_LINE=vec3f(0.003,0.013,0.051);
const KL_GOLD=vec3f(1.589,0.731,0.139);

struct KilnAge {
    height:f32, split:f32, plate:f32, tilt:f32, spin:f32, glaze:f32,
}

fn klState()->KilnAge {
    let t=s.special.y;
    let cup=smoothstep(0.23,5.73,t);
    let split=smoothstep(6.17,11.83,t)*(1.-smoothstep(13.9,18.37,t));
    let plate=smoothstep(16.41,21.731,t);
    let sweep=0.133*cos(0.54*t+0.713);
    let tilt=mix(0.639,0.211,cup)+0.127*split
        +sweep*(1.-0.9*plate)+plate*1.307;
    let spin=0.491*t+0.073*sin(t*0.91)+s.special.z*0.317;
    let glaze=smoothstep(1.1,8.19,t);
    return KilnAge(cup*(1.-plate),split,plate,tilt,spin,glaze);
}

fn klTurn(p:vec3f,a:f32)->vec3f {
    return vec3f(p.x,turn(p.yz,a));
}

fn klProject(p:vec3f,k:KilnAge)->vec4f {
    let zoom=0.617-0.193*k.split-0.047*k.plate;
    let w=s.view.x/s.view.y;
    let depth=6.1-p.z;
    let lens=6.1*min(zoom,w/(1.29+0.765*k.split+0.487*k.plate));
    let aim=p.xy*vec2f(1./w,1.)*lens;
    return vec4f(aim,depth-1.19,depth);
}

struct Ceramic {
    @builtin(position) pos:vec4f,
    @location(0) at:vec3f,
    @location(1) normal:vec3f,
    @location(2) uv:vec3f,
    @location(3) music:vec4f,
    @location(4) @interpolate(flat) code:vec3u,
    @location(5) @interpolate(flat) firing:vec3f,
}

fn klHearing(key:f32,pan:f32,delay:f32)->vec4f {
    let live=sampleDetail(127.*key,0);
    let now=sampleHistory(key,0.)+0.27*(sampleHistory(key-0.027,0.)+sampleHistory(key+0.027,0.));
    let then=sampleHistory(key,delay);
    let old=detailHistory(key,delay);
    let side=1.+0.913*pan*(live.x*2.-1.);
    let memory=1.+0.891*pan*(old.x*2.-1.);
    return vec4f(satur(now*side),satur(then*memory),live.y,satur(live.z*side));
}

fn klLift(k:KilnAge,pitch:f32)->vec3f {
    let key=u32(pitch);
    let tone=s.notes[key/4u][key%4u];
    let arc=turn(vec2f(k.split,0.),0.637*s.special.y+pitch*1.147);
    let xz=arc*(0.31+0.417*tone)*satur(pitch);
    return vec3f(xz.x,0.109*k.split*pitch,xz.y);
}

fn klAim(p:vec3f,k:KilnAge)->vec3f {
    let y=mix(-0.573,-0.119,k.height)+0.659*k.split;
    return klTurn(p-vec3f(0.,y,0.),k.tilt)+vec3f(0.063*s.stereo.x,0.,0.);
}

fn klDepth(h:f32,k:KilnAge)->f32 {
    return mix(0.79+0.27*h-0.21*k.plate,2.28,k.height);
}

@vertex fn kilnThrow(@location(0) point:vec4i,@location(1) normal:vec4f,
                     @location(2) part:vec4u)->Ceramic {
    let base=vec3f(point.xyz)*(2./32767.);
    let t=s.special.y;
    let k=klState();
    let pitch=f32(part.z);
    let direction=base.xz/max(0.001,length(base.xz));
    let h=satur(0.5+base.y/2.28);
    let turntable=k.spin+0.719*(1.-k.height)*sin(0.319*t);
    var angle=turntable;
    var p=base;
    var n=normal.xyz;
    var music=vec4f(0.);
    if part.y==1u {
        let key=(pitch+0.5)/12.;
        let side=select(-1.,1.,part.z%2u==0u);
        let lag=1.+0.5*(1.-direction.y)*93.+4.*pitch;
        let pan=turn(direction,turntable).x;
        music=klHearing(key,pan,lag);
        let shine=s.notes[part.z/4u][part.z%4u];
        let wave=sin(0.83*t-0.779*pitch);
        let loose=smoothstep(0.07,0.71,k.split);
        angle+=loose*(side*(1.19*cos(0.41*t)+0.391*shine)+0.337*wave);
        // The same wall is lifted from a shallow bowl, then opened
        // into a plate. The meridian derivative carries the normal.
        let wall=f32(part.w)/255.;
        let spread=mix(0.619,1.031,k.plate);
        let dish=0.391+spread*h+0.031*sin(PI*h)-0.057*wall;
        let lobe=cos(6.*atan2(direction.x,direction.y)+k.spin);
        let belt=sin(PI*satur(12.*h-pitch));
        let trim=(0.031*music.z+0.051*music.x+0.049*music.w)*mix(belt,1.,k.split);
        let raise=h*(0.013+0.047*k.plate)*music.y;
        let drum=0.091*k.split*(music.x+shine);
        let radius=mix(dish,length(base.xz),k.height)*(1.+trim+drum+raise*lobe);
        let slope=klDepth(h,k);
        let q=turn(direction,angle);
        p=vec3f(q.x*radius,h*slope-1.14,q.y*radius)+klLift(k,pitch);
        let source=dot(normal.xz,direction);
        let tangent=spread+0.031*PI*cos(PI*h);
        let vertical=slope+(1.-k.height)*0.27*h;
        let gradient=vec2f(source*vertical,
            normal.y*2.28*k.height-source*tangent*(1.-k.height));
        let edge=vec2f(gradient.x,gradient.y+0.019*(1.-abs(source))*normal.y);
        n=normalize(vec3f(q.x*edge.x,edge.y,q.y*edge.x));
    } else {
        music.x=length(base.xz)/0.359;
        let xz=turn(base.xz,angle);
        p=vec3f(xz.x,base.y,xz.y);
        let axis=turn(normal.xz,angle);
        n=vec3f(axis.x,normal.y,axis.y);
    }
    let view=klAim(p,k);
    return Ceramic(klProject(view,k),view,klTurn(n,k.tilt),vec3f(direction,h),music,
        part.xyz,vec3f(k.plate,k.glaze,k.split));
}

// Blue-black outlines enclose the underglaze. Use a physical width
// on the vessel and broaden the edge filter as the wheel turns away.
fn klStroke(d:f32,blur:f32)->f32 {
    return 1.-smoothstep(-blur,blur,d);
}
fn klFill(paper:vec3f,paint:vec3f,d:f32,w:f32)->vec3f {
    let rim=mix(KL_LINE,paint,klStroke(d+0.008,w));
    return mix(paper,rim,klStroke(d,w));
}

fn klLeaf(floorColor:vec3f,p:vec2f,w:f32)->vec3f {
    let h=satur(p.y);
    let blade=p.x-0.137*sin(PI*h)-0.19*h;
    let margin=0.103*pow(max(0.,sin(PI*h)),0.79);
    let tooth=fract(h*13.+1.13*abs(blade));
    let cut=max(0.,1.-abs(2.*tooth-1.));
    let width=margin*(0.743+0.261*cut*cut);
    let vein=abs(blade);
    let side=pin(tooth-0.17,0.057)*smoothstep(0.,0.033,vein);
    let cobalt=mix(KL_BLUE,KL_GREEN,smoothstep(-0.07,0.093,blade));
    let stem=max(1.-smoothstep(0.0027,0.011,vein),side);
    let paint=mix(cobalt,KL_MILK,stem*0.73);
    let d=max(vein-width,max(-p.y,p.y-1.));
    return klFill(floorColor,paint,d,w);
}

fn klFloret(p:vec2f,ground:vec3f,w:f32)->vec3f {
    let r=length(p);
    let a=atan2(p.x,p.y+0.00001);
    let lobe=0.044+0.013*cos(6.*a);
    var col=klFill(ground,KL_BLUE,r-lobe,w);
    col=mix(col,KL_MILK,klStroke(abs(r-0.021)-0.004,w));
    return mix(col,KL_RED,klStroke(r-0.011,w));
}

fn klCarnation(p:vec2f,base:vec3f,w:f32)->vec3f {
    let r=length(p);
    let a=atan2(p.x,p.y+0.00001);
    let petals=0.027*cos(a*17.)+0.009*cos(a*43.);
    let crown=max(r-0.219-petals,abs(p.x)-1.21*p.y);
    let veins=pin(1.-cos(a*17.),0.17)*smoothstep(0.03,0.17,r);
    let red=mix(KL_RED,KL_MILK,veins*0.87);
    let wave=mix(red,KL_LINE,0.773*klStroke(abs(r-0.129+0.011*cos(a*17.))-0.004,w));
    let flower=klFill(base,wave,crown,w);
    let calyx=max(abs(p.x)-0.033-0.503*p.y,abs(p.y)-0.053-0.019*cos(p.x*97.));
    return klFill(flower,KL_GREEN,calyx,w);
}

fn klPaint(a:f32,h:f32,w:f32)->vec3f {
    // Follow the meridian through the belly. Each side of the shoulder
    // gets its own curving saz leaf and its own red flower.
    let u=a/TAU;
    let v=(h-0.059)/0.561;
    let x=fract(5.*u+0.193)-0.5;
    let y=v-0.027*cos(10.*a);
    let q=vec2f(x,y);
    let bend=-0.039+0.071*sin(5.17*y)+0.027;
    let stem=abs(x-bend);
    let bud=vec2f(-0.041,0.593);
    var ink=klFill(KL_MILK,KL_GREEN,stem-0.017,w);
    ink=klLeaf(ink,(q-vec2f(0.031,0.017))/vec2f(1.,0.891),w);
    ink=klLeaf(ink,(q-vec2f(-0.011,0.061))/vec2f(-0.949,0.613),w);
    ink=klFloret(q-vec2f(0.147,0.873),ink,w);
    ink=klFloret(q-vec2f(-0.369,0.687),ink,w);
    let blossom=turn(q-bud,-0.113)*0.917;
    ink=klCarnation(blossom,ink,w);

    let wave=0.047*sin(7.*a+21.*h);
    let top=fract(u*7.+0.173+wave)-0.5;
    let neck=mix(KL_BLUE,KL_GREEN,0.5+0.5*cos(a*7.+31.*h));
    let petal=abs(top)-0.091-0.051*cos((h-0.791)*42.);
    let tint=mix(KL_MILK,KL_RED,klStroke(abs(top)-0.057,w));
    let detail=klFill(neck,tint,petal,w);
    let zone=min(h-0.071,0.609-h);
    var base=mix(detail,ink,smoothstep(-w,w,zone));
    // A running border follows all four edges of the principal bands.
    let rule=min(abs(zone),min(abs(h-0.943),abs(h-0.891)));
    let lip=mix(KL_BLUE,KL_MILK,klStroke(abs(rule-0.0113)-0.0021,0.27*w));
    base=mix(base,lip,klStroke(rule-0.017,0.379*w));
    let dots=pin(sin(a*3.*klSectors(h)),0.173)*pin(rule,0.0057);
    return mix(base,KL_MILK,dots);
}

@group(0) @binding(19) var klTile:texture_2d<f32>;

fn klSectors(h:f32)->f32 {
    return select(5.,7.,h>0.609 || h<0.071);
}

@fragment fn kilnSwatch(p:Pixel)->@location(0) vec4f {
    let h=p.uv.y;
    let a=TAU*p.uv.x/klSectors(h);
    let blur=length(fwidth(p.uv))*0.843;
    let color=klPaint(a,h,blur);
    return vec4f(color*0.79,1.);
}

fn klSample(a:f32,h:f32,f:vec4f,footprint:vec3f)->vec3f {
    let n=klSectors(h);
    let u=a*n/TAU;
    let dx=fract(u+0.193)-0.43;
    let dy=h-0.39;
    let flower=pin(dx,0.201)*pin(dy,0.113);
    let x=u-(0.21*f.x*dx+0.049*f.y)*flower;
    let y=h-0.017*f.y*sin(TAU*x)*flower;
    let pixels=max(768.*footprint.z,length(footprint.xy)*(384./TAU)*n);
    let mip=log2(max(1.,0.671*pixels));
    return textureSampleLevel(klTile,tileGrid,vec2f(x,y),mip).rgb*(1./0.79);
}

// The pitch classes sit in a ring under the water. They appear
// together when the neck opens, each lengthening its own petal.
fn klWell(a:f32,r:f32)->vec3f {
    let channel=12.*(a/TAU+0.5);
    let key=u32(max(0.,floor(channel)))%12u;
    let hum=s.notes[key/4u][key%4u];
    let lobe=fract(channel)-0.5;
    let width=abs(lobe)*r;
    let center=0.517+0.141*hum;
    let blade=length(vec2f((r-center)*0.671,width*1.19))-0.173-0.071*hum;
    let curl=width-0.033*smoothstep(0.31,0.63,r);
    let red=mix(KL_GREEN,KL_RED,0.5+0.5*sin(f32(key)*PI+1.57));
    var col=klFill(KL_BLUE,KL_MILK,blade-0.059,0.019);
    col=klFill(col,red,blade,0.011);
    col=mix(col,KL_GOLD,klStroke(max(curl,blade+0.029),0.011));
    let rim=klStroke(abs(r-0.91)-0.019,0.011);
    let shine=pin(r-center,0.173)*klStroke(blade,0.013)*hum;
    let bead=0.173+0.023*cos(a*6.)+0.043*s.rhythm2.x;
    col=mix(col,KL_MILK,rim);
    col=klFill(col,KL_GOLD,r-bead,0.019);
    col=klFill(col,KL_RED,r-0.117,0.011);
    return col+0.819*KL_GOLD*shine;
}


@fragment fn kilnFire(p:Ceramic)->@location(0) vec4f {
    let n=p.normal/max(0.01,length(p.normal));
    let v=normalize(vec3f(0.,0.,6.1)-p.at);
    let r=reflect(-v,n);
    let l=normalize(vec3f(-0.81,0.87,0.69));
    let lambert=satur(dot(l,n));
    let glow=pin(r.x+0.71,0.119)*smoothstep(0.07,0.47,r.y);
    let spec=pow(satur(dot(r,l)),39.);
    let fresnel=1.-satur(abs(dot(n,v)));
    let fill=0.17*satur(0.5+0.5*dot(n,vec3f(0.73,0.,0.61)));
    let key=0.16+fill+lambert*(0.913-0.311*p.firing.x)+0.29*p.firing.x;
    var paint=KL_LINE;
    let h=p.uv.z;
    let a=atan2(p.uv.x,p.uv.y+0.00001);
    let footprint=fwidth(p.uv);
    if p.code.y==1u {
        let cut=0.113+0.031*cos(5.*a+h*31.);
        let seal=pin(cos(12.*a)-cos((h*12.-f32(p.code.z)-0.5)*TAU),cut);
        let score=pin(sin(h*PI*12.),0.271)+0.331*seal;
        let ember=0.061+0.913*p.music.x+0.31*p.music.y;
        let raw=vec3f(0.713,0.231,0.091)+score*(KL_RED+KL_GOLD*0.731)*ember;
        let coat=smoothstep(h-0.119,h+0.131,1.391*p.firing.y-0.171);
        let design=klSample(a,h,p.music,footprint);
        // Between the twelve courses follow each individual band.
        // A treble run travels through the gilt just below the rim.
        let slip=sampleHistory(h,0.);
        let gilt=mix(KL_GOLD,KL_MILK,satur(0.5+0.5*cos(a*6.)));
        let gold=gilt*slip*(0.217+0.317*score+0.693*sq(cos(a*6.)))
            *(0.371+1.737*smoothstep(0.611,0.873,h));
        paint=mix(raw,design+gold,coat)*(0.94+0.061*cos(h*259.));
    } else if p.code.y==2u {
        paint=klWell(a,p.music.x);
    } else if p.code.x==1u {
        paint=KL_GOLD;
    }
    let highlight=KL_MILK*(0.293*glow+1.173*spec+0.279*fresnel*fresnel*fresnel);
    let edge=sq(pin(h*12.-f32(p.code.z)-0.5,0.051));
    let flare=KL_GOLD*(p.music.y*0.089+p.music.w*0.149);
    let shine=edge*p.firing.z*(0.27+1.17*p.music.w+0.91*p.music.y);
    let color=paint*key+highlight+flare+KL_GOLD*shine;
    return vec4f(color,1.);
}


@fragment fn kilnStudio(p:Pixel)->@location(0) vec4f {
    let t=s.special.y;
    let q=(p.uv*2.-1.)*s.view.xy/min(s.view.x,s.view.y);
    let wash=smoothstep(1.73,6.17,t);
    let swell=klState().split;
    let r=dot(q,q);
    let slide=0.031*sin(t*0.67)+s.stereo.x*0.031;
    let p0=turn(q,0.079*t+slide)*(1.23-0.21*wash+0.097*cos(t*0.39));
    let cell=fract(p0)-0.5;
    let square=abs(cell);
    let diagonal=0.707107*vec2f(square.x+square.y,abs(square.x-square.y));
    let star=min(max(square.x,square.y),diagonal.x);
    let edge=pin(star-0.271,0.013)+0.39*pin(star-0.189,0.019);
    let tile=0.119*edge+0.039*pin(max(square.x,square.y)-0.5,0.021);
    let corner=0.057*pin(max(diagonal.y,square.x),0.131);
    let green=vec3f(0.023,0.331,0.387);
    let wall=(0.013+corner+tile*(0.73+s.rhythm2.x))*green;
    let pool=pin(q.x,1.173)*pin(q.y+0.271,0.83);
    let pulse=pin(r-1.19-0.091*cos(t*0.811),0.391);
    let heat=0.167+0.053*s.rhythm.x+0.053*s.chord.w;
    let kiln=KL_RED*pin(q.y-0.593,0.411)*pin(q.x,0.839)*heat;
    let light=green*pool+KL_BLUE*pulse*(0.167+0.031*s.rhythm2.x);
    let col=KL_LINE*0.31+wall*(1.-swell*0.83)
        +kiln*(1.-wash*0.89)+light*(0.67-0.37*swell);
    return vec4f(col,1.);
}

// A second painting grows between the rings. Six opposing sprays
// open to the sound on their own side of the room.
struct KilnSpray {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) local:vec2f,
    @location(1) @interpolate(perspective,centroid) energy:vec3f,
    @location(2) @interpolate(flat) form:u32,
    @location(3) @interpolate(flat) red:f32,
}

fn klBlade(origin:vec2f,finish:vec2f,lean:f32,u:f32)->vec2f {
    let x=mix(origin.x,finish.x,u*(2.-u));
    let y=mix(origin.y,finish.y,u*u);
    let bend=sin(PI*u);
    return vec2f(x+lean*bend,y-0.19*bend+0.047*sin(TAU*u));
}

@vertex fn kilnSprout(@builtin(vertex_index) i:u32,@builtin(instance_index) j:u32)->KilnSpray {
    let t=s.special.y;
    let spray=j/12u;
    let piece=j%12u;
    let rowId=spray/2u;
    let rowL=f32(rowId);
    let side=select(-1.,1.,spray%2u==0u);
    let channel=(rowL+0.5)/6.;
    let stroke=f32(i/2u)/24.;
    let left=2.*f32(i%2u)-1.;
    let seed=0.409*s.special.z+0.719*f32(spray);
    let speed=0.31*rowL+0.267*side;
    let spread=smoothstep(5.89,10.71,t-speed)*(1.-smoothstep(14.17,18.57,t-0.31*speed));
    let aspect=s.view.x/s.view.y;
    let narrow=1.-smoothstep(0.971,1.719,aspect);
    let fit=min(aspect,2.291);
    let low=sin(seed+1.113*t);
    let stagger=f32((rowId+1u)%2u);
    let wide=vec2f(0.529+0.219*stagger,-0.749+0.257*rowL);
    let center=1.-smoothstep(0.49,2.61,abs(rowL-2.5));
    let tall=vec2f(0.457+0.239*center+0.059*stagger,
        -0.781+0.283*rowL);
    let aim=mix(wide,tall,narrow)+vec2f(0.021*low,0.019*low+0.021*side);
    let reach=vec2f(fit*aim.x,aim.y);
    let k=klState();
    let pitch=2.*rowL+1.;
    let mid=(pitch+0.5)/12.;
    let rise=vec3f(0.,mid*klDepth(mid,k)-1.14,0.);
    let projected=klProject(klAim(klLift(k,pitch)+rise,k),k);
    let root=projected.xy*vec2f(side*aspect,1.)/projected.w;
    let sway=(0.051+0.081*sin(t*0.737+seed))*fit;
    let u=select(1.,stroke,piece==0u);
    let sound=klHearing(channel,side,(u*spread*49.)+3.);
    var point=klBlade(root,reach,sway,u*spread);

    let next=klBlade(root,reach,sway,u*spread+0.01);
    let tangent=next-point;
    let n=vec2f(-tangent.y,tangent.x)/max(0.0001,length(tangent));
    var offset=left*n*(0.0087+0.0031*sound.x+0.0031*sound.y)*spread;
    var kind=0u;
    let bud=smoothstep(0.477,1.,spread);
    let size=bud*(0.689+0.23*sound.x+0.193*sound.y+0.167*sound.w)*min(1.,fit)*(1.-0.31*narrow);
    if piece==1u || piece==2u {
        kind=1u;
        let signum=select(-1.,1.,piece==1u);
        let reachAt=select(0.71,0.481,piece==1u);
        let anchor=klBlade(root,reach,sway,reachAt*spread);
        let curl=sin(PI*stroke);
        let radius=0.051*curl*(0.891+0.109*cos(stroke*PI*24.));
        let leaf=vec2f(left*radius+signum*0.069*curl,stroke*0.277);
        point=anchor+size*turn(leaf,-0.101+signum*1.19+0.227*low);
        offset=vec2f(0.);
    } else if piece>2u {
        kind=2u;
        let opening=0.237+0.091*sound.x+0.079*sound.y;
        let axis=(f32(piece)-7.)*opening;
        let spreadAngle=-0.337+0.177*low;
        let height=0.219+0.019*cos(f32(piece)*1.173)+0.031*cos(axis*2.);
        let width=0.047*sin(PI*stroke*0.869)*sin(PI*0.5*min(1.,(1.-stroke)*7.));
        let petal=vec2f(left*width,stroke*height);
        offset=turn(petal,axis+spreadAngle)*size;
    }
    let spot=point+offset;
    let clip=vec2f(side*spot.x/aspect,spot.y);
    let z=0.891-0.001*f32(piece)-0.007*rowL;
    let variety=sin(f32(spray)*2.41+0.135*s.special.z);
    return KilnSpray(vec4f(clip,z,1.),vec2f(left,stroke),sound.xyw,kind,variety);
}

@fragment fn kilnBlossom(p:KilnSpray)->@location(0) vec4f {
    let x=abs(p.local.x);
    let y=p.local.y;
    let edge=1.-smoothstep(0.69,1.,x);
    let vein=pin(x,0.131);
    let note=p.energy.x*0.37+p.energy.y*0.23+p.energy.z*0.39;
    let glaze=0.511+0.49*pin(p.local.x+0.311,0.43);
    var paint=mix(KL_GREEN,KL_BLUE,y);
    if p.form==2u {
        let tone=mix(KL_RED,KL_GREEN,smoothstep(0.37,0.73,p.red));
        paint=tone*(0.63+y*y*1.19)+KL_GOLD*vein*y*0.43;
        paint+=KL_MILK*pin(y-0.827,0.037)*0.731;
    }
    let ink=mix(KL_LINE,paint,edge);
    let fired=ink*glaze+KL_GOLD*vein*(0.337+note);
    return vec4f(fired*(0.63+note),1.);
}
