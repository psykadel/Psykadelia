// KLEIN. A phosphor screen rolls up and passes through itself.
// Each light follows a birth or death in the music-seeded Life grid.
const KL_VIOLET=vec3f(0.401,0.017,1.29);
const KL_ULTRA=vec3f(0.083,0.047,1.71);
const KL_BLUSH=vec3f(1.571,0.051,0.617);
const KL_POOL=vec3f(0.007,1.091,0.663);
const KL_ION=vec3f(0.007,1.37,1.751);
const KL_GLOW=vec3f(1.051,1.911,0.113);
const KL_HEAD=vec3f(1.539,1.873,1.13);

struct KlPlate {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) site:vec2f,
    @location(1) @interpolate(perspective,centroid) point:vec3f,
    @location(2) @interpolate(perspective,centroid) pulse:vec4f,
    @location(3) @interpolate(perspective,centroid) note:vec4f,
    @location(4) @interpolate(flat) phase:vec3f,
    @location(5) @interpolate(perspective,centroid) side:f32,
}

fn klBeat(age:vec4f,weight:vec4f,d:f32)->f32 {
    let x=15.9*(age-d);
    return dot(weight,vec4f(1.)/(1.+x*x));
}

@vertex fn klSurface(@builtin(vertex_index) i:u32,@builtin(instance_index) j:u32)->KlPlate {
    let t=s.special.y;
    let aspect=s.view.x/s.view.y;
    let wide=smoothstep(0.741,1.39,aspect);
    let first=smoothstep(3.1,10.1,t);
    let roll=smoothstep(6.7,12.6,t);
    let fold=smoothstep(10.3,16.3,t);
    let leave=smoothstep(17.1,25.1,t);
    let column=f32(i/2u);
    let index=vec2f(column,f32(j+i%2u));
    let uv=index/vec2f(128.,64.);
    let k=uv.x;
    let v=uv.y-0.5;
    let wheel=TAU*fract(s.wheel.y/8.);
    let detail=sampleDetail(k*127.,0);
    let tone=sampleHistory(k,0.);
    let lag=sampleHistory(k,abs(v)*357.+2.);
    let power=0.511*tone+0.311*lag+0.413*detail.z;
    let pan=tone*(detail.x-0.5);
    let kick=klBeat(s.marks[0],s.marks[1],abs(k-0.153)*0.84);
    let tap=klBeat(s.marks[2],s.marks[3],abs(v)*0.723);
    let hat=klBeat(s.marks[4],s.marks[5],(1.-k)*0.561);

    // First bring the upper and lower edges together. Keep the active
    // face towards the lens while the grid narrows into a pipe.
    let bend=0.11+roll*(TAU-0.11);
    let height=mix(8.47,17.7,roll);
    let width=mix(18.1,19.7,first);
    let a=v*bend;
    let glow=(0.477*power+0.271*kick+0.219*hat+0.211*tap+0.23*detail.y*tone);
    let r=height/bend+glow;
    let depth=r*cos(a)-height/bend*(1.-roll);
    let tube=vec3f(width*(k-0.5),r*sin(a)+pan*0.43,
                   depth+0.69*sin(k*8.13+0.69*t+v*3.57)*(1.-roll));

    // The two ends share a rim but face opposite ways. A reversal
    // of v negates sin(b) and preserves cos(b) on the shared rim.
    let u=k*TAU;
    let b=v*TAU;
    let c=cos(u);
    let h=sin(u);
    let radial=2.-c+glow*0.517*sin(0.5*u);
    let off=-sin(b)*radial;
    let x=3.*c*(1.+h)+select(-off,c*off,k<0.5);
    let y=8.*h+select(0.,off*h,k<0.5);
    let z=radial*cos(b);
    let p=mix(tube,vec3f(1.-y,x+0.81,z),fold);
    let yaw=0.093*sin(0.91*t+0.97*s.special.z)+0.451*sin(t*0.471)*fold;
    let tilt=0.127*cos(0.73*t)+0.37*first-0.54*fold+2.973*leave;
    let bank=0.031*sin(wheel+0.73)+0.163*first-0.273*fold-
                (1.-wide)*1.571;
    let side=turn(p.xz,yaw+0.057*s.stereo.x);
    let up=turn(vec2f(p.y,side.y),tilt);
    let q=vec3f(turn(vec2f(side.x,up.x),bank),up.y);
    let sz=min(1./mix(9.71,6.57,wide),aspect/mix(6.57,9.71,wide));
    let lens=sz*vec2f(1./aspect,1.)*(1.37-0.296*first-0.11*fold);
    let view=1.-q.z/37.;
    let clip=vec4f(q.xy*lens,view-0.231,view);
    let clock=fract((s.transport.x+s.transport.y)/6.);
    return KlPlate(clip,index,q,vec4f(kick,tap,hat,wheel),
                   vec4f(tone,lag,pan,detail.z),vec3f(roll,fold,clock),detail.y*tone);
}

// A little light leaks through the dividers between neighbouring
// phosphors, including the four corners of the twisted screen.
fn klNeighbour(site:vec2i,f:f32)->f32 {
    let x=u32(site.x)&127u;
    let y=select(u32(site.y),u32(63-site.y),x!=u32(site.x))&63u;
    let c=unpack4x8unorm(bands.relief[128u*y+x]);
    return mix(c.y,c.x,f);
}

@fragment fn klPhosphor(p:KlPlate)->@location(0) vec4f {
    let cell=vec2u(clamp(p.site,vec2f(0.),vec2f(127.,63.)));
    let c=unpack4x8unorm(bands.relief[cell.x+cell.y*128u]);
    let f=smoothstep(0.,1.,p.phase.z);
    let stamp=mix(c.yzw,c.xyz,vec3f(f));
    let alive=stamp.x;
    let ghost=(0.71*stamp.y+0.29*stamp.z)*(1.-alive);
    let birth=max(0.,alive-stamp.y);
    let local=fract(p.site)-0.5;
    let q=abs(local);
    let next=vec2i(sign(local));
    let horiz=klNeighbour(vec2i(cell)+vec2i(next.x,0),f);
    let vert=klNeighbour(vec2i(cell)+vec2i(0,next.y),f);
    let bleed=dot(vec2f(horiz,vert),q*q);
    let pixel=max(fwidth(p.site),vec2f(0.002));
    let d=max(q.x,q.y)+0.183*min(q.x,q.y)*min(q.x,q.y);
    let aa=clamp(max(pixel.x,pixel.y)*0.61,0.039,0.48);
    let tile=1.-smoothstep(0.41-aa,0.41+aa,d);
    let delta=p.site/vec2f(128.,64.)-0.5;
    let ring=satur(1.-2.*length(delta));
    let normal=cross(dpdx(p.point),dpdy(p.point));
    let surface=normal*inverseSqrt(0.0000000001+dot(normal,normal));
    let view=normalize(vec3f(0.,0.,37.)-p.point);
    let rim=1.-satur(abs(dot(surface,view)));
    let turnOn=smoothstep(0.,0.81,p.phase.x);
    let roll=sin(6.831*delta.x+p.pulse.w)+0.53*sin(delta.y*8.719+s.special.y);
    let pigment=satur(0.39+0.49*roll+0.47*p.note.z);
    let tide=p.pulse.x*0.791+p.pulse.y*0.631+p.pulse.z*0.491;
    let neon=mix(KL_POOL,KL_GLOW,pigment);
    let after=mix(KL_ULTRA,KL_BLUSH,satur(p.note.y+0.51*p.pulse.z));
    let hit=0.67*p.note.x+0.41*p.note.w+0.63*tide;
    let wall=0.31*p.note.x+0.71*p.note.y+0.61*p.note.w;
    let body=0.009+0.743*sq(rim)*turnOn+0.103*wall+0.091*tide;
    let split=satur(0.361*s.stereo.y+1.373*p.side);
    let sliver=pin(0.87-abs(dot(surface,vec3f(0.32,-0.71,0.61))),0.047);
    var ink=vec3f(0.0005,0.001,0.007)+body*mix(KL_VIOLET,KL_ION,pigment);
    ink+=KL_ION*(0.031+0.333*turnOn)*sliver;
    let lamp=mix(neon,KL_BLUSH,satur(0.021+sq(split)*1.371));
    let phosphor=mix(lamp,KL_HEAD,satur(birth*(0.51+0.33*hit)));
    let light=alive*phosphor*(0.871+0.971*hit+0.31*p.note.z)+
                      ghost*after*(0.473+0.591*wall);
    ink=ink*(0.49+0.313*tile)+light*(0.147+tile*0.853);
    ink+=tile*0.031*ring*neon+lamp*0.691*bleed;
    ink+=KL_BLUSH*split*0.27*rim;
    let fog=satur(0.54+0.181*p.point.z);
    return vec4f(ink*(0.511+0.731*fog),1.);
}

@fragment fn klSpace(p:Pixel)->@location(0) vec4f {
    let q=(p.uv-0.5)*s.view.xy/min(s.view.x,s.view.y);
    let now=sampleHistory(p.uv.x,0.);
    let past=sampleHistory(p.uv.x,17.+149.*p.uv.y);
    let pulse=0.51*now+0.73*past;
    let field=pin(length(q)-0.41,0.291);
    let sky=vec3f(0.001,0.001,0.004)+field*KL_VIOLET*(0.023+0.047*pulse);
    let uv=q*52.+vec2f(0.7*s.special.y,-1.91*s.special.y);
    let grain=seedAt(floor(uv));
    let delta=fract(uv)-0.5;
    let pixel=1.-smoothstep(0.049,0.179,max(abs(delta.x),abs(delta.y)));
    let dust=smoothstep(0.941,0.999,grain)*pixel;
    return vec4f(sky+dust*KL_ION*(0.093+0.91*pulse),1.);
}
