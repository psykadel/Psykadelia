// Meridian. Unwind a scrambled chart in twelve legal quarter turns.
// The same plates meet at the poles and close over the last seam.
@group(0) @binding(21) var mrLand:texture_2d<f32>;

const MR_PEARL=vec3f(1.451,1.991,1.911);
const MR_CYAN=vec3f(0.037,1.113,1.761);
const MR_GOLD=vec3f(1.917,0.879,0.149);
const MR_ROSE=vec3f(1.613,0.063,0.217);
const MR_INDIGO=vec3f(0.041,0.057,0.319);

struct MrView {
    aspect:f32,
    size:f32,
    zoom:f32,
    yaw:f32,
    tilt:f32,
    roll:f32,
    globe:f32,
    hits:vec3f,
}

fn mrPulse(i:u32)->f32 {
    let time=12.*(s.marks[i]-0.043);
    return dot(s.marks[i+1u],1./(1.+time*time));
}

fn mrCamera()->MrView {
    let t=s.special.y;
    let edition=0.37*s.special.z;
    let aspect=s.view.x/s.view.y;
    let size=min(1.,aspect);
    let hits=vec3f(mrPulse(0u),mrPulse(2u),mrPulse(4u));
    let globe=smoothstep(17.41,21.91,t);
    let orbit=1.-smoothstep(12.81,19.41,t);
    let pull=1.-smoothstep(0.31,3.97,t);
    let zoom=size*(0.509-0.027*pull+0.099*globe);
    let yaw=0.763-0.281*(t-18.)+orbit*0.317*sin(t*0.51+edition);
    let tilt=0.271+0.281*orbit*sin(0.411*t+1.73+edition)-0.241*globe;
    let roll=orbit*0.347*sin(t*0.371+edition)-0.319*globe+0.081*s.stereo.x;
    return MrView(aspect,size,zoom,yaw,tilt,roll,globe,hits);
}

fn mrOrient(q:vec3f,c:MrView)->vec3f {
    let az=turn(q.xz,c.yaw);
    let b=turn(vec2f(q.y,az.y),c.tilt);
    return vec3f(turn(vec2f(az.x,b.x),c.roll),b.y);
}

fn mrProject(p:vec3f,c:MrView)->vec4f {
    let d=1.-0.171*p.z;
    return vec4f(p.xy*vec2f(c.zoom/c.aspect,c.zoom),0.831*d-0.413,d);
}

// The two channels travel in opposite directions along the parallels.
// Keep live energy, two reflections and lateral position separate.
fn mrMusic(k:f32)->vec4f {
    let hit=sampleDetail(k*127.,0);
    let now=sampleHistory(k,0.);
    let tail=sampleHistory(k,17.+71.*k);
    let old=sampleHistory(k,117.+92.*k);
    return vec4f(now+0.49*hit.z,tail,old,now*(2.*hit.x-1.));
}

fn mrRound(q:vec3f)->vec3f {
    let a=q*q;
    return q*sqrt(1.-0.5*(a.yzx+a.zxy)+(1./3.)*a.yzx*a.zxy);
}

fn mrRotate(v:vec3f,axis:u32,trig:vec2f)->vec3f {
    var p=v;
    if axis==1u {p=v.yzx;}
    if axis==2u {p=v.zxy;}
    let w=vec3f(p.x,p.yz*trig.x+vec2f(-p.z,p.y)*trig.y);
    if axis==1u {return w.zxy;}
    if axis==2u {return w.yzx;}
    return w;
}

struct MrTile {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) normal:vec3f,
    @location(1) @interpolate(perspective,centroid) chart:vec3f,
    @location(2) @interpolate(perspective,centroid) uv:vec2f,
    @location(3) sound:vec4f,
    @location(4) @interpolate(flat) info:vec4f,
}

@vertex fn mrTurn(@location(0) point:vec4i,@location(1) normal:vec4f,
                  @location(2) code:vec4u)->MrTile {
    let c=mrCamera();
    let t=s.special.y;
    let p=vec3f(point.xyz)*(2./32767.);
    let id=code.z;
    let center=0.5*vec3f(vec3u(id>>4u,(id>>2u)&3u,id&3u))-0.75;
    let tile=(code.w&16u)!=0u;
    // Quantize the local coordinate back to the seven intervals of
    // the Blender master. Both sides now land on the same meridian.
    let q=round((p-center)*(7./0.242))/7.;
    let chart=mrRound(center+0.25*q);
    let loose=(1.-c.globe)*(0.016+0.057*c.hits.x+0.037*s.stereo.y);
    let end=select(0.631*p,1.253*chart,tile);
    var v=mix(p,end,c.globe)+center*loose;
    var n=mix(normal.xyz,chart,select(0.,c.globe,tile));
    let moves=clamp((17.31-t)*0.749,0.,12.);
    let whole=u32(moves);
    let axis=whole%3u;
    let accent=c.hits[axis];
    let weight=fract(moves);
    let f=weight-0.087*accent*sin(PI*weight);
    let angle=0.5*PI*smoothstep(0.069,0.931,f);
    let partial=vec2f(cos(angle),sin(angle));
    let mask=code.y|((code.w&15u)<<8u);
    var moving=0.;
    for(var i=0u;i<12u;i++) {
        if i>whole {break;}
        if (mask & (1u<<i))==0u {continue;}
        var r=vec2f(0.,1.);
        if i==whole {
            r=partial;
            moving=sin(2.*angle);
        }
        if (i&1u)!=0u {r.y=-r.y;}
        v=mrRotate(v,i%3u,r);
        n=mrRotate(n,i%3u,r);
    }
    let pos=mrProject(mrOrient(v,c),c);
    let sound=mrMusic(satur(0.5+0.583*pos.y/(pos.w*c.size)));
    let unit=abs(normal.xyz);
    let uv=unit.x*q.yz+unit.y*q.zx+unit.z*q.xy;
    let info=vec4f(c.globe,select(0.,1.,tile),moving,f32(code.x));
    return MrTile(pos,mrOrient(n,c),chart,uv,sound,info);
}

fn mrLine(d:f32,w:f32)->f32 {
    let b=0.57*fwidth(d);
    let den=w*w+b*b;
    return w*sqrt(den)/(d*d+den);
}

@fragment fn mrChart(v:MrTile)->@location(0) vec4f {
    let ball=v.info.x;
    let along=v.info.z;
    let sound=v.sound;
    let n=normalize(v.normal);
    let light=dot(n,vec3f(-0.61,0.631,0.479));
    let direct=satur(light);
    let glancing=sq(1.-satur(n.z));
    let gleam=pin(1.-dot(n,vec3f(-0.311,0.317,0.894)),0.014);
    let fill=pin(1.-dot(n,vec3f(0.971,-0.131,0.199)),0.07);
    let live=sound.x+0.59*sound.y+0.291*sound.z;
    let hot=mix(MR_CYAN,MR_ROSE,satur(0.49+0.411*n.x-0.291*n.y));
    let edge=hot*(0.131+0.731*live)*glancing;
    if v.info.y<0.5 {
        let metal=select(MR_INDIGO*0.13,MR_GOLD*0.35,v.info.w>0.);
        return vec4f(metal*(0.17+direct+1.09*gleam+0.571*along)+edge,1.);
    }
    let t=s.special.y;
    let q=normalize(v.chart);
    let phi=atan2(q.x,q.z+1e-7);
    let lat=asin(clamp(q.y,-1.,1.));
    let ll=vec2f(0.5+phi/TAU,clamp(0.5+lat/PI,0.00131,0.99869));
    let d=textureSampleLevel(mrLand,tileGrid,ll,0.).x-0.5;
    let fine=0.013+0.471*fwidth(d);
    let land=smoothstep(-fine,fine,d);
    let shoreline=mrLine(d,0.041);
    let mask=max(abs(v.uv.x),abs(v.uv.y));
    let gilt=mrLine(mask-0.923,0.011)*(1.-ball);
    let border=smoothstep(0.87,1.,mask)*(1.-ball);
    let parallel=mrLine(sin(12.*lat),0.031);
    let meridian=mrLine(sin(12.*phi),0.031)*(1.-smoothstep(0.86,1.,abs(q.y)));
    let dash=mrLine(sin(48.*lat),0.059)*meridian;
    let beam=0.5+0.5*cos(5.*phi+2.37*t+2.731*sound.w);
    let facing=0.5+0.5*cos(dot(q,vec3f(1.53,-1.71,3.11))+0.117*t);
    let rock=noise3(17.31*q)+0.271*noise3(97.*q);
    let contour=mrLine(sin(16.31*rock+2.*phi),0.157);
    let water=mix(MR_INDIGO*0.31,MR_CYAN*0.173,facing);
    let mineral=mix(MR_GOLD,vec3f(0.021,0.91,0.571),facing);
    let city=MR_GOLD*pin(rock-0.917,0.047)*(0.19+1.07*live)*(1.-direct);
    let terrain=mineral*(0.237+0.71*rock-0.227*contour)+city;
    let albedo=mix(water,terrain,land);
    let enamel=albedo*(0.29+0.813*direct+0.49*live+0.391*along);
    let lightning=MR_PEARL*(0.21+0.81*live+0.277*along);
    let coast=mix(MR_GOLD,MR_CYAN,0.73*beam)*(0.431+1.19*live);
    let trail=coast*(shoreline+0.139*pin(d+0.193,0.031));
    let net=MR_CYAN*(0.061+0.29*live)*(parallel+meridian+2.17*dash);
    let aura=MR_CYAN*ball*glancing*(0.417+0.71*beam*live);
    let frame=MR_GOLD*(0.17+0.691*along+0.341*live)*gilt;
    let spots=MR_PEARL*gleam*(0.113+0.093*live)+MR_ROSE*0.239*fill;
    let field=(enamel+trail+net)*(1.-0.859*border);
    return vec4f(field+frame+edge+spots+aura+lightning*gilt*along,1.);
}

// Radio arcs rise one after another as the ground curls underneath.
struct MrArc {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) dye:vec3f,
}

@vertex fn mrPath(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->MrArc {
    let u=f32(v/2u)/96.;
    let side=2.*f32(v&1u)-1.;
    let c=mrCamera();
    // A collapsed strip at the origin can leak through the joints.
    if c.globe<0.47 {return MrArc(vec4f(0.,0.,2.,1.),vec3f(0.));}
    let k=(f32(i)+0.5)/24.;
    let sign=select(1.,-1.,(i&1u)!=0u);
    let longitude=f32(i)*2.3917;
    let a=0.491*sin(7.13*f32(i));
    let height=sin(PI*u);
    let note=mrMusic(k);
    let fire=sampleHistory(k,1.+u*81.);
    let rise=0.231+0.297*note.x+0.231*note.y;
    let reach=1.237+height*rise;
    let sweep=1.411+0.371*sign;
    let angle=longitude+u*sweep;
    let lat=a+0.31*sign*sin(PI*u-1.31);
    let progress=fract(s.wheel.y/4.+k*11.31);
    let pulse=pin(u-progress,0.031)*height;
    let head=vec3f(sin(angle),0.,cos(angle));
    let up=vec3f(0.,1.,0.);
    let q=head*cos(lat)+up*sin(lat);
    let p=mrOrient(q*(reach*c.globe),c);
    let clip=mrProject(p,c);
    // Project the derivative of the arc to keep the wire visible
    // when the radio path turns towards the viewer at the limb.
    let north=0.31*PI*sign*cos(PI*u-1.31);
    let slope=sweep*vec3f(head.z,0.,-head.x)*cos(lat)
        +north*(up*cos(lat)-head*sin(lat));
    let tangent=mrOrient(slope*reach+q*(PI*rise*cos(PI*u)),c);
    let delta=tangent.xy*clip.w+p.xy*(0.171*tangent.z);
    let normal=vec2f(-delta.y,delta.x)*inverseSqrt(max(1.e-7,dot(delta,delta)));
    let size=side*(0.00151+0.0091*pulse+0.0023*fire)*smoothstep(0.,0.19,height);
    let offset=size*normal*vec2f(1./c.aspect,1.)*c.size;
    let color=mix(MR_GOLD,MR_CYAN,k);
    let dye=color*(0.23+0.73*fire+0.43*note.y)+MR_PEARL*pulse;
    return MrArc(clip+vec4f(offset,0.,0.),dye);
}

@fragment fn mrBeacon(v:MrArc)->@location(0) vec4f {
    return vec4f(v.dye,1.);
}

struct MrSpace {
    @builtin(position) pos:vec4f,
    @location(0) p:vec2f,
    @location(1) sound:vec4f,
}

@vertex fn mrSpace(@builtin(vertex_index) v:u32)->MrSpace {
    // Put a vertex at each live frequency even in a tall window.
    // Extend the lowest and highest bands through the margins.
    let i=v/2u;
    let a=s.view.x/s.view.y;
    let k=satur((f32(i)-1.)/127.);
    let y=(k-0.5)*min(1.,a)/0.583;
    let edge=select(-1.,1.,i>=129u);
    let q=vec2f(2.*f32(v&1u)-1.,select(y,edge,i==0u || i>=129u));
    let p=q*vec2f(a,1.);
    return MrSpace(vec4f(q,1.,1.),p,mrMusic(k));
}

@fragment fn mrSky(v:MrSpace)->@location(0) vec4f {
    let p=v.p;
    let m=v.sound;
    let t=s.special.y;
    let r=length(p);
    let a=atan2(p.y,p.x+1e-7);
    let g=p*33.71+vec2f(0.37,0.13)*t;
    let h=seedAt(floor(g));
    let jitter=fract(h*vec2f(247.31,117.51))*0.71+0.145;
    let star=pin(length(fract(g)-jitter),0.031+0.011*m.x)*smoothstep(0.66,1.,h);
    let mist=noise2(1.731*p+0.171*t)+0.571*noise2(3.731*p);
    let lane=pin(p.y+0.319*p.x+0.217*cos(1.91*p.x+0.219*t),0.319);
    let volume=pin(r-0.67,0.391)*(0.23+mist*mist);
    let energy=m.x+0.51*m.y+0.371*m.z+0.217*m.w;
    let tone=mix(MR_ROSE,MR_CYAN,0.5+0.479*cos(a+t*0.27));
    let scale=r/min(1.,s.view.x/s.view.y);
    let halo=pin(scale-0.763,0.059)*smoothstep(18.39,21.81,t);
    let field=MR_INDIGO*(0.043+0.113*volume)+halo*MR_CYAN*(0.037+0.081*energy);
    let glow=tone*volume*(0.031+0.039*energy+0.079*lane);
    return vec4f(field+glow+star*MR_PEARL*(0.39+0.831*energy),1.);
}
