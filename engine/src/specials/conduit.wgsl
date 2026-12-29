// Conduit. The topology of a plumbing system changes while the liquid
// is still moving through it. Two bends touch, pinch and separate at
// each valve. All four ports stay put, even during the exchange.
const CTD_PETROL=vec3f(0.004,0.011,0.061);
const CTD_INDIGO=vec3f(0.051,0.029,0.471);
const CTD_DYE=vec3f(0.431,0.009,0.097);
const CTD_TEAL=vec3f(0.007,1.337,1.273);
const CTD_IRIS=vec3f(0.423,0.109,1.291);
const CTD_ROSE=vec3f(1.473,0.031,0.283);
const CTD_HONEY=vec3f(1.779,0.793,0.091);
const CTD_SILVER=vec3f(1.351,1.711,1.93);

struct CdtSheet {
    @builtin(position) pos:vec4f,
    @location(0) p:vec2f,
    @location(1) cell:vec2f,
    @location(2) score:vec4f,
    @location(3) strike:vec4f,
    @location(4) direction:vec4f,
    @location(5) order:vec4f,
    @location(6) pressure:vec4f,
}

fn cdtCurrent(k:f32,age:f32)->f32 {
    return 0.569*sampleHistory(k,age)+0.216*(sampleHistory(k-0.031,age)+sampleHistory(k+0.031,age));
}

// Glass bends under broad pressure. Only the luminous core and
// small inclusions in the glass can resolve the individual hairs of
// the spectrum. Interpolate sixteen neighbouring pressure samples.
fn cdtPressure(k:f32,age:f32)->f32 {
    let key=16.*k;
    let lo=floor(key)/16.;
    let amount=smoothstep(0.,1.,fract(key));
    return mix(cdtCurrent(lo,age),cdtCurrent(lo+0.0625,age),amount);
}

// Pressure from a single register travels away from each drum.
fn cdtPulse(p:vec2f,band:u32)->f32 {
    let age=s.marks[2u*band];
    let x=vec4f(p.x)-1.07*s.side[band];
    let y=p.y-0.71*(f32(band)-1.);
    let d=(sqrt(x*x+y*y+0.001)-2.113*age)*6.7;
    let gate=s.marks[2u*band+1u]/(1.+2.91*age);
    return dot(gate,vec4f(1.)/(1.+d*d));
}

@vertex fn cdtValves(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->CdtSheet {
    let t=s.special.y;
    let spin=0.3167*s.special.z;
    let aspect=s.view.x/s.view.y;
    let u=f32(v/2u)/64.;
    let f=f32(i+v%2u)/128.;
    let q=2.*vec2f(u,f)-1.;
    let p=q*vec2f(aspect,1.)*clamp(1.411/aspect,0.71,1.217);
    let lag=7.+147.*u;
    let sample=sampleDetail(127.*f,0);
    let live=cdtCurrent(f,0.);
    let echo=cdtCurrent(f,lag);
    let push=vec2f(cdtPressure(f,0.),cdtPressure(f,lag));
    let beat=fract(0.75*s.wheel.y);
    let pan=(2.*sample.x-1.)*live;
    let score=vec4f(live,echo,pan,sample.y*live);
    let bass=cdtPulse(p,0u);
    let snare=cdtPulse(p,1u);
    let hat=cdtPulse(p,2u);
    let strike=vec4f(bass,snare,hat,sample.z);
    let radius=length(p);
    let gather=smoothstep(5.37,14.37,t-1.471*radius);
    let open=smoothstep(16.37,22.931,t-1.891*radius);
    let order=gather*(1.-open);
    let high=smoothstep(1.91,14.37,t)*(1.-smoothstep(17.71,25.79,t));
    let close=smoothstep(20.41,25.37,t);
    let zoom=mix(1.431+7.137*high,0.837,close);
    // Tilt the lens into the centre of the single spiral. A rational
    // radial projection keeps every radius in order even near the rim.
    let well=smoothstep(11.71,16.73,t)*(1.-smoothstep(17.93,21.91,t));
    let throat=mix(1.,1.993/(1.+1.747*radius),well);
    let drift=0.711*sin(0.239*t+spin)*(1.-order)+0.263*order*radius
             +well*(0.97/(1.+3.13*radius*radius)+0.097*(t-15.));
    let twist=mix(drift,0.13*p.y,close);
    let depth=1.-0.939*well*pin(radius,0.381);
    let wave=vec2f(sin(t*0.391+3.1*p.y+spin),cos(2.3*p.x-0.317*t));
    let driftXY=vec2f(1.47*cos(0.33*t+spin),0.89*sin(0.39*t+spin));
    let swim=mix(driftXY*(1.-order),vec2f(0.5),close);
    let flow=vec2f((0.67*s.stereo.x-0.33)*push.x,0.39*push.y-0.49*push.x);
    let xy=turn(p,twist)*(zoom*throat)+swim+0.147*flow+0.217*(1.-order)*(1.-close)*wave;
    let cell=xy+(0.071+0.059*high)*vec2f(bass-snare,hat-0.543*bass);
    let direction=vec4f(beat,sin(0.39*t+spin),s.stereo.x,s.stereo.y);
    return CdtSheet(vec4f(q,0.,1.),p,cell,score,strike,direction,vec4f(order,high,open,spin),vec4f(push,twist,depth));
}

struct CdtTile {
    level:f32,
    normal:vec2f,
    length:f32,
    flow:f32,
}

// A checker of positive and negative reservoirs. The pressure term and
// its derivative vanish at every tile boundary, so neighbouring slopes
// agree. Its sign decides which pair of opposite reservoirs touches.
fn cdtTile(p:CdtSheet)->CdtTile {
    let cell=floor(p.cell);
    let u=fract(p.cell);
    let h=seedAt(cell+vec2f(p.order.w,13.));
    let odd=1.-4.*fract(0.5*(cell.x+cell.y));
    let bend=sin(0.777*s.special.y+TAU*h);
    let load=p.pressure.x-0.37*p.pressure.y;
    let gate=0.703*bend+0.317*(h-0.5)+1.491*load-0.159;
    // Pull the switches into one winding path, then open the valves again.
    let right=cell.x+0.5;
    let left=cell.y+0.5+select(0.,1.,right>0.);
    let turnIn=-sign(left*right)*odd;
    let route=mix(gate,0.757*turnIn+0.81*load,p.order.x);
    // The lens lands on one junction. A held note keeps it open and
    // the next snare tips the liquid into the other pair of pipes.
    let junction=select(0.,1.,all(cell==vec2f(0.)));
    let close=junction*smoothstep(21.31,24.71,s.special.y);
    let bias=mix(route,-0.419+1.45*load+0.371*sin(1.37*s.special.y),close);
    let pressure=clamp(bias+0.391*p.strike.x-(0.49+0.17*close)*p.strike.y,-0.91,0.91);
    let c=cos(PI*u);
    let sines=sin(PI*u);
    let product=sines.x*sines.y;
    let level=odd*c.x*c.y+pressure*product*product;
    let gradient=-odd*sines*c.yx+2.*pressure*product*c*sines.yx;
    let norm=sqrt(dot(gradient,gradient)+0.007);
    // In alternate tiles the inlets become outlets. A packet's phase
    // agrees modulo one at each port, regardless of its destination.
    let k=min(u,1.-u);
    let arc=odd*(2./PI*atan2(k.x+0.00001,k.y+0.00001)-0.5);
    let flow=arc-p.direction.x+0.081*p.cell.y+0.071*p.cell.x;
    return CdtTile(level,gradient/norm,norm,flow);
}

fn cdtLine(x:f32,w:f32,aa:f32)->f32 {
    return 1.-smoothstep(w-aa,w+aa,abs(x));
}

// The moving reflection can be much narrower than a pixel when
// the camera pulls back. Conserve its area as the footprint widens.
fn cdtGlint(d:f32,w:f32)->f32 {
    let width=sqrt(w*w+sq(0.53*fwidth(d)));
    return w*width/(width*width+d*d);
}

fn cdtLight(v:vec3f,p:CdtSheet,ink:vec3f)->vec3f {
    let bulb=normalize(vec3f(0.71*p.direction.z-0.71,-0.57,0.717));
    let lamp=cdtGlint(1.-dot(bulb,v),0.023);
    let bar=cdtGlint(v.y+0.17*v.x-0.671,0.027)*(0.71-0.49*v.x);
    let rail=cdtGlint(v.x-0.321*v.y-0.737,0.023)*(0.59+0.41*v.y);
    let hot=CTD_SILVER*(0.613*lamp+0.43*bar+0.67*rail);
    let lower=pin(v.y+0.79,0.181);
    let color=ink*(0.13+0.49*lower)+CTD_IRIS*pin(v.x+0.863,0.167)*0.21;
    let arc=cdtGlint(v.y+0.421*v.x+0.531,0.029);
    return hot+color*0.61+CTD_HONEY*arc*(0.73+0.53*p.strike.z);
}

@fragment fn cdtVein(p:CdtSheet)->@location(0) vec4f {
    let mesh=cdtTile(p);
    let noise=0.17*sin(2.7*p.cell.x+0.41*s.special.y)+0.19*p.direction.y;
    let ink=smoothstep(-0.73,0.73,p.p.x+noise-0.39*p.direction.z+0.17*p.score.z);
    let hot=mix(CTD_ROSE,CTD_HONEY,0.5+0.41*sin(1.991*p.p.y+noise+0.391*s.special.y));
    let cold=mix(CTD_TEAL,CTD_IRIS,satur(0.49-0.43*p.p.y+0.23*noise));
    let reverse=smoothstep(0.091,0.81,p.order.z);
    let dye=mix(ink,1.-ink,reverse);
    let tint=mix(cold,hot,dye)+CTD_IRIS*4.*dye*(1.-dye)*0.53;
    let other=mix(hot,cold,dye);
    let edge=0.331+0.107*p.pressure.x+0.071*p.strike.x;
    let field=mesh.level/(0.79+0.21*mesh.length);
    let x=field/edge;
    let d=abs(x);
    let aa=clamp(0.59*fwidth(x),0.0037,0.337);
    let cover=1.-smoothstep(1.-aa,1.+aa,d);
    let underside=smoothstep(-0.49,0.49,x);
    let voidTint=mix(CTD_DYE,CTD_INDIGO,abs(underside-reverse));
    let tunnel=CTD_PETROL*(0.23+0.327*noise)+voidTint*sq(field)*(0.19+0.147*p.score.y);
    let caustic=pin(d-1.37,0.153);
    let glow=0.391*p.score.x+0.31*p.score.y+0.73*p.strike.z;
    var color=tunnel*(1.31-0.93*pin(d-1.,0.47));
    color+=mix(other,tint,underside)*caustic*(0.081+0.27*glow);
    let packet=2.*abs(fract(mesh.flow+0.5)-0.5);
    let second=2.*abs(fract(mesh.flow*4.+0.43)-0.5);
    let bead=sqrt(sq(packet*2.31)+sq(x));
    let train=cdtLine(bead,0.311,aa);
    let center=cdtLine(d,0.047,aa);
    let rim=cdtLine(d-0.79,0.041,aa);
    let thin=cdtLine(d-0.931,0.013,aa);
    let track=cdtLine(d-0.59,0.023,aa);
    let steps=1.-smoothstep(0.31,0.557+aa,second);
    let face=turn(mesh.normal,-p.pressure.z);
    let glass=normalize(vec3f(face*x,sqrt(max(0.041,1.-x*x))));
    let rays=reflect(vec3f(0.,0.,-1.),glass);
    let edgeTint=mix(tint,other,pin(x-0.49,0.227)*0.51);
    let reflection=cdtLight(rays,p,edgeTint);
    let energy=p.score.x+0.59*p.score.y+0.73*p.score.w;
    let flash=1.371*p.strike.w+0.467*p.strike.y;
    let liquid=pin(x,0.391)+0.47*pin(d-0.67,0.091);
    // Double reflection on the inner wall and a string of fine air
    // bubbles travelling at a third of the centre line's speed.
    let split=pin(d-0.51,0.081);
    let bubbles=2.*abs(fract(3.*mesh.flow+2.*p.direction.x+0.311)-0.5);
    let pearls=cdtLine(length(vec2f(x-0.51,0.31*bubbles)),0.049,aa)*(1.-p.order.y);
    var pipe=edgeTint*(0.053+0.53*energy)*liquid;
    pipe+=other*split*0.097+CTD_SILVER*pearls;
    pipe+=edgeTint*(0.397*rim+0.537*track*steps+0.137*thin);
    pipe+=CTD_SILVER*(0.19*center+0.21*thin)*(0.73+glow+flash);
    pipe+=reflection*(0.517+0.977*d);
    pipe+=tint*pin(bead,0.317)*(0.733+1.41*energy+1.57*flash);
    pipe+=train*CTD_SILVER*(0.311+energy+0.41*flash)*(1.-packet);
    color=mix(color,pipe,cover);
    color+=tint*pin(d,1.19)*(0.037+0.157*glow);
    let behind=p.pressure.w;
    let violet=CTD_INDIGO*0.113+CTD_PETROL;
    return vec4f(mix(violet,color,behind),1.);
}
