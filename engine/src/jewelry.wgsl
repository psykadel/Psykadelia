// Two players on a single double helix. The notes run in order on
// both strings. Hear the image move across the room as pearls on one
// strand swell and then yield the same frequency to the other.
fn nacreBand(i:u32)->Note {
    let length=NACRE_COUNT/2u;
    let strand=i/length;
    let side=2.*f32(strand)-1.;
    let u=f32(i%length)/f32(length-1u);
    let x=2.*u-1.;
    let q=soloTone(u,side,0.);
    let edition=s.solo.z;
    let t=s.orbit.x+0.319*edition;
    let beat=dot(q.strikes,vec3f(0.31,0.27,0.19));
    let lift=0.61*q.level+0.13*q.mass+0.37*q.attack+beat;
    let heat=lift+0.21*q.chord+0.27*q.lead;
    let low=0.17*s.rhythm.x+0.11*s.kit.x;
    let twist=7.617+0.53*f32(u32(edition)%7u)+2.711*cos(0.47*t);
    let a=twist*x+1.31*t+0.21*side*s.stereo.x+0.37*beat;
    let tight=0.191+0.059*sin(5.91*x+0.87*t);
    let radius=(tight+low+0.051*q.mass+0.073*s.lead.y+0.097*beat)*s.solo.x;
    let span=0.981*soloWidth();
    let fall=0.17*sin(3.91*x+0.791*t)+0.071*sin(8.01*x-0.79*t);
    let axis=vec3f(span*x,fall,0.137*cos(2.917*x+0.51*t));
    let offset=vec3f(0.,sin(a),cos(a))*side*radius;
    let pitch=0.277*sin(0.53*t)-0.19*s.poise.y;
    let yaw=0.317*cos(0.389*t)+0.093*s.pose.z;
    let roll=soloAxis()+0.161*sin(0.39*t)+0.071*s.pose.x;
    let p=pose(axis+offset,pitch,yaw,roll);
    let guide=pose(vec3f(0.,0.,1.),pitch,yaw,roll);
    let spacing=0.79+0.21*cos(2.*PI*f32(i)/3.);
    let pearl=(0.024+0.109*heat/(0.79+heat))*spacing;
    let cool=vec3f(0.031,1.19,1.87);
    let warm=vec3f(1.91,0.071,0.47);
    let body=select(warm,cool,(strand^u32(edition))%2u==0u);
    let color=mix(body,q.light,0.24+0.13*satur(q.lead));
    return Note(p,pearl,color,heat,guide,u+0.17*side);
}

// A socket and two sleeves at the poles extend to the midpoints
// between pearls. The same lathe turns both bead and thread.
fn nacreLathe(id:u32,i:u32)->Mirror {
    let q=scoreView[i];
    let length=NACRE_COUNT/2u;
    let lo=length*(i/length);
    let hi=lo+length-1u;
    let prev=scoreView[max(i,lo+1u)-1u];
    let next=scoreView[min(i+1u,hi)];
    let axis=normalize(next.position-prev.position);
    let side=normalize(cross(axis,q.axis));
    let j=id/NACRE_SIDES;
    let a=TAU*f32(id%NACRE_SIDES)/f32(NACRE_SIDES);
    let ray=cos(a)*side+sin(a)*cross(axis,side);
    let meridian=f32(clamp(j,1u,NACRE_RINGS-2u)-1u)/f32(NACRE_RINGS-3u);
    let b=(meridian-0.5)*(PI-0.219);
    var normal=axis*sin(b)+ray*cos(b);
    var point=q.position+normal*q.size;
    var cord=0.;
    if j==0u || j==NACRE_RINGS-1u {
        let neighbor=select(prev.position,next.position,j!=0u);
        let radius=select(0.0049,0.,(j==0u && i==lo) || (j!=0u && i==hi));
        point=0.5*(neighbor+q.position)+radius*ray;
        normal=ray;
        cord=1.;
    }
    return Mirror(solidProject(point),normal,point,vec4f(q.color,q.light),vec2f(cord,q.accent));
}

// Interference in thin layers of nacre depends on the angle through
// the aragonite. Approximate reflected colour at three wavelengths,
// with a soft body, a saturated skirt and a bright neutral highlight.
fn nacreFinish(m:Mirror,n:vec3f,metal:vec3f)->vec4f {
    let eye=normalize(vec3f(0.,0.,3.71)-m.point);
    let facing=satur(dot(eye,n));
    let cosine=sqrt(1.-(1.-facing*facing)/sq(1.61));
    let power=m.light.a;
    let hue=m.light.rgb;
    let nm=471.+73.*sin(8.61*m.surface.y+0.51*s.orbit.x)+19.*power;
    let retard=TAU*2.*1.61*nm*cosine;
    let film=0.51+0.49*cos(retard/vec3f(635.,527.,447.));
    let key=normalize(vec3f(-0.73,1.21,1.03));
    let sun=satur(0.49+0.51*dot(n,key));
    let wrap=0.041+0.81*sun*sun+0.13*power;
    let reflection=reflect(-eye,n);
    let panel=pow(satur(dot(reflection,key)),53.);
    let cusp=pow(satur(dot(reflection,normalize(vec3f(1.,0.37,0.31)))),81.);
    let edge=sq(1.-facing);
    let pool=pow(satur(dot(n,normalize(vec3f(0.43,-0.71,0.73)))),11.);
    let diffuse=(0.051+0.79*hue)*wrap*(0.19+0.81*facing);
    let rim=(0.079+1.13*edge)*film+0.53*edge*hue;
    let gleam=0.077*metal+vec3f(1.,0.97,0.91)*(7.21*panel+3.81*cusp);
    let body=diffuse+rim+gleam+pool*(0.43+0.611*power)*hue;
    let wire=vec3f(1.61,0.73,0.153)*(0.27+metal);
    let light=mix(body,wire,smoothstep(0.,0.27,m.surface.x));
    return vec4f(1.-exp(-light),1.);
}
// A pair of brisé fans. Each gold-edged stick turns about its own
// long axis, while one hinge carries all the notes in its channel.
fn pinionBand(i:u32)->Note {
    let half=PINION_COUNT/2u;
    let slot=i%half;
    let side=2.*f32(i/half)-1.;
    let u=f32(min(slot,half-2u))/f32(half-2u);
    let q=soloTone(u,side,0.);
    let t=s.orbit.x+0.571*s.solo.z;
    let pulse=dot(q.strikes,vec3f(0.51,0.39,0.33));
    let heat=0.59*q.level+0.31*q.attack+pulse+0.13*q.chord+0.29*q.lead;
    let lift=0.41*s.rhythm.x+0.31*s.pose.z+0.23*s.kit.x;
    let open=s.solo.x*(0.59+0.17*sin(0.71*t)+0.21*lift+0.13*s.lead.y);
    let arm=soloAxis()+0.071*sin(0.73*t)+0.053*s.pose.x;
    let yaw=0.391*sin(0.571*t)+0.083*s.poise.x;
    let pitch=0.19*cos(0.83*t)+0.19*s.feeling.z;
    let root=vec3f(side*(0.093+0.071*lift),-0.153-0.067*open,0.);
    let anchor=pose(root,pitch,yaw,arm);
    if slot==half-1u {
        let post=pose(vec3f(0.,0.,1.),pitch,yaw,arm);
        return Note(anchor,0.061+0.027*lift,songMetal(s.diction.x),heat+lift,post,0.);
    }
    let th=1.47-(0.41+2.03*open)*u+0.051*sin(3.*u+0.37*t);
    let flap=0.37*sin(0.97*t+side*0.411)+0.17*s.stereo.y;
    let ray=vec3f(side*cos(th)*cos(flap),sin(th),sin(flap)*cos(th));
    let axis=pose(ray,pitch,yaw,arm);
    let point=pose(root+vec3f(0.,0.,0.091*(u-0.5)),pitch,yaw,arm);
    let trim=0.73+0.37*sin(PI*u);
    let span=mix(0.89,1.29,smoothstep(1.,1.81,soloWidth()));
    let crest=0.57*heat/(0.93+0.71*heat);
    let length=(0.37+0.261*open+crest+0.091*lift)*trim*span;
    let tilt=0.67*cos(5.41*u+0.93*t)+0.43*heat+0.27*q.pan;
    let amber=vec3f(1.53,0.771,0.17);
    let peacock=mix(vec3f(0.019,0.29,0.73),vec3f(0.019,1.19,0.71),0.5+0.5*sin(9.*u+t));
    let lacquer=mix(peacock,q.light,0.319);
    let color=select(lacquer,amber,(slot+u32(s.solo.z))%6u==0u);
    return Note(point,length,color,heat,axis,tilt);
}
fn pinionLathe(id:u32,i:u32)->Mirror {
    let q=scoreView[i];
    let ring=id/PINION_SIDES;
    let a=TAU*f32(id%PINION_SIDES)/f32(PINION_SIDES);
    let axis=q.axis;
    let light=vec4f(q.color,q.light);
    // The last stick in each channel is the hinge. Its identity must
    // not depend on how far a loud, hard-panned note turns a blade.
    if (i+1u)%(PINION_COUNT/2u)==0u {
        let side=normalize(cross(axis,vec3f(0.,1.,0.)));
        let ray=cos(a)*side+sin(a)*cross(axis,side);
        let b=PI*(f32(ring)/f32(PINION_RINGS-1u)-0.5);
        let normal=ray*cos(b)+axis*sin(b);
        let point=q.position+ray*(q.size*cos(b))+axis*(0.113*sin(b));
        return Mirror(solidProject(point),normal,point,light,vec2f(-cos(b)-1.,sin(a)));
    }
    let basis=normalize(cross(vec3f(0.,0.,1.),axis));
    let tangent=cross(axis,basis);
    let run=array<f32,10>(0.,0.073,0.253,0.347,0.591,0.731,0.853,0.927,0.971,1.)[ring];
    let width=array<f32,10>(0.,0.009,0.011,0.017,0.029,0.033,0.037,0.029,0.017,0.)[ring];
    let twist=q.accent*(0.43+0.79*run);
    let across=cos(twist)*basis+sin(twist)*tangent;
    let up=cross(axis,across);
    let blade=across*(0.731*width*cos(a))+up*(0.007*sin(a)*min(1.,width*217.));
    let arch=0.101*run*run*sin(q.accent*1.61);
    let p=q.position+axis*(run*q.size)+tangent*arch+blade;
    let normal=normalize(across*(0.37*cos(a))+up*sin(a)-axis*(arch*0.51));
    return Mirror(solidProject(p),normal,p,light,vec2f(run,cos(a)));
}
// The gold thread stops at the pierced hinge and returns around an
// enamel eye. The broad strip stays dark as it rolls out of the light.
fn pinionFinish(m:Mirror,n:vec3f,metal:vec3f)->vec4f {
    let u=m.surface.x;
    let x=m.surface.y;
    let power=m.light.a;
    let dye=m.light.rgb;
    let eye=normalize(vec3f(0.,0.,3.71)-m.point);
    let facing=satur(abs(dot(n,eye)));
    let rim=sq(1.-facing);
    let key=normalize(vec3f(-0.471,0.821,0.679));
    let white=pow(satur(dot(reflect(-eye,n),key)),23.);
    let gold=vec3f(1.371,0.779,0.21)*(vec3f(0.23)+metal*0.77+0.91*white);
    let dist=length(vec2f(1.57*x,(u-0.817)*9.7));
    let cut=0.059+0.29*min(0.37,fwidth(dist));
    let ring=pin(abs(dist-0.81),cut);
    let bevel=smoothstep(0.83,1.,abs(x));
    let rib=0.29*pin(x,0.13)+pin(u-0.301,0.011)+pin(u-0.34,0.009);
    let gilding=satur(ring+bevel+rib+0.71*(1.-smoothstep(0.17,0.23,u)));
    let stage=satur(0.31+0.71*abs(dot(n,key)));
    let blue=dye*(0.21+0.71*stage+0.43*power)*sq(0.23+0.79*facing);
    let deep=blue+(0.057+0.27*rim)*metal+0.39*white;
    let jewel=dye*(0.391+2.71*power)+0.61*white+0.31*metal;
    let tip=mix(deep,jewel,1.-smoothstep(0.21,0.51,dist));
    var radiance=mix(tip,gold,gilding);
    if u<0. {
        let post=abs(1.+u);
        let socket=smoothstep(0.039,0.31,post)*(1.-smoothstep(0.57,0.71,post));
        radiance=mix(gold,vec3f(0.017,0.43,0.39)*jewel+0.41*white,socket);
    }
    return vec4f(1.-exp(-radiance),1.);
}
// Circular ranks of resonators. The outside plays now. Carry the same
// note inwards on the history clock, allowing a chord to outlive its hit.
fn carillonBand(i:u32)->Note {
    let per=CARILLON_COUNT/3u;
    let row=i/per;
    let age=(2.-f32(row))*12.71*s.style.w;
    let a=TAU*(f32(i%per)+0.41*f32(row))/f32(per);
    let u=0.5-0.49*cos(a);
    let q=soloTone(u,sin(a),age);
    let t=s.orbit.x+0.479*s.solo.z;
    let pulse=dot(q.strikes,vec3f(0.43,0.33,0.41));
    let heat=q.level+0.31*q.attack+0.17*q.chord+0.27*q.lead+pulse;
    let power=heat/(0.91+heat);
    let rank=f32(row);
    let th=a+0.41*t-0.17*rank+0.39*s.pose.x;
    let radial=vec3f(cos(th),0.,sin(th));
    let pitch=0.731+0.277*sin(0.51*t)+0.13*s.rhythm.x;
    let yaw=0.237*sin(0.37*t)+0.19*s.poise.x;
    let roll=0.29*cos(0.51*t)+0.11*s.pose.z;
    let radius=0.251+0.231*rank+0.079*s.kit.x;
    let y=-0.391+0.077*rank+0.019*sin(t+3.*a);
    let open=0.071+0.21*sin(0.83*t+0.51*rank)+0.17*s.rhythm.x;
    let flare=radial*sin(open)+vec3f(0.,cos(open),0.);
    let axis=pose(flare,pitch,yaw,roll);
    let p=pose(radius*radial+vec3f(0.,y,0.),pitch,yaw,roll);
    let long=(0.171+0.043*(1.-rank)+0.811*power+0.079*pulse)*s.solo.x;
    let width=(0.0117+0.0041*rank)*(0.91+0.23*power);
    let gold=vec3f(1.39,0.61,0.13);
    let body=mix(vec3f(0.019,0.71,1.19),gold,0.5+0.5*sin(4.*a+0.37*t));
    let tint=mix(body,q.light,0.43);
    return Note(p,0.039+long,tint,heat,axis,width);
}
fn carillonLathe(id:u32,i:u32)->Mirror {
    let q=scoreView[i];
    let row=id/CARILLON_SIDES;
    let a=TAU*f32(id%CARILLON_SIDES)/f32(CARILLON_SIDES);
    let axis=q.axis;
    let arm=normalize(cross(axis,vec3f(1.,0.,0.)));
    let ray=arm*cos(a)+cross(axis,arm)*sin(a);
    let path=array<f32,12>(0.,0.,0.043,0.077,0.099,0.71,0.831,0.953,1.,1.,0.91,0.897)[row];
    let width=array<f32,12>(0.,0.91,1.23,1.23,0.913,0.913,1.011,1.31,1.31,0.973,0.71,0.)[row];
    let slope=array<f32,12>(-1.,-0.67,0.,0.,0.61,0.,-0.11,-0.31,0.79,0.793,-0.37,1.)[row];
    let rim=select(1.,-1.,row>8u);
    let normal=axis*slope+ray*(rim*sqrt(max(0.,1.-slope*slope)));
    let p=q.position+q.size*path*axis+width*q.accent*ray;
    let interior=select(0.,1.,row>8u);
    return Mirror(solidProject(p),normal,p,vec4f(q.color,q.light),vec2f(path,interior));
}
fn carillonFinish(m:Mirror,n:vec3f,metal:vec3f)->vec4f {
    let path=m.surface.x;
    let dye=m.light.rgb;
    let volume=m.light.a;
    let eye=normalize(vec3f(0.,0.,3.71)-m.point);
    let facing=satur(abs(dot(eye,n)));
    let foot=1.-smoothstep(0.09,0.17,path);
    let bell=smoothstep(0.87,0.963,path);
    let shine=mix(0.29,1.21,path);
    let gilt=vec3f(1.19,0.611,0.139)*(0.23+metal);
    let gloss=0.41*sq(1.-facing)+0.21;
    let brass=gloss*metal+dye*(0.031+0.17*volume);
    let tube=mix(brass,gilt,max(foot,bell))*shine;
    let rise=satur(volume/(0.371+volume));
    let light=pin(path-(0.11+0.831*rise),0.131);
    let discharge=vec3f(0.043,0.621,1.37);
    let core=mix(dye,discharge,0.41+0.29*rise);
    let vein=core*light*(0.17+volume*2.71);
    let mouth=smoothstep(0.19,0.93,m.surface.y);
    let spark=core*(0.19+4.71*volume)+vec3f(1.13,0.93,0.67)*sq(volume);
    let opening=mix(0.113*metal+core*rise,spark,1.-smoothstep(0.961,1.,path));
    return vec4f(1.-exp(-mix(tube+vein,opening,mouth)),1.);
}
