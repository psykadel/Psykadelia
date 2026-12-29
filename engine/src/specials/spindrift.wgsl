// Spindrift. Seventeen sails pick up individual pieces of type from
// a rain squall. By the end the same type is the crest of a breaker.
const SD_NIGHT=vec3f(0.0029,0.0051,0.023);
const SD_BLUE=vec3f(0.009,0.121,0.371);
const SD_JADE=vec3f(0.037,0.837,0.911);
const SD_BRASS=vec3f(1.49,0.429,0.061);
const SD_GOLD=vec3f(1.71,1.137,0.319);
const SD_LIGHT=vec3f(1.831,1.697,1.319);

struct SdLens {
    scale:vec2f,
    focus:vec2f,
    pitch:vec2f,
    distance:f32,
}

fn sdLens()->SdLens {
    let t=s.special.y;
    let ratio=s.view.x/s.view.y;
    let close=smoothstep(2.1,9.97,t)*(1.-smoothstep(11.93,18.11,t));
    let rise=smoothstep(14.2,22.1,t);
    let angle=0.061-0.101*close-0.047*rise;
    let height=max(1.13-0.429*close+0.17*rise,(1.513-0.998*close+0.23*rise)/ratio);
    let focus=vec2f(0.039+0.27*sin(0.357*t-2.193)*close,0.561+0.117*close+0.297*rise);
    return SdLens(height*vec2f(ratio,1.),focus,vec2f(cos(angle),sin(angle)),5.89*height);
}

fn sdProject(q:vec3f,c:SdLens)->vec4f {
    let p=q-vec3f(c.focus,0.);
    let w=1.-dot(p.zy,c.pitch)/c.distance;
    let xy=vec2f(p.x,dot(p.yz,c.pitch*vec2f(1.,-1.)));
    return vec4f(xy/c.scale,0.997*w-0.071,w);
}

fn sdYaw()->f32 {
    return 0.413+0.411*sin(0.441*s.special.y-1.571)+0.091*sin(0.731*s.special.z);
}

// Trochoidal swells. Horizontal displacement towards the crest
// concentrates the highlights. Sample the same two swells under the
// stem and stern to get the changing pitch of the keel.
fn sdSwell(xz:vec2f)->vec3f {
    let t=s.special.y;
    let a=dot(xz,vec2f(3.71,1.971))+1.791*t+TAU*fract(s.wheel.x/12.)+0.913*s.special.z;
    let b=dot(xz,vec2f(-1.97,5.71))-2.013*t-TAU*fract(s.wheel.y/8.);
    let h=vec2f(0.051+0.019*s.tone.x,0.029+0.011*s.stereo.y);
    let d=h*cos(vec2f(a,b));
    let y=dot(h,sin(vec2f(a,b)));
    return vec3f(0.791*d.x-0.292*d.y,y,0.42*d.x+0.84*d.y);
}

fn sdBeat(age:vec4f,vel:vec4f,delay:f32)->f32 {
    let x=(age-delay)*11.;
    return dot(vel,vec4f(1.)/(1.+x*x));
}

struct SdPrint {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) point:vec3f,
    @location(1) @interpolate(perspective,centroid) uv:vec2f,
    @location(2) @interpolate(flat) label:vec4f,
    @location(3) @interpolate(flat) song:vec4f,
    @location(4) @interpolate(perspective,centroid) normal:vec3f,
}

@vertex fn sdClipper(@location(0) point:vec4i,@location(1) normal:vec4f,
        @location(2) code:vec4u)->SdPrint {
    let t=s.special.y;
    let lens=sdLens();
    let yaw=sdYaw();
    let axis=vec2f(cos(yaw),sin(yaw));
    let bow=sdSwell(axis*0.673);
    let aft=sdSwell(-axis*0.673);
    let pitch=0.731*(bow.y-aft.y);
    let roll=0.119*sin(1.271*t)+0.073*s.pose.x;
    let drift=vec3f(0.083*sin(0.481*t),0.49*(bow.y+aft.y)+0.019*s.pose.z-0.013,0.);
    var p=vec3f(point.xyz)*(2./32767.);
    var n=normal.xyz;
    let glyph=code.y>=16u;
    let paper=vec2f(f32(code.w&1u),f32((code.w>>1u)&1u))-0.5;
    let column=f32(code.w>>2u)/63.;
    let line=(f32(code.y)-16.)/239.;
    let sail=vec2f(f32(code.z*256u+code.y),f32(code.w>>2u));
    let u=seedAt(sail+0.107*s.special.z);
    let v=seedAt(sail.yx+vec2f(5.37,33.521));
    let row=select(0.5,line,glyph);
    // Pitch lanes run stern to bow and up through each stack of
    // sails. Use the id rather than a corner position for the wind.
    let stack=select(f32(code.z),f32((code.z+1u)%5u),code.z>=4u);
    let high=select(satur(0.7*p.y),0.21+0.149*(stack+row),glyph);
    var key=satur(0.471+0.389*p.x);
    if glyph {
        key=0.113+0.219*column;
        if code.z>=4u {key=0.329+0.289*column;}
        if code.z>=9u {key=0.61+0.211*column;}
        if code.z>=14u {key=0.797+0.119*column+0.073*f32(code.z-14u);}
        if code.z==16u {key=0.013+0.137*column;}
    }
    let fill=1.-smoothstep(1.047,4.173,t-1.173*high-0.991*u);
    let away=smoothstep(15.513,21.91,t-1.091*v+1.07*high);
    let free=fill+away;
    let force=sdBeat(s.marks[0],s.marks[1],high*0.257);
    let click=sdBeat(s.marks[4],s.marks[5],0.217*(1.-row));
    let past=sampleHistory(key,9.+high*79.+row*27.);
    let level=sampleHistory(key,0.);
    let detail=sampleDetail(127.*key,0);
    let breeze=detail.x-0.5;
    let wind=0.47*level+0.49*past+0.383*force+0.179*detail.y+0.389*detail.z;
    if glyph {
        let puff=sin(PI*line)*(1.-0.91*sq(2.*column-1.));
        let flutter=sin(4.731*t-7.*column+row*4.891+0.711*f32(code.z));
        let strain=0.099*puff*(wind+0.133*flutter);
        p+=vec3f(strain,0.011*flutter*puff+0.021*detail.z,
                 0.63*strain+0.131*puff*breeze+0.011*click);
    }
    let rig=vec3f(p.x,turn(p.yz,roll));
    let hull=vec3f(turn(rig.xy,pitch),rig.z);
    let q=turn(hull.xz,yaw);
    var world=vec3f(q.x,hull.y,q.y)+drift;
    let shade=turn(n.xz,yaw);
    n=vec3f(shade.x,n.y,shade.y);

    if glyph {
        // Every letter follows a continuous path from rain to canvas
        // to a tightening curl. Only the corners differ within a quad.
        let surge=sin(0.917*t-0.371*wind);
        let path=u+0.033*sin(1.39*t-4.*u)+0.029*wind;
        let edge=1.-path;
        let finger=sin(73.*v+1.781*t-8.13*u);
        let phase=-0.193+6.473*path+0.079*finger+0.173*surge;
        let tail=1.709+0.37*sq(edge*edge);
        let r=0.183+tail*sq(edge)+(v-0.5)*(0.117+0.347*edge)+0.091*wind;
        let mid=vec2f(0.237+0.191*s.stereo.x+0.153*surge,1.317);
        let peak=r*(sin(phase)-0.531*edge);
        let reach=(lens.scale.y-1.3)*0.593;
        let curl=mid+vec2f(-r*cos(phase),peak/(1.+0.379*max(peak,0.))
                         +reach*smoothstep(-0.91,0.13,peak));
        let offset=turn(paper*vec2f(0.049,0.071)*(1.1-0.53*u),1.39-phase);
        let foam=vec3f(curl+offset,-0.77+0.68*v-0.391*u);
        let a=sin(PI*away);
        let flight=vec3f(0.273*sin(6.17*v+0.79*t)-1.319*u,
                         0.613*v+0.431+0.297*force,2.*u-0.591);
        world=mix(world,foam,away)+a*flight;
        let angle=0.489*sin(t*1.71+21.*v);
        let rain=vec2f(4.37*u-2.541+0.173*t,-0.367+3.23*v-0.397*(t-1.73));
        world=mix(world,vec3f(rain+turn(paper*vec2f(0.031,0.047),angle),3.*v-1.),fill);
    }
    let label=vec4f(f32(code.y),fract(u+0.209*v),free,column);
    let music=vec4f(wind,click,high,breeze);
    return SdPrint(sdProject(world,lens),p,paper,label,music,n);
}

// A small display face. Distances share a stroke width, so even
// a two-pixel mark keeps some ink as the camera draws away.
fn sdGlyph(q:vec2f,seed:f32)->f32 {
    let v=vec2f(q.x,1.29*q.y);
    let p=abs(v);
    let rune=u32(13.*seed);
    switch rune {
        case 0u: {return abs(length(v)-0.309);}
        case 1u: {return max(min(p.x,p.y),max(p.x,p.y)-0.339);}
        case 2u: {return max(abs(p.y-0.151),p.x-0.291);}
        case 3u: {return length(vec2f(v.x,p.y-0.231))-0.033;}
        case 4u: {return min(length(v+vec2f(0.,0.397))-0.033,
                            max(p.x,abs(v.y-0.193)-0.281));}
        case 5u: {return max(min(abs(p.x-0.119),abs(p.y-0.189)),max(p.x-0.347,p.y-0.471));}
        case 6u: {return max(abs(v.x-0.53*v.y),p.y-0.431);}
        case 7u: {return max(abs(v.x+0.53*v.y),p.y-0.431);}
        case 8u: {return max(abs(p.x-0.171+0.327*p.y),p.y-0.493);}
        case 9u: {return max(min(abs(p.x-0.843*p.y),p.x),length(v)-0.391);}
        case 10u: {return max(min(abs(p.x-0.691*p.y),p.y),p.y-0.431);}
        case 11u: {return min(abs(length(vec2f(abs(v.x-0.07),v.y-0.17))-0.193),
                             length(v+vec2f(0.,0.397))-0.033);}
        default: {return max(abs(p.x+0.39*p.y-0.293),p.y-0.471);}
    }
}

@fragment fn sdType(p:SdPrint)->@location(0) vec4f {
    let aa=clamp(max(fwidth(p.uv.x),fwidth(p.uv.y))*0.57,0.017,0.269);
    let id=p.label.x;
    let wind=p.song.x;
    let rim=0.5+0.5*dot(p.normal,vec3f(-0.571,0.719,0.393));
    var color=SD_NIGHT+SD_BLUE*(0.043+0.127*rim);
    if id>=16. {
        let free=p.label.z;
        let seed=p.label.y;
        let d=sdGlyph(p.uv,seed);
        let ink=1.-smoothstep(0.069-aa,0.069+aa,d);
        let dye=smoothstep(0.053,0.981,free);
        let glow=satur(0.13+0.33*rim+0.51*wind+0.41*p.song.y);
        let edge=abs(2.*p.label.w-1.);
        let trim=smoothstep(0.71,0.99,edge);
        let fold=0.27+0.53*sin((id-16.)*(PI/239.))+0.179*trim;
        let copper=mix(SD_BRASS,SD_GOLD,glow);
        let silk=mix(copper,SD_LIGHT,0.37*seed+0.319*trim);
        let foam=mix(SD_JADE,SD_LIGHT,0.681*seed+0.29*glow);
        let colorant=mix(silk,foam,satur(dye+0.389*p.song.w));
        let light=0.193+0.701*glow+0.731*wind+0.311*p.song.y;
        let sheet=mix(SD_BLUE,copper,0.247*fold)*(0.081+0.457*glow+0.177*trim);
        if ink<0.41*dye && dye>0.057 {discard;}
        return vec4f(sheet*(1.-dye)+colorant*ink*light,1.);
    }
    if id==0. {
        let grain=pin(fract(67.*p.point.y+0.37*p.point.x)-0.5,0.071);
        color+=SD_JADE*grain*(0.051+0.139*wind)*rim;
    }
    if id==1. || id==2. {color+=mix(SD_BRASS,SD_GOLD,rim)*(0.071+0.41*rim+0.23*wind);}
    if id==3. {color+=mix(SD_BLUE,SD_JADE,rim)*(0.137+0.351*p.song.y);}
    if id==4. {color+=mix(SD_BRASS,SD_LIGHT,satur(wind*0.731))*(0.751+1.71*wind);}
    return vec4f(color,1.);
}

struct SdSea {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) sea:vec3f,
    @location(1) @interpolate(perspective,centroid) song:vec4f,
    @location(2) @interpolate(perspective,centroid) light:vec4f,
}

@vertex fn sdWave(@builtin(vertex_index) i:u32,@builtin(instance_index) j:u32)->SdSea {
    let lens=sdLens();
    let u=f32(i/2u)/192.;
    let v=f32(j+i%2u)/72.;
    let t=s.special.y;
    // Space the rows evenly in depth on the near side. Open them
    // out on the far side, where foreshortening hides the pitches.
    let linear=2.*v-1.;
    let w=1.+0.397*linear+sq(linear)*linear*select(0.453,4.31*sq(linear),linear>0.);
    let key=0.5+1.171*(u-0.5);
    let x=(2.*key-1.)*lens.scale.x*w+lens.focus.x;
    let z=(1.-w)*lens.distance;
    let a=sdSwell(vec2f(x,z));
    let age=7.+min(213.,abs(w-1.01)*177.);
    let voice=sampleHistory(key,0.);
    let detail=sampleDetail(127.*key,0);
    let past=sampleHistory(key,age);
    let impact=sdBeat(s.marks[0],s.marks[1],0.091*abs(z));
    let roll=sdBeat(s.marks[2],s.marks[3],0.221*abs(key-0.5));
    let pulse=0.451*voice+0.61*past+0.391*detail.z+0.213*detail.y;
    let phase=5.913*x-9.311*z+3.173*t+TAU*fract(s.wheel.y/4.);
    let b=sin(phase)*0.013+0.007*sin(15.77*x+9.31*z+4.19*t);
    let crest=0.047*pulse+0.017*roll+0.031*impact;
    let shore=(1.-smoothstep(1.39,4.91,w))*smoothstep(0.149,0.391,w);
    let p=vec3f(x,shore*(b+crest),z)+shore*a;
    let song=vec4f(pulse,roll,impact,detail.x-0.5);
    let light=vec4f(a.y*7.71+0.43,past,voice,shore);
    return SdSea(sdProject(p,lens),p,song,light);
}

@fragment fn sdOcean(p:SdSea)->@location(0) vec4f {
    let t=s.special.y;
    let q=p.sea.xz;
    let near=p.light.w;
    let chop=noise2(q*vec2f(4.31,16.57)+vec2f(1.21*t,-0.781*t));
    let salt=noise2(q*vec2f(11.7,53.1)+vec2f(1.171*t,0.31*t));
    let x=p.pos.x/s.view.x;
    let wave=p.light.x+0.391*chop+0.17*salt;
    let etch=pin(fract(wave*3.31)-0.5,0.133);
    let ink=mix(etch,0.349,smoothstep(0.057,0.351,fwidth(wave)));
    let sun=pin(x-0.739-0.051*smoothstep(14.,23.,t)-0.119*p.song.w+(chop-0.5)*0.291,0.071+0.049*salt);
    let flash=p.song.x+0.39*p.song.z+0.73*p.light.z;
    let spray=smoothstep(1.04,1.45,wave+0.071*flash+0.231*salt);
    let white=0.13+0.97*spray+0.193*ink;
    let echo=pin(0.5-x+0.041*salt,0.173)*pin(q.y,1.39);
    let foam=SD_JADE*white*(0.071+0.49*flash+0.171*chop);
    let gold=mix(SD_BRASS,SD_LIGHT,spray)*(0.079+0.79*ink)*(sun+0.337*echo)*(1.+flash);
    let glass=SD_BLUE*(0.031+0.183*chop+0.19*p.light.y+0.219*p.song.y);
    // A V-shaped trail, together with a narrow breaking wave under
    // the bow, ties the hull to the moving surface as it heels.
    let wake=turn(q-vec2f(0.083*sin(0.481*t),0.),-sdYaw());
    let behind=1.-wake.x;
    let rim=abs(wake.y)+0.071*(salt-0.5)-0.031;
    let crossWind=s.stereo.x*0.011;
    let width=max(0.047,0.057+0.091*behind);
    let crest=pin(rim-0.257*behind+crossWind,width)*pin(behind-0.63,0.897);
    let cut=pin(rim-0.133,0.057)*pin(wake.x,0.79);
    let spume=(0.091+0.813*salt*salt+0.171*ink)*(1.+0.357*flash);
    let sprayLine=(0.731*SD_JADE*crest+0.371*SD_LIGHT*cut)*spume;
    let color=SD_NIGHT+glass+gold+foam+sprayLine;
    return vec4f(mix(SD_BLUE*0.59+SD_GOLD*sun*0.337,color,near),1.);
}

@fragment fn sdGale(p:Pixel)->@location(0) vec4f {
    let t=s.special.y;
    let q=vec2f((2.*p.uv.x-1.)*s.view.x/s.view.y,1.-2.*p.uv.y);
    let aspect=s.view.x/s.view.y;
    let u=p.uv.x;
    let level=sampleHistory(u,0.);
    let v=0.51+0.41*q.y;
    let memory=sampleHistory(u,13.+87.*v);
    let flash=sdBeat(s.marks[4],s.marks[5],0.217*v);
    let sail=smoothstep(14.,23.,t);
    let sun=q-vec2f((0.471+0.101*sail)*aspect,0.429+0.063*sin(t*0.311)-0.471*sail);
    let r=length(sun);
    let radius=0.157-0.031*sail;
    let glint=pin(r-radius,0.007);
    let disk=1.-smoothstep(radius-0.003,radius+0.003,r);
    let dusting=dust(q*23.,0.39*t);
    let low=q*vec2f(1.39,4.137)+vec2f(-0.171*t,0.039*t);
    let cloud=0.631*noise2(low)+0.23*noise2(3.1*low+0.039*t)+0.137*noise2(7.49*low);
    let veil=smoothstep(0.31,0.813,cloud);
    let night=SD_NIGHT+SD_BLUE*pin(q.y-0.23,0.591)*(0.171+0.33*veil);
    let day=SD_BRASS*(0.173+0.221*cloud)*pin(q.y-0.117,0.197);
    let shafts=pin(r,0.39)*(0.27+0.791*noise2(sun/max(0.017,r)*14.71+0.13*t));
    let light=mix(SD_BRASS,SD_GOLD,0.53+0.37*sail);
    let clouds=SD_JADE*(0.027+0.039*level+0.049*memory)*veil;
    let disc=(SD_LIGHT*disk+light*glint)*(1.29-0.931*veil);
    let glow=light*((0.17+0.371*memory)*shafts+pin(r,0.177)*0.319);
    let stars=SD_LIGHT*dusting*(1.-veil)*(0.571+0.391*flash);
    // Slant the compositor's columns into the wind.
    let rain=vec2f(q.x+0.391*q.y,q.y)*vec2f(29.,19.);
    let lane=seedAt(vec2f(floor(rain.x),s.special.z));
    let sky=night+day*sail+stars+clouds+disc+glow;
    if lane<0.63 {return vec4f(sky,1.);}
    let grid=rain+vec2f(0.,(2.71+3.171*lane)*t);
    let glyph=seedAt(floor(grid));
    let d=sdGlyph(fract(grid)-0.5,glyph);
    let ink=1.-smoothstep(0.017,0.18,d);
    let storm=ink*smoothstep(0.63,0.931,lane)*pin(glyph-0.57,0.319);
    let column=SD_JADE*storm*(0.051+0.271*level+0.237*flash+0.071*memory);
    return vec4f(sky+column,1.);
}
