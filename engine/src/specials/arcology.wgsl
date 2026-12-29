// ARCOLOGY. Follow one boulevard as the last two streets meet
// over the listener's head. Leave through the rim at sunset.
const AC_GLASS=vec3f(0.021,0.067,0.13);
const AC_TEAL=vec3f(0.031,1.21,1.13);
const AC_BLUE=vec3f(0.031,0.31,1.61);
const AC_GOLD=vec3f(1.91,0.817,0.14);
const AC_SUN=vec3f(2.11,1.241,0.67);
const AC_RED=vec3f(1.971,0.081,0.271);
const AC_PLUM=vec3f(0.631,0.061,0.917);

struct AcCamera {
    eye:vec3f, angle:vec3f, lens:vec2f, curl:f32, exit:f32,
}

fn acCamera()->AcCamera {
    let t=s.special.y;
    let a=s.view.x/s.view.y;
    let portrait=1.-smoothstep(0.58,1.24,a);
    let curl=0.023+0.977*smoothstep(2.31,11.91,t);
    let exit=smoothstep(13.97,22.83,t);
    let approach=smoothstep(0.,14.3,t);
    let sweep=(1.-curl)*(1.-exit);
    let z=1.639-1.216*approach+exit*(3.94+portrait*0.24)-0.336*portrait*sweep;
    let eye=vec3f(0.141*sin(0.71*t+0.773*s.special.z)*(1.-exit),
                  -(0.39+0.161*sin(0.63*t)-0.293*portrait)*sweep,z);
    let bank=curl*(0.127*sin(t*0.79)+0.86*smoothstep(9.,17.3,t)+
                   1.071*smoothstep(17.,26.,t));
    let angle=vec3f(-0.083*sin(t*0.77)*(1.-exit)+0.52*exit,
                    0.257*sweep+0.071*cos(0.51*t)+0.13*exit,bank+0.071*s.stereo.x);
    let lens=mix(1.431,1.179,approach)+0.591*exit;
    let wide=vec2f(1./a,1.);
    let held=min(1.,a)+0.24*portrait*(1.-exit);
    return AcCamera(eye,angle,lens*wide*held,curl,exit);
}

fn acRotate(v:vec3f,a:vec3f)->vec3f {
    let q=turn(v.xy,a.z);
    let xz=turn(vec2f(q.x,v.z),a.x);
    return vec3f(xz.x,turn(vec2f(q.y,xz.y),a.y));
}

fn acClip(p:vec3f,c:AcCamera)->vec4f {
    let v=acRotate(p,c.angle)-c.eye;
    return vec4f(v.xy*c.lens,-0.971*v.z-0.061,-v.z);
}

struct AcStreet {
    center:vec3f, along:vec3f, normal:vec3f,
}

// Distance between streets along the surface stays constant as it rolls.
fn acStreet(k:f32,z:f32,c:AcCamera)->AcStreet {
    let angle=TAU*(k-0.5)*c.curl;
    let a=sin(angle);
    let b=cos(angle);
    let p=vec3f(a/c.curl,(1.-b)/c.curl-1.,z);
    return AcStreet(p,vec3f(b,a,0.),vec3f(-a,b,0.));
}

struct AcBlock {
    @builtin(position) pos:vec4f,
    @location(0) uv:vec2f,
    @location(1) @interpolate(flat) code:vec4f,
    @location(2) @interpolate(flat) tone:vec4f,
    @location(3) @interpolate(flat) wall:vec4f,
}

fn acPulse(k:f32,side:f32)->f32 {
    let group=min(2u,u32(k*3.));
    let age=s.marks[2u*group];
    let x=(age-0.097)*11.3;
    let amp=s.marks[2u*group+1u]*(1.+0.63*s.side[group]*side);
    return dot(amp,smoothstep(vec4f(-0.019),vec4f(0.079),age)/(1.+x*x));
}

fn acTone(k:f32,d:f32)->vec4f {
    let now=sampleHistory(k,0.);
    let chord=sampleHistory(k,3.+d*119.);
    let note=sampleDetail(127.*k,0);
    return vec4f(now,chord,note.z+0.37*note.y,(note.x-0.5)*now);
}

@vertex fn acBlock(@builtin(vertex_index) id:u32,@builtin(instance_index) i:u32)->AcBlock {
    let c=acCamera();
    let x=i%64u;
    let row=i/64u%20u;
    let roof=i>=1280u;
    let j=f32(row);
    let k=(f32(x)+0.5)/64.;
    let lane=(2.*f32(x)+f32(row%2u))/127.;
    let z=1.078-0.1135*j;
    let base=acStreet(k,z,c);
    let seed=vec2f(f32(x),j)+s.special.z;
    let rand=seedAt(seed);
    let sort=seedAt(seed.yx+vec2f(31.271,41.61));
    let district=smoothstep(0.03,0.91,0.43+0.47*sin(k*51.19+z*7.53));
    let v=acTone(lane,j/19.);
    let rush=dot(v.xyz,vec3f(0.19,0.211,0.061));
    let avenue=smoothstep(0.014,0.046,abs(k-0.5));
    let top=0.021+0.016*sort+avenue*(0.29*rand*rand*district+0.063*sort+rush);
    let rises=0.53+0.39*sort;
    let start=select(-0.003,top*rises,roof);
    let end=select(top*rises,top,roof);
    let scale=select(1.,0.29+0.413*rand,roof);
    let h=vec3f((0.077+0.013*rand)*scale,end-start,(0.071+0.019*sort)*scale);
    let center=base.center+base.normal*(0.5*(end+start));
    let side=(id/6u)%3u;
    let corner=array<u32,6>(0,1,2,1,3,2)[id%6u];
    let uv=vec2f(f32(corner%2u),f32(corner/2u));
    let axis=vec3f(0.,0.,1.);
    let face=select(select(base.along,base.normal,side==1u),axis,side==2u);
    // Above the roofline a tapered tower can show both side walls.
    let facing=dot(acRotate(face,c.angle),c.eye-acRotate(center,c.angle));
    let sign=select(select(-1.,1.,facing>0.),select(-1.,1.,id>=18u),side==0u);
    let xAxis=select(base.along*h.x,axis*h.z,side==0u);
    let yAxis=select(base.normal*h.y,axis*h.z,side==1u);
    // A rectangular footprint at the ground subtends a smaller arc
    // at roof level. Preserve the gaps even on the loudest chord.
    let local=0.5*sign*h[side]*face+(uv.x-0.5)*xAxis+(uv.y-0.5)*yAxis;
    let radius=0.5*(end+start)+dot(local,base.normal);
    let p=center+local-c.curl*radius*dot(local,base.along)*base.along;
    let clip=acClip(p,c);
    let code=vec4f(rand,sort,select(0.,1.,roof),f32(side));
    let n=face*sign;
    let wall=vec4f(dot(n,vec3f(-0.47,0.031,-0.731)),j,select(h.y,h.z,side==1u),k);
    return AcBlock(clip,uv,code,v,wall);
}

fn acSign(k:f32)->vec3f {
    let cold=mix(AC_BLUE,AC_TEAL,smoothstep(0.,0.39,k));
    let warm=mix(AC_GOLD,AC_RED,smoothstep(0.59,0.91,k));
    return mix(cold,warm,smoothstep(0.473,0.529,k));
}

fn acPane(x:f32,width:f32)->f32 {
    let aa=max(0.013,0.69*fwidth(x));
    let mask=1.-smoothstep(width-aa,width+aa,abs(fract(x)-0.5));
    return mix(mask,2.*width,smoothstep(0.213,0.551,aa));
}

@fragment fn acTower(a:AcBlock)->@location(0) vec4f {
    let p=clamp(a.uv,vec2f(0.),vec2f(1.));
    let id=a.code.y;
    let roof=a.code.z;
    let terrace=a.code.w==1.;
    let k=a.wall.w;
    let h=a.wall.z;
    let v=a.tone;
    let width=2.+floor(3.*id)-roof;
    let height=h*54.+0.13;
    let x=a.uv.x*width;
    let y=a.uv.y*height;
    let windows=acPane(x,0.329)*acPane(y,0.19);
    let edge=min(p,1.-p)*vec2f(width,height);
    let frame=min(edge.x,edge.y);
    let glass=pin(max(frame,0.),0.118)*(1.-smoothstep(0.21,0.89,fwidth(frame)));
    let visible=1.-smoothstep(0.437,1.13,fwidth(y));
    let beam=abs(fract(p.y*0.5+v.w*0.131-0.13*s.special.y+id)-0.5);
    let line=pin(beam,0.036);
    let tint=acSign(k);
    let shadow=select(0.21+0.79*p.y,1.,terrace);
    let sun=max(a.wall.x,0.);
    let neon=dot(v.xyz,vec3f(0.71,0.861,0.91));
    let lit=0.27+0.89*v.x+0.69*v.y+0.41*v.z;
    let base=AC_GLASS*(0.19+0.53*id+0.23*neon)+vec3f(0.041,0.006,0.081)*roof;
    let flood=AC_SUN*(0.031+0.26*sun*sun)*shadow;
    var col=base+flood;
    if terrace {
        col+=tint*((0.31+0.4*roof)*glass+0.17*windows)*lit;
        col+=vec3f(1.,0.41,0.19)*roof*(0.16+0.21*id+0.24*v.y);
    } else {
        let lounge=0.51+0.39*visible*cos(2.131*y+id*17.-0.43*s.special.y);
        col+=mix(tint,AC_GOLD,a.code.x*a.code.x)*windows*(0.17+0.84*lounge)*lit;
        col+=tint*glass*0.23*(0.29+lit)+AC_SUN*line*windows*(0.17+neon);
        col*=0.59+0.41*shadow;
    }
    let mist=smoothstep(1.44,3.51,1./a.pos.w)*(1.-smoothstep(14.,19.,s.special.y));
    return vec4f(mix(col,vec3f(0.613,0.189,0.351),0.37*mist),1.);
}

struct AcPath {
    @builtin(position) pos:vec4f,
    @location(0) uv:vec2f,
}

@vertex fn acLand(@builtin(vertex_index) id:u32)->AcPath {
    let c=acCamera();
    let uv=vec2f(f32(id/2u)/64.,f32(id%2u));
    let q=acStreet(uv.x,(0.5-uv.y)*2.32,c);
    return AcPath(acClip(q.center,c),uv);
}

@fragment fn acRoad(a:AcPath,@builtin(front_facing) outside:bool)->@location(0) vec4f {
    let x=64.*a.uv.x;
    let y=a.uv.y*20.441-0.221;
    let along=acPane(x+0.5,0.071);
    let crossway=acPane(y+0.5,0.043);
    let traffic=pin(fract(0.69*y+0.13*floor(x+0.5)+s.special.y*0.49)-0.5,0.101);
    let deck=acPane(y*4.,0.453);
    let sign=acSign(a.uv.x);
    var col=AC_GLASS*(0.23+0.61*deck);
    col+=sign*(0.29+1.27*traffic)*along+AC_GOLD*crossway*0.41;
    if outside {
        col=AC_GLASS*(0.39+deck)+AC_GOLD*along*crossway;
    }
    return vec4f(col,1.);
}

struct AcRim {
    @builtin(position) pos:vec4f,
    @location(0) uv:vec2f,
    @location(1) @interpolate(perspective,centroid) n:vec3f,
    @location(2) @interpolate(flat) info:vec4f,
    @location(3) @interpolate(flat) code:vec4u,
}

@vertex fn acDeploy(@location(0) point:vec4i,@location(1) normal:vec4f,
                    @location(2) code:vec4u)->AcRim {
    let c=acCamera();
    if s.special.y<11.9 {
        return AcRim(vec4f(0.,0.,-1.,1.),vec2f(0.),vec3f(0.,0.,1.),vec4f(0.),code);
    }
    let u=(f32(code.w)+0.5)/16.;
    let radial=turn(vec2f(1.,0.),TAU*u);
    let sign=2.*f32(code.z)-1.;
    let k=fract(0.75+u+0.0625*f32(code.z));
    var v=acTone(k,1.-f32(code.z));
    let pulse=acPulse(k,sign);
    v.z+=0.61*pulse;
    var p=vec3f(point.xyz)*(2./32767.);
    var n=normal.xyz;
    let pivot=vec3f(1.139*radial,1.201*sign);
    let h=vec2f(dot(p.xy-pivot.xy,radial),dot(p.xy,vec2f(-radial.y,radial.x)));
    if code.y>=3u {
        let open=smoothstep(0.21,0.89,c.exit);
        let angle=-sign*(1.43*(1.-open)+open*(0.31*v.x+0.21*v.w+0.49*pulse));
        let xz=turn(vec2f(h.x*(1.+0.33*open*pulse),p.z-pivot.z),angle);
        p=vec3f(p.xy+radial*(xz.x-h.x),xz.y+pivot.z);
        let nx=dot(n.xy,radial);
        let q=turn(vec2f(nx,n.z),angle);
        n=vec3f(n.xy+radial*(q.x-nx),q.y);
    }
    return AcRim(acClip(p,c),h,acRotate(n,c.angle),vec4f(k,v.xyz),code);
}

@fragment fn acHull(a:AcRim)->@location(0) vec4f {
    let n=normalize(a.n);
    let gold=a.code.x==1u;
    let sun=dot(n,normalize(vec3f(-0.71,0.49,0.81)));
    let power=dot(a.info.yzw,vec3f(0.813,0.41,0.71));
    let normal=reflect(vec3f(0.,0.,-1.),n);
    let shine=pin(normal.y+normal.x*0.43-0.311,0.089);
    let grid=acPane(20.*a.uv.x,0.44)*acPane(39.*a.uv.y,0.41);
    let trim=select(vec3f(0.46,0.57,0.721),AC_GOLD,gold);
    let light=acSign(a.info.x);
    var col=trim*(0.17+0.27*sun+0.79*shine)+AC_GLASS;
    if a.code.x==3u {
        col=light*(0.51+2.31*power);
    }
    if a.code.y==4u {
        // Each half of the two rims receives alternate streets. An
        // attack starts at the bus, then travels to the wing tips.
        let u=satur(0.5+2.39*a.uv.y);
        let k=clamp(a.info.x+(u-0.5)/16.,0.,1.);
        let y=satur((a.uv.x-0.053)*3.17);
        let wave=sampleHistory(k,2.+21.*y);
        let flash=sampleHistory(k,0.);
        col=mix(AC_GOLD*0.31,AC_BLUE*0.61+AC_PLUM*0.17,grid);
        col*=0.41+0.39*sun+0.71*shine;
        col+=(0.29+0.69*grid)*light*(1.319*wave+0.43*flash+0.94*power);
    }
    return vec4f(max(vec3f(0.011),col),1.);
}

@fragment fn acDawn(a:Pixel)->@location(0) vec4f {
    let t=s.special.y;
    let p=(a.uv-0.5)*vec2f(2.*s.view.x/s.view.y,-2.);
    let twilight=smoothstep(1.,13.51,t);
    let away=smoothstep(13.97,22.83,t);
    let horizon=p.y+0.171+0.73*twilight;
    let eye=vec2f(-0.117+0.093*sin(0.481*t)-0.757*away,0.291*(1.-twilight)+0.67*away);
    let q=p-eye;
    let r=length(q);
    let radius=0.201+0.117*(1.-twilight)+0.059*away;
    let amber=pin(horizon,0.41);
    let dust=noise2(p*3.9-vec2f(0.07*t,0.));
    let dark=vec3f(0.013,0.007,0.049);
    let cloud=mix(vec3f(0.19,0.043,0.223),vec3f(0.791,0.157,0.193),amber);
    var col=mix(cloud*(0.51+0.71*dust)+amber*AC_GOLD*0.57,dark,twilight);
    let star=turn(p,0.013*t)*28.;
    let random=seedAt(floor(star));
    let uv=fract(star)-vec2f(0.16+0.68*random,0.51+0.351*sin(103.*random));
    col+=twilight*random*random*pin(length(uv),0.032)*AC_SUN;
    col+=twilight*mix(AC_PLUM,AC_BLUE,dust)*(0.01+0.193*pin(p.y-0.37*p.x+0.13*dust,0.21));
    let disk=1.-smoothstep(radius-0.003,radius+0.003,r);
    let corona=pin(r,1.27*radius)+0.34*pin(q.y,0.011)*pin(q.x,0.87);
    col+=mix(AC_GOLD,AC_RED,twilight)*corona*0.617;
    col=mix(col,mix(AC_GOLD,AC_SUN,satur(0.51+0.53*q.y/radius)),disk);
    return vec4f(col,1.);
}
