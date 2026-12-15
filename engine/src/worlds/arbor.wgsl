// Arbor • an expanding tree of light. The spectrum walks out and back
// along a binary tree. Each branch has the same address in the wire and
// particle drawings. The treetop reacts later than the trunk because the
// strike is travelling through it, not because analysis waits.
struct Sap { foot:vec2f, turn:f32, wave:f32, bloom:f32, swing:f32, shape:f32, kick:f32 }
fn sapling()->Sap{
    let t=s.orbit.x;
    let beat=TAU*fract(s.wheel.z/8.);
    let spin=0.039*sin(0.29*t)+0.071*s.pose.x;
    let air=0.071*sin(beat)+0.061*s.poise.x;
    let base=vec2f(0.03*sin(0.511*t),-0.301+0.019*s.pose.y);
    let shape=0.041*cos(2.473*edition(37.));
    let bloom=0.971+0.087*s.poise.z+0.063*s.chapter.w;
    let swing=0.163*cos(0.389*t+0.21)+0.099*s.stereo.x;
    return Sap(base,spin,air,bloom,swing,shape,s.chapter.w);
}
struct Bough { loc:vec3f, aim:f32, length:f32, tag:f32 }
fn firstBough(h:Sap)->Bough{
    return Bough(vec3f(h.foot,0.),h.wave,0.438*h.bloom,1.);
}
fn branchChild(h:Sap,b:Bough,k:f32,side:f32)->Bough{
    let tag=b.tag*2.+0.5+0.5*side;
    let gene=fract(tag*0.61803399+0.073*edition(37.));
    let wind=h.wave+0.113*sin(0.617*s.orbit.x+0.74*k+0.091*tag);
    let arch=select(0.513+0.274*gene,0.639+h.shape,k<0.5);
    let aim=0.781*b.aim+side*arch+wind+0.096*h.swing;
    let length=b.length*(0.741+0.061*(gene-0.5)+h.shape*0.37);
    let z=0.941*(gene-0.5);
    let vec=vec3f(sin(aim),cos(aim),z);
    return Bough(b.loc+vec*length,aim,length,tag);
}
fn branchProject(p:vec3f,h:Sap,r:f32)->vec3f{
    let xz=turn(p.xz,h.swing);
    let hit=radialWake(r);
    let plane=vec2f(1.351*xz.x,p.y);
    let wind=vec2f(0.117*h.wave*r,0.023*h.kick+0.037*hit*r);
    let point=plane*(1.+0.043*hit+0.17*xz.y)+wind;
    return vec3f(turn(point,h.turn),xz.y);
}
fn arborFold(x:f32,z:f32,note:f32)->Fold{
    let h=sapling();
    let signX=select(-1.,1.,x>=0.);
    let u=abs(x);
    // 31 edges in each half-tree. Enter a child, visit its two
    // subtrees, then return along the same edge.
    var span=62.;
    var walk=span*u;
    var side=signX;
    var b=firstBough(h);
    var hit=b.loc;
    var age=0.;
    for(var i=0;i<5;i++){
        let branch=branchChild(h,b,f32(i),side);
        let step=satur(min(walk,span-walk));
        hit=mix(b.loc,branch.loc,step);
        age=(f32(i)+step)*0.111;
        if step<1. || i==4{break;}
        span=(span-2.)*0.5;
        walk-=1.;
        let right=walk>=span;
        side=select(-1.,1.,right)*signX;
        walk-=select(0.,span,right);
        b=branch;
    }
    let p=branchProject(hit,h,age);
    let gust=cos(0.71*s.orbit.x+31.*u-1.89*z);
    let reach=0.61+0.39*gust;
    let change=vec2f(signX*(0.173*z+0.31*note),0.271*z+0.491*note);
    let tip=p.xy+change*(0.21+age)*(0.841+0.31*reach);
    return Fold(tip,0.146+0.226*reach+0.091*p.z,7.73*u+3.8*z+reach);
}
fn arborOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let h=sapling();
    let theta=TAU*u;
    let r=0.397+0.419*k+0.057*cos(6.*theta-0.381*s.orbit.x)+0.083*note;
    let point=vec2f(1.47*cos(theta),0.931*sin(theta))*r;
    return turn(point+vec2f(scatter,0.109),h.turn);
}
fn arborDust(v:u32,id:u32)->Gem{
    let h=sapling();
    let t=s.orbit.x;
    let a=random(id+787u);
    let b=random(id+1631u);
    let c=random(id+2339u);
    let d=random(id+29000u);
    let e=random(id+70010u);
    let f=random(id+42103u);
    let key=id*747796405u+2891336453u;
    let root=(id%13u)<2u;
    let leaf=(id%13u)>8u;
    let extent=select(9.,6.,root);
    let cut=select(0.271+0.729*a,a,leaf);
    let depth=select(floor(extent*sqrt(a)),8.,leaf);
    var parent=firstBough(h);
    var child=parent;
    for(var i=0u;i<9u;i++){
        let side=select(-1.,1.,((key>>i)&1u)!=0u);
        child=branchChild(h,parent,f32(i),side);
        if f32(i)>=depth{break;}
        parent=child;
    }
    let u=select(b,0.77+0.23*b,leaf);
    let x=(depth+u)/extent;
    let level=height(127.*satur(0.911*x+0.079*cut),0);
    let energy=radialWake(x);
    let loc=mix(parent.loc,child.loc,u);
    let flutter=0.23*sin(13.1*e+t*0.613);
    let leafSpread=select(0.,0.044+0.041*level+0.067*energy,leaf);
    let drift=select(0.,pow(c,6.)*0.173,leaf);
    let width=child.length*0.099+0.002+leafSpread+drift;
    let grain=width*vec3f(cos(TAU*f),sin(TAU*f)+flutter,d-0.5)*sqrt(e);
    var pos=loc+grain;
    if root{
        pos.y=-0.541-(pos.y-h.foot.y)*0.391;
        pos.x*=1.07;
    }
    let p=branchProject(pos,h,x);
    let green=vec3f(0.031,1.393,0.619);
    let jade=vec3f(0.017,0.517,1.769);
    let amber=vec3f(1.819,0.727,0.067);
    let ruby=vec3f(1.769,0.033,0.197);
    let ink=mix(jade,green,0.489+0.477*sin(3.1*p.x-t*0.371));
    let crown=mix(amber,ruby,0.511+0.471*cos(5.*p.y+1.13*p.x+t*0.473+0.041*child.tag));
    let autumn=0.5+0.49*cos(0.37*t+1.74*edition(37.));
    let tint=mix(ink,crown,satur(smoothstep(0.29,1.1,x+0.317*energy)*autumn+0.183*select(0.,1.,leaf)));
    let blaze=pow(f,11.);
    let dim=select(1.,1.07,root);
    let focus=0.93-0.71*abs(p.z+0.093);
    let shine=0.71+0.29*cos(17.*d+t*1.231);
    let strength=(0.264+0.451*level+0.534*energy+0.418*blaze)*shine*focus*dim;
    let size=2.319+2.174*blaze+0.811*energy+0.559*level;
    return cloudLight(v,p,tint,size,strength*worldWeight(37.));
}
fn trunkLight(p:vec2f,h:Sap,t:f32)->vec3f{
    let y=p.y-h.foot.y;
    let u=satur(-y/0.24);
    let width=0.063+0.053*sq(2.*u-1.);
    let x=p.x-h.foot.x*(1.-u)+0.017*sin(TAU*u+0.619*t);
    let beam=1.-smoothstep(0.031,0.123,abs(y+0.123)-0.117);
    let curl=sin(117.*x+1.79*sin(16.1*y+0.171*t)+0.431*t);
    let channel=pin(curl,0.23);
    let skin=vec3f(0.057,0.119,0.281)+vec3f(0.037,0.919,0.871)*channel;
    let gold=vec3f(1.49,0.471,0.097)*pin(abs(x)-width,0.009);
    return (skin*pin(x,width*0.571)+0.469*gold)*(0.69+0.791*h.kick)*beam;
}
// The chromatic wheel grows petals under the notes of a chord. The
// silhouette opens as the singer ascends, then collapses to a golden seed.
fn heartwood(p:vec2f,h:Sap,t:f32)->vec3f{
    let sway=h.wave*0.77+0.081*h.swing;
    let hub=h.foot+vec2f(sway,0.377+0.049*s.melody.x+0.053*h.kick);
    let d=p-hub;
    let r=length(d);
    let radius=0.089+0.038*s.lead.z+0.014*s.melody.z+0.024*h.kick;
    let halo=pin(r,0.122+0.061*h.kick);
    var color=vec3f(0.251,0.073,0.039)*halo;
    if r<0.36{
        let a=atan2(d.y,d.x)+0.283*t-0.56*h.swing;
        let u=fract(a/TAU)*12.;
        let i=u32(floor(u))%12u;
        let chroma=s.notes[i/4u][i%4u];
        let key=satur(1.93*chroma);
        let phase=fract(u)-0.5;
        let lobe=1.-4.*phase*phase;
        let light=sin(21.79*r+3.*a-t*0.813);
        let edge=radius*(0.81+(0.19+0.663*key)*lobe);
        let relief=satur((edge-r)/radius);
        let glow=0.271+0.621*key;
        let fillet=pin(r-edge,0.0037)+0.34*pin(r-edge,0.012);
        let thread=pin(abs(phase)-0.5*lobe*(1.-relief),0.051);
        let petal=vec3f(0.071,0.613,1.381);
        let seed=vec3f(1.793,0.693,0.073);
        let shell=mix(petal,seed,smoothstep(0.11,0.56,0.23*light+relief));
        let nectar=pin(r,0.037+0.011*h.kick);
        let core=1.-smoothstep(0.291,0.36,r);
        color+=core*shell*glow*(fillet+smoothstep(0.,0.18,relief)*(0.22+0.79*thread+0.31*light));
        color+=core*(seed*nectar*(0.77+0.91*s.kit.x)+vec3f(0.931)*sq(nectar));
    }
    return color;
}
@fragment fn arbor(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,32u);
    if q.gain<=0.{return vec4f(0.);}
    let h=sapling();
    let t=s.orbit.x;
    let p=turn(q.p,-h.turn);
    let a=p-vec2f(0.,0.261);
    let cloud=weaveCloud(3.071*a+vec2f(-0.137*t,0.));
    let r=length(a);
    let theta=atan2(a.y,a.x);
    let ring=pin(r-0.617,0.006)+0.57*pin(r-0.649,0.0037);
    let rays=sin(39.*theta+1.19*sin(7.*theta-0.031*t));
    let body=pin(r-0.477,0.283);
    let halo=vec3f(0.079,0.017,0.121)*body*(0.61+0.41*cloud+0.123*rays);
    let sky=vec3f(0.009,0.011,0.061)*sq(0.319+cloud);
    let brass=vec3f(0.261,0.077,0.035)*ring;
    let stars=dust(p*13.79+vec2f(0.113*t,0.09*t),t)*vec3f(0.167,0.471,0.917);
    return expose(q,sky+halo+stars+brass+trunkLight(p,h,t)+heartwood(p,h,t));
}
