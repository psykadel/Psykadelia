// The observatory takes two steps per bar. Move the plane the exact
// distance covered during stance. Three feet always have zero slip.
fn pilgrimHour()->f32{
    return s.wheel.z+0.5*floor(1.73*edition(118.));
}
fn pilgrimAngle()->f32{
    return 0.431+0.143*cos(0.19*s.orbit.x+2.17*edition(118.));
}
fn pilgrimSize()->f32{
    return 0.691+0.061*sin(0.259*s.orbit.x+edition(118.));
}
fn pilgrimRest()->vec2f{
    let a=0.211*s.orbit.x+1.319*edition(118.);
    return vec2f(0.177*sin(a)+0.073*s.poise.x,0.011+0.021*cos(1.31*a));
}
fn pilgrimOffset(u:f32)->vec3f{
    let h=max(0.,2.*u-1.);
    let swing=0.25-u+h*h*(3.-2.*h);
    return vec3f((2./3.)*swing,0.171*sq(sin(PI*h)),0.);
}
fn pilgrimKnee(leg:vec3f)->vec3f{
    let distance=length(leg);
    let run=(sq(0.551)-sq(0.989)+sq(distance))/(2.*distance);
    let height=sqrt(max(0.,sq(0.551)-sq(run)));
    let f=leg/distance;
    return run*f+height*normalize(vec3f(0.,1.,0.)-f*f.y);
}
fn pilgrimBend(p:vec3f,k:vec3f,f:f32)->vec3f{
    return p+cross(k,p)+cross(k,cross(k,p))*f;
}
fn pilgrimJoint(input:Joint,a:vec3f,b:vec3f,c:vec3f,d:vec3f)->Joint{
    let old=normalize(b-a);
    let now=normalize(d-c);
    let axis=cross(old,now);
    let f=1./(1.+dot(old,now));
    let p=c+pilgrimBend(input.p-a,axis,f);
    let n=pilgrimBend(input.n,axis,f);
    return Joint(p,n,input.glow);
}

fn takeStep(input:Joint,key:vec3u)->Joint{
    let phase=pilgrimHour();
    let t=s.orbit.x;
    let angle=TAU*fract(phase);
    let delta=vec3f(0.,0.027*sin(2.*angle)-0.009*cos(angle),0.);
    var j=input;
    if key.x>=1u && key.x<=3u {
        let u=fract(phase+0.5*f32(key.y%2u));
        let k=f32(key.y%3u)-1.;
        let side=select(-1.,1.,key.y>2u);
        let a=vec3f(0.353*k,0.017,0.209*side);
        let b=vec3f(0.813*k,-0.773,side*(0.859-0.307*abs(k)));
        let c=a+delta;
        let d=b+pilgrimOffset(u);
        let rest=a+pilgrimKnee(b-a);
        let step=c+pilgrimKnee(d-c);
        if key.x==1u {j=pilgrimJoint(j,a,rest,c,step);}
        if key.x==2u {j=pilgrimJoint(j,rest,b,step,d);}
        if key.x==3u {j.p+=d-b;}
        j.glow=0.173+0.73*pin(min(u,1.-u),0.091)+0.411*s.rhythm.z;
    }else{
        if key.x==4u {
            let axle=vec3f(0.,0.911,0.);
            j.p-=axle;
            j=rotateJoint(j,vec3f(0.,0.453*t+0.31*sin(angle),0.));
            j.p+=axle;
            j.glow=0.173+s.lead.z;
        }
        if key.x==5u {
            let z=f32(key.z);
            let note=f32(key.y);
            let frequency=select((note+0.5)/8.,(note+0.5)/18.,key.z==0u);
            let chorus=pitchLight(note+z);
            j.glow=0.017+1.19*sampleHistory(frequency,3.713*z)+0.39*chorus;
        }
        j.p+=delta;
    }
    j=rotateJoint(j,vec3f(0.,pilgrimAngle(),0.));
    j.p*=pilgrimSize();
    return j;
}

fn pilgrimGilt(x:CarvedCorner,c:vec3f,rim:f32,r:vec3f)->vec3f{
    let ice=vec3f(0.071,1.171,1.239);
    let gold=vec3f(1.717,0.491,0.061);
    let garnet=vec3f(1.173,0.019,0.069);
    let shine=pin(0.319*r.x+r.y-0.39,0.13);
    let amber=pin(r.z+0.391*r.x+0.31,0.151);
    let engraving=0.5+0.5*cos(139.*x.local.y+3.73*r.z);
    let light=0.11+0.197*engraving+0.571*shine+0.311*rim;
    if x.finish==1u {return 0.691*c+gold*light+ice*rim*0.13;}
    if x.finish==3u || x.finish==4u {
        let dye=select(ice,mix(garnet,gold,x.aura*0.391),x.finish==4u);
        return dye*(0.117+1.79*sq(x.aura))+c*0.277;
    }
    if x.finish==2u {return ice*(0.063+0.239*light+0.211*amber)+0.531*c;}
    return 0.51*c+garnet*amber*0.153+gold*0.11*light;
}
fn walkerCauseway(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let march=TAU*fract(pilgrimHour());
    let road=-0.731+0.137*z+0.091*x*x;
    let sparks=sin(9.41*x-2.*march+2.71*z);
    let shift=0.037*sparks+0.079*sin(2.31*x-0.531*t);
    return vec2f(x*(1.317-0.19*z),road+shift-0.69*note);
}
fn walkerFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(walkerCauseway(x,z,note),0.847-0.214*z,2.719*x+1.317*z);
}
fn walkerOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return walkerCauseway(2.*u-1.,0.59*k,0.431*note+scatter);
}

fn pilgrimSand(p:vec2f)->vec3f{
    let angle=pilgrimAngle();
    let scale=pilgrimSize();
    let projection=0.83*scale/max(-p.y,0.167);
    let plane=vec2f(p.x*projection,(1.-projection)/0.249)/scale;
    let coord=turn(plane,-angle);
    let travel=pilgrimHour()*(2./3.);
    // The 384-bar clock wraps at one full 256-cell noise tile.
    let terrain=coord+vec2f(travel,0.);
    let salt=noise2(terrain*vec2f(3.,4.));
    let fire=noise2(terrain*vec2f(13.,19.)+0.41*salt);
    let hot=vec3f(1.41,0.319,0.047);
    let jade=vec3f(0.017,0.471,0.537);
    let dark=vec3f(0.071,0.019,0.091);
    let level=smoothstep(0.251,0.511,-p.y);
    var land=mix(dark,jade,salt*salt)*(0.19+0.47*fire)+hot*fire*0.113;
    let shadow=pin(length(coord*vec2f(0.71,1.)),0.811);
    land*=1.-0.77*shadow;
    if p.y< -0.359 {
        let phase=fract(pilgrimHour());
        for(var i=0u;i<6u;i++){
            let u=fract(phase+0.5*f32(i%2u));
            let k=f32(i%3u)-1.;
            let side=select(-1.,1.,i>2u);
            let foot=vec2f(0.813*k,side*(0.859-0.307*abs(k)));
            let drift=vec2f((2./3.)*(0.25-u),0.);
            let d=length(coord-foot-drift);
            let offset=pilgrimOffset(u);
            let footprint=turn(foot+offset.xz,angle)*scale;
            let w=1.-0.249*footprint.y;
            let contact=p-vec2f(footprint.x,-0.83*scale)/w;
            let step=1.-smoothstep(0.,0.121,offset.y);
            let shade=pin(contact.x,0.061)*pin(contact.y-0.009,0.023);
            land*=1.-0.79*step*shade;
            let glint=pin(contact.x+0.019*(salt-0.5),0.017+0.021*fire);
            let reflection=pin(contact.y+0.051,0.081)*smoothstep(0.,0.039,-contact.y);
            land+=hot*reflection*glint*(0.031+step*sq(fire));
            let splash=pin(d-0.49*u-0.017*fire,0.043+0.037*u);
            let dust=pin(d,0.139+0.151*u);
            // Grow the dust during the first instants of contact. When
            // the centre moves to the next footfall both wakes are dark.
            let wake=smoothstep(0.,0.029,u)*sq(1.-u);
            land+=hot*wake*(0.539*splash+1.079*dust)*(0.51+0.63*salt);
        }
    }
    return land*level;
}
@fragment fn walker(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,113u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=q.p-pilgrimRest();
    let h=p.y+0.231;
    let warm=vec3f(1.571,0.513,0.071);
    let pearl=vec3f(1.391,1.131,0.851);
    let azure=vec3f(0.071,0.273,0.447);
    let dusk=vec3f(0.271,0.043,0.237);
    let flow=0.193*t;
    let sun=vec2f(-0.677+0.191*cos(flow),0.131+0.093*s.poise.y);
    let r=length(p-sun);
    let a=p*vec2f(1.711,3.17)+vec2f(0.41*flow,0.13*flow);
    let fog=weaveCloud(a);
    let streak=weaveCloud(a*vec2f(1.391,4.3)+2.17*fog);
    let flare=pin(r,0.39)+0.47*(1.-smoothstep(0.31,0.331,r));
    let sky=mix(azure,dusk,fog)*(0.139+1.21*streak)+warm*flare*(0.531+0.917*fog);
    let light=pin(h-0.191,0.347)+0.31*s.chord.w;
    let near=noise2(vec2f(p.x*7.+flow,19.1));
    let m=noise2(vec2f(p.x*1.91+flow*0.193,4.73))+0.079*near;
    let mountain=0.39*m*m-0.091;
    let screen=1.-smoothstep(-0.011,0.013,h-mountain+0.031*streak);
    let face=mix(azure*0.43,dusk,near)*m*(1.+streak);
    var c=mix(sky+light*warm*(0.317+streak*0.271),face,screen);
    c+=pearl*pin(h-0.091,0.053+0.151*streak)*0.39;
    if h<0. {
        let ground=pilgrimSand(p);
        let sheen=pin(p.x-sun.x,0.11+0.317*abs(h));
        let water=ground+warm*(0.093+streak)*sheen*sq(fog);
        c=mix(c,water,smoothstep(0.,0.149,-h));
    }
    let orrery=p-vec2f(0.,0.911*pilgrimSize());
    let spill=pin(length(orrery),0.081);
    c+=pearl*spill*(0.411+0.911*s.lead.z);
    c+=warm*dust(13.*p+vec2f(flow,-0.319*t),t);
    c=inlay(p,113u,c);
    c+=pearl*spill*(0.071+0.39*s.diction.y);
    return expose(q,c/(1.+0.291*c));
}
