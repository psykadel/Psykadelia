// Overdrive. One wet ribbon of tarmac and a city played by the two
// channels. World +Z is down the road. The coupe is baked facing -Z.
// A full wrap of the beat clock covers exactly 1,536 metres.
const OD_CYAN=vec3f(0.009,0.819,1.71);
const OD_PINK=vec3f(1.71,0.023,0.329);
const OD_HONEY=vec3f(1.93,0.453,0.031);
const OD_TYRE=vec3f(0.003,0.001,0.011);

fn odDistance()->f32 {
    return 4.*s.wheel.x+4.61*s.special.y+16.*floor(s.special.z*0.5);
}

fn odDusk()->f32 {
    let t=s.special.y;
    return smoothstep(3.51,9.71,t)*(1.-smoothstep(16.71,22.61,t));
}

fn odBend(z:f32)->f32 {
    // Translate and turn the world into the tangent frame at the
    // current station. The edges and the buildings share this curve.
    let k=TAU/192.;
    let a=odDistance()*k;
    let b=z*k;
    let y=sin(a+b)-sin(a)-b*cos(a);
    let x=cos(2.*(a+b))-cos(2.*a)+2.*b*sin(2.*a);
    return 11.1*y+1.73*x;
}

fn odLens()->vec4f {
    let t=s.special.y;
    let f=min(1.,s.view.x/(1.03*s.view.y));
    let curve=sin(odDistance()*TAU/192.);
    let focus=(1.751+0.067*cos(0.71*t))*f;
    let lift=(1.693+0.071*sin(t*0.71)+0.077*s.pose.y)/mix(0.39,1.,f);
    let pitch=0.033+0.067*cos(0.41*t)-0.019*s.pose.y;
    let roll=curve*0.054+0.031*s.stereo.x;
    return vec4f(focus,lift,pitch,roll);
}

fn odProject(p:vec3f,lens:vec4f)->vec4f {
    let v=vec2f(p.x,p.y-lens.y)*lens.x+vec2f(0.,lens.z*p.z);
    let clip=turn(v,lens.w)*vec2f(s.view.y/s.view.x,1.);
    return vec4f(clip,p.z-0.57,p.z);
}

fn odVehicle()->vec4f {
    let t=s.special.y;
    let z=5.67+0.337*cos(0.571*t)+0.113*s.pose.w;
    let drift=0.619*sin(0.531*t)+0.213*s.stereo.x;
    let yaw=-0.21*sin(0.79*t+0.21)+0.079*s.stereo.x+0.031*odBend(11.);
    return vec4f(odBend(z)+drift,z,yaw,0.043*drift-0.039*yaw);
}

fn odSpring()->f32 {
    let age=s.marks[0]*9.71;
    let k=age*age;
    return dot(s.marks[1],4.*k/((1.+k)*(1.+k)));
}

struct OverdrivePanel {
    @builtin(position) pos:vec4f,
    @location(0) p:vec3f,
    @location(1) n:vec3f,
    @location(2) local:vec3f,
    @location(3) @interpolate(flat) code:vec4u,
    @location(4) note:vec3f,
}

@vertex fn overdriveCar(@location(0) point:vec4i,@location(1) normal:vec4f,
                        @location(2) code:vec4u)->OverdrivePanel {
    let source=vec3f(point.xyz)*(2./32767.);
    let car=odVehicle();
    var p=source;
    var n=normal.xyz;
    let part=code.y;
    let cam=odLens();
    let t=s.special.y;
    let bounce=odSpring();
    if part>=1u && part<=4u {
        // Seven swept spokes and the alloy rim run without slip.
        let hub=vec2f(0.327,select(-1.174,1.174,code.z>1u));
        let angle=-odDistance()*(TAU*23./48.);
        p=vec3f(p.x,hub+turn(p.yz-hub,angle));
        n=vec3f(n.x,turn(n.yz,angle));
    } else {
        if part==8u {
            let raise=0.101*odDusk()+0.041*s.lead.z;
            p.y+=raise*smoothstep(0.69,0.93,p.y);
        }
        let ride=-0.053*bounce+0.017*s.tone.z+0.008*cos(t*3.31);
        p=vec3f(turn(p.xy-vec2f(0.,0.37),car.w)+vec2f(0.,0.37+ride),p.z);
        n=vec3f(turn(n.xy,car.w),n.z);
    }
    let xz=turn(vec2f(p.x,-p.z),car.z)+car.xy;
    let nn=turn(vec2f(n.x,-n.z),car.z);
    let world=vec3f(xz.x,p.y,xz.y);
    let key=f32(code.z)/127.;
    let detail=sampleDetail(f32(code.z),0);
    let side=select(-1.,1.,source.x>0.);
    let live=sampleHistory(key,0.)*(1.+0.84*side*(detail.x*2.-1.));
    let note=vec3f(satur(1.53*live+0.31*detail.z),detail.y,sampleHistory(key,39.));
    return OverdrivePanel(odProject(world,cam),world,vec3f(nn.x,n.y,nn.y),source,code,note);
}

@fragment fn overdrivePaint(p:OverdrivePanel)->@location(0) vec4f {
    let metal=p.code.x;
    let part=p.code.y;
    let light=p.note.x;
    let old=p.note.z;
    let q=p.local;
    let n=normalize(p.n);
    let eye=normalize(vec3f(0.,odLens().y,0.)-p.p);
    let v=reflect(-eye,n);
    let rim=1.-satur(dot(n,eye));
    let dusk=odDusk();
    let t=s.special.y;
    let hue=0.5+0.5*cos(0.31*t+s.special.z*0.371);
    let paint=mix(vec3f(0.103,0.007,0.531),vec3f(0.71,0.009,0.123),hue);
    let sun=vec3f(0.91,0.27,0.071)*satur(dot(n,normalize(vec3f(0.291,1.,0.719))));
    let glass=vec3f(0.017,0.027,0.131);
    let road=0.5+0.5*sin(13.*v.x+q.z*3.71+(TAU*76./1536.)*odDistance());
    let lamp=pin(v.y+0.03+0.071*cos(7.*v.x+0.31*t),0.171);
    let strip=mix(OD_PINK,OD_CYAN,0.5+0.5*cos(v.x*6.+0.47*t));
    let sky=strip*(0.17+0.71*lamp)*(0.33+0.67*road)+sun*(1.-0.71*dusk);
    var rgb=paint*(0.14+0.49*n.y+0.27*abs(n.x))+sky*(0.19+0.79*sq(rim));
    if metal==0u || metal==8u {
        rgb=OD_TYRE+sky*0.057;
    }
    if part==1u || part==2u {
        rgb=OD_TYRE*(0.79+0.69*n.y)+sky*0.017;
    } else if part==3u || part==4u {
        rgb=OD_CYAN*(0.39+0.33*n.y)+sky*0.91;
    } else if part==5u {
        let height=(q.y-0.47)/0.154;
        let bar=1.-smoothstep(light-0.047,light+0.043,height-0.12);
        let live=mix(OD_PINK,OD_HONEY,0.61*light+0.37*p.note.y);
        let hold=pin(height-0.13-satur(old*1.39)*0.79,0.113);
        rgb=vec3f(0.167,0.003,0.027)+live*(0.131+0.39*light+1.91*bar+0.93*hold);
    } else if part==6u {
        rgb=mix(OD_CYAN,OD_HONEY,light)*(0.29+1.41*light+1.41*s.rhythm.z);
    } else if part==7u {
        rgb=OD_CYAN*(0.39+0.83*light);
    } else if part==8u && metal==4u {
        rgb=OD_PINK*(0.69+0.81*s.rhythm.w);
    } else if part==9u {
        rgb=glass+sky*(0.3+0.53*rim)+0.37*OD_CYAN*pin(v.y-0.57,0.039);
    }
    return vec4f(max(vec3f(0.),rgb),1.);
}

// The road becomes a tilted hall of lights in the middle of a phrase.
// Divide travel into eight-metre stations, a divisor of the beat cycle.
struct OverdriveArch {
    @builtin(position) pos:vec4f,
    @location(0) coord:vec2f,
    @location(1) @interpolate(flat) tone:vec4f,
}

@vertex fn overdriveGate(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->OverdriveArch {
    let time=s.special.y;
    let s0=odDistance()/8.;
    let station=(u32(floor(s0))+i)%192u;
    let z=(f32(i)+1.-fract(s0))*8.;
    let reach=time+0.051*z;
    let open=smoothstep(6.59,9.39,reach)*(1.-smoothstep(15.7,18.83,reach));
    let key=0.53+0.43*random(station+31u);
    let live=sampleHistory(key,0.);
    let hold=sampleHistory(key,38.);
    let detail=sampleDetail(key*127.,0);
    let wave=f32(station)*(TAU/16.)-time*0.71;
    let tilt=0.31*sin(wave)+0.087*s.stereo.x;
    let span=3.77+0.49*cos(wave*2.)+0.87*hold;
    let height=5.7+0.59*sin(wave)-0.41*odSpring()+0.39*live;
    let hinge=vec2f(1.23*sin(wave)-0.71*tilt,height);
    let beam=turn(vec2f(span,0.),tilt);
    let face=v/6u;
    let left=hinge-beam;
    let right=hinge+beam;
    // A shared miter keeps both glowing fillets joined even when
    // the roof banks hard. The feet stay flat against the surface.
    let west=vec2f(-4.71,0.);
    let east=vec2f(4.71,0.);
    let a=normalize(left-west);
    let b=normalize(right-left);
    let c=normalize(east-right);
    let m=(a+b)/max(0.17,1.+dot(a,b));
    let n=(b+c)/max(0.17,1.+dot(b,c));
    let uv=odCorner(v);
    let edge=2.*uv.y-1.;
    let gauge=(0.191+0.071*live)*open*(1.-smoothstep(119.,171.,z));
    let u=edge*gauge;
    let atLeft=left+vec2f(-m.y,m.x)*u;
    let atRight=right+vec2f(-n.y,n.x)*u;
    var lo=atLeft;
    var hi=atRight;
    if face==0u {lo=west-vec2f(u,0.);hi=atLeft;}
    if face==2u {lo=atRight;hi=east+vec2f(u,0.);}
    let point=mix(lo,hi,uv.x);
    let world=vec3f(odBend(z)+point.x,point.y,z);
    let view=vec2f(edge,uv.x+f32(face));
    let color=vec4f(0.5+0.5*sin(wave),live,detail.y,hold);
    return OverdriveArch(odProject(world,odLens()),view,color);
}

@fragment fn overdriveTube(p:OverdriveArch)->@location(0) vec4f {
    let k=p.coord.x;
    let aa=min(0.91,max(0.001,fwidth(k)*0.63));
    let tone=mix(OD_CYAN,OD_PINK,smoothstep(0.13,0.87,p.tone.x));
    // Ascend the same scale from either foot to the crown.
    let key=0.983-0.447*abs(p.coord.y-1.5);
    let light=sampleHistory(key,0.);
    let fillet=stroke(k+0.67,0.079,aa);
    let beam=stroke(k-0.51,0.161,aa);
    let shadow=0.5+0.5*cos(k*PI);
    let glass=vec3f(0.029,0.007,0.093)*(0.51+0.39*shadow);
    let spark=0.17+1.71*light+0.97*p.tone.y;
    let dark=0.51+0.41*cos(37.699*p.coord.y-1.43*s.special.y);
    let ticks=odStrip(39.*p.coord.y,0.61,39.*fwidth(p.coord.y));
    let display=stroke(k+0.21,0.071+0.29*light,aa)*ticks;
    let glow=0.069+beam*spark+fillet*(0.31+0.47*dark)+display*light;
    let rgb=glass+tone*glow+OD_HONEY*(0.13+0.53*p.tone.w+0.131*p.tone.z)*pin(k-0.39,0.19);
    return vec4f(rgb,1.);
}

// Recycle each lot behind the camera. Hash the world station, never
// the visible slot, so the tower keeps its lights all the way past.
fn odCorner(c:u32)->vec2f {
    let id=array<u32,6>(0u,1u,2u,2u,1u,3u)[c%6u];
    return vec2f(f32(id%2u),f32(id/2u));
}

struct OverdriveLot {
    @builtin(position) pos:vec4f,
    @location(0) uv:vec2f,
    @location(1) wall:vec2f,
    @location(2) @interpolate(flat) state:vec4f,
    @location(3) @interpolate(flat) note:vec4f,
}

@vertex fn overdriveCity(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->OverdriveLot {
    let t=s.special.y;
    let step=odDistance()/4.;
    let slot=i/4u;
    let side=select(-1.,1.,i%2u==0u);
    let line=i/2u%2u;
    let block=(u32(floor(step))+slot)%384u;
    let seed=4u*block+i%4u;
    let id=random(seed+13u);
    let z=(f32(slot)+1.-fract(step))*4.+0.63+0.89*f32(line);
    let approach=t+z*0.051;
    let rise=smoothstep(2.57,6.81,approach)*(1.-smoothstep(17.31,21.71,approach));
    let show=max(0.0001,rise);
    let key=0.511+0.47*random(seed+433u);
    let info=sampleDetail(key*127.,0);
    let live=sampleHistory(key,0.)*(1.+0.83*side*(info.x*2.-1.));
    let ring=sampleHistory(key,19.+27.*id);
    let note=satur(live*2.13+info.z*0.31);
    let width=2.07+1.61*random(seed+638u);
    let depth=2.31+1.41*random(seed+215u);
    let far=f32(line);
    let h=(1.71+id*id*7.37+far*(2.91+6.71*id)+1.77*ring+0.67*note)*show;
    let base=6.43+far*5.21+3.71*random(seed+972u)+17.*sq(1.-rise);
    let center=odBend(z)+side*base;
    let uv=odCorner(v);
    let face=v/6u;
    var pos=vec3f(center+(uv.x-0.5)*width,h*uv.y,z-0.5*depth);
    var size=vec2f(width,h);
    if face==1u {
        pos.x=center-sign(center)*0.5*width;
        pos.z+=(uv.x*depth);
        size.x=depth;
    } else if face==2u {
        pos.y=h;
        pos.z+=uv.y*depth;
        size.y=depth;
    }
    let distant=smoothstep(93.,131.,z);
    let data=vec4f(id,f32(face),distant,rise);
    let clip=select(vec4f(0.,0.,-1.,1.),odProject(pos,odLens()),rise>0.0001);
    return OverdriveLot(clip,uv*size,size,data,vec4f(note,ring,info.y,key));
}

@fragment fn overdriveTower(p:OverdriveLot)->@location(0) vec4f {
    let uv=p.uv;
    let size=p.wall;
    let id=p.state.x;
    let face=p.state.y;
    let distant=p.state.z;
    let rise=p.state.w;
    let f=max(fwidth(uv),vec2f(0.0001));
    let key=p.note.w;
    let hue=0.5+0.5*cos(13.91*id+0.21*s.special.y);
    let neon=mix(OD_PINK,OD_CYAN,smoothstep(0.27,0.73,hue));
    let glass=mix(vec3f(0.014,0.007,0.049),vec3f(0.037,0.019,0.139),hue);
    let live=p.note.x;
    let residue=p.note.y;
    let panes=uv*vec2f(2.63,2.47);
    let cell=floor(panes);
    let floorLight=seedAt(cell+97.*id);
    let lights=smoothstep(0.641,0.76,floorLight+0.13*residue);
    let tint=mix(OD_HONEY,neon,smoothstep(0.49,0.77,floorLight-0.13*p.note.z));
    let grid=odStrip(panes.x-0.49,0.47,f.x*2.63)*odStrip(panes.y-0.5,0.33,f.y*2.47);
    let blur=smoothstep(0.081,0.21,max(f.x,f.y));
    let interior=mix(grid*lights,0.039,blur);
    let corner=min(uv.x,size.x-uv.x);
    let cornice=stroke(size.y-uv.y-0.093,0.031,f.y);
    let floorStrips=odStrip(uv.y*0.77,0.026,f.y*0.77);
    let seam=stroke(corner-0.091,0.019,f.x);
    let enclosure=0.29+0.71*smoothstep(0.,0.31,uv.y);
    let tinting=0.061+0.17*live+0.097*residue;
    let spire=pin(size.y-uv.y,0.41+live);
    let office=glass*(0.69+0.33*sin(uv.y*2.71+13.53*id))+tint*interior*(0.71+1.37*live);
    let rib=mix(floorStrips,seam,step(0.53,id))*0.41+0.79*cornice;
    let bell=dot(s.marks[5],vec4f(1.)/(1.+s.marks[4]*s.marks[4]*391.));
    let glint=pin(uv.y/size.y-0.61-1.71*(key-0.73),0.14)*bell;
    let glare=1.-smoothstep(0.,0.31,corner);
    let after=pin(uv.y/size.y-residue*2.71,0.061);
    var rgb=office+neon*(rib*(1.-0.91*blur)*(0.39+live)+tinting*spire);
    rgb+=mix(OD_HONEY,neon,0.69)*(0.039*glare+0.319*glint+after*0.161*live);
    if face==2. {rgb=glass+0.051*neon;}
    rgb*=enclosure*(1.-0.39*face)*rise;
    let fog=mix(vec3f(0.731,0.077,0.19),vec3f(0.063,0.141,0.37),odDusk());
    return vec4f(mix(rgb,fog,0.071+0.71*distant),1.);
}

// Integrate the stripes over a pixel instead of sampling them at a
// single point. The same code covers the dashed line a metre away
// and a dozen repeats packed into one pixel at the horizon.
fn odRuler(x:f32,width:f32)->f32 {
    return width*floor(x)+min(width,fract(x));
}

fn odStrip(x:f32,width:f32,foot:f32)->f32 {
    let u=fract(x)+0.5*width;
    let span=max(0.001,foot);
    return satur((odRuler(u+0.5*span,width)-odRuler(u-0.5*span,width))/span);
}

fn odSky(q:vec2f,lens:vec4f,px:f32)->vec3f {
    let t=s.special.y;
    let dusk=odDusk();
    let angle=q.x/lens.x+0.41*cos(odDistance()*TAU/192.);
    let sky=vec2f(angle,q.y/lens.x);
    let ridge=noise2(vec2f(4.*angle,17.7))+0.317*noise2(vec2f(12.79*angle,71.1))
        +0.113*noise2(vec2f(37.41*angle,13.1));
    let u=clamp(abs(angle)*1.13,0.031,0.939);
    let echo=sampleHistory(u,47.);
    let band=sky.y-0.137*ridge-0.041*echo;
    let zenith=mix(vec3f(0.013,0.007,0.083),vec3f(0.003,0.007,0.061),dusk);
    let heart=mix(vec3f(1.951,0.257,0.033),vec3f(0.071,0.379,0.837),dusk);
    let haze=mix(vec3f(0.641,0.063,0.491),vec3f(0.221,0.027,0.481),dusk);
    let mist=weaveCloud(sky*vec2f(3.17,17.9)+vec2f(0.057*t,0.));
    var rgb=zenith+heart*pin(sky.y-0.017,0.113)
        +haze*pin(sky.y-0.097,0.211)*(0.31+0.69*mist);
    let wisps=pin(sky.y-0.17,0.16)*smoothstep(0.53,0.97,mist);
    rgb+=OD_PINK*wisps*0.317;
    let streak=0.53+0.41*cos(197.*sky.y);
    let gleam=pin(sky.y-0.083,0.169)*pin(angle,0.239);
    rgb+=OD_HONEY*gleam*(1.-dusk)*(0.53+0.47*streak);
    rgb+=vec3f(0.69,0.91,1.21)*dust(sky*53.,t)*1.87*smoothstep(0.149,0.391,sky.y);
    // A curtain of upper partials. A fresh strike draws the lower
    // hem. Each older row travels farther up the same fold of light.
    let along=sky.x+0.29*sin(2.37*sky.x+0.391*t+1.31*sky.y);
    let frequency=0.777+0.201*sin(2.91*along);
    let strike=sampleDetail(frequency*127.,0);
    let fresh=sampleHistory(frequency,0.);
    let bow=sky.y-0.291-0.079*sin(5.97*along+0.31*t)-0.047*cos(7.21*sky.x+t*0.53);
    let low=bow+0.139*fresh;
    let since=sampleHistory(frequency,clamp(97.*low,0.,149.));
    let hue=vec3f(0.21,0.036,0.93);
    let silk=mix(hue,vec3f(0.011,1.27,0.79),0.53+0.43*sin(3.7*along+t*0.41));
    let threads=0.71+0.29*noise2(vec2f(153.71*along,1.91*sky.y-t*0.31));
    let live=pin(low,0.017+0.041*fresh)*(fresh*1.21+0.71*strike.z);
    let drape=pin(low,0.213)*smoothstep(-0.033,0.071,low);
    let curtain=threads*drape*(0.137+1.51*since+0.61*strike.w);
    rgb+=silk*(live+curtain)*(0.39+0.73*dusk);
    // Beyond the last span, attacks peel away from the vanishing
    // point. A fixed stellar ray holds one bin of the stereo treble.
    if t>16.9 {
        let origin=sky-vec2f(0.137*cos(t*0.31),-0.043);
        let distance=length(origin);
        let sector=32.+(64./PI)*atan2(origin.x,origin.y);
        let number=u32(max(floor(sector),0.));
        let salt=random(number+19u);
        let key=0.53+0.439*random(number+111u);
        let age=clamp((distance-0.131)*(49.+73.*salt),0.,229.);
        let trail=detailHistory(key,age);
        let channel=1.+0.79*sign(origin.x)*(2.*trail.x-1.);
        let strike=trail.z*channel;
        let spread=abs(fract(sector)-0.5)*distance*(PI/64.);
        let taper=smoothstep(0.139,0.381,distance)*smoothstep(16.9,21.31,t);
        let core=stroke(spread,0.00083+0.0019*strike,px*0.53);
        let tail=pin(spread,0.0041+0.0039*trail.w);
        let comet=mix(OD_HONEY,OD_CYAN,salt);
        rgb+=comet*taper*(core*(0.031+1.97*strike+0.319*trail.w)+0.61*tail*strike);
    }
    let hill=mix(vec3f(0.033,0.009,0.183),haze,0.29)+heart*pin(sky.y,0.047);
    return mix(hill,rgb,smoothstep(-px,px,band));
}

fn odRoad(q:vec2f,ground:vec2f,local:vec2f,foot:vec2f)->vec3f {
    let z=ground.y;
    let x=local.x;
    let lane=abs(x);
    let y=local.y;
    let t=s.special.y;
    let car=odVehicle();
    let dusk=odDusk();
    let eye=turn(ground-car.xy,-car.z);
    let tail=-eye.y-1.87;
    let tyre=abs(eye.x);
    let shadow=max(tyre-0.91,abs(eye.y)-1.727);
    let water=vec2f(ground.x,y%1536.);
    let rough=noise2(water*vec2f(3.21,82./6.))+0.31*noise2(water*vec2f(17.3,41./6.));
    let grit=(rough-0.67)*(1.-smoothstep(0.06,0.47,foot.y));
    let asphalt=mix(vec3f(0.043,0.011,0.067),vec3f(0.011,0.019,0.043),dusk);
    var street=asphalt*(1.+0.71*grit);
    let track=pin(lane-0.831,0.273);
    street*=1.-0.41*track;
    let dash=odStrip(y/6.,0.317,foot.y/6.);
    let middle=stroke(lane-1.57,0.039,foot.x)*dash;
    let side=stroke(lane-4.27,0.051,foot.x);
    let keep=1.-smoothstep(0.031,0.41,foot.x);
    let grid=odStrip(y/3.,0.013,foot.y/3.)+odStrip(x/1.57,0.014,foot.x/1.57);
    let hull=OD_CYAN*grid*(0.037+0.071*dusk);
    street+=OD_CYAN*(middle*0.61+0.47*side)*keep+hull;
    let banks=0.49+0.49*cos(0.71*x+0.41*t);
    let slip=(0.19+0.71*banks)*pin(lane-2.91+grit,0.73);
    street+=OD_PINK*0.089*slip*dusk;
    let color=mix(OD_PINK,OD_CYAN,0.5+0.49*cos(y*TAU/8.));
    let key=satur((z-1.7)*0.037);
    let spectrum=sampleHistory(key,0.);
    let sill=(0.19+1.93*spectrum)*keep;
    let pad=odStrip(y,0.87,foot.y);
    let toothed=stroke(lane-4.513,0.11+0.227*spectrum,foot.x);
    street+=color*pad*toothed*sill;
    let beam=pin(lane-4.31+grit*0.61,0.57);
    street+=color*beam*(0.061+0.19*spectrum);
    // Rain turns the sixteen lenses on each side into short streaks
    // on the road. Older strikes lie further back in the puddles.
    let ripple=0.077*grit;
    let keyX=satur((tyre-0.179+ripple)*1.53);
    let wetKey=0.073+0.84*keyX;
    let ago=max(0.,tail*37.);
    let balance=detailHistory(wetKey,ago).x;
    let note=sampleHistory(wetKey,ago)*(1.+0.81*sign(eye.x)*(2.*balance-1.));
    let stain=pin(tyre-0.53+ripple,0.259)*pin(tail-0.39,0.797);
    let taillight=mix(OD_PINK,OD_HONEY,0.63*note);
    street+=taillight*stain*(0.163+0.53*note)*(0.69+grit)*smoothstep(-0.14,0.29,tail);
    let jet=pin(tyre-0.59+ripple,0.167)*pin(tail-0.297,0.53);
    let low=sampleHistory(0.097,0.);
    street+=mix(OD_CYAN,OD_HONEY,low)*jet*(0.21+0.79*s.rhythm.z+0.49*low);
    street*=0.113+0.887*smoothstep(-0.16,0.49,shadow);
    street+=OD_CYAN*pin(shadow,0.147)*(0.07+0.19*low)*smoothstep(0.47,0.91,tyre);
    let coast=smoothstep(4.65,4.71,lane);
    let offshore=0.5+grit*0.61;
    let wash=vec3f(0.021,0.003,0.061)+(OD_PINK*0.19+OD_CYAN*0.041)*sq(offshore)*pin(lane-4.7,7.);
    let tide=noise2(vec2f(0.41*ground.x,2.71*z+0.071*t));
    let reflection=0.5+0.5*sin(1.77*ground.x+0.31*z+0.79*t+2.7*tide);
    let strip=mix(OD_CYAN,OD_PINK,smoothstep(0.19,0.81,reflection));
    let sea=wash+strip*sq(tide)*dusk*(0.19+0.29*spectrum);
    let mist=mix(vec3f(0.711,0.036,0.11),vec3f(0.061,0.151,0.39),dusk);
    return mix(mix(street,sea,coast),mist,pin(q.y,0.047));
}

@fragment fn overdriveNight(pixel:Pixel)->@location(0) vec4f {
    let lens=odLens();
    let raw=(pixel.uv*2.-1.)*vec2f(s.view.x/s.view.y,-1.);
    let q=turn(raw,-lens.w)-vec2f(0.,lens.z);
    let z=clamp(lens.x*lens.y/max(0.001,-q.y),0.,231.);
    let worldX=q.x*z/lens.x;
    let local=vec2f(worldX-odBend(z),odDistance()+z);
    let foot=fwidth(local);
    let px=max(0.00001,fwidth(q.y));
    var rgb=vec3f(0.);
    if q.y<0. {
        rgb=odRoad(q,vec2f(worldX,z),local,foot);
    } else {
        rgb=odSky(q,lens,px);
    }
    return vec4f(rgb,1.);
}
