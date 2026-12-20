// An endless descent in four planes. Normalizing each wall by its distance
// from the vanishing point makes every balcony meet the next at its corner.
fn wellTilt()->f32 {
    return 0.491+0.217*sin(0.249*s.orbit.x+edition(86.))+0.061*s.poise.x;
}
fn wellAnchor()->vec2f{
    let a=0.173*s.orbit.x+1.131*edition(86.);
    return vec2f(0.287*sin(a),0.173*cos(a*1.83));
}
fn wellAxis()->vec2f{
    return vec2f(1.37,0.857+0.06*s.poise.y);
}
fn wellRailing(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let spin=0.191*t+0.513*edition(86.);
    let a=3.573*x+spin+0.621*z;
    let d=vec2f(cos(a),sin(a));
    let r=0.591+0.316*x+0.313*z+0.677*note;
    let wave=0.031*cos(a*7.+z*4.-0.07*t);
    let edge=(r+wave)/max(abs(d.x),abs(d.y));
    return wellAnchor()+turn(d*edge,wellTilt())*wellAxis();
}
fn stepwellFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(wellRailing(x,z,note),0.86-0.21*z,4.39*x+z*1.47);
}
fn stepwellOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return wellRailing(2.*u-1.,k*0.671,0.159*note+scatter);
}

fn wellGate(cell:vec2f,wall:f32,index:f32,px:f32,edge:f32)->vec3f{
    let t=s.orbit.x;
    let x=abs(cell.x);
    let y=cell.y;
    let rock=noise2(cell*vec2f(7.31,11.71)+index);
    let grain=0.5+(noise2(cell*vec2f(43.,51.)-index)-0.5)*(1.-smoothstep(0.007,0.027,px));
    let vein=0.55+0.36*rock+0.23*grain;
    let moss=vec3f(0.021,0.381,0.461);
    let sand=vec3f(0.971,0.317,0.101);
    let edgeColor=vec3f(1.79,0.693,0.237);
    let pool=vec3f(0.041,0.847,1.83);
    let black=vec3f(0.014,0.017,0.061);
    let sun=0.5+0.5*cos(wall*1.571-0.271*t+0.17*index);
    let dye=mix(moss,sand,0.21+0.73*sun);
    let stones=dye*vein;
    let pitch=pitchLight(12.*fract((wall*3.+floor(index)+0.01)/12.));
    let hit=radialWake(0.81*edge);
    // A pointed recess, a fluted pier on either side and a broad lintel.
    let sill=0.273;
    let bevel=length(vec2f(x+0.179,max(y-0.619,0.))*vec2f(1.,1.971));
    let arch=max(bevel-0.71,sill-y);
    let shade=1.-smoothstep(-px,px,arch);
    let ribs=0.59*pin(arch-0.049,0.031)+0.47*pin(arch-0.113,0.013);
    let stone=stones*(0.381+0.31*sun+0.29*rock);
    var c=mix(stone,black,shade);
    c+=edgeColor*(0.31+0.41*pitch)*ribs;
    let window=vec2f(cell.x,y-0.651);
    let r=length(window*vec2f(1.,1.971));
    let a=atan2(window.y*1.71,cell.x);
    let fret=0.031*cos(12.*a)+0.091*cos(6.*a+0.49*sin(0.61*t));
    let rose=pin(r-0.303-fret,0.019+px)+0.53*pin(r-0.211+fret,0.026+px);
    let engraving=pin(arch-0.071,0.047)*sq(0.57+0.43*cos(41.*x-39.*y));
    c+=edgeColor*(0.39+0.43*rock)*engraving;
    let glass=pin(arch+0.067,0.051)+rose+pin(r,0.173);
    c+=pool*glass*(0.217+1.17*pitch+0.73*hit)*shade;
    let line=0.5+0.5*sin(97.*x);
    let post=0.27+0.39*line+0.19*pin(line-0.711,0.091);
    let pillar=post*(0.53+0.47*sin(3.14*y));
    let side=1.-smoothstep(0.241-px,0.241+px,1.-x);
    c=mix(c,stones*pillar+0.43*pool*pin(x-0.86,0.019)*pitch,side);
    // Stairs zigzag toward opposite sides of each landing. The lit top
    // is offset from the shadow of the block below by one riser.
    let stairs=clamp(1.23*x-0.107,0.,1.)*9.;
    let bevelWidth=clamp(px*17.,0.067,0.51);
    let stepX=fract(stairs);
    let stairID=floor(stairs);
    let rounding=0.5*smoothstep(1.-bevelWidth,1.,stepX)
        -0.5*(1.-smoothstep(0.,bevelWidth,stepX));
    let run=(stairID+rounding)*0.067;
    let tread=y-0.083-run;
    let lampPhase=0.51+0.49*cos(0.731*(stairID+rounding)-2.31*t);
    let brick=fract(x*9.11+0.51*floor(y*9.37));
    let base=fract(y*9.37);
    let stoneGrain=0.437+0.49*grain+0.29*rock;
    let bond=smoothstep(0.,0.059,min(brick,base));
    let shadow=vec3f(0.031,0.013,0.057);
    let wallFace=shadow+stones*(0.17+0.21*bond)*stoneGrain;
    let trim=pin(tread-0.061,0.029+px);
    let rim0=pin(min(stepX,1.-stepX),0.127);
    let bead=pin(tread-0.103,0.019)*pin(stepX-0.5,0.181);
    let fascia=trim*0.39+0.37*rim0+0.091+0.133*rock;
    let riser=stones*fascia+edgeColor*trim*0.243+pool*bead*(0.19+1.13*lampPhase);
    let stain=0.5-0.5*cos(TAU*stepX);
    let lit=0.511+0.71*stain+0.29*rock-0.137*stepX;
    let top=stones*lit+edgeColor*0.181+vec3f(0.191,0.411,0.717)*rim0;
    // A quarter-pixel pan can otherwise cross an entire bright stair.
    let slant=max(px,min(fwidth(tread),0.119));
    let stepLight=1.-0.83*smoothstep(0.021,0.073,slant);
    let lightStep=pin(tread-0.153,0.014+0.91*slant)*stepLight;
    let tooth=pin(tread-0.263,0.017+slant)*stepLight;
    let path=0.63+0.59*cos(x*11.-2.13*t+floor(index));
    let lamp=pool*(0.27+1.17*hit+1.31*path*pitch)*lightStep;
    let foot=mix(wallFace,riser,smoothstep(-px,px,tread));
    let stepColor=mix(foot,top,smoothstep(0.141-slant,0.141+slant,tread));
    let light=stepColor+lamp+edgeColor*(0.217+0.843*path)*tooth;
    c=mix(c,light,1.-smoothstep(0.271-slant,0.271+slant,tread));
    let lower=1.-smoothstep(0.081-px,0.081+px,y);
    let rim=pin(y-0.067,0.009)+pin(y-0.031,0.007);
    let cut=0.61+0.557*cos(51.*x)*cos(163.*y);
    c=mix(c,stone*0.411+edgeColor*rim*(0.71+0.51*pitch)+cut*pool*0.271,lower);
    let crown=smoothstep(0.943-px,0.943+px,y);
    c=mix(c,stones*0.67+edgeColor*(0.17+0.33*cos(53.*x))*pin(y-0.967,0.017),crown);
    let seam=0.171+0.617*fract(index*0.783);
    c+=pin(1.-x,0.021+px)*edgeColor*seam*(0.27+0.61*hit);
    // Narrow locks of water cross successive ledges. The wall narrows
    // in screen space while the time of travel remains continuous.
    let fall=1.-y+floor(index)*0.379;
    let g=0.051*noise2(vec2f(47.*x,fall*13.-2.57*t));
    let axis=0.831+g;
    let stream=pin(x-axis,0.031+0.71*px);
    let torch=0.5+0.49*cos(index*7.591+wall*3.23);
    let splash=pin(y-0.119,0.097)*pin(x-axis,0.13);
    let spray=pin(x-axis-0.077,0.014+px)*noise2(vec2f(fall*27.-6.19*t,index));
    let rain=smoothstep(0.029,0.173,y)*(1.-smoothstep(0.83,0.941,y));
    let water=(stream*(0.311+g*16.)+spray)*rain+0.73*splash;
    c+=pool*water*sq(torch)*(0.43+0.79*pitch+0.93*hit);
    let shaft=pin(x-0.939,0.051);
    let groove=pin(x-0.891,0.017);
    let jet=vec3f(0.113,0.411,1.37)*(0.27+hit+0.17*rock);
    c+=jet*(0.59*shaft+0.371*groove);
    c+=edgeColor*1.37*pin(length(vec2f(x-0.929,y-0.859)),0.039);
    let scale=1.-smoothstep(0.006,0.033,px);
    let distant=stone*(0.51+0.37*side+0.14*rock)+pool*(0.079+0.341*pitch)*shade;
    return mix(distant,c,0.31+0.69*scale);
}

@fragment fn stepwell(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,81u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let straight=turn((q.p-wellAnchor())/wellAxis(),-wellTilt());
    let pull=0.31*sin(0.217*t+edition(86.))+0.13*s.poise.x;
    let p=turn(straight,pull/(0.47+dot(straight,straight)));
    let r=max(max(abs(p.x),abs(p.y)),0.001);
    let axis=abs(p.x)>abs(p.y);
    let side=select(p.y,p.x,axis);
    let wall=select(0.,1.,axis)+select(2.,0.,side>0.);
    let lane=select(-p.x,p.y,axis)/select(-r,r,side>0.);
    // As the eye descends, a new story comes out of the blue haze.
    let floorIndex=1.531*log2(r)-0.227*t+edition(86.)*0.377;
    let z=fract(floorIndex);
    let count=select(3.,2.,u32(edition(86.))%2u==1u);
    let bay=(lane+1.)*count*0.5;
    let cell=vec2f(fract(bay)*2.-1.,z);
    let aa=min(0.17,fieldPixel()*1.91/r);
    let floorID=floor(floorIndex);
    let k=floor(bay)+floorID*3.;
    let gate=wellGate(cell,wall,k,aa,r);
    let deep=vec3f(0.031,0.077,0.213);
    let ice=vec3f(0.079,1.073,1.39);
    let head=weaveCloud(p*3.861-0.081*t);
    let haze=0.41*sq(head)*pin(r,0.41);
    let air=deep*(0.41+0.77*head)+ice*haze;
    let depth=0.891*smoothstep(0.123,0.443,r)*(1.-smoothstep(1.37,2.87,r));
    let scale=0.82+0.281*cos(0.91*floorID+1.79*wall+t*0.31);
    let shadow=0.557+0.443*smoothstep(0.241,0.631,abs(r-0.663));
    let border=smoothstep(0.481,1.01,abs(lane));
    let v=0.731+0.143*head-0.27*border+0.351*z;
    let relief=gate*v*scale*shadow;
    let cut=min(1.-abs(cell.x),min(z,1.-z)*1.19);
    let borderInk=vec3f(0.081,0.051,0.147)+vec3f(0.29,0.11,0.031)*pin(cut,0.013+aa);
    let light=mix(borderInk,relief,smoothstep(0.,0.017+1.93*aa,cut));
    var c=mix(air,light,depth);
    let swirl=sin(76.*r-1.83*t+0.017*head);
    let ripple=pin(swirl-0.67,0.229);
    let calm=1.-smoothstep(0.147,0.287,r);
    let water=vec3f(0.171,0.417,1.19)*(0.17+0.51*ripple)*sq(head+0.23);
    let a=atan2(p.y,p.x);
    let lily=cos(8.*a-0.641*t+6.7*r);
    let radial=length(p);
    let blossom=radial-0.109-0.031*lily;
    let flower=pin(blossom,0.011)+0.39*pin(blossom+0.031,0.007);
    let saffron=vec3f(1.51,0.313,0.079);
    let gauze=mix(ice,saffron,0.63+0.31*cos(8.*a-0.641*t));
    let well=water+ice*pin(r-0.179,0.017)*(0.37+0.491*s.chord.w)
        +gauze*flower*(0.51+0.871*radialWake(0.113));
    c=mix(c,well,calm)+ice*pin(r,0.053)*(0.37+0.73*s.lead.y);
    c+=ice*pin(r-0.281,0.137)*sq(head)*0.37;
    c+=ice*dust(p*13.471-0.131*t,t)*head;
    return expose(q,c/(1.+0.21*c));
}
