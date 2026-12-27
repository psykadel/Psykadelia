// A membrane with excess length at its margin. Larger folds run
// inward. Successive shorter waves are confined to the growing edge.
// The two leaves meet across a narrow gold hem.
fn ruffPoint(i:u32)->Note {
    let j=i/RUFF_SIDES;
    let k=i%RUFF_SIDES;
    let end=RUFF_RINGS-1u;
    let leaf=select(-1.,1.,j<=end/2u);
    let a=TAU*f32(k)/f32(RUFF_SIDES);
    let r=f32(min(j,end-j))/f32(end/2u);
    let r2=r*r;
    let r4=r2*r2;
    let d=vec2f(cos(a),sin(a));
    let variant=u32(s.solo.z);
    let t=s.orbit.x+0.51*s.solo.z;
    let u=0.5-0.497*d.y;
    let q=soloTone(u,d.x,0.);
    let song=shellEnergy(u,d.x);
    let gain=song/(1.+0.69*song);
    let beat=dot(q.strikes,vec3f(0.191,0.139,0.103));
    let n=f32(5u+variant%3u);
    let spread=0.73+0.27*s.solo.x;
    let pitch=-0.79+0.39*sin(t*0.39)+0.093*s.pose.z;
    let yaw=0.31*cos(t*0.43)+0.091*s.pose.x;
    let roll=0.271*t+0.093*s.poise.x;
    let p=n*a+1.53*r+0.43*t+0.71*s.chord.y;
    let curl=cos(p+0.73*gain);
    let wave=cos(3.*n*a-0.79*r+0.93*curl-0.57*t-0.47*gain);
    let tip=sin(6.*n*a+0.71*curl+0.39*wave+1.17*t);
    let flare=0.679+0.113*gain+0.049*s.rhythm.x;
    let radius=spread*r*(flare+0.091*curl+0.041*wave*r2);
    let growth=0.731+0.59*gain+0.17*s.view.w;
    let petals=curl*(0.149+0.091*s.rhythm.x+0.17*beat);
    let ridge=wave*(0.079+0.039*s.kit.y+0.023*q.lead);
    let pleat=tip*(0.029+0.039*s.rhythm2.x+0.011*s.kit.z);
    let lift=0.37*(r2-0.5)+0.231*sq(sq(sq(1.-r2)));
    let z=lift+r2*growth*(petals+r2*ridge+r4*r*pleat)+0.013*leaf;
    let pos=0.81*pose(vec3f(radius*d,z),pitch,yaw,roll);
    let pole=pose(vec3f(0.,0.,leaf),pitch,yaw,roll);
    let dye=mix(q.light,songMetal(s.diction.x),0.61*satur(q.lead));
    let heat=0.39*q.level+0.41*q.attack+0.37*q.lead+0.23*q.chord+1.37*beat;
    let vein=r2*(0.47*curl+0.29*wave*r+0.21*tip*r4);
    return Note(pos,r,dye,heat,pole,vein);
}
fn ruffFinish(m:Mirror,n:vec3f,metal:vec3f)->vec4f {
    let r=m.surface.x;
    let vein=m.surface.y;
    let heat=mix(0.19+s.lead.y,m.light.a,smoothstep(0.05,0.29,r));
    let gold=vec3f(1.47,0.57,0.071);
    let ink=vec3f(0.49,0.039,0.93);
    let tide=vec3f(0.009,0.79,1.13);
    let angle=shellFresnel(m.point,n);
    let fringe=smoothstep(0.957,0.981,r)+0.31*pin(r-0.867,0.013);
    let hue=smoothstep(0.09,0.87,0.21+0.79*angle+0.61*vein);
    let pigment=mix(mix(ink,tide,hue),m.light.rgb,0.41*smoothstep(0.09,0.41,r));
    let glaze=mix(pigment,gold,fringe);
    let sheen=0.41*angle+0.19*heat;
    let glint=metal*(glaze+sheen)*(0.39+0.41*heat);
    let rim=gold*fringe*(0.43+0.71*heat);
    let silk=glaze*(0.19+0.41*sq(angle)+0.27*heat);
    return vec4f(1.-exp(-glint-rim-silk),1.);
}

// Kresling. Each register unfolds two faceted bellows of opposite
// handedness. They share a turning waist and return to the original
// azimuth at the ends. The length of a rising rib stays fixed while
// both the deployment height and the diagonal valley change.
fn kreslingBand(i:u32)->Note {
    let count=(KRESLING_COUNT-2u)/2u;
    let tier=min(count-1u,(max(1u,i)-1u)/2u);
    var sum=0.;
    var start=0.;
    var half=0.;
    var dye=vec3f(0.);
    var heat=0.;
    var stereo=0.;
    let bins=12u;
    var sound=0.;
    for (var k=0u;k<count*bins;k++) {
        let j=k/bins;
        let u=(f32(k)+0.5)/f32(count*bins);
        let q=soloTone(u,0.,0.);
        let hit=dot(q.strikes,vec3f(0.39,0.29,0.31));
        let impulse=0.31*q.level+0.43*q.mass+0.19*q.attack;
        let energy=impulse+hit+0.21*q.chord+0.29*q.lead;
        sound+=energy/f32(bins);
        if tier==j {
            let tint=mix(q.light,songMetal(s.diction.x),0.53*satur(q.lead));
            dye+=tint/f32(bins);
            heat+=(0.27*q.attack+0.37*q.chord+0.39*q.lead+0.71*energy)/f32(bins);
            stereo+=q.pan*(impulse+0.31*q.lead)/f32(bins);
        }
        if (k+1u)%bins==0u {
            let h=0.039+0.179*smoothstep(0.047,0.961,sound);
            if j==tier {
                start=sum;
                half=h;
            }
            sum+=2.*h;
            sound=0.;
        }
    }
    let r=0.313;
    let angle=acos(1.-(sq(0.289)-sq(half))/(2.*sq(r)));
    let base=start-0.5*sum;
    let ends=vec3f(base,base+half,base+2.*half);
    let unfold=0.71+0.29*s.solo.x;
    let tall=smoothstep(1.,1.71,s.view.y/s.view.x);
    let scale=unfold*min(1.11+0.491*tall,(1.49+0.791*tall)/sum);
    let t=s.orbit.x+0.313*s.solo.z;
    return Note(ends,angle,dye,heat,vec3f(r,t,stereo),scale);
}

fn kreslingLathe(id:u32,i:u32)->Mirror {
    let q=scoreView[i];
    let n=KRESLING_SIDES/4u;
    let column=id%KRESLING_SIDES;
    let next=column%4u;
    let k=(n-column/4u)%n;
    let j=(k+1u)%n;
    let a=TAU*f32(k)/f32(n);
    let b=TAU*f32(j)/f32(n);
    let cap=i==0u || i==KRESLING_COUNT-1u;
    let up=(i%2u==1u && !cap) || i==0u;
    let first=select(q.position.z,q.position.x,up);
    let second=select(q.position.y,first,cap);
    let r=q.axis.x;
    let w=select(r,0.,cap);
    let p=vec3f(r*cos(a),first,r*sin(a));
    let v=vec3f(r*cos(b),first,r*sin(b));
    let m=vec3f(w*cos(a+q.size),second,w*sin(a+q.size));
    let l=vec3f(w*cos(b+q.size),second,w*sin(b+q.size));
    // Duplicate the two ends of the valley. The triangles touch
    // exactly but each has its own flat mirror and edge coordinates.
    let top=id>=KRESLING_SIDES;
    let back=next>=2u;
    let pa=next!=0u;
    let pb=next!=3u;
    let pos=select(select(v,p,pa),select(m,l,pb),top);
    let vertex=select(vec2f(1.,0.)*f32(pa),vec2f(0.,1.)*f32(pb),top);
    let normal=select(cross(p-v,l-v),cross(m-p,l-p),back && !cap);
    let t=q.axis.y;
    let spine=0.57*t+0.23*s.chord.x;
    let roll=0.913-0.57*soloAxis()+0.31*cos(0.33*t)+0.091*s.pose.x;
    let tilt=0.39*sin(0.37*t)+0.093*s.pose.y;
    let point=q.accent*pose(pose(pos,0.,spine,0.),tilt,0.,roll);
    let facing=pose(pose(normalize(normal),0.,spine,0.),tilt,0.,roll);
    let frost=vec3f(0.031,0.371,1.27);
    let ruby=vec3f(1.57,0.041,0.371);
    let color=mix(select(frost,ruby,back),q.color,0.31);
    let balance=clamp(1.+1.13*q.axis.z*cos(a+spine),0.13,2.39);
    let light=vec4f(color*balance,q.light*balance);
    return Mirror(solidProject(point),facing,point,light,vertex);
}

fn kreslingFinish(m:Mirror,n:vec3f,metal:vec3f)->vec4f {
    let u=m.surface;
    let heat=m.light.a;
    let edge=min(u.x,u.y);
    let base=1.-u.x-u.y;
    let radius=0.019+0.39*min(0.17,fwidth(edge));
    let rim=pin(edge,radius);
    let crease=pin(base,0.049);
    let ice=vec3f(0.47,0.97,1.37);
    let gold=vec3f(1.61,0.71,0.17);
    let dye=m.light.rgb;
    let facing=1.-shellFresnel(m.point,n);
    let sky=metal*(0.091+0.69*dye);
    let pearl=sky*sky*(0.79+0.43*heat)*(0.31+0.69*facing);
    let lamp=mix(gold,ice,u.y)*(0.67+0.93*heat);
    let groove=0.39*pin(base-0.13,0.019);
    let occlusion=0.27+0.73*smoothstep(0.,0.89,base);
    let surface=(dye*(0.13+0.29*heat)+pearl)*occlusion*(1.-0.71*crease);
    return vec4f(1.-exp(-surface-lamp*(groove+rim)),1.);
}

// Interference between two triangular lattices. A small relative
// turn makes the bright coincidences move much farther than the dots.
// Low frequencies lift the shared centre, high ones ripple the shore.
fn moire(i:u32)->Note {
    let j=i/MOIRE_COLUMNS;
    let k=(i%MOIRE_COLUMNS)/2u;
    let hand=select(-1.,1.,(i%2u)==1u);
    let cols=f32(MOIRE_COLUMNS/4u);
    let rows=f32(MOIRE_ROWS/2u);
    let step=0.8660254;
    let x=f32(k)+0.5*f32(j%2u)-cols;
    let y=f32(j)-rows;
    let lattice=vec2f(x,y*step);
    let bed=vec2f(x/cols,y/rows);
    let distance=length(bed);
    let u=min(1.,distance);
    let t=s.orbit.x+0.61*s.solo.z;
    let side=tanh(3.71*bed.x);
    let q=soloTone(u,side,0.);
    let gain=shellEnergy(u,side);
    let impulse=dot(q.strikes,vec3f(0.43,0.37,0.31));
    let tilt=0.061+0.039*sin(0.31*t)+0.019*s.chord.y+0.019*gain;
    // Undo the other layer's rotation. Take the three shortest
    // reciprocal lattice directions to measure local coincidence.
    let other=turn(lattice,2.*hand*tilt);
    let b=other.y/step;
    let a=other.x-0.5*b;
    let waves=cos(TAU*vec3f(a,b,a+b));
    let align=satur(dot(waves,vec3f(0.27))+0.19);
    let bend=0.23*(1.-u*u)*sin(0.39*t)+0.037*gain;
    let flow=sin(7.37*u-0.93*t+0.37*side);
    let reach=0.0237+0.0037*s.view.w;
    let grid=turn(lattice,hand*tilt+bend)*reach;
    let height=0.29*flow+0.19*gain+0.091*impulse;
    let wave=cos(7.37*u-0.93*t+0.37*side);
    let depth=height+hand*(0.027+0.039*q.lead+0.023*q.attack);
    let open=0.73+0.27*s.solo.x;
    let point=vec3f(grid,depth)*open;
    let pitch=0.41*cos(0.31*t)+0.093*s.pose.z;
    let yaw=-0.47*sin(0.23*t)+0.079*s.pose.x;
    let roll=soloAxis()+0.191*cos(0.27*t);
    let p=pose(point,pitch,yaw,roll);
    let direction=pose(vec3f(-grid.y*0.13,grid.x*0.13,-0.27*wave),pitch,yaw,roll);
    let blue=vec3f(0.047,0.741,1.71);
    let amber=vec3f(1.61,0.271,0.071);
    let aster=mix(select(amber,blue,hand>0.),q.light,0.29);
    let light=0.71+0.49*q.mass+0.47*q.level+0.71*q.lead+0.53*q.chord+0.87*impulse;
    let pigment=aster+vec3f(0.47,0.61,0.89)*(q.attack+0.47*align);
    let spread=0.93+0.43*s.stereo.y+0.53*impulse;
    let scale=1.67+0.93*align+0.57*q.attack;
    let fade=1.-smoothstep(0.871,1.009,distance);
    let depthGain=(0.91+0.53*p.z)*(0.57+1.29*align);
    return Note(p,scale,pigment,light*spread*fade*depthGain,direction,0.009);
}
