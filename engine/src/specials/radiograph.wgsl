// Radiograph. A hammerhead banks in and out of a travelling sheet of
// blue light. The same travelling wave bends both complete exposures:
// one of the skin and one of the articulated cartilages underneath.
const XR_DEEP=vec3f(0.0019,0.0027,0.021);
const XR_INDIGO=vec3f(0.091,0.091,0.431);
const XR_INK=vec3f(0.011,0.093,0.131);
const XR_CYAN=vec3f(0.013,1.431,1.173);
const XR_ICE=vec3f(0.67,1.33,1.611);
const XR_NEON=vec3f(1.741,0.131,0.071);
const XR_AMBER=vec3f(1.793,0.739,0.149);

struct XrLens {
    eye:vec3f, front:vec3f, up:vec3f, right:vec3f,
    span:f32, distance:f32, roll:f32, aspect:f32,
    phase:f32, wave:f32, open:f32,
}

fn xrLens()->XrLens {
    let t=s.special.y;
    let aspect=s.view.x/s.view.y;
    let portrait=1.-smoothstep(0.61,1.17,aspect);
    let phase=s.special.z*0.319;
    let approach=1.-smoothstep(0.17,6.57,t);
    let dive=smoothstep(11.7,19.01,t);
    let close=smoothstep(19.837,25.13,t);
    let pitch=0.423+0.391*approach+0.599*dive-1.321*close+0.093*sin(t*0.791);
    let yaw= -0.217-0.791*approach-1.29*dive+0.137*sin(0.53*t)+0.059*s.stereo.x;
    let right=vec3f(cos(yaw),0.,-sin(yaw));
    let view=vec3f(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch));
    let up=cross(view,right);
    let roll=mix(0.11+0.13*sin(0.697*t),1.37,portrait)*(1.-dive)
        -0.119*dive+0.139*sin(t*0.317+phase)+0.093*s.stereo.x;
    let aim=vec3f(-1.169*approach-0.261*dive-0.793*close,
        0.069+0.071*cos(t*0.571+phase)-0.043*approach-0.191*close,0.);
    let wide=mix(1.843/max(aspect,0.73),1.857,portrait);
    let size=mix(mix(wide,1.573,dive),0.607+0.53*portrait,approach+close);
    let span=max(size,max(0.871,0.809/aspect)-0.413*(approach+close));
    let distance=span*3.941;
    let wave=TAU*fract(0.25*s.wheel.x)+0.473*t+phase;
    let open=smoothstep(1.731,6.13,t)*(1.-smoothstep(19.3,23.91,t));
    return XrLens(aim+distance*view,view,up,right,span,distance,roll,aspect,phase,
        wave,open);
}

// A shallow bend of the shoulder travels into a much wider sweep of
// the peduncle. Rotate the cross section by its local tangent. The
// asymmetric tail has a taller upper lobe that trails the lower one.
fn xrSwim(q:vec3f,n:vec3f,c:XrLens)->mat2x3f {
    let x=q.x;
    let u=clamp((x+0.53)/1.99,0.,1.);
    let tip=satur((x-0.91)/0.68);
    let tail=tip*tip*(3.-2.*tip);
    let effort=0.89+0.31*s.dynamics.x;
    let amp=(0.021+0.254*u*u)*effort;
    let rate=2.93+(0.73/0.68)*6.*tip*(1.-tip);
    let phase=c.wave-2.93*x-0.73*tail;
    let flank=amp*sin(phase);
    let du=select(0.,1./1.99,x<1.46);
    let slope=0.508*u*du*effort*sin(phase)-rate*amp*cos(phase);
    let tangent=normalize(vec2f(1.-0.243*u*u*du,slope));
    let swim=vec2f(x-0.081*u*u*u,flank)+vec2f(-tangent.y,tangent.x)*q.z;
    let heading=tangent*n.x+vec2f(-tangent.y,tangent.x)*n.z;
    let bank=0.287*sin(s.special.y*0.619+c.phase)+0.163*s.stereo.x
        +0.117*sin(c.wave-0.891*x);
    let section=turn(vec2f(q.y,swim.y),bank);
    let normal=turn(vec2f(n.y,heading.y),bank);
    return mat2x3f(vec3f(swim.x,section),vec3f(heading.x,normal));
}

struct XrBody {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) p:vec3f,
    @location(1) @interpolate(perspective,centroid) normal:vec3f,
    @location(2) @interpolate(perspective,centroid) gaze:vec3f,
    @location(3) @interpolate(perspective,centroid) song:vec4f,
    @location(4) @interpolate(perspective,centroid) scan:vec3f,
    @location(5) @interpolate(flat) piece:vec2u,
}

@vertex fn xrShark(@location(0) point:vec4i,@location(1) normal:vec4f,
        @location(2) codes:vec4u)->XrBody {
    let c=xrLens();
    let t=s.special.y;
    let local=vec3f(point.xyz)*(2./32767.);
    let bones=xrSwim(local,normal.xyz,c);
    let pose=bones[0];
    let n=bones[1];
    let r=pose-c.eye;
    let z= -dot(r,c.front)/c.distance;
    let xy=turn(vec2f(dot(r,c.right),dot(r,c.up)),c.roll)/c.span;
    let clip=vec4f(xy.x/c.aspect,xy.y,z*0.971-0.163,z);

    // The illuminated comb travels from the ampullae through the gills
    // and into the fin rays. Slacken it on its return through the ribs.
    let key=satur((local.x+1.497)*0.339+0.031*local.z+0.041*local.y);
    let live=sampleHistory(key,0.);
    let edge=sampleDetail(key*127.,0);
    let lag=sampleHistory(key,9.+key*127.+27.*abs(local.y));
    let advance=TAU*fract(s.wheel.z*0.25);
    let sweep=1.17*sin(0.417*t-2.863)+0.191*sin(advance);
    let width=0.389+0.367*s.chord.x+0.131*s.chord.z+0.253*sin(0.771*t+0.33*c.phase);
    let head=1.-smoothstep(-1.26,-0.93,local.x);
    let offset=local.x+(0.551*local.y+0.193*local.z)*(1.-head)-sweep;
    let window=c.open*(0.23+width)-0.23;
    let sonar=(s.marks[0]-0.73*key);
    let drum=dot(s.marks[1],vec4f(1.)/(1.+sonar*sonar*571.));
    let song=vec4f(live,lag,edge.z+0.43*edge.y,
       (edge.x-0.5)*clamp(9.*local.z,-1.,1.));
    return XrBody(clip,local,n,-r,song,vec3f(offset,window,drum),codes.yz);
}

@fragment fn xrExpose(m:XrBody,@builtin(front_facing) outward:bool)->@location(0) vec4f {
    let p=m.p;
    let part=m.piece.x;
    let t=s.special.y;
    let n=normalize(m.normal);
    let eye=normalize(m.gaze);
    let b=satur(abs(dot(n,eye)));
    let gloss=reflect(-eye,n);
    let edge=sq(1.-b);
    let shade=satur(0.37+0.67*n.y-0.213*n.x+0.131*n.z);
    let live=m.song.x;
    let lag=m.song.y;
    let needle=m.song.z;
    let accent=(1.+0.81*m.song.w)*(0.69*live+0.53*lag+0.91*needle);
    let drum=m.scan.z;
    let low=smoothstep(-1.311,1.319,p.x);
    let tint=mix(XR_NEON,XR_CYAN,smoothstep(0.21,0.79,low));
    let haze=pin(m.scan.x,0.09+m.scan.y*m.scan.y);
    let field=abs(m.scan.x+0.041*sin(13.1*p.y+9.*p.z))-m.scan.y;
    let cut=field-0.079*lag;
    let light=pin(cut,0.014);
    let front=pin(cut,0.069);
    if part>=8u {
        if cut>0.017 || !outward { discard; }
        let enamel=mix(XR_ICE,XR_CYAN,select(0.61*low,0.97,part==12u));
        let ember=mix(XR_AMBER,XR_NEON,0.39+0.36*sin(p.x*23.4));
        let through=select(0.63,1.,part==8u || part>=11u);
        let a=shade*0.43+0.21+0.51*edge+0.41*pin(gloss.y-0.831,0.13);
        let chord=0.113+0.43*lag+0.23*live;
        let skeleton=mix(enamel,ember,0.143+0.791*satur(accent+drum));
        let pulse=1.29*drum+0.77*needle+0.717*front;
        return vec4f(skeleton*(a+chord+pulse)*through+XR_ICE*0.29*edge,1.);
    }
    // Let the rays continue to the *inside* of the far wall. The
    // edge-on membrane remains luminous, even where there is no bone.
    if cut<0. && part!=3u && part!=4u {
        if outward && b>0.199 { discard; }
        let absorption=0.43+0.57*smoothstep(0.,0.211,-cut);
        let veil=XR_INDIGO*0.131+XR_CYAN*(0.039+edge*0.349+0.141*live);
        let glow=tint*(0.061+0.39*edge)*(accent+0.43*drum);
        return vec4f(veil*absorption+glow+XR_ICE*(0.47*light+0.117*front),1.);
    }
    if !outward {discard;}

    // Interference of two pools of light across the turning body.
    let caustic=p.xz*vec2f(7.71,10.3)+p.y*vec2f(4.29,3.77)+t*vec2f(0.87,-0.319);
    let a=sin(caustic.x+1.391*sin(caustic.y));
    let ripple=pin(a+0.791*cos(caustic.y*1.13-1.93*a),0.19);
    let belly=1.-smoothstep(-0.089,0.053,p.y-0.021*sin(7.*p.x+3.11*p.z));
    let slate=mix(XR_INK,XR_INDIGO,0.231+0.271*ripple);
    let ash=mix(0.43*slate,XR_ICE*0.307,belly);
    let grain=mix(XR_CYAN,XR_ICE,smoothstep(-0.047,0.37,p.y));
    let fresnel=pin(gloss.y-0.611,0.09);
    let shine=fresnel*(0.093+0.43*ripple)+edge*(0.373+0.49*shade);
    let surface=ash*(0.319+0.61*shade)+grain*(shine+shade*(0.031+0.133*ripple));
    let stripe=0.5+0.5*cos(117.1*p.x+9.13*p.y+6.31*p.z);
    let stripes=stripe*stripe;
    let flank=pin(p.y-0.049+0.031*cos(1.47*p.x),0.006);
    let spots=noise2(p.xy*87.+p.z*vec2f(37.31,119.1));
    let ray=pin(cut,0.193)*stripes;
    var color=surface*(1.-0.63*haze)+XR_CYAN*(0.191*haze+0.391*ray);
    color+=tint*(0.081+accent+drum)*(0.047+0.119*stripes+edge*0.713);
    color+=mix(XR_AMBER,XR_NEON,low)*(flank+0.073*sq(spots))*(0.31+2.71*needle+accent);
    color+=XR_NEON*drum*(0.103+1.119*flank);
    color+=XR_ICE*light*1.931+XR_CYAN*front*0.43;
    if part==1u {
        // Pores in the front edge carry short, sharp attacks.
        let fan=1.71*sq(p.z)+0.51*sin(7.31*p.z);
        let cells=fract(vec2f(31.3*p.x+fan,57.1*p.z+0.49*sin(p.x*39.)))-0.5;
        let pores=1.-smoothstep(0.039,0.181,length(cells));
        color+=XR_AMBER*pores*(0.691+live+2.91*needle+drum);
    } else if part==2u {
        let ribs=0.53+0.439*sin(119.31*p.x-83.7*p.y+71.3*abs(p.z));
        color=mix(color,slate,0.271)+grain*(0.039+0.159*accent)*ribs;
    } else if part==3u {
        color=XR_AMBER*(1.57+live+0.73*drum)+XR_ICE*edge;
    } else if part==4u {
        color=XR_DEEP+0.67*XR_ICE*pin(gloss.y-0.619,0.07);
    } else if part==5u {
        color=XR_NEON*(0.43+drum+accent)+XR_AMBER*(0.619*edge+0.71*needle);
    } else if part==6u {color=XR_DEEP+0.31*XR_NEON*accent;}
    return vec4f(color,1.);
}

struct XrWater {
    @builtin(position) pos:vec4f,
    @location(0) uv:vec2f,
    @location(1) @interpolate(flat) eyes:vec4f,
}

fn xrEye(c:XrLens,z:f32)->vec2f {
    let p=xrSwim(vec3f(-1.424,0.042,z),vec3f(0.),c)[0]-c.eye;
    let depth= -dot(p,c.front)/c.distance;
    return turn(vec2f(dot(p,c.right),dot(p,c.up)),c.roll)/(depth*c.span);
}

@vertex fn xrWater(@builtin(vertex_index) i:u32)->XrWater {
    let c=xrLens();
    let uv=vec2f(f32((i<<1u)&2u),f32(i&2u));
    let eyes=vec4f(xrEye(c,-0.476),xrEye(c,0.476));
    return XrWater(vec4f(uv*vec2f(2.,-2.)+vec2f(-1.,1.),1.,1.),uv,eyes);
}

// Four fronts can coexist on each side. A bright panned attack
// reaches the pores on the corresponding side of the hammer first.
fn xrImpulse(pos:vec2f,side:f32)->f32 {
    let age=s.marks[4];
    let source=(0.57+0.43*side*s.side[2])*s.marks[5];
    let radius=length(pos);
    let d=(radius-1.079*age)*43.;
    return dot(source,vec4f(1.)/((1.+d*d)*(1.+11.*age*age)));
}

@fragment fn xrTrench(p:XrWater)->@location(0) vec4f {
    let t=s.special.y;
    let aspect=s.view.x/s.view.y;
    let phase=s.special.z*0.319;
    let q=vec2f((2.*p.uv.x-1.)*aspect,1.-2.*p.uv.y);
    let drift=t*0.131+phase;
    let high=0.99+0.371*cos(t*0.213+phase);
    let lamp=vec2f(0.61*sin(0.319*t+phase)+0.113*s.stereo.x,1.331);
    let d=lamp-q;
    let ray=d.x/(d.y+0.47);
    let shimmer=noise2(vec2f(17.1*ray+drift,0.21*t));
    let beam=noise2(vec2f(4.31*ray-drift,0.171*t))+0.431*shimmer;
    let g=vec2f(q.x-0.517*drift,q.y);
    let haze=noise2(3.71*g+1.3*beam);
    let specks=dust(g*16.,0.731*t)+0.63*dust((g-vec2f(0.173*t,0.061*t))*39.,0.731*t);
    let path=pin(dot(d,d),1.37);
    let tide=vec2f(q.x+0.239*q.y,q.y-0.079*t);
    let point=vec2f(tide.x*4.19+drift,tide.y*11.3);
    let web=sin(point.y+3.13*noise2(point*0.23));
    let sheet=pin(web+0.87*cos(point.x+sin(0.41*point.y)),0.093);
    let ice=mix(XR_INDIGO,XR_CYAN,0.59);
    let bright=path*beam*(0.381+0.311*haze);
    let deep=XR_DEEP+XR_INDIGO*0.041*(0.41+haze);
    let shafts=ice*bright*high+XR_ICE*path*sheet*sq(beam)*0.23;
    let mist=XR_ICE*specks*(0.49+1.31*path);

    // Threads of plankton catch the first transients. The stream falls
    // away into the distance as the shark turns to pass overhead.
    let rise=smoothstep(12.31,18.7,t);
    let key=mix(p.uv.x,1.-p.uv.y,rise);
    let pulse=sampleHistory(key,0.);
    let curtain=mix(q.y+0.71-0.053*haze,abs(q.x)-0.731,rise);
    let lobe=sin(83.71*curtain-1.13*t+5.39*haze);
    let tone=mix(XR_NEON,XR_CYAN,key);
    let echo=pin(curtain-0.031*beam,0.131)*(0.049+0.119*pulse);
    let wake=tone*echo*(0.43*lobe+0.611+specks);
    let school=vec2f((q.x-0.29*t)*7.13,(q.y+0.057*sin(3.71*q.x-0.771*t))*19.);
    let id=seedAt(floor(school));
    let body=fract(school)-0.5-0.397*(fract(id*vec2f(17.1,21.79))-0.5);
    let fleck=length(body*vec2f(0.79,1.29));
    let flash=0.51+0.49*sin(id*17.+t*(0.89+1.711*id));
    let twinkle=smoothstep(0.371,0.937,id)*flash;
    let splinter=(1.-smoothstep(0.033,0.077,fleck))+0.19*pin(fleck,0.131);
    let krill=splinter*twinkle*pin(curtain,0.33)*tone*(0.53+1.31*pulse);
    let rings=xrImpulse(q-p.eyes.xy,-1.)+xrImpulse(q-p.eyes.zw,1.);
    let sensors=mix(XR_AMBER,XR_ICE,0.43+0.39*web)*rings;
    let wave=sensors*(0.191+0.313*haze+1.29*specks);
    return vec4f(deep+shafts+mist+wake+krill+wave,1.);
}
