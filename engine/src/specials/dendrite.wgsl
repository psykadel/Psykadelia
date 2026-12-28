// Dendrite. Two independently charged profiles and the empty space
// between them share a live edge. A note travels away in both directions
// carrying the balance of the stereo field at the time it was heard.
const DE_CYAN=vec3f(0.013,0.819,1.793);
const DE_VIOLET=vec3f(1.231,0.019,0.887);
const DE_SUN=vec3f(1.971,0.561,0.061);
const DE_HOT=vec3f(1.927,1.891,1.491);

struct Discharge {
    t:f32, seed:f32, faces:f32, fusion:f32, width:f32, sweep:f32, ring:f32,
}

fn deAge()->Discharge {
    let t=s.special.y;
    let seed=s.special.z*1.183;
    let faces=smoothstep(1.67,7.27,t)*(1.-smoothstep(18.51,24.31,t));
    let fusion=smoothstep(7.91,13.17,t)*(1.-smoothstep(16.13,21.17,t));
    let width=s.view.x/s.view.y;
    let wave=smoothstep(0.,5.17,t)*(1.-smoothstep(21.31,26.73,t));
    let ring=smoothstep(10.27,14.11,t+0.193*s.chord.w);
    return Discharge(t,seed,faces,fusion,width,wave,ring);
}

fn deScale(w:f32)->f32 {
    return min(1.,w*1.117);
}

// Fit a single contour from the crown down to the throat. Articulation
// opens the gap between the lips without displacing the forehead.
fn deCheek(y:f32,side:f32)->f32 {
    let pan=1.+0.67*side*s.diction.w;
    let jaw=s.lead.w*s.lead.z*pan;
    let z=y+jaw*0.071*(1.-smoothstep(-0.259,-0.151,y));
    let brow=0.183+0.341*smoothstep(0.37,1.131,z);
    let bridge=0.073*(1.-smoothstep(0.171,0.273,z));
    let tip=0.179*(1.-smoothstep(-0.083,0.223,z));
    let nose=0.143*(1.-smoothstep(-0.1,-0.031,z));
    let mouth=0.067*pin(z+0.177,0.033)+0.063*pin(z+0.269,0.047);
    let chin=0.043*pin(z+0.341,0.047)-0.027*pin(z+0.427,0.081);
    let neck=0.379*(1.-smoothstep(-0.723,-0.443,z))-0.219*(1.-smoothstep(-1.131,-0.79,z));
    return brow+bridge-tip+nose-mouth+chin+neck;
}

fn deSpine(y:f32,h:Discharge)->f32 {
    let v=y*7.13+h.seed;
    let bow=0.113*sin(v*0.719+h.t)+0.081*sin(1.53*v-0.793*h.t);
    let fork=0.057*sin(v*3.73+1.71*h.t)+0.027*sin(9.27*v-2.31*h.t);
    let bend=(bow+fork)*(1.-h.faces*0.973);
    return deScale(h.width)*(1.-h.ring)*(bend+0.073*s.stereo.x+0.037*s.lead.z*s.diction.w);
}

fn deFront(y:f32,side:f32,h:Discharge)->f32 {
    let pulse=0.113*s.stereo.y+0.037*s.chord.y;
    let shape=deCheek(y,side)+pulse+0.081+0.073*cos(h.seed+h.t*0.719);
    let jag=0.023+0.019*sin(17.*y+0.719*h.t);
    let key=12.*fract(select(0.5-0.25*y,0.25*y,side>0.));
    let a=u32(key)%12u;
    let b=(a+1u)%12u;
    let pitch=mix(s.notes[a/4u][a%4u],s.notes[b/4u][b%4u],smoothstep(0.,1.,fract(key)));
    let flare=0.079+0.047*s.rhythm.x;
    let stop=(0.287+0.061*s.chord.y+flare*pitch)*h.faces+0.071;
    let front=mix(jag,shape,h.faces);
    return deScale(h.width)*mix(front,stop,h.ring);
}

fn deTint(side:f32,h:Discharge)->vec3f {
    let right=side>0.;
    let violet=select(DE_CYAN,DE_VIOLET,right);
    let amber=mix(DE_SUN,DE_HOT,satur(0.31*s.chord.w));
    let after=mix(vec3f(0.137,0.047,1.97),vec3f(0.117,1.41,0.391),0.5+0.5*side);
    return mix(mix(violet,after,h.ring),amber,h.fusion*0.95);
}

// Fold the two charged edges into one pupil. Both endpoints of every
// branch and both sides of the resin sheet share this projection.
fn deTurn(p:vec2f,radius:f32,outward:f32,side:f32,h:Discharge)->vec2f {
    let phi=0.5*PI*p.y;
    // Close the seam on the vertical axis before gathering the inner
    // sheet into the pupil. Otherwise the two poles open into gaps.
    let seal=smoothstep(14.11,17.61,h.t);
    let x=mix(p.x,side*cos(phi)*radius,h.ring);
    let y=mix(p.y,radius*sin(phi),h.ring);
    let delta=(h.ring-seal)*(p.y-radius*sin(phi))*(1.-outward);
    let cycle=0.061*sin(s.wheel.x*TAU/16.);
    let angle=(1.331+cycle)*smoothstep(14.13,23.91,h.t);
    return turn(vec2f(x,y+delta),angle);
}

// Lay two half sheets against their shared edge. Sampling the contour
// in the vertex pass keeps the narrow peaks attached as the jaws move.
struct Coating {
    @builtin(position) pos:vec4f,
    @location(0) uv:vec4f,
    @location(1) charge:vec4f,
    @location(2) dye:vec3f,
}

@vertex fn dendriteFilm(@builtin(vertex_index) vi:u32,
                        @builtin(instance_index) j:u32)->Coating {
    let h=deAge();
    let side=select(-1.,1.,(j&1u)==1u);
    let y=f32(vi/2u)/192.-1.;
    let band=satur(0.5+0.5*y);
    let high=sampleDetail(127.*band,0);
    let own=1.+0.973*side*(high.x*2.-1.);
    let current=satur(sampleHistory(band,0.)*own);
    let left=deSpine(y,h);
    let gap=deFront(y,side,h);
    let onEdge=left+gap*side;
    let far=select(left,h.width*1.41*side,j>=2u);
    let x=select(onEdge,far,vi%2u==1u);
    let radius=h.width+1.113;
    let r=select(gap,select(0.,radius,j>=2u),vi%2u==1u);
    let out=select(0.,1.,j>=2u && vi%2u==1u);
    let spot=deTurn(vec2f(x,y),r,out,side,h);
    let q=vec2f(spot.x/h.width,spot.y);
    let charge=vec4f(current,h.faces,h.fusion,satur(high.z*own));
    let glow=vec4f(sampleHistory(band,0.),h.faces,h.fusion,high.z);
    let join=j<2u && vi%2u==1u;
    let center=mix(vec3f(0.137,0.031,0.371),DE_SUN,h.fusion);
    let cusp=smoothstep(0.913,1.,abs(y))*h.ring;
    let tint=mix(deTint(side,h),DE_CYAN,cusp*0.731);
    let dye=select(tint,center,join);
    let across=select(side,select(0.,side*2.,j>=2u),vi%2u==1u);
    let uv=vec4f(mix((x-onEdge)*side,r-gap,h.ring),y,across,h.ring);
    return Coating(vec4f(q,0.9,1.),uv,select(charge,glow,join),dye);
}


fn dePrism(y:f32,edge:f32,r:f32,spark:f32,dye:vec3f)->vec3f {
    let spin=s.wheel.x*TAU/8.;
    let rays=sin(49.*PI*y+1.17*cos(17.*PI*y+1.71*r)+2.*r);
    let rift=cos(23.*PI*y-2.3*r+spin);
    let web=sin(13.*PI*y+11.*r+1.37*rift);
    let slit=0.43+0.19*s.lead.w*s.lead.z-0.103*s.rhythm.z;
    let inner=smoothstep(slit-0.027,slit+0.027,r);
    let rim=pin(r-slit-0.027,0.029);
    let focus=smoothstep(0.03,0.35,r);
    let fibril=sq(0.47+focus*(0.253*rays+0.19*rift+0.087*web));
    let heat=0.203+spark*0.437;
    let blue=vec3f(0.071,0.173,1.917);
    let iris=mix(dye,blue,0.37+0.33*rift);
    let fire=DE_SUN*(rim+pin(r-0.693,0.137)*fibril);
    let strand=iris*(0.133+1.97*fibril)*inner;
    let well=pin(r-0.071,0.137)*blue*0.177;
    return (fire+strand+well)*heat*edge;
}

@fragment fn dendriteGround(p:Coating)->@location(0) vec4f {
    let y=p.uv.y;
    let d=p.uv.x;
    let charge=p.charge;
    let u=abs(d);
    let inner=1.-smoothstep(-0.0037,0.0037,d);
    let near=pin(u,0.29);
    let amber=inner*charge.y*(0.009+0.067*charge.z)*(1.-p.uv.w);
    let shade=vec3f(0.002,0.003,0.019)+p.dye*0.019*(1.-inner);
    let life=charge.x+0.59*charge.w;
    let highlight=pin(u,0.0043+0.0031*life);
    let etch=0.5+0.5*cos(51.*d+cos(11.*y)+s.special.y*2.17);
    let edge=p.dye*pin(u,0.051)*(0.113+0.271*life);
    let light=p.dye*near*(0.067+0.047*etch+0.153*life);
    let color=shade+edge+light+amber*DE_SUN+DE_HOT*highlight*(0.271+1.19*life);
    // When the two surfaces reach the same hue, the result between
    // them becomes opaque. A moving line of reflections crosses it.
    let x=clamp(p.uv.z,-1.,1.);
    let nx=abs(x);
    let depth=sqrt(max(0.,1.-x*x));
    let roll=0.137*sin(s.special.y*0.917)+0.119*s.stereo.x;
    let center=clamp(x+roll,-1.,1.);
    let front=pin(center+0.37,0.113)+0.31*pin(center-0.813,0.17);
    let edgeLight=pin(nx-0.793,0.035);
    let curve=cos(9.13*y)*0.031;
    let caustic=pin(x-0.47+curve,0.037+0.049*life);
    let f=depth*9.7-y*31.+s.special.y*1.39;
    let gold=0.231+0.31*depth+0.13*sin(f)*sin(f);
    let flame=DE_SUN*(0.173+0.19*front+0.49*life);
    let streaks=DE_HOT*(0.053*edgeLight+0.17*front+0.317*caustic)*gold;
    let glow=(streaks+flame)*(0.71+0.29*charge.y);
    let turned=color+inner*charge.z*glow*(1.-p.uv.w);
    let pupil=smoothstep(-0.129,0.,d);
    let eclipse=turned*pupil+vec3f(0.003,0.007,0.023)*(1.-pupil);
    var result=mix(turned,eclipse,p.uv.w);
    if d<0. && p.uv.w>0.17 {
        let open=smoothstep(0.17,0.979,p.uv.w);
        result+=dePrism(y,inner,nx,life,p.dye)*open;
    }
    return vec4f(result,1.);
}

// Make every shared vertex take the same path. The travelling signal
// modulates thickness and light, leaving the junctions continuous.
fn deLink(q:vec2f,side:f32,h:Discharge)->vec2f {
    let x=q.x;
    let y=q.y;
    let gap=deFront(y,side,h);
    let start=deSpine(y,h)+side*gap;
    let u=side*1.57+0.731*h.t+h.seed;
    let curl=0.103*sin(9.*x+1.11*y+u)+0.169*cos(5.*x-1.17*y-u);
    let fracture=0.037*sin(11.7*y+13.*x+u*0.731)+0.011*cos(31.*x-21.*y-u);
    let w=y+sin(x*PI)*(curl+fracture);
    let reach=h.width+1.113;
    let a=deTurn(vec2f(start,w),gap,0.,side,h);
    let b=deTurn(vec2f(h.width*side*1.19,w),reach,1.,side,h);
    return mix(a,b,x);
}

struct Dendrite {
    @builtin(position) pos:vec4f,
    @location(0) local:vec2f,
    @location(1) @interpolate(flat) light:vec3f,
    @location(2) @interpolate(flat) length:f32,
}

@vertex fn dendriteTrace(@location(0) line:vec4f,@location(1) route:vec4f,
                         @builtin(vertex_index) i:u32)->Dendrite {
    let h=deAge();
    let band=route.x;
    let age=route.y;
    let mass=route.z;
    let side=route.w;
    let delay=1.+age*0.731;
    let old=detailHistory(band,delay);
    let live=sampleDetail(band*127.,0);
    let now=sampleHistory(band,0.);
    let then=sampleHistory(band,delay);
    let own=1.+0.951*side*(live.x*2.-1.);
    let memory=1.+0.913*side*(old.x*2.-1.);
    let direct=satur((now+0.391*live.z)*own);
    let trail=satur((then+0.67*old.z)*memory);
    let voice=direct+0.73*trail;
    let arc=0.31+smoothstep(0.,12.,mass)*0.81;
    let race=0.079*cos(h.t*1.3+band*15.7+h.seed)-0.177;
    let grow=1.-smoothstep(0.119,0.433,line.z-h.sweep-0.157*direct-race);
    let weight=0.719+1.33*band;
    let surge=0.27*live.y+(0.57*direct+0.913*trail)*weight;
    let joint=smoothstep(0.861,1.,abs(line.w))*h.ring;
    let dye=mix(deTint(side,h),DE_CYAN,joint*0.711);
    let light=mix(dye,DE_HOT,satur(0.13*arc+0.431*surge));
    let power=0.067+0.491*arc+surge*1.37;

    let a=deLink(line.xy,side,h);
    let b=deLink(line.zw,side,h);
    let length0=max(0.00001,length(b-a));
    let tangent=(b-a)/length0;
    let axis=vec2f(-tangent.y,tangent.x);
    let reach=select(0.,1.,i>1u);
    let lateral=2.*f32(i%2u)-1.;
    let width=0.00131+0.00017*mass+0.0027*voice*weight;
    let pad=width+1.61/s.view.y;
    let shift=pad*(2.*reach-1.);
    let q=mix(a,b,reach)+axis*lateral*pad+tangent*shift;
    let clip=vec2f(q.x/h.width,q.y);
    let position=vec4f(select(vec2f(1.1),clip,grow>0.019),0.73-0.007*mass,1.);
    let field=vec2f(lateral,reach*length0/pad+shift/pad);
    let flash=pin(age-8.-0.51*f32(route.z),5.17)*live.z;
    let col=(light*power+DE_HOT*flash)*grow*(width/pad)*1.17;
    return Dendrite(position,field,col,length0/pad);
}

@fragment fn dendriteResin(p:Dendrite)->@location(0) vec4f {
    let dx=max(0.,max(-p.local.y,p.local.y-p.length));
    let r=dot(vec2f(dx,p.local.x),vec2f(dx,p.local.x));
    // A trunk and several tips can meet within one pixel. Let each
    // new discharge absorb some of the light behind it. The composite
    // stays bounded even if a whole branch points into the viewer.
    let glow=p.light*(1.-smoothstep(0.031,0.879,r));
    let peak=max(glow.r,max(glow.g,glow.b));
    return vec4f(9.*glow,peak)/(9.+peak);
}
