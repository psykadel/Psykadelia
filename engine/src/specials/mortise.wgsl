// Mortise. Draw a six-way burr apart, pass through the empty joint
// and watch a second set of timbers close around the light. The mesh
// stores each shaft axis and a signed pull in its release order.
const MO_GOLD=vec3f(1.689,0.827,0.153);
const MO_IVORY=vec3f(1.81,1.481,0.827);
const MO_AQUA=vec3f(0.091,1.63,1.471);
const MO_HEAT=vec3f(1.891,0.197,0.043);
const MO_MOSS=vec3f(0.0061,0.041,0.047);
const MO_SHADOW=vec3f(0.017,0.0031,0.011);

struct MoTimber {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) wood:vec3f,
    @location(1) @interpolate(perspective,centroid) point:vec3f,
    @location(2) @interpolate(flat) normal:vec3f,
    @location(3) @interpolate(flat) grain:vec3f,
    @location(4) @interpolate(flat) music:vec4f,
    @location(5) @interpolate(flat) slide:vec4f,
    @location(6) @interpolate(perspective,centroid) shade:f32,
}

struct MoPose {
    turn:mat3x3f,
    draw:f32,
    key:f32,
    span:f32,
    focus:vec2f,
    scale:f32,
    depart:f32,
}

const MO_FOCAL=4.23;

fn moRail(j:u32)->mat3x3f {
    var a=array<u32,6>(0u,2u,1u,1u,0u,2u);
    var d=array<i32,6>(1,-2,-3,-1,2,3);
    let line=moBasis(a[j]);
    let origin=moBasis((a[j]+1u)%3u)*select(-1.,1.,j>2u);
    let direction=moBasis(u32(abs(d[j])-1))*sign(f32(d[j]));
    return mat3x3f(origin,direction,line);
}

fn moReach(dir:vec3f,center:vec3f,halfSize:vec3f)->f32 {
    return dot(dir,center)+dot(abs(dir),halfSize);
}

fn moField()->vec2f {
    let aspect=s.view.x/s.view.y;
    return max(vec2f(aspect,1./aspect),vec2f(1.));
}

// Compute the four supporting planes of the moving assembly. Give a
// slider room just before it starts and ease back after it stops. The
// camera follows the sequence without jumping on individual attacks.
fn moFit(right:vec3f,up:vec3f,toward:vec3f,t:f32)->vec3f {
    let phase=min(t-1.071,24.91-t)/1.247;
    let x=right/moField().x;
    let y=up/moField().y;
    let z=toward/MO_FOCAL;
    var bounds=vec4f(0.);
    for(var k=0u;k<6u;k++) {
        let rail=moRail(k);
        let advance=smoothstep(-0.57,1.041,phase-f32(k));
        let center=0.25*rail[0]+rail[1]*(2.5*advance);
        let size=vec3f(0.25)+0.75*rail[2];
        let l=moReach(z-x,center,size);
        let r=moReach(z+x,center,size);
        let b=moReach(z-y,center,size);
        let a=moReach(z+y,center,size);
        bounds=max(bounds,vec4f(r,a,l,b));
    }
    let follow=1.-smoothstep(2.37,5.57,phase);
    let offset=(bounds.xy-bounds.zw)*0.491*follow;
    let reach=max(bounds.xy-offset,bounds.zw+offset);
    let height=1.11*max(reach.x,reach.y)+0.103;
    return vec3f(offset,height);
}

fn moStudy(i:u32)->MoPose {
    let t=s.special.y;
    let child=i>0u;
    let seed=0.513*s.special.z;
    let yaw=0.793-1.227*(1.-smoothstep(-2.19,7.7,t))
           +1.17*smoothstep(17.7,26.73,t)+0.149*sin(0.497*t+seed);
    let pitch=0.489+0.157*sin(t*0.719+seed)+0.071*s.pose.x;
    let roll=0.121*s.stereo.x+0.071*sin(t*0.451+seed);
    let right=vec3f(cos(yaw),0.,-sin(yaw));
    let front=vec3f(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch));
    let up=cross(front,right);
    let u=right*cos(roll)-up*sin(roll);
    let v=up*cos(roll)+right*sin(roll);
    let camera=transpose(mat3x3f(u,v,front));
    let nest=smoothstep(11.09,16.71,t);
    let away=smoothstep(12.87,18.67,t);
    let shrink=smoothstep(14.09,17.37,t);
    let fit=moFit(u,v,front,t);
    let beat=sin(TAU*fract(s.wheel.y));
    let key=(0.137+0.091*s.tone.x)*(1.+beat);
    let pull=select((t-1.071)/1.247,(24.91-t)/1.247,child);
    let draw=pull+0.039*beat;
    let root=exp2(2.*nest);
    let second=0.25*smoothstep(8.67,10.39,t);
    let third=0.0625*smoothstep(10.31,12.61,t)*(1.-shrink);
    let size=select(select(1.-away,second,child),third,i==2u);
    let scale=root*size;
    let depart=select(19.*away,0.,child);
    return MoPose(camera,draw,key,fit.z,fit.xy,scale,depart);
}

fn moBasis(axis:u32)->vec3f {
    return vec3f(select(0.,1.,axis==0u),select(0.,1.,axis==1u),select(0.,1.,axis==2u));
}

// Each slider only moves within its own time slot. The key has a little
// play even in a closed joint. Every other shoulder must wait its turn.
fn moRelease(c:MoPose,k:u32,note:f32,hit:f32)->f32 {
    let u=satur(c.draw-f32(k));
    let glide=smoothstep(0.,1.,u);
    let swing=glide*(1.-glide);
    let key=select(0.,c.key*(1.-glide),k==0u);
    let stress=min(0.79,0.47*note+0.49*hit);
    return (9.21+stress)*glide+3.41*swing*stress+key;
}

fn moAccord(k:u32)->vec4f {
    let mid=(f32(k)+0.5)/6.;
    let note=sampleHistory(mid,0.);
    let sides=sampleHistory(mid-0.049,0.)+sampleHistory(mid+0.049,0.);
    let edge=sampleDetail(mid*127.,0);
    let peak=0.57*note+0.217*sides;
    let lane=k/2u;
    let mark=dot(s.marks[2u*lane+1u],vec4f(1.)/(1.+21.*s.marks[2u*lane]));
    return vec4f(peak,0.63*edge.z+0.53*mark,(2.*edge.x-1.)*note,edge.y);
}

// Approximate the solid angle of adjacent timbers at each corner.
// Retracting one member lets light back into its neighbours' slots.
fn moShade(pos:vec3f,n:vec3f,k:u32,c:MoPose)->f32 {
    var shade=0.;
    for(var j=0u;j<6u;j++) {
        if j==k {continue;}
        let rail=moRail(j);
        let center=rail[0]+rail[1]*moRelease(c,j,0.,0.);
        let line=rail[2];
        let q=center+clamp(dot(pos-center,line),-3.,3.)*line-pos;
        let occlusion=1./(1.+0.27*dot(q,q));
        shade+=occlusion*satur(0.63+0.591*dot(q,n));
    }
    return 1./(1.+1.83*shade);
}

@vertex fn moTimber(@location(0) point:vec4i,@location(1) n:vec4f,@location(2) code:vec4u,
                @builtin(instance_index) i:u32)->MoTimber {
    let c=moStudy(i);
    let k=code.y;
    let axis=code.z;
    let d=f32(code.w)-3.;
    let pos=vec3f(point.xyz)*(8./32767.);
    let dir=moBasis(u32(abs(d))-1u)*sign(d);
    let music=moAccord(k);
    let pull=moRelease(c,k,music.x,music.y);
    let joint=pos+dir*pull;
    let shade=moShade(joint,n.xyz,k,c);
    let q=joint*(0.25*c.scale)+dir*c.depart;
    let coords=c.turn*q;
    let distance=1.-coords.z/(MO_FOCAL*c.span);
    let screen=(coords.xy/moField()-c.focus)/c.span;
    let clip=vec4f(screen,0.997*distance-0.061,distance);
    let local=vec3f(pos[axis],pos[(axis+1u)%3u],pos[(axis+2u)%3u]);
    let normal=vec3f(n[axis],n[(axis+1u)%3u],n[(axis+2u)%3u]);
    let wood=local-vec3f(0.,select(-1.,1.,k>2u),0.);
    let slide=vec4f(f32(k),f32(i),pull/10.,c.scale);
    return MoTimber(clip,wood,coords/c.span,c.turn*n.xyz,normal,music,slide,shade);
}

// A cut across the shaft shows tree rings. The figure on a long face
// is the same bundle of fibres seen almost edge-on.
fn moStock(p:MoTimber)->vec3f {
    let k=u32(p.slide.x);
    var lacquer=array<vec3f,6>(
        vec3f(0.773,0.241,0.047),vec3f(0.017,0.279,0.249),
        vec3f(0.393,0.073,0.137),vec3f(0.043,0.197,0.337),
        vec3f(0.673,0.081,0.019),vec3f(0.159,0.057,0.249));
    var second=array<vec3f,6>(
        vec3f(0.041,0.059,0.163),vec3f(0.083,0.389,0.313),
        vec3f(0.193,0.107,0.309),vec3f(0.183,0.321,0.571),
        vec3f(0.249,0.073,0.251),vec3f(0.037,0.127,0.177));
    let base=mix(lacquer[k],second[k],min(1.,p.slide.y));
    let q=p.wood;
    let shift=vec2f(0.17*sin(0.957*q.x+f32(k)),0.131*cos(0.51*q.x));
    let radius=length(q.yz+shift+vec2f(0.57,0.23));
    let veins=noise3(q*vec3f(0.557,3.7,3.7)+p.slide.x);
    let hair=noise3(q*vec3f(1.71,29.,29.));
    let rings=TAU*(radius*6.377+1.13*veins);
    let aa=1.-smoothstep(1.59,3.3,fwidth(rings));
    let heart=pow(0.51+0.49*sin(rings),3.);
    let sugar=0.531+0.57*veins+0.31*hair;
    return base*sugar*(1.-0.37*heart*aa);
}

fn moEtch(x:f32,w:f32,aa:f32)->f32 {
    return satur((w+aa-abs(x))/(2.*aa))*min(1.,1.39*w/aa);
}

// Shell rosette in each end, brass beads along the growth rings.
fn moCap(pos:vec2f,aa:f32,key:f32)->vec3f {
    let a=turn(pos,0.231*key);
    let theta=atan2(a.y,a.x+0.00001);
    let r=length(a);
    let box=max(abs(pos.x),abs(pos.y));
    let cut=cos(8.*theta);
    let petals=0.471+0.157*cut;
    let knot=moEtch(r-petals,0.021,aa)+moEtch(r-0.471+0.157*cut,0.021,aa);
    let ring=moEtch(r-0.73,0.033,aa)+moEtch(r-0.21,0.027,aa);
    let seal=moEtch(box-0.863,0.023,aa);
    let corners=moEtch(length(abs(pos)-0.69)-0.067,0.023,aa);
    let gem=1.-smoothstep(0.093-aa,0.093+aa,r);
    let pearl=moEtch(r-0.461,0.061,aa)*smoothstep(0.43,0.77,cut);
    return vec3f(satur(ring+seal+corners+knot),satur(pearl+gem),1.-smoothstep(0.69,0.731,r));
}

fn moSide(q:vec2f,aa:f32,fill:f32)->vec3f {
    let ends=abs(q.x);
    let a=abs(q.y);
    let brass=moEtch(ends-3.719,0.061,aa)+moEtch(ends-3.53,0.019,aa);
    let strap=moEtch(a-0.759,0.023,aa)+moEtch(a-0.839,0.013,aa);
    let mask=1.-smoothstep(3.431,3.49,ends);
    let bead=length(vec2f(fract(q.x*2.)-0.5,3.17*(a-0.583)));
    let studs=moEtch(bead-0.239,0.071,aa*3.);
    let chevron=abs(fract(q.x)-0.5);
    let centre=moEtch(chevron+a-0.41,0.031,aa);
    let slot=moEtch(abs(q.y)+0.731*chevron-0.129,0.107+0.097*fill,aa);
    let gold=satur(brass+mask*(strap+centre+studs));
    return vec3f(gold,slot*mask,(1.-smoothstep(0.331,0.391,a))*mask);
}

fn moGloss(n:vec3f,v:vec3f)->vec3f {
    let r=reflect(-v,n);
    let arc=pin(r.x+0.379*r.y+0.57,0.139);
    let panel=pin(r.y-0.631+0.19*r.z,0.093);
    let upper=pin(dot(r,normalize(vec3f(-0.397,0.77,0.41)))-1.,0.053);
    let back=pin(r.y+0.77,0.319);
    let gold=MO_IVORY*(0.431*arc+0.49*panel+0.991*upper);
    return gold+MO_AQUA*0.31*back;
}

@fragment fn moInlay(p:MoTimber)->@location(0) vec4f {
    let n=normalize(p.normal);
    let eye=normalize(vec3f(0.,0.,MO_FOCAL)-p.point);
    let grain=p.wood;
    let surface=abs(p.grain);
    let end=surface.x>0.9;
    let across=select(grain.y,grain.z,surface.y>surface.z);
    let uv=select(vec2f(grain.x,across),grain.yz,end);
    let along=satur(0.125*grain.x+0.5);
    let band=(p.slide.x+0.073+0.854*along)/6.;
    let spark=sampleDetail(band*127.,0);
    let live=sampleHistory(band,0.);
    let age=7.+131.*along;
    let lag=sampleHistory(band,age);
    let weight=p.music.x;
    let power=0.691*live+0.539*weight+0.673*lag;
    let aa=clamp(0.59*length(fwidth(uv)),0.005,0.217);
    let width=satur(0.79*s.stereo.y+0.33*p.music.w);
    let cap=moCap(uv,aa,p.slide.x+width);
    let side=moSide(uv,aa,power);
    let art=select(side,cap,end);
    let bevel=1.-smoothstep(0.891,0.977,max(surface.x,max(surface.y,surface.z)));
    let metal=max(art.x,bevel*0.31);
    let angle=0.557+0.211*s.stereo.x;
    let key=normalize(vec3f(-0.677+angle*0.219,0.871,0.417));
    let warm=satur(dot(n,key));
    let rim=satur(dot(n,normalize(vec3f(0.831,-0.327,-0.73))));
    let face=satur(dot(eye,n));
    let fresnel=pow(1.-face,4.);
    let gold=mix(MO_GOLD,MO_IVORY,0.19+0.431*p.slide.y);
    let growth=moStock(p)*(1.-0.61*art.z);
    let base=mix(growth,gold*(0.371+0.31*power),metal);
    let gloss=moGloss(n,eye);
    let shadow=0.113+0.89*satur(p.shade);
    let light=vec3f(0.29+0.919*warm)+rim*MO_AQUA*0.531;
    let coat=0.103+0.339*metal+0.439*fresnel;
    var color=shadow*(base*light+gloss*coat);
    color+=MO_IVORY*(0.147*bevel+0.239*fresnel)*warm;
    let flip=0.5+0.5*cos(PI*(p.slide.x+p.slide.y));
    let dye=mix(MO_HEAT,MO_AQUA,mix(flip,1.-flip,0.57*width*smoothstep(-0.1,0.1,uv.y)));
    let fire=power+p.music.y*0.79+0.591*spark.z+0.391*p.music.w;
    let flow=sin(13.17*along-TAU*fract(0.5*s.wheel.y)+p.music.z);
    let chase=0.71+0.29*flow;
    color+=dye*(0.171*metal+0.049+0.591*art.y)*chase*fire;
    color+=art.y*mix(dye,MO_IVORY,0.47)*(0.391+1.361*fire);
    return vec4f(color,1.);
}

@fragment fn moChamber(p:Pixel)->@location(0) vec4f {
    let t=s.special.y;
    let aspect=s.view.x/s.view.y;
    let q=(p.uv-0.5)*2.*vec2f(aspect,-1.)*max(1.,1.019/aspect);
    let reveal=smoothstep(4.91,10.71,t)*(1.-smoothstep(17.41,24.31,t));
    let r=length(q);
    let f=0.5+0.5*q.x/aspect;
    let lag=sampleHistory(f,17.+107.*satur(r));
    let mist=noise2(turn(q,0.19)*3.+vec2f(0.13*t,-0.17*t));
    let shade=mix(MO_MOSS,MO_SHADOW,smoothstep(-1.,1.,q.y));
    let velvet=shade*(0.231+0.37*mist);
    let blaze=pin(r,0.19+0.33*reveal);
    // The inner chamber turns indigo before the second joint catches
    // the light. Keep the little nested members legible at a distance.
    let blue=vec3f(0.119,0.107,0.777);
    let dusk=mix(MO_HEAT,blue,smoothstep(8.57,13.31,t));
    let behind=mix(dusk,MO_AQUA,smoothstep(14.91,19.37,t));
    let beam=pin(q.x+0.731*q.y-0.191*sin(0.731*t),0.381);
    let mote=dust(q*13.1+vec2f(0.17*t,0.53*t),t);
    let sweep=0.137*sin(0.317*t)+0.37*s.stereo.x;
    let phi=atan2(q.y,q.x+0.00001)+sweep;
    let age=s.marks[0];
    let pulse=(r-1.41*age)*4.31;
    let echo=dot(s.marks[1],vec4f(1.)/((1.+pulse*pulse)*(1.+4.11*age)));
    let flutes=sq(cos(4.*phi+0.17*lag));
    let urn=0.571+0.277*flutes+0.071*lag;
    let shimmer=0.31+0.59*noise2(4.*q+0.37*t);
    let petal=pin(r-urn,0.173)*shimmer;
    let rosette=behind*petal*(0.091+0.219*echo+0.157*lag);
    let light=behind*blaze*(0.157+0.311*lag+0.211*reveal+0.257*echo);
    let haze=MO_IVORY*(0.043*beam*(0.173+mist)+mote*(0.91+1.39*lag));
    return vec4f(velvet+light+haze+rosette,1.);
}

// Each cut draws out three fine wires. At the widest grouping the
// outer pair carry the left and right channels on opposite sides of
// the central wire. They come back together at the next joint.
struct MoWire {
    @builtin(position) pos:vec4f,
    @location(0) tone:vec3f,
    @location(1) edge:f32,
}

@vertex fn moFiligree(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->MoWire {
    let k=(i/3u)%6u;
    let layer=i/18u;
    let side=f32(i%3u)-1.;
    let c=moStudy(layer);
    let rail=moRail(k);
    let note=moAccord(k);
    let pull=moRelease(c,k,note.x,note.y);
    let tail=select(0.71,3.79,abs(dot(rail[1],rail[2]))>0.5);
    let axis=rail[1];
    let endPoint=c.scale*0.25*(rail[0]+axis*(pull-tail));
    let center=select(smoothstep(8.67,10.39,s.special.y),1.-smoothstep(14.09,17.37,s.special.y),layer==1u);
    let startPoint=mix(c.scale*0.25*rail[0],0.25*endPoint,center);
    let u=f32(v/2u)/52.;
    let rise=sin(PI*u);
    let key=(f32(k)+0.5+0.339*side)/6.;
    let old=sampleHistory(key,1.+137.*(1.-u));
    let stereo=detailHistory(key,1.+137.*(1.-u));
    let charge=old*(1.+side*(2.*stereo.x-1.));
    let w=satur(0.711*s.stereo.y+0.317*note.w);
    let split=0.071+0.219*w+0.107*note.x;
    let phase=TAU*(1.21*u-fract(0.25*s.wheel.y))+1.99*f32(k);
    let along=c.turn*(endPoint-startPoint);
    let guide=along.xy/max(0.003,length(along.xy));
    let normal=vec2f(-guide.y,guide.x);
    let hand=2.*f32(v&1u)-1.;
    let swerve=side*(split+0.171*charge)+0.173*note.z;
    let wave=0.103*(0.21+note.y)*cos(1.71*PI*u+s.special.y);
    let reach=smoothstep(2.31,6.93,pull)*smoothstep(0.,0.29,c.scale);
    let loose=select(1.-smoothstep(12.71,14.59,s.special.y),1.,layer==1u);
    let tension=reach*loose;
    let wind=(swerve*cos(phase)+wave)*rise*tension*c.scale;
    let centerline=c.turn*mix(startPoint,endPoint,u)+vec3f(normal*wind,0.);
    let z=1.-centerline.z/(MO_FOCAL*c.span);
    let course=(centerline.xy/moField()-c.focus)/c.span;
    let radius=tension*(0.49+0.211*note.x+0.43*charge+0.217*(1.-abs(side)));
    let offset=normal*hand*radius*2./s.view.xy*z;
    let pos=vec4f(course+offset,0.997*z-0.061,z);
    let wire=mix(MO_GOLD,MO_AQUA,0.5+0.5*side);
    let crest=pow(0.51+0.49*cos(2.*phase),7.);
    let color=wire*(0.227+0.61*charge+0.37*note.x)+MO_IVORY*(0.63+note.y)*crest;
    return MoWire(pos,color,hand);
}

@fragment fn moFlux(p:MoWire)->@location(0) vec4f {
    return vec4f(p.tone*(1.-0.41*satur(abs(p.edge))),1.);
}
