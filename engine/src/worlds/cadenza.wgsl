// A cello as seen from the bridge. Four strings fan from the neck to
// the tailpiece. A rosin bloom runs with the hair of the bow, and the
// f-holes share a halo with whichever string is speaking.
fn cadenzaTilt()->f32 {
    return -0.23+0.091*sin(0.21*s.orbit.x+2.71*edition(198.))+0.061*s.pose.x;
}
fn cadenzaBow()->f32 {
    return 0.23+0.17*sin(TAU*s.wheel.z/4.)+0.071*s.poise.y;
}
fn cadenzaSlope()->f32 {
    return 0.071+0.091*cos(TAU*s.wheel.z/4.);
}
fn cadenzaFold(x:f32,z:f32,note:f32)->Fold {
    let u=x*1.67;
    let y=cadenzaBow()+cadenzaSlope()*u+0.11+0.49*note+0.71*z;
    let p=turn(vec2f(u,y),cadenzaTilt());
    return Fold(p,0.61-0.37*z,5.39*x-1.71*z);
}
fn cadenzaOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let x=2.71*(u-0.5);
    let y=-0.63+0.11*cos(3.71*x)-0.19*k+0.31*note+scatter;
    return turn(vec2f(x,y),cadenzaTilt());
}

fn cadenzaHole(v:vec2f)->f32 {
    let y=v.y;
    let line=0.63-0.37*y+0.033*sin(y*9.71);
    let u=v.x-line;
    let p=vec2f(u,y);
    let neck=abs(u)-0.019-0.013*pin(y,0.19);
    let throat=max(abs(y)-0.331,neck);
    let nick=abs(y+0.017)-0.043+0.57*abs(u);
    let upper=length(p-vec2f(-0.081,0.297));
    let lower=length(p-vec2f(0.097,-0.281));
    let curlA=max(abs(upper-0.081)-0.017,0.291-y);
    let curlB=max(abs(lower-0.097)-0.023,0.281+y);
    let dotA=length(p-vec2f(-0.161,0.297))-0.047;
    let dotB=length(p-vec2f(0.191,-0.281))-0.067;
    return min(min(dotA,dotB),min(min(nick,throat),min(curlA,curlB)));
}

@fragment fn cadenza(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,193u);
    if q.gain<=0. {return vec4f(0.);}
    let aa=fieldPixel();
    let t=s.orbit.x;
    let p=turn(q.p,-cadenzaTilt());
    let x=abs(p.x);
    let y=p.y;
    let v=vec2f(x,y);
    let ink=vec3f(0.009,0.003,0.011);
    let plum=vec3f(0.13,0.011,0.091);
    let blue=vec3f(0.013,0.13,0.31);
    let cedar=vec3f(0.39,0.047,0.009);
    let amber=vec3f(1.29,0.33,0.019);
    let brass=vec3f(1.43,0.83,0.21);
    let ice=vec3f(0.19,0.97,1.47);
    let silver=vec3f(1.47,1.39,1.21);
    let pan=tanh(p.x);
    let tap=front(2u,vec4f(0.53*x),0.31,0.33,pan);
    let bend=front(0u,vec4f(0.53*abs(y+0.23)),0.31,0.43,pan);
    let scratch=front(4u,vec4f(0.71*abs(y-cadenzaBow())),0.23,0.21,pan);
    let light=0.5+0.49*cos(0.31*t+1.37*edition(198.));
    let stretch=weaveCloud(p*vec2f(31.71,3.71));
    let knots=weaveCloud(p*vec2f(123.,17.31));
    let grain=0.37*knots+0.63*stretch;
    let flare=pin(p.x+0.29+0.37*light-0.27*y,0.21);
    let side=pin(x-0.89,0.21);
    let muscle=1.13-0.271*pin(y-0.093,0.37);
    let edge=x-muscle-0.051*pin(y-0.481,0.037)-0.091*pin(y+0.41,0.053);
    let inlay=pin(edge+0.073,0.007)+0.47*pin(edge+0.091,0.003);
    let hole=cadenzaHole(v);
    let hue=mix(cedar,amber,0.21*light+0.39*side+0.29*flare);
    let sound=hue*sq(grain)*(0.57+0.29*light+0.43*bend)+brass*inlay*grain;
    var c=ink+plum*sq(stretch)+blue*side*knots;
    c=mix(sound,c,smoothstep(-aa,aa,edge))+amber*pin(edge,0.013)*(0.31+tap);
    c=mix(ink,c,smoothstep(-aa,aa,hole))+brass*pin(hole-0.009,0.005)*grain*(0.47+tap);
    let board=max(x-0.331+0.071*y,0.53-y-0.47*x*x);
    let ebony=ink+blue*sq(grain)*pin(x-0.23,0.11);
    c=mix(ebony,c,smoothstep(-aa,aa,board));
    let tail=max(x-0.271-0.17*(y+0.61),y+0.67+0.39*x*x);
    c=mix(ebony,c,smoothstep(-aa,aa,tail))+brass*pin(tail,0.009)*grain;
    // A pierced maple bridge, with splayed feet and a heart cutout.
    let rise=y+0.217+0.371*x*x;
    let feet=max(abs(x-0.341)-0.103,abs(y+0.469)-0.013);
    let shin=abs(x-0.319+0.43*(y+0.41))-0.037;
    let leg=max(shin,abs(y+0.389)-0.073);
    let arch=max(x-0.433-0.57*rise,abs(rise+0.061)-0.073);
    let heart=length(vec2f(x-0.026-0.41*(rise+0.071),0.87*(rise+0.071)))-0.033;
    let bore=length(vec2f(x-0.229,rise+0.081))-0.043;
    let wing=abs(rise+0.081+0.17*(x-0.23))-0.013;
    let notch=min(bore,max(wing,0.239-x));
    let fret=max(arch,-min(heart,notch));
    let support=min(feet,roundJoin(fret,leg,0.031));
    let flame=weaveCloud(vec2f(13.71*p.x,97.31*rise));
    let maple=mix(cedar,brass,0.23+0.73*flame)*sq(0.57+0.67*grain);
    c*=1.-0.79*pin(support-0.037,0.053);
    c=mix(maple,c,smoothstep(-aa,aa,support))+brass*pin(support,0.004)*grain;
    let bow=y-cadenzaBow()-p.x*cadenzaSlope();
    let run=0.79*sin(TAU*s.wheel.x/4.+0.39*sin(TAU*s.wheel.z/4.));
    let drag=p.x-run;
    let hair=abs(bow)-0.029;
    var voice=0.;
    for(var i=0;i<4;i++) {
        let n=f32(i);
        let band=13.97+8.17*n;
        let energy=height(band,0)+0.41*height(band+14.03,0);
        let selectString=pin((s.gesture.w*127.-band),4.91)*s.lead.z;
        let contact=pin(bow,0.17)*selectString;
        let spread=0.151-0.043*max(y+0.23,0.);
        let bridgeX=(n-1.5)*spread;
        let position=bridgeX*(1.-0.19*satur((-y-0.23)*2.31));
        let mode=sin(13.31*y-4.71*t+2.17*n)*sin(PI*satur(y+0.23));
        let string=p.x-position-0.021*mode*energy;
        let radius=0.009-0.0017*n;
        let core=pin(string,radius+0.39*aa);
        let wound=0.71+0.21*cos(231.*y);
        let note=energy+0.53*contact+0.31*scratch;
        c*=1.-0.61*pin(string-0.021,0.011);
        c+=mix(brass,silver,n/3.)*core*wound*(0.79+note);
        c+=ice*pin(string,0.031)*note*0.43;
        voice+=pin(string,0.079)*note;
    }
    let lengthwise=abs(drag)-1.431;
    let shaft=max(abs(bow-0.101-0.013*sq(drag))-0.023,lengthwise);
    let frog=max(abs(drag+1.29)-0.139,abs(bow-0.049)-0.083);
    let tip=max(abs(drag-1.397)-0.033,abs(bow-0.061)-0.091);
    let stick=min(shaft,min(frog,tip));
    let band=pin(fract(bow*119.)-0.5,0.17+21.*aa);
    let silk=silver*(0.47+0.37*band+0.47*voice+0.43*scratch);
    let bowhair=max(hair,lengthwise);
    c*=1.-0.63*pin(bow+0.103,0.051);
    c=mix(silk,c,smoothstep(-aa,aa,bowhair));
    c=mix(ink+cedar*grain,c,smoothstep(-aa,aa,stick))+amber*pin(stick,0.006)*(0.19+tap);
    let pearl=length(vec2f(drag+1.29,bow-0.049));
    c+=ice*pin(pearl,0.023)*(0.79+scratch);
    c+=ice*dust(p*21.-vec2f(run,t*0.37),t)*voice*pin(bow,0.43)*(1.+scratch);
    c+=brass*pin(bow,0.057)*voice;
    return expose(q,c);
}
