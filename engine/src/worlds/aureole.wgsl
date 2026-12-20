// A window in opalescent glass. Marbling drifts behind the leadwork,
// broken gold light falls on the leaves, and the water has a rippled face.
fn aureoleTide(x:f32)->f32{
    let t=s.orbit.x;
    return -0.189+0.073*sin(2.371*x+0.431*t)+0.057*cos(4.11*x-0.531*t)+0.061*s.poise.y;
}
fn aureoleSwell(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let u=x*(1.591-0.171*z)+0.089*sin(7.*x+0.417*t-3.7*z);
    let drift=0.5+0.5*sin(1.791*u-0.573*t);
    let tear=0.111*sin(5.9*x-4.13*z+0.59*t)+0.087*cos(9.1*x+2.17*z-0.79*t);
    let shore=aureoleTide(u)+tear-0.201+0.149*x*x;
    let n=0.397-0.379*z-0.513*drift;
    return vec2f(u-n*note,shore-0.413*z+note*0.913);
}
fn aureoleFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(aureoleSwell(x,z,note),0.971-0.297*z,3.1*x-2.7*z);
}
fn aureoleOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return aureoleSwell(u*2.-1.,k*0.471,scatter+note*0.271);
}

fn leadlight(c:vec3f,seam:f32,px:f32,shine:f32)->vec3f{
    let d=abs(seam);
    let copper=vec3f(0.931,0.397,0.117);
    let edge=1.-smoothstep(0.003,0.007+1.19*px,d);
    let bevel=pin(d-0.011,0.0027+px);
    let lead=vec3f(0.011,0.007,0.041)+c*0.029;
    return mix(c,lead,edge)+copper*bevel*(0.047+0.213*shine);
}

// The long, folded leaves are cut from a single rising spiral on each
// side. Give each point two sweeping veins and a band of embedded chips.
fn aureoleLeaves(p:vec2f,c:vec3f,px:f32,grain:f32,spot:f32)->vec3f{
    let t=s.orbit.x;
    let bend=0.151*cos(0.39*t+p.y*2.43)+0.061*s.poise.x;
    let d=vec2f(abs(p.x)-1.219+0.079*sin(p.x*2.71)+bend,p.y+0.991);
    let angle=atan2(d.x,d.y);
    let r=length(d);
    let wind=0.197*sin(0.417*t+3.7*r+0.711*p.x)+0.173*sin(3.71*d.x+r);
    let u=3.47*(angle+wind+0.071*r);
    let cell=floor(u+0.5);
    let offset=u-cell;
    let pick=seedAt(vec2f(cell,sign(p.x)+3.41));
    let key=pitchLight(floor(pick*12.));
    let length=0.551+1.417*pick+0.093*s.lead.y;
    let along=satur(r/length);
    let width=0.43*(1.-sq(2.*along-1.))*(1.171-0.41*along);
    let edge=max((abs(offset)-width)*0.29*r,r-length);
    if edge>0.021+px || abs(p.x)<0.341 {return c;}
    let colour=mix(vec3f(0.021,0.491,0.313),vec3f(0.091,0.119,0.673),pick);
    let vein=offset+0.067*sin(7.1*along);
    let curl=sin(21.*along-9.17*abs(vein)+0.491);
    let broken=pin(grain-0.579,0.043)*pin(curl+0.71,0.317);
    let flash=vec3f(1.371,0.471,0.097)*(0.113+0.83*broken+0.241*max(0.,vein));
    let pigment=colour*(0.41+0.23*curl+0.71*sq(grain))+flash;
    let fill=pigment*(0.391+0.817*key+0.531*spot);
    let bud=length(vec2f((vein-0.009)*r*0.29,(along-0.713)*0.431));
    let budEdge=bud-0.031;
    let gleam=pin(bud,0.017)*vec3f(1.173,0.473,0.11);
    let veins=min(abs(edge),abs(vein)*r*0.231);
    let leaf=leadlight(fill+gleam*(0.37+key*1.39),min(veins,abs(budEdge)),px,spot);
    let mask=(1.-smoothstep(-px,px,edge))*smoothstep(0.341,0.617,abs(p.x));
    return mix(c,leaf,mask);
}

@fragment fn aureole(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,99u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=q.p;
    let px=fieldPixel();
    let seed=1.197*edition(104.);
    let eye=vec2f(0.237*sin(0.227*t+seed),0.289+0.061*s.poise.y+0.081*sin(t*0.279+seed));
    let tide=p.y-aureoleTide(p.x);
    let water=1.-smoothstep(-0.03,0.,tide);
    let wind=0.091*sin(0.43*t+seed);
    let pearl=vec3f(1.717,0.971,0.437);
    let honey=vec3f(1.491,0.423,0.051);
    let rose=vec3f(0.951,0.063,0.239);
    let iris=vec3f(0.191,0.031,0.511);
    let blue=vec3f(0.011,0.211,0.691);
    let jade=vec3f(0.023,0.691,0.517);
    let grain=noise2(43.1*p+seed);
    let glass=weaveCloud(vec2f(4.7,7.91)*p+vec2f(wind+seed,t*0.051));
    let ripple=noise2(p*vec2f(7.31,49.61)-vec2f(0.27,0.517)*t)-0.5;
    let v=p+vec2f(ripple*0.171,-2.*tide+0.093*ripple)*water;
    let d=v-eye;
    let r=length(d);
    let a=atan2(d.y,d.x);
    let dawn=0.279+0.021*s.chord.w+0.039*sin(t*0.413);
    let distance=r-dawn;
    let pulse=radialWake(r);
    let spot=pin(0.471*p.x+p.y-0.729*sin(t*0.391+seed)+0.131*glass,0.307);
    let wave=0.719*sin(3.*a-1.71*r+0.239*t);
    let rays=24.*(a+0.051*wave+0.389*distance+wind)/TAU;
    let sector=floor(rays);
    let beam=fract(rays);
    let note=pitchLight(24.+sector);
    let glow=0.379+0.433*spot+0.71*note+0.271*pulse;
    let wash=0.237+0.719*glass+0.171*grain;
    let sky=0.5+0.5*cos(3.*a+5.13*r+0.113*t);
    let faceted=0.53+0.47*cos(PI*sector);
    let sunset=mix(honey,rose,sky);
    let night=mix(blue,iris,sky);
    let halo=pin(distance-0.087,0.39);
    let spill=0.077+0.841*halo;
    let skyGlass=mix(night,sunset,spill);
    let flame=0.113+0.327*sq(beam-0.41)+0.69*faceted;
    var c=skyGlass*wash*(glow+0.331)*flame;
    let scallop=0.163+0.097*sq(cos(6.*a+2.1*wind))+0.041*s.poise.y;
    let trim=pin(distance-scallop*0.5,0.031);
    let border=1.-smoothstep(scallop-px,scallop+px,distance);
    c=mix(c,mix(honey,rose,faceted)*wash*(glow+0.191+trim),border);
    let ring=abs(distance-scallop);
    let raysEdge=min(beam,1.-beam)*r*0.2618;
    let plumes=leadlight(c,min(raysEdge,ring),px,spot);
    let dial=a+0.311*t+0.211*s.poise.z;
    let gleam=abs(sin(4.*dial-2.1*r));
    let centre=0.31+0.431*sq(1.-gleam);
    // The tips cut diagonally across a radial sample. Convert the
    // difference in radii into an approximate normal distance first.
    let slope=3.448*dawn*(1.-gleam)/max(r,0.119);
    let wheel=(r-dawn*centre)*inverseSqrt(1.+0.479*sq(slope)*(1.-sq(gleam)));
    let rim=r-0.831*dawn;
    let triple=0.109*sin(3.*a-0.419*t);
    let enamel=pin(length(d+vec2f(triple,wind))-0.139,0.039);
    let star=pin(sin(6.*a+0.13*t)*r,0.027)*smoothstep(0.039,0.139,r);
    let glowDisk=(0.27+0.691*glass+0.413*star)*(1.19+0.291*s.lead.y+0.191*pulse);
    let sphere=mix(honey,pearl,pin(r,0.171))*glowDisk;
    let lit=mix(iris,rose,0.27+0.617*enamel)*(0.429+glass+0.391*s.lead.z);
    // Receding irises travel through the jewel, much slower than the
    // impact lighting the corresponding spoke. Fade at the singularity.
    let faceting=cos(8.*a+19.*r-0.53*t);
    let ringPhase=log2(r+0.017)*8.71+1.31*t+0.841*faceting;
    let hoops=pin(sin(ringPhase),0.34)*smoothstep(0.017,0.073,r);
    let aperture=pin(r,0.071);
    let pupil=lit*(0.57-0.53*aperture)+jade*0.171*sq(faceting);
    let shine=pearl*(0.19*star+hoops*(0.37+0.39*s.lead.z));
    let opal=mix(pupil+shine,sphere,smoothstep(-px,px,wheel));
    let disk=leadlight(opal+pearl*0.29*pin(wheel,0.011),min(abs(wheel),abs(rim)),px,spot+0.31);
    let stud=length(vec2f((beam-0.5)*r*0.2618,distance-0.109));
    let gem=mix(pearl,jade,faceted)*pin(stud,0.017)*(0.371+1.319*note);
    let crown=leadlight(plumes+gem,stud-0.027,px,spot);
    c=mix(disk,crown,smoothstep(-px,px,distance));
    c=leadlight(c,min(abs(distance),abs(distance-0.047)),px,spot+0.31);
    // Foil between the distant blue hills and the nearer wine-red ridge.
    let top=0.157+0.113*sin(4.3*p.x+wind)+0.17*sq(sin(2.91*p.x+seed));
    let lower=0.089+0.061*cos(5.71*p.x-0.39+wind);
    let ridge=abs(tide)-top*smoothstep(0.207,0.831,abs(d.x));
    let hill=abs(tide)-lower;
    let stone=mix(iris,blue,glass)*(0.219+0.791*glass+0.19*grain);
    let lapis=mix(blue,jade,glass)*(0.131+0.27*glass+0.19*grain);
    c=mix(leadlight(stone,ridge,px,spot),c,smoothstep(-px,px,ridge));
    c=mix(leadlight(lapis,hill,px,spot),c,smoothstep(-px,px,hill));
    let rippled=mix(blue,jade,glass)*(0.21+0.19*ripple)+0.34*c;
    c=mix(c,rippled,water);
    c=leadlight(c,tide,px,spot);
    c=aureoleLeaves(p,c,px,grain,spot);
    return expose(q,c/(1.+0.329*c));
}
