// Equilibrium. The two sides fall in opposite directions, then return
// the impulse. From overhead the faces of the resting stones form the
// two complementary halves of a taijitu.
const EQ_DARK=vec3f(0.0037,0.0079,0.019);
const EQ_JADE=vec3f(0.019,0.419,0.317);
const EQ_PEACOCK=vec3f(0.049,1.219,1.131);
const EQ_IVORY=vec3f(1.373,1.167,0.709);
const EQ_ORE=vec3f(1.329,0.489,0.053);
const EQ_CARMINE=vec3f(1.321,0.049,0.039);
const EQ_SKY=vec3f(0.571,0.893,1.241);

struct EqFrame {
    eye:vec3f, right:vec3f, up:vec3f, front:vec3f,
    aspect:f32, range:f32, time:f32, head:f32, phase:f32,
}

fn eqCamera()->EqFrame {
    let aspect=s.view.x/s.view.y;
    let t=s.special.y;
    let phase=s.special.z*0.231;
    let pull=smoothstep(1.173,14.791,t);
    let overhead=smoothstep(6.391,15.917,t);
    let end=smoothstep(19.71,26.93,t);
    let reveal=smoothstep(7.17,15.41,t)*(1.-smoothstep(20.937,25.971,t));
    let drift=0.053*s.stereo.x;
    let angle=0.139+0.43*pull+0.981*overhead-1.197*end;
    let spin=(0.397*cos(0.391*t)-0.031)*(1.-overhead)+0.161*sin(t*0.491)
        +0.531*end+drift+0.057*sin(phase);
    let right=vec3f(cos(spin),0.,-sin(spin));
    let view=vec3f(cos(angle)*sin(spin),sin(angle),cos(angle)*cos(spin));
    let up=cross(view,right);
    let distance=(4.13+38.83*pull-19.11*end)*max(1.,mix(0.73,0.963,pull)/aspect);
    let center=vec3f(-4.*(1.-pull),0.871-0.497*overhead,14.13*(1.-pull)+3.61*end);
    return EqFrame(center+view*distance,right,up,view,aspect,distance,t,reveal,phase);
}

// One tile tips freely until its top edge reaches its neighbour. Work
// backwards from that contact. Project each preceding top edge onto the
// normal of the leaning tile ahead. Its distance must equal the thickness.
// Nine neighbours are enough to settle to acos(thickness / spacing).
fn eqAngle(step:f32,count:f32,front:f32)->f32 {
    if step>front {return 0.;}
    let leading=min(count-1.,floor(front));
    let back=leading-step;
    if back>=9. && count>10. {return acos(0.22);}
    let hit=asin((1.-0.22)/1.8);
    let phase=clamp(front-leading,0.,1.);
    var angle=hit*phase*(0.39+0.61*phase);
    if leading==count-1. {
        angle+=((PI*0.5)-hit)*smoothstep(0.,1.719,front-count);
    }
    for(var j=0u;j<u32(back);j++) {
        angle+=asin((cos(angle)-0.22)/1.8);
    }
    return angle;
}

struct EqPiece {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) local:vec3f,
    @location(1) @interpolate(perspective,centroid) point:vec3f,
    @location(2) @interpolate(flat) normal:vec4f,
    @location(3) @interpolate(flat) music:vec4f,
    @location(4) @interpolate(flat) face:vec4f,
    @location(5) @interpolate(flat) camera:vec4f,
}

@vertex fn eqDomino(@location(0) point:vec4i,@location(1) normal:vec4f,
        @location(2) codes:vec4u,@builtin(instance_index) i:u32)->EqPiece {
    let x=f32(i%31u)-15.;
    let reach=floor(sqrt(15.31*15.31-x*x));
    let line=f32(i/31u);
    if line>2.*reach {
        return EqPiece(vec4f(2.,2.,0.,1.),vec3f(0.),vec3f(0.),vec4f(0.),vec4f(0.),vec4f(0.),vec4f(0.));
    }
    let c=eqCamera();
    let direction=select(-1.,1.,x>=0.);
    // Front to back during the approach so the first rank can hide
    // much of the field before the glaze is shaded.
    let slot=select(line,2.*reach-line,x>=0. && c.time<7.);
    let z=direction*(slot-reach);
    let band=(x+15.5+0.317*sin(1.371*z))/31.;
    let seed=seedAt(vec2f(x,z)+0.731);
    let live=sampleHistory(band,0.);
    let edge=sampleDetail(band*127.,0);
    let lag=sampleHistory(band,7.11+5.31*slot);
    let kick=dot(s.marks[1],vec4f(1.)/(1.+91.*
        (s.marks[0]-0.029*slot)*(s.marks[0]-0.029*slot)));
    let beat=fract(s.wheel.y);
    let barPhase=fract(s.wheel.z);
    let time=min(c.time-2.231,(26.07-c.time)*2.07);
    let delay=0.491*(15.-reach)+1.17*sin(x*0.573+c.phase)+0.791*direction;
    let speed=0.073*sin(TAU*beat-0.391*x)+0.173*cos(TAU*barPhase-0.197*x);
    let front=2.67*time+speed-delay;
    let angle=eqAngle(slot,2.*reach+1.,front);
    let local=vec3f(point.xyz)*(2./32767.);
    let dz=direction*0.11;
    let tip=turn(local.yz-vec2f(0.,dz),direction*angle);
    let pos=vec3f(x+local.x,tip.x,z+dz+tip.y);
    let n=vec3f(normal.x,turn(normal.yz,direction*angle));
    let r=pos-c.eye;
    let d= -dot(c.front,r)/c.range;
    let screen=vec2f(dot(c.right,r)/c.aspect,dot(c.up,r))/(0.417*c.range);
    let music=vec4f(live,lag,edge.z+0.431*edge.y,kick);
    let face=vec4f(seed,band,c.range,sin(PI*satur((front-slot)/2.7)));
    return EqPiece(vec4f(screen,0.993*d-0.041,d),local,pos,vec4f(n,abs(normal.z)),music,face,vec4f(c.eye,c.head));
}

// Distance to the nearest dimple. Each number from one to six
// has a different pattern but both faces of a stone carry the same pair.
fn eqPips(p:vec2f,rank:f32)->f32 {
    let a=abs(p);
    let corners=abs(a-0.224);
    var d=select(dot(p,p),3.,fract(rank*0.5)<0.25);
    if rank>=2. {
        var q=corners;
        if rank<4. { q.y=abs(p.y-select(-0.224,0.224,p.x>0.)); }
        if rank>5. { q.y=min(a.y,q.y); }
        d=min(d,dot(q,q));
    }
    return sqrt(d);
}

@fragment fn eqLacquer(p:EqPiece)->@location(0) vec4f {
    let n=p.normal.xyz;
    let eye=normalize(p.camera.xyz-p.point);
    let head=p.camera.w;
    let angle=satur(dot(eye,n));
    let reflection=reflect(-eye,n);
    let foot=0.57+0.43*smoothstep(-0.21,0.49,p.point.y);
    let soft=satur(dot(n,vec3f(-0.491,0.713,0.497)));
    let extent=clamp(0.53*p.face.z/s.view.y,0.001,0.091);
    let near=1.-smoothstep(0.012,0.053,extent);
    let light=0.21+0.68*soft+0.13*reflection.y;
    let live=p.music.x;
    let chord=p.music.y;
    let strike=p.music.z;
    let hit=p.face.w;
    let seed=p.face.x;
    let jade=mix(EQ_DARK,EQ_JADE,0.069+0.13*seed);
    let sun=mix(EQ_IVORY,EQ_ORE,0.13*seed);
    let accent=mix(EQ_CARMINE,EQ_PEACOCK,smoothstep(0.311,0.717,p.face.y));
    var ivory=select(0.,1.,seed>0.57);
    var paint=mix(jade,sun,ivory);
    var lip=0.;
    var dotInk=0.;
    var spot=0.;
    var gild=0.;
    if p.normal.w>0.5 {
        let pc=p.local.xy-vec2f(0.,0.9);
        let uv=vec2f(pc.x,abs(pc.y)-0.45);
        let rank=1.+floor(fract(seed*select(19.,33.,pc.y>0.))*6.);
        let spin=0.201*chord+0.39*strike+0.29*hit;
        let r=eqPips(turn(uv,select(-spin,spin,pc.y>0.)),rank);
        let gap=max(abs(pc.x)-0.327,abs(pc.y)-0.779);
        let rim=length(max(abs(pc)-vec2f(0.327,0.779),vec2f(0.)))+min(0.,gap);
        let bevel=smoothstep(0.093-extent,0.117+extent,rim);
        let specular=satur(0.39+0.37*n.y+0.151*sign(pc.y)-0.21*pc.x);
        paint=mix(paint,mix(EQ_DARK,EQ_ORE,specular),bevel*0.719);
        let line=max(abs(pc.y),abs(pc.x)-0.329);
        let stud=length(pc);
        let tracery=min(abs(rim-0.053),min(line,abs(stud-0.037)));
        gild=satur(0.014/(extent+0.002))*(1.-smoothstep(0.007,0.007+extent,tracery));
        dotInk=1.-smoothstep(0.079-extent,0.083+extent,r);
        let edge=r-0.079;
        lip=(0.79+0.21*sin(pc.y*45.))*pin(edge,0.007+0.41*extent);
        spot=(0.37*pin(edge+0.014,0.008)+0.57*pin(edge+0.037,0.018))*near;
        let stria=sin(43.*pc.x+8.1*pc.y+seed*59.+2.57*sin(19.*pc.y+11.*pc.x));
        paint*=1.+(0.47-0.39*ivory)*stria*near;
        paint=mix(paint,mix(0.79*EQ_IVORY,EQ_CARMINE*0.11,ivory),dotInk);
    } else {
        paint*=0.69;
        gild=0.173+0.61*pin(abs(p.local.z)-0.081,0.013);
    }

    // A single continuous image appears across the lacquer as the
    // camera rises. Each of the two eyes is a seed of the other colour.
    var seam=0.;
    if head>0. {
        let q=turn(vec2f(p.point.x,-p.point.z)/15.31,
            0.291*(s.special.y-16.1)+0.391*sin(s.special.z*0.231)+0.163*s.stereo.x);
        let turnRadius=length(vec2f(q.x,abs(q.y)-0.5));
        let signSide=select(-1.,1.,q.y>=0.);
        let part=signSide*max(q.x*signSide,0.5-turnRadius);
        let pupil=turnRadius-0.143-0.027*s.timbre.z;
        let pair=mix(1.-smoothstep(-0.007,0.007,part),smoothstep(-0.007,0.007,part),
            smoothstep(-0.007,0.007,pupil));
        let contour=min(abs(part),abs(pupil));
        seam=head*pin(contour,0.011);
        ivory=mix(ivory,pair,head);
        paint=mix(paint,mix(jade,sun,pair)*(0.93+0.21*seed),head);
        gild*=1.-0.83*head;
    }
    let beam=turn(reflection.xy,0.349);
    let strip=pin(beam.x+0.317-0.191*sin(s.special.z*0.231+s.special.y),0.091)
        +0.38*pin(beam.y-0.57,0.13);
    let gloss=(0.037+0.29*sq(1.-angle)+0.31*gild)*strip;
    let brass=EQ_ORE*(0.419+0.61*light)+EQ_IVORY*(0.19+0.31*strip);
    var color=mix(paint*light,brass,gild);
    color+=EQ_SKY*(gloss+0.039*sq(1.-angle));
    color+=brass*(lip*(1.-0.83*head)+seam*(0.83+p.music.w));
    let pressure=0.691*live+0.561*chord+1.719*strike;
    let current=accent*(0.079+0.49*live+0.61*chord+strike)+EQ_IVORY*0.29;
    color+=current*(0.131+0.939*dotInk+0.741*lip+0.83*gild)*pressure;
    color+=mix(accent,brass,ivory)*(0.31+0.691*spot+0.29*lip)*p.music.w;
    color+=brass*(0.43+dotInk+lip)*(hit+spot*(1.-head));
    // Keep the dimple hollow under the glaze, even in direct light.
    color=mix(color,EQ_CARMINE*(0.071+0.131*strike+0.197*spot),
        0.979*dotInk*ivory*near);
    return vec4f(foot*color,1.);
}

@fragment fn eqSlate(p:Pixel)->@location(0) vec4f {
    let c=eqCamera();
    let screen=vec2f((2.*p.uv.x-1.)*c.aspect,1.-2.*p.uv.y);
    let ray=0.417*(screen.x*c.right+screen.y*c.up)-c.front;
    let stage=c.eye.xz+ray.xz*(c.eye.y/max(0.0001,-ray.y));
    let r=length(stage);
    let pan=stage.x/max(0.001,r);
    let band=satur(0.5+0.5*pan);
    let pulse=sampleHistory(band,0.);
    let gold=EQ_ORE+0.39*EQ_IVORY;
    let show=smoothstep(0.03,0.17,-ray.y);
    let roof=EQ_SKY*(0.089+0.231*pin(ray.y,0.11))+EQ_ORE*0.43*pin(screen.x+1.,0.71);
    let outside=smoothstep(16.31,16.79,r);
    let pattern=sin(0.619*r-0.53*c.time+2.3*sin(0.31*stage.y+0.13*stage.x));
    let slant=pin(stage.x-0.43*stage.y-7.,5.3);
    let stone=EQ_DARK+EQ_JADE*(0.018+0.09*slant)*(0.69+0.31*pattern);
    let ra=abs(r-16.91);
    let strip=pin(r-16.41,0.071)+pin(ra-0.77,0.039);
    let rim=gold*(strip*(0.29+0.37*slant+0.43*pulse)+0.002*(1.+pattern));
    let bloom=mix(EQ_CARMINE,EQ_PEACOCK,smoothstep(-0.39,0.39,pan));
    let glow=bloom*pulse*(0.151*pin(ra,1.13)+1.19*pin(ra,0.163));
    var floorLight=stone*(0.39+outside)+rim+glow;
    // In the low opening shot a first-rank stone and its feet are
    // visible in the polished slate. Intersect the reflected ray with
    // that column. Thicken the blur with distance from the ground.
    if c.time<2.87 && ray.z< -0.27 && ray.y<0. && r<17.7 {
        var q=vec2f(0.,-3.);
        var seed=0.;
        // The outer rank steps back one spacing at a time. Search its
        // four visible terraces, starting at the nearest one.
        for(var rowIndex=15;rowIndex>=12;rowIndex--) {
            let z=f32(rowIndex);
            let depth=(z+0.11-stage.y)/ray.z;
            let hit=stage.x+depth*ray.x;
            let x=round(hit);
            let radial=15.31*15.31-x*x;
            if radial>=z*z && radial<sq(z+1.) && depth>0. {
                q=vec2f(hit-x,-ray.y*depth);
                seed=seedAt(vec2f(x,z)+0.731);
                break;
            }
        }
        let rank=1.+floor(fract(seed*select(19.,33.,q.y>0.9))*6.);
        let d=eqPips(vec2f(q.x,abs(q.y-0.9)-0.45),rank);
        let blur=clamp(0.023+0.057*q.y,0.01,0.171);
        let outline=abs(max(abs(q.x)-0.39,abs(q.y-0.9)-0.83));
        let gloss=0.23*pin(outline,blur)+0.57*pin(d,0.091+blur);
        let reflection=gold*(gloss+select(0.019,0.19,seed>0.57));
        let contact=smoothstep(-0.09,0.061,q.y)*(1.-smoothstep(0.63,1.813,q.y));
        let fade=(1.-smoothstep(0.391,0.5,abs(q.x)))*(1.-smoothstep(16.6,17.7,r));
        floorLight+=reflection*contact*fade*(1.-smoothstep(1.39,2.87,c.time));
    }
    return vec4f(mix(roof,floorLight,show),1.);
}
