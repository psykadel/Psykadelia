fn ignitionFold(x:f32,z:f32,note:f32)->Fold {
    let stripe=cos(TAU*(2.*x+0.5));
    let y=-0.791-0.391*z+0.071*stripe+0.311*note;
    return Fold(vec2f(x*(1.49+0.43*z),y),0.53-0.21*z,1.97*x+3.11*z);
}
fn ignitionOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let x=2.*u-1.;
    let glow=cos(TAU*(2.*x+0.5));
    return vec2f(1.47*x,0.79+0.13*k+0.073*glow+0.19*note+scatter);
}

// One stroke per beat. Cylinders 1 and 4 move together, as do 2 and 3,
// but their valves are a full revolution apart. The clock wraps at 384.
fn firingPhase(i:u32)->f32 {
    let offset=vec4f(0.,3.,1.,2.)[i];
    return 4.*fract((s.wheel.x-offset)*0.25);
}

// See script/sculpture/ignition.py for the dimensions at top dead centre.
fn crankTurn(j:Joint,key:vec3u,i:u32)->Joint {
    let shaft=-0.413;
    let crank=0.201;
    let rod=0.631;
    let pin=shaft+crank;
    let crown=pin+rod+0.137;
    let deck=0.621;
    let phase=firingPhase(i);
    let angle=PI*phase;
    let y=shaft+crank*cos(angle);
    let z=crank*sin(angle);
    let rise=sqrt(rod*rod-z*z);
    let travelY=y+rise-pin-rod;
    let valve=phase-select(2.5,1.5,key.y!=0u);
    let lift=0.077*sq(max(0.,1.-4.*valve*valve));
    var v=j;
    switch key.x {
        case 1u: {v.p.y+=travelY;}
        case 2u: {
            v.p=vec3f(j.p.x,turn(j.p.yz-vec2f(shaft,0.),angle)+vec2f(shaft,0.));
            v.n=vec3f(j.n.x,turn(j.n.yz,angle));
        }
        case 3u: {
            // Offset at the crankpin, vertical guide at the wrist.
            // Rotate the forging as a whole, including the two bearings.
            let swing=mat2x2f(rise,-z,z,rise)*(1./rod);
            v.p=vec3f(j.p.x,swing*(j.p.yz-vec2f(pin,0.))+vec2f(y,z));
            v.n=vec3f(j.n.x,swing*j.n.yz);
        }
        case 4u: {v.p.y-=lift;}
        case 5u: {
            let u=(deck-j.p.y)/(deck-crown);
            v.p.y+=u*travelY;
        }
        case 6u: {
            v.p.y-=lift*(j.p.y-0.723)/0.143;
            v.n.y/=1.-lift/0.143;
        }
        default: {}
    }
    let x=f32(i)/3.;
    let pan=2.*x-1.;
    let note=height(127.*(0.11+0.78*x),0);
    let wave=front(0u,vec4f(0.37*x),0.31,0.41,pan);
    let blaze=front(2u,vec4f(0.37*(1.-x)),0.31,0.41,pan);
    v.glow=0.49*note+0.39*wave+0.31*blaze;
    v.p+=vec3f((f32(i)-1.5)*0.626,-0.053,0.);
    let t=s.orbit.x;
    let pitch=0.083+0.137*cos(0.43*t+edition(220.));
    let yaw=0.711*sin(0.29*t+2.71*edition(220.));
    let roll=-0.037+0.079*sin(0.171*t)+0.071*s.pose.x;
    v.p*=0.891;
    return rotateJoint(v,vec3f(pitch,yaw,roll));
}
fn engineLight(x:CarvedCorner,n:vec3f,r:vec3f,rim:f32)->vec3f {
    let phase=x.air;
    let p=x.local;
    let live=x.aura;
    let t=s.orbit.x;
    let cool=vec3f(0.039,0.391,1.39);
    let steel=vec3f(0.391,0.591,0.891);
    let flame=vec3f(1.73,0.137,0.011);
    let amber=vec3f(1.51,0.731,0.137);
    let pale=vec3f(1.37,1.47,1.61);
    let ink=vec3f(0.013,0.023,0.057);
    let c=select(phase,phase-4.,phase>3.5);
    let fire=smoothstep(-0.13,0.19,c)*(1.-smoothstep(0.63,1.91,c));
    let spark=pin(min(phase,4.-phase),0.117);
    let press=smoothstep(2.71,3.91,phase)*(1.-smoothstep(3.79,4.,phase));
    let draw=pin(sin((phase-2.51)*PI*0.25),0.31);
    let hot=flame*fire+pale*spark;
    if x.finish==5u {
        // Charge coordinates remain attached to the gas as the piston
        // approaches. A front propagates from the spark plug to the walls.
        let u=(0.621-p.y)/0.065;
        let v=vec2f(p.x*4.71,u);
        let wave=sin(7.71*v.x+2.37*t+1.71*cos(9.73*u+5.31*t));
        let f=0.51+0.27*wave+0.19*sin(13.73*u+3.31*wave+3.71*t);
        let clouds=0.51+0.39*sin(19.47*v.x+7.31*f+0.79*sin(t+23.71*u));
        let edge=pin(length(v)-1.89*c+0.39*(clouds-0.5),0.171);
        let combustion=mix(flame,amber,clouds)*fire+edge*fire*pale;
        let charge=cool*(0.037+0.671*draw)+0.217*amber*press;
        let turbulence=sq(0.31+0.71*f+0.531*clouds);
        let power=0.79+0.53*live+0.31*s.kit.x;
        return ink+(charge+combustion+spark*pale)*power*turbulence*sq(0.917-0.31*abs(v.x));
    }
    // Long windows cut through the dark reflections on the crankshaft.
    // Keep the oil-darkened steel visible even on a loud chord.
    let band=0.619*r.x+0.791*r.y;
    let strip=pin(band-0.39,0.073)+0.61*pin(band+0.41,0.039);
    let blue=pin(r.y+0.71,0.117);
    let side=pin(abs(r.x)-0.81,0.061);
    let sun=smoothstep(0.07,0.13,r.y+0.091*r.x);
    let casting=0.029+0.19*sq(satur(n.y+0.41))+0.37*rim;
    let head=pin(p.y-0.531,0.111);
    let pulse=live+0.37*s.kit.z;
    let reflection=vec3f(0.023,0.037,0.069)+pale*0.269*sun;
    let bank=pale*(0.941*strip+0.311*side)+0.43*steel*blue;
    let light=reflection+bank+1.13*hot*head;
    let coat=0.37+0.23*live+0.137*rim;
    var metal=vec3f(0.81,0.91,1.);
    switch x.finish {
        case 0u: {metal=ink*1.37;}
        case 1u: {metal=vec3f(1.31,0.791,0.297);}
        case 2u: {metal=vec3f(0.073,0.297,0.371);}
        case 3u: {return cool*(0.073+0.71*draw+0.137*live)+bank*0.27;}
        case 4u: {return flame*(0.13+0.53*fire+0.137*live)+0.31*bank+0.39*spark;}
        default: {}
    }
    let highlight=0.29+0.17*rim;
    let reflectionColor=metal*(light*coat+0.39*casting);
    let scratch=0.83+0.17*sq(cos(137.31*p.y+3.17*p.x));
    let incandescent=hot*head*(0.37+0.23*pulse);
    return reflectionColor*scratch+highlight*bank+incandescent;
}

@fragment fn ignition(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,215u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let pan=tanh(p.x);
    let note=height(127.*(0.5+0.47*pan),0);
    let kick=front(0u,vec4f(0.41*abs(p.y+0.27)),0.29,0.41,pan);
    let snap=front(2u,vec4f(0.39*abs(p.x)),0.31,0.39,pan);
    let hat=front(4u,vec4f(0.51*abs(p.y-0.61)),0.31,0.31,pan);
    let ink=vec3f(0.007,0.009,0.021);
    let bronze=vec3f(0.571,0.061,0.011);
    let fire=vec3f(1.57,0.29,0.049);
    let azure=vec3f(0.039,0.231,0.571);
    let ice=vec3f(0.271,0.91,1.71);
    let d=length(p*vec2f(0.79,1.21));
    let v=vec2f(abs(p.x),p.y-0.173*t);
    let cloud=weaveCloud(2.91*v);
    let gas=weaveCloud(4.11*v+1.79*cloud);
    let heat=weaveCloud(7.71*v+1.371*gas);
    let oil=mix(azure,bronze,smoothstep(0.11,0.79,p.y+0.391*gas));
    let burned=pin(heat-0.731,0.091);
    let power=0.31+0.531*gas+0.47*note+0.47*kick+0.31*snap;
    var c=ink+oil*power*sq(cloud)*pin(d-0.79,0.617);
    let axis=vec2f(abs(p.x)-1.43,p.y+0.13);
    let a=atan2(axis.y,axis.x)-PI*s.wheel.x;
    let dial=length(axis);
    let tooth=pin(sin(21.*a),0.391)*pin(dial-0.57,0.037);
    let bearing=pin(dial-0.53,0.017)+pin(dial-0.39,0.011);
    let ray=pin(sin(4.*a),0.071)*pin(dial-0.37,0.17);
    c+=ice*(bearing+ray+tooth)*0.31*gas*(0.39+snap+hat);
    c+=fire*burned*pin(p.y-0.53,0.31)*cloud*power;
    let sparks=dust(17.11*v,t)+0.53*dust(34.31*v,t);
    c+=fire*sparks*(0.39+hat+kick);
    c=inlay(p,215u,c);
    return expose(q,c);
}
