// Splice. A floating two-track recorder runs out its magnetic ribbon.
// Local +Z is the front of the cabinet in script/sculpture/splice.py.
const SP_NIGHT=vec3f(0.003,0.001,0.007);
const SP_TOAST=vec3f(1.53,0.605,0.122);
const SP_FOAM=vec3f(0.027,0.849,1.413);
const SP_SILK=vec3f(1.371,1.19,0.919);
const SP_CHERRY=vec3f(1.619,0.073,0.107);
const SP_SPEED=1.193;
const SP_GUIDE=vec2f(1.237,-0.421);
const SP_CENTER=vec2f(0.699,0.237);

fn spPulse(k:u32)->f32 {
    let a=s.marks[k*2u]*(11.+4.*f32(k));
    return dot(s.marks[k*2u+1u],2.*a/(1.+a*a));
}

fn spBloom()->f32 {
    let t=s.special.y;
    return smoothstep(3.19,9.117,t)*(1.-smoothstep(16.07,22.139,t));
}

// Equal lengths on or off the reels add or remove equal *areas*.
// Integrating the angular rate v/r gives 2vt/(r0+r) for each reel.
fn spPack(side:f32)->vec2f {
    let t=s.special.y;
    let fill=satur(0.5+side*(t/27.6-0.5));
    let r0=select(0.521,0.187,side>0.);
    let r=sqrt(mix(sq(0.187),sq(0.521),fill));
    let angle=2.*SP_SPEED*t/(r+r0);
    return vec2f(r,angle+0.317*side+0.277*s.special.z);
}

fn spPortrait()->f32 {
    return 1.-smoothstep(0.579,1.283,s.view.x/s.view.y);
}

fn spAim()->vec3f {
    let t=s.special.y;
    let swing=t*0.343+0.239*s.special.z;
    let tilt=0.241*sin(swing)+0.079;
    let yaw=0.373*cos(t*0.317+0.51)+0.063*s.stereo.x;
    let roll=(0.093+0.23*spPortrait())*sin(0.311*t+0.17)+0.037*s.pose.y;
    return vec3f(tilt,yaw,roll);
}

fn spTilt(p:vec3f,a:vec3f)->vec3f {
    let r=vec3f(p.x,turn(p.yz,a.x));
    let y=turn(r.xz,a.y);
    return vec3f(turn(vec2f(y.x,r.y),a.z),y.y);
}

fn spPlace(p:vec3f,a:vec3f)->vec3f {
    let grow=spBloom();
    let drift=vec3f(0.049*s.stereo.x,0.047*s.pose.x,0.139*cos(s.special.y*0.83)+0.121*spPulse(0u));
    let rest=spPortrait()*(0.179+grow*0.73);
    return spTilt(p,a)+drift+vec3f(0.,0.139*grow-rest,-0.879*grow);
}

fn spProject(p:vec3f)->vec4f {
    let aspect=s.view.x/s.view.y;
    let zoom=min(1./1.307,aspect/1.841);
    let depth=5.1-p.z;
    return vec4f(p.xy*vec2f(zoom/aspect,zoom)*5.1,depth-0.691,depth);
}

fn spLevel(key:f32,side:f32)->vec3f {
    let detail=sampleDetail(key*127.,0);
    let gain=1.+0.971*side*(2.*detail.x-1.);
    let level=sampleHistory(key,0.);
    let sustain=sampleHistory(key,19.);
    return vec3f(level*gain,sustain,detail.z*gain);
}

fn spPower(side:f32)->f32 {
    var sum=vec3f(0.);
    for(var j=0u;j<5u;j++) {
        sum+=spLevel((0.5+f32(j))*0.2,side);
    }
    return satur(dot(sum,vec3f(0.201,0.057,0.093)));
}

struct SpliceCabinet {
    @builtin(position) pos:vec4f,
    @location(0) q:vec3f,
    @location(1) p:vec3f,
    @location(2) n:vec3f,
    @location(3) @interpolate(flat) code:vec4u,
    @location(4) @interpolate(flat) note:vec3f,
}

@vertex fn spliceMachine(@location(0) point:vec4i,@location(1) normal:vec4f,
                         @location(2) code:vec4u)->SpliceCabinet {
    let q=vec3f(point.xyz)*(2./32767.);
    var p=q;
    var n=normal.xyz;
    let j=f32(code.z);
    let side=select(-1.,1.,code.z==1u);
    var note=vec3f(0.);
    let kind=code.y;
    if (kind>0u && kind<=3u) || kind==9u || kind==6u {
        var center0=SP_CENTER;
        let pack=spPack(side);
        var scale=1.;
        var angle=pack.y;
        if kind==2u {scale=pack.x/0.52;}
        if kind==3u {
            center0=SP_GUIDE;
            angle=s.special.y*SP_SPEED/0.071;
        }
        if kind==6u {
            center0=vec2f(0.819,-0.77);
            angle=1.033-2.091*spPower(side);
        }
        if kind==9u {
            note=spLevel(0.103+0.397*f32(code.w),side);
        }
        let center1=center0*vec2f(side,1.);
        p=vec3f(center1+scale*turn(q.xy-center1,angle),q.z);
        n=vec3f(turn(n.xy,angle),n.z);
    } else if kind==7u || kind==8u {
        note=spLevel((j+0.5)/7.,0.);
        p.z-=0.029*satur(1.37*note.x+0.47*note.z);
    } else if kind==4u {
        note=spLevel(0.103+0.397*j,0.);
    }
    let a=spAim();
    let world=spPlace(p,a);
    return SpliceCabinet(spProject(world),q,world,spTilt(n,a),code,note);
}

fn spScale(p:vec2f)->vec3f {
    let q=vec2f(abs(p.x)-0.819,p.y+0.77);
    let a=atan2(q.x,max(0.011,q.y));
    let radius=length(q);
    let window=1.-smoothstep(1.,1.09,abs(a));
    let fine=1.-smoothstep(0.077,0.227,abs(fract(a*11.+0.5)-0.5));
    let heavy=1.-smoothstep(0.039,0.093,abs(fract(a*2.75+0.5)-0.5));
    let marks=pin(radius-0.141,0.007)+fine*pin(radius-0.161,0.017)
        +heavy*pin(radius-0.167,0.041);
    let lamp=SP_TOAST+vec3f(0.317,0.239,0.133);
    return mix(lamp*(1.31-0.47*radius),select(SP_NIGHT,SP_CHERRY,a>0.66),satur(window*marks));
}

@fragment fn spliceFinish(p:SpliceCabinet)->@location(0) vec4f {
    let eye=normalize(vec3f(0.,0.,5.1)-p.p);
    let n=normalize(p.n);
    let v=reflect(-eye,n);
    let rim=sq(1.-satur(dot(n,eye)));
    let q=p.q;
    let spec=pin(v.x+0.31*v.y-0.191,0.131)+0.713*pin(v.y-0.619,0.079);
    let sun=0.147+0.719*satur(dot(n,normalize(vec3f(-0.361,0.817,0.619))));
    let sky=SP_TOAST*pin(v.x+0.69,0.21)+SP_FOAM*pin(v.y+0.571,0.231);
    let panel=0.37+0.63*pin(v.x+0.371*v.y-0.191,0.431);
    let steel=vec3f(0.43,0.49,0.521)*(0.17+sun)*panel+0.317*sky;
    let brass=vec3f(1.13,0.57,0.19)*(0.139+0.61*sun);
    let coat=0.191*rim*sky+SP_SILK*spec*0.71;
    var rgb=SP_NIGHT+coat*0.17;
    let kind=p.code.y;
    let material=p.code.x;
    let light=satur(0.94*p.note.x+0.17*p.note.y+0.79*p.note.z);
    let side=select(-1.,1.,p.code.z==1u);
    if material==1u {
        rgb=brass+coat;
    } else if material==6u {
        rgb=steel+coat;
    } else if material==2u {
        let brush=0.91+0.097*noise2(q.xy*vec2f(7.,243.));
        rgb=(vec3f(0.023,0.119,0.131)*(0.261+sun)+coat*0.059)*brush;
        let r=length(vec2f(abs(q.x),q.y)-SP_CENTER);
        rgb*=0.119+0.881*smoothstep(0.563,0.657,r);
    } else if material==8u {
        let wood=noise2(vec2f(q.z*107.,q.y*3.71));
        rgb=vec3f(0.419,0.103,0.019)*sun*(0.17+wood)+coat*0.17;
    }
    if kind==5u {
        rgb=spScale(q.xy);
    } else if kind==2u {
        let offset=q.xy-vec2f(side,1.)*SP_CENTER;
        let r=length(offset);
        let path=offset/max(0.0001,r);
        let sheen=pin(abs(path.y*v.x-path.x*v.y)-0.13,0.079);
        let grain=0.641-0.311*(1.-smoothstep(0.004,0.014,fwidth(r)))*cos(r*474.);
        let highlight=vec3f(0.771,0.283,0.071);
        rgb=vec3f(0.103,0.031,0.017)*grain+highlight*grain*sheen+0.19*coat;
    } else if kind==4u {
        rgb+=SP_TOAST*light*0.37;
    } else if kind==8u || kind==9u {
        let lamp=select(SP_FOAM,SP_CHERRY,material==4u || (kind==9u && side<0.));
        rgb=lamp*(0.093+0.291*p.note.y+1.91*light)+0.17*coat;
    }
    return vec4f(rgb,1.);
}

@fragment fn spliceRoom(p:Pixel)->@location(0) vec4f {
    let q=(p.uv-0.5)*s.view.xy/min(s.view.x,s.view.y);
    let fog=noise2(q*4.31+vec2f(0.,0.091*s.special.y));
    let hue=mix(SP_CHERRY,SP_FOAM,smoothstep(-0.63,0.61,q.x));
    let a=spAim();
    let lo=spProject(spPlace(vec3f(-SP_CENTER.x,SP_CENTER.y,0.),a));
    let hi=spProject(spPlace(vec3f(SP_CENTER,0.),a));
    let k=vec2f(0.5,-0.5)*s.view.xy/min(s.view.x,s.view.y);
    let l=q-k*lo.xy/lo.w;
    let r=q-k*hi.xy/hi.w;
    let potential=atan2(l.x*r.y-l.y*r.x,dot(l,r));
    let spread=sin(11.*potential-0.39*s.special.y+0.319*spPulse(2u));
    let line=pin(spread,0.073)*(0.131+0.371*fog);
    let gleam=pin(spread,0.311)*(0.11+0.13*s.spectrum.y);
    let falloff=1./(1.+5.*dot(q,q));
    let glow=hue*(0.021+0.163*fog*fog)+mix(hue,SP_SILK,0.17)*falloff*(line+gleam);
    return vec4f(SP_NIGHT+glow,1.);
}

// Sample on the covered area. At an edge-on fold, a pixel center
// outside the face can extrapolate enough energy to light up the bloom.
// A pair of phosphorescent coatings under the spokes. Inward
// echoes lag by a few frames while the outer edge is always live.
struct SpliceRidge {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) color:vec3f,
    @location(1) @interpolate(perspective,centroid) across:f32,
}

@vertex fn spliceFlange(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->SpliceRidge {
    let side=select(-1.,1.,i>=4u);
    let layer=f32(i%4u);
    let edge=f32(v%2u)*2.-1.;
    let arc=f32(v/2u)/192.;
    // Cross the mirrored edge at the same height and value.
    let key=1.-abs(2.*arc-1.);
    let age=layer*8.;
    let detail=detailHistory(key,age);
    let gain=1.+side*(2.*detail.x-1.);
    let level=sampleHistory(key,age)*gain;
    let flash=detail.z*gain;
    let strength=satur(level*1.43+0.71*flash);
    let base=0.51-0.047*layer;
    let height=0.139-0.027*layer;
    let r=base-height*strength+edge*(0.0037+strength*0.0057+0.011*flash);
    let d=turn(vec2f(0.,-r),arc*TAU);
    let p=vec3f(SP_CENTER*vec2f(side,1.)+d,0.091);
    let paint=mix(select(SP_CHERRY,SP_FOAM,i>=4u),SP_TOAST,0.57*key);
    let glow=paint*(0.231+1.177*strength+1.31*flash)+SP_SILK*(0.041+0.93*flash);
    return SpliceRidge(spProject(spPlace(p,spAim())),glow*(1.-0.217*layer),edge);
}

@fragment fn spliceAfterglow(p:SpliceRidge)->@location(0) vec4f {
    return vec4f(p.color*(1.-0.51*satur(abs(p.across))),1.);
}

struct SpliceStrip {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) uv:vec4f,
    @location(1) @interpolate(perspective,centroid) note:vec4f,
    @location(2) @interpolate(perspective,centroid) ink:vec3f,
}

// External tangent to a moving supply radius and a fixed guide. At
// the foot of the roller the tape is horizontal and faces the floor.
@vertex fn spliceFeed(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->SpliceStrip {
    let side=2.*f32(i)-1.;
    let u=f32(v/2u)/20.;
    let edge=f32(v%2u);
    let r=spPack(side).x;
    let d=SP_GUIDE-SP_CENTER;
    let angle=atan2(d.y,d.x)+acos((r-0.071)/length(d));
    let radial=vec2f(cos(angle),sin(angle));
    let end=SP_GUIDE+0.071*radial;
    let straight=mix(SP_CENTER+r*radial,end,min(1.,u*2.));
    let a=mix(angle,-PI/2.,satur((u-0.5)*2.));
    let hook=SP_GUIDE+0.071*vec2f(cos(a),sin(a));
    let xy=select(straight,hook,u>0.5);
    let p=vec3f(xy*vec2f(side,1.),(edge-0.5)*0.163);
    let ink0=mix(SP_CHERRY,SP_FOAM,f32(i));
    return SpliceStrip(spProject(spPlace(p,spAim())),vec4f(0.5+0.5*side,edge,0.,0.),vec4f(0.),ink0);
}

// A positive X tangent all the way across lets the width of the tape
// turn smoothly even where the length runs straight at the viewer.
@vertex fn spliceRibbon(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->SpliceStrip {
    let u=f32(v/2u)/128.;
    let stripY=f32(i+v%2u)/48.;
    let side=select(-1.,1.,i>=24u);
    let key=abs(stripY*2.-1.);
    let x=2.*u-1.;
    let t=s.special.y;
    let g=spBloom();
    let lift=g*sq(1.-x*x);
    let phase=5.69*x+0.91*t+0.17*s.special.z;
    let sway=5.9*x+0.49*t;
    let w=0.467+0.157*s.lead.z+0.129*spPulse(1u);
    let curve=vec3f(0.107*sin(sway),0.497+1.79*spPortrait()+w*cos(phase),1.271+0.671*sin(phase));
    let p=vec3f(SP_GUIDE.x*x,-0.492,0.)+lift*curve;
    let slope=vec3f(0.107*5.9*cos(sway),-5.69*w*sin(phase),0.671*5.69*cos(phase));
    let dir=normalize(vec3f(SP_GUIDE.x,0.,0.)+lift*slope-4.*g*x*(1.-x*x)*curve);
    // Rotate the reference axes through the shortest arc from +X
    // to this tangent. Avoid a world-up cross product vanishing at a loop.
    let axle=dir+vec3f(1.,0.,0.);
    let z=vec3f(0.,0.,1.)-axle*(dir.z/axle.x);
    let y=vec3f(0.,1.,0.)-axle*(dir.y/axle.x);
    let ease=g*smoothstep(0.,0.447,1.-abs(x));
    let angle=ease*(0.941+0.793*sin(t*0.623+4.35*x));
    let across=cos(angle)*z-sin(angle)*y;
    let n=cross(dir,across);
    let level=sampleHistory(key,0.);
    let detail=sampleDetail(key*127.,0);
    let lag=124.*u;
    let print=sampleHistory(key,lag);
    let stereo=detailHistory(key,lag);
    let accent=detail.z+stereo.z;
    let stereoGain=1.+0.93*side*(detail.x*2.-1.);
    let energy=satur(level*stereoGain*1.619+0.31*detail.z);
    let width=0.163+ease*(0.49+0.139*s.chord.x+0.127*spPulse(0u));
    let medium=print*(1.+0.91*side*(stereo.x*2.-1.));
    let height=ease*(0.067*medium+0.047*energy)*smoothstep(0.,0.17,key);
    let strip=p+(stripY-0.5)*width*across+n*height;
    let a=spAim();
    let v0=spTilt(n,a);
    let spot=pin(abs(v0.z)-0.591,0.13);
    let light=0.5+0.5*cos(vec3f(0.,2.,4.)+key*5.019+0.43*t+1.33*v0.x);
    let base=select(SP_CHERRY,SP_FOAM,side>0.);
    let color=0.651*base+0.497*light*light*ease;
    let sample0=min(v/2u*2u,255u);
    let wave=bands.waveform[sample0]*0.61+0.195*(
        bands.waveform[max(sample0,1u)-1u]+bands.waveform[min(sample0+1u,255u)]);
    return SpliceStrip(spProject(spPlace(strip,a)),vec4f(u,stripY,wave),
        vec4f(energy,medium,accent,spot),color);
}

@fragment fn spliceCoating(p:SpliceStrip)->@location(0) vec4f {
    let u=p.uv.x;
    let y=p.uv.y;
    let x=p.note.x;
    let old=p.note.y;
    let edge=min(y,1.-y);
    // Two parallel trigger-aligned pens keep the phase between
    // channels. The colour under the ink is a travelling spectrogram.
    let stereo=select(p.uv.z,p.uv.w,y>=0.5);
    let line=fract(y*2.)-0.5-1.017*stereo;
    let aa=clamp(fwidth(line),0.007,0.241);
    let envelope=1.-smoothstep(0.267,0.501,abs(fract(2.*y)-0.5));
    let waveform=pin(line,0.014+aa*0.57)*envelope;
    let traces=0.61+0.39*cos(y*TAU*24.);
    let level=traces*(0.119*x+0.371*old)+0.237*p.note.z;
    let ribbon=vec3f(0.037,0.006,0.017)+vec3f(0.137,0.231,0.319)*p.note.w;
    let etch=pin(edge-0.037,0.011)+0.59*pin(edge-0.477,0.011);
    let lane=pin(edge-0.073,0.011);
    let clock=fract(u*29.-s.special.y*13.986);
    let spot=1.-smoothstep(0.071,0.283,abs(clock-0.5));
    let foil=p.ink*(level+0.041)+SP_TOAST*(0.273*etch+0.79*spot*lane);
    let pens=(p.ink+0.13*SP_SILK)*waveform*(0.61+1.77*x+0.49*old);
    return vec4f(ribbon+foil+pens,1.);
}
