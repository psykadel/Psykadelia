// One connected piece of material. Use the two real chords through a
// point after deformation, so highlights follow the music along the skin
// and across the silhouettes. The first and last rings can collapse into
// poles. A half-twist instead joins each point to its opposite neighbour.
fn shellVertex(id:u32,sides:u32,rings:u32,twisted:bool)->Mirror {
    let j=id/sides;
    let k=id%sides;
    let end=rings-1u;
    let q=scoreView[id];
    let left=scoreView[j*sides+(k+sides-1u)%sides].position;
    let right=scoreView[j*sides+(k+1u)%sides].position;
    var prev=(max(j,1u)-1u)*sides+k;
    var next=min(j+1u,end)*sides+k;
    if twisted {
        let far=(k+sides/2u)%sides;
        if j==0u {prev=(end-1u)*sides+far;}
        if j==end {next=sides+far;}
    }
    let longitudinal=scoreView[next].position-scoreView[prev].position;
    let axis=cross(right-left,longitudinal);
    let area=dot(axis,axis);
    var normal=q.axis;
    if area>1e-14 && (twisted || (j>0u && j<end)) {
        normal=axis*inverseSqrt(area);
    }
    return Mirror(solidProject(q.position),normal,q.position,vec4f(q.color,q.light),vec2f(q.size,q.accent));
}
// Fine changes of pitch colour the enamel, but a one-bin ridge on a
// mirror can turn a whole reflected sun inside out. Fit a cubic spline
// to the analyzer's triangular envelopes, six frequency bins apart.
fn shellMass(i:i32,side:f32)->f32 {
    let d=unpack4x8unorm(bands.rows[0].detail[u32(clamp(i*6,0,127))]);
    return d.w*(1.+0.73*(2.*d.x-1.)*side);
}
fn shellEnergy(u:f32,side:f32)->f32 {
    let x=u*(127./6.);
    let i=i32(x);
    let t=fract(x);
    let l=1.-t;
    let w=vec4f(l*l*l,4.-6.*t*t+3.*t*t*t,4.-6.*l*l+3.*l*l*l,t*t*t);
    let energy=vec4f(shellMass(i-1,side),shellMass(i,side),shellMass(i+1,side),shellMass(i+2,side));
    let voice=s.lead.y*pin(u-s.gesture.w,0.053)*(1.+0.49*s.diction.w*side);
    return dot(energy,w)/6.+0.47*voice;
}

// A thickened Möbius strip. An odd number of half-turns makes one gold
// edge. Index the join itself from the opening ring to close it exactly,
// even when an attack deforms the edge mid-turn.
fn mobiusPoint(i:u32)->Note {
    let j=i/MOBIUS_SIDES;
    let end=MOBIUS_RINGS-1u;
    let k=(i+select(0u,MOBIUS_SIDES/2u,j==end))%MOBIUS_SIDES;
    let angle=TAU*f32(j%end)/f32(end);
    let b=TAU*f32(k)/f32(MOBIUS_SIDES);
    let u=0.5-0.49*cos(angle);
    let q=soloTone(u,sin(angle),0.);
    let v=u32(s.solo.z);
    let t=s.orbit.x+0.81*s.solo.z;
    let slow=sin(0.51*t);
    let stroke=dot(q.strikes,vec3f(0.091,0.057,0.033));
    let heat=0.47*q.level+0.37*q.attack+0.29*q.chord+0.39*q.lead;
    let radial=vec3f(cos(angle),sin(angle),0.);
    let up=vec3f(0.,0.,1.);
    let lift=sin(3.*angle+0.67*t+0.731*s.chord.x);
    let energy=shellEnergy(u,sin(angle));
    let breathe=0.059*energy+0.031*s.rhythm.x;
    let r=0.487+0.073*lift+0.031*cos(4.*angle-t)+breathe;
    let z=(0.153+0.097*s.chord.y)*sin(2.*angle-0.53*t)+0.051*lift;
    let base=r*radial+z*up;
    let turns=select(1.5,0.5,v%3u==1u);
    let twist=turns*angle+0.91*t+0.271*sin(2.*angle+0.31*t)+0.27*s.gesture.y;
    let width=0.131+0.053*cos(angle-0.49*t)+0.047*sq(lift);
    let band=width+0.131*energy+stroke;
    let thick=0.041+0.013*cos(2.*b)+0.011*energy;
    let rib=turn(vec2f(band*cos(b),-thick*sin(b)),twist);
    let point=base+radial*rib.x+up*rib.y;
    let slope=turn(normalize(vec2f(thick*cos(b),-band*sin(b))),twist);
    let tilt=0.41+0.29*slow+0.073*s.pose.z;
    let yaw=0.37*cos(0.43*t)+0.27*s.poise.x;
    let roll=t*0.31+0.23*sin(0.71*t);
    let p=pose(point,tilt,yaw,roll)*(0.83+0.17*s.solo.x);
    let fallback=pose(radial*slope.x+up*slope.y,tilt,yaw,roll);
    let enamel=vec3f(0.041,0.137,0.79);
    let coat=select(enamel,enamel.brg,(v&1u)!=0u);
    let glaze=mix(coat,q.light,0.127+0.083*q.lead);
    let seam=0.5+0.5*cos(7.*angle-1.311*t+1.39*q.pan);
    return Note(p,abs(cos(b)),glaze,heat+2.11*stroke,fallback,seam);
}
fn shellFresnel(p:vec3f,n:vec3f)->f32 {
    let view=normalize(vec3f(0.,0.,3.71)-p);
    return 1.-satur(abs(dot(n,view)));
}
fn mobiusFinish(m:Mirror,n:vec3f,metal:vec3f)->vec4f {
    let rim=m.surface.x;
    let fire=m.surface.y;
    let heat=m.light.a;
    let dye=m.light.rgb;
    let fresnel=sq(shellFresnel(m.point,n));
    let gold=vec3f(1.63,0.83,0.17);
    let raised=smoothstep(0.937,0.981,rim);
    let cut=pin(rim-0.837,0.021);
    let inlay=pin(rim-0.71-0.047*fire,0.011)*smoothstep(0.19,0.93,fire);
    let thread=satur(raised+cut+inlay);
    let shine=mix(dye,gold,thread);
    let thin=0.049+0.171*fresnel+0.041*heat;
    let reflected=(shine+thin)*metal*(0.69+0.29*heat);
    let ridge=0.29*thread*(0.41+heat)+0.093*sq(fire);
    let silk=shine*(0.103+0.31*fresnel+ridge);
    return vec4f(1.-exp(-reflected-silk),1.);
}

// A resonating shell. Combine real angular modes of degrees two and
// three with an equatorial standing wave. The two poles are shared
// exactly, and the spectral coordinate is continuous across the seam.
fn overtonePoint(i:u32)->Note {
    let j=i/OVERTONE_SIDES;
    let end=OVERTONE_RINGS-1u;
    let theta=TAU*f32(i%OVERTONE_SIDES)/f32(OVERTONE_SIDES);
    let v=f32(j)/f32(end);
    let latitude=PI*(v-0.5);
    let ring=select(cos(latitude),0.,j==0u || j==end);
    let x=ring*cos(theta);
    let y=ring*sin(theta);
    let z=sin(latitude);
    let ray=vec3f(x,y,z);
    let u=0.5-0.491*x;
    let q=soloTone(u,y,0.);
    let t=s.orbit.x+0.679*s.solo.z;
    let phase=1.13*t+0.43*s.chord.x+0.31*s.lead.w;
    let pole=1.5*z*z-0.5;
    let quad=(x*x-y*y)*cos(phase)+2.*x*y*sin(phase);
    let atoms=5.191*x*y*z;
    let treble=x*(x*x-3.*y*y);
    let n=vec4f(7.,6.,9.,5.)[u32(s.solo.z)%4u];
    let ridge=ring*ring*cos(n*theta+3.1*latitude+0.61*t);
    let long=0.179*sin(0.871*t)*pole-0.137*quad;
    let short=0.143*atoms*sin(phase+0.39)+0.119*treble*cos(0.49*t);
    let energy=shellEnergy(u,y);
    let note=0.113*energy;
    let pulse=dot(q.strikes,vec3f(0.079,0.051,0.031));
    // Local strikes can face away from the camera. Send a little of
    // each impulse around the globe as a lower-amplitude standing wave.
    let tension=(0.029+0.047*s.chord.y+0.063*s.lead.y+0.019*s.kit.z)*s.style.x;
    let field=long+short+tension*ridge;
    let drum=0.037*s.kit.x*pole+0.023*s.kit.y*atoms;
    let r=0.457+0.071*s.rhythm.x+note+pulse+drum+field*(0.71+0.47*s.view.w);
    let pitch=0.31*t+0.11*s.gesture.y;
    let yaw=0.59*cos(t*0.43)+0.13*s.pose.z;
    let roll=0.27*t+0.39*s.poise.x;
    let axis=pose(ray,pitch,yaw,roll);
    let p=axis*(0.079+max(0.031,r))*(0.73+0.23*s.solo.x);
    let tint=mix(q.light,songMetal(s.diction.x),0.71*satur(q.lead));
    let power=0.21*q.level+0.19*q.attack+0.23*q.lead+0.17*q.chord+2.19*pulse+0.47*energy;
    return Note(p,v,tint,power,axis,field);
}

fn overtoneFinish(m:Mirror,n:vec3f,metal:vec3f)->vec4f {
    let v=m.surface.x;
    let wave=m.surface.y;
    let heat=m.light.a;
    let fresnel=shellFresnel(m.point,n);
    // Optical path in a thin layer, sampled at three wavelengths.
    // The apparent colour of each lobe changes with the viewing angle.
    let cosine=1.-fresnel;
    let eta=1.39;
    let thickness=391.+231.*wave+51.*sin(11.*v-0.51*s.orbit.x)+47.*heat;
    let optical=2.*thickness*sqrt(eta*eta-1.+sq(cosine));
    let film=0.5+0.5*cos(TAU*optical/vec3f(651.,531.,449.));
    let iridescence=mix(vec3f(0.031,0.173,0.41),film*film,0.857);
    let pearl=mix(iridescence,m.light.rgb,0.093+0.091*satur(heat));
    let contour=0.391*fresnel+0.53*sq(fresnel);
    let reflection=metal*(0.117+0.79*pearl+0.47*contour);
    let velvet=pearl*(0.511+0.51*heat+contour);
    let threads=pin(abs(v-0.5)-0.213,0.003)+0.53*pin(abs(v-0.5)-0.23,0.003);
    let wire=vec3f(0.79,1.13,0.93)*threads*(0.39+0.97*heat+0.61*s.kit.z);
    return vec4f(1.-exp(-reflection-velvet-wire),1.);
}

// A suspended thread of magnetic liquid. Adjacent rows of poles are
// staggered by half a turn of the corrugation. Let low notes raise a
// broad mound while brighter overtones sharpen the individual peaks.
fn lodestonePoint(i:u32)->Note {
    let j=i/LODESTONE_SIDES;
    let last=LODESTONE_RINGS-1u;
    let band=f32(j)/f32(last);
    let x=2.*band-1.;
    let a=TAU*f32(i%LODESTONE_SIDES)/f32(LODESTONE_SIDES);
    let t=s.orbit.x+1.17*s.solo.z;
    let v=u32(s.solo.z);
    let u=select(band,1.-band,(v&1u)!=0u);
    let channel=0.57*x+0.43*sin(a);
    let q=soloTone(u,channel,0.);
    let energy=shellEnergy(u,channel);
    let live=dot(q.strikes,vec3f(0.37,0.23,0.17));
    let hit=0.29*q.attack+0.13*q.chord+0.17*q.lead;
    let strength=0.73*energy+0.33*q.level+hit+live;
    let field=strength/(1.+0.61*strength);
    let n=select(12.,15.,(v&2u)==0u);
    let pitch=select(6.,7.,(v&4u)==0u);
    let stagger=cos(n*TAU*band+0.39*sin(0.67*t+2.*x))*cos(pitch*a);
    let fold=satur(0.5+0.5*stagger);
    let tip=fold*fold*mix(1.,fold,0.41+0.57*u);
    let rim=smoothstep(0.,0.211,1.-abs(x));
    let charge=smoothstep(0.073,0.611,strength);
    let volume=0.051+0.197*field;
    let spike=0.039+0.37*field+0.117*charge;
    let r=sqrt(rim)*(volume+spike*tip);
    let yaw=0.239*cos(0.471*t)+0.037*s.pose.z;
    let roll=soloAxis()+0.053*sin(0.511*t)+0.037*s.pose.x;
    let twist=a+1.73*x+0.61*t+0.39*sin(t+2.*x);
    let ray=vec3f(0.,cos(twist),sin(twist));
    let base=vec3f(0.817*soloWidth()*x,
          0.071*sin(5.*x+0.37*t)+0.031*cos(11.*x-t),0.153*cos(1.73*x-0.49*t));
    let p=pose(base+ray*r,0.,yaw,roll);
    let axis=pose(select(ray,vec3f(x,0.,0.),j==0u || j==last),0.,yaw,roll);
    let hue=mix(vec3f(0.071,0.41,1.17),vec3f(1.47,0.17,0.041),smoothstep(0.39,0.79,u));
    let color=mix(hue,q.light,0.21+0.31*q.lead);
    let hot=0.61*q.level+0.39*q.attack+0.37*q.chord+0.47*q.lead+0.91*live;
    return Note(p,tip,color,hot,axis,field);
}

fn lodestoneFinish(m:Mirror,n:vec3f,metal:vec3f)->vec4f {
    let tip=m.surface.x;
    let strength=m.surface.y;
    let heat=m.light.a;
    let edge=shellFresnel(m.point,n);
    let dye=m.light.rgb;
    let dark=vec3f(0.031,0.043,0.097);
    let silver=vec3f(0.59,0.731,0.931);
    let coat=mix(dark,silver,satur(0.071+0.93*tip+0.37*sq(edge)));
    let sky=0.31+0.73*satur(0.57+0.61*n.y);
    let reflected=coat*metal*(0.49+0.89*sky+0.27*heat);
    let oil=dye*(0.059+0.139*strength+0.431*edge);
    let glow=pow(satur(tip),3.)*(0.31+heat*1.51);
    let lamp=oil+glow*(dye+0.21*silver);
    return vec4f(1.-exp(-lamp-reflected),1.);
}
