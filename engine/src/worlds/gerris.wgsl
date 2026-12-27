// Gerridae. The midlegs row together. On their return, lift the
// tarsi off the surface and let the two rear legs steer the glide.
fn gerrisPose()->vec3f {
    let t=s.orbit.x;
    let phase=TAU*s.wheel.y/4.;
    let yaw=0.61*cos(0.31*t+0.91*edition(225.))+0.13*s.pose.x;
    let reach=-0.077*sin(phase)+0.093*cos(0.73*t);
    return vec3f(0.19*sin(0.431*t)-reach*sin(yaw),reach*cos(yaw),yaw);
}
fn gerrisFold(x:f32,z:f32,note:f32)->Fold {
    let a=PI*(x-0.5);
    let pose=gerrisPose();
    let r=0.91+0.71*z+0.27*note;
    return Fold(pose.xy+vec2f(cos(a)*1.391,sin(a))*r,0.51-0.231*z,3.73*x+2.71*z);
}
fn gerrisOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let phase=TAU*u;
    let span=0.91+0.19*k+0.27*note+scatter;
    return gerrisPose().xy+vec2f(1.29*cos(phase),sin(phase))*span;
}

// A tarsus rests along the water, leaving a long depression and a
// displaced shadow on the bottom. The bright caustic is on the edge
// of the shadow rather than on the body of the insect.
struct GerrisWake {leg:f32, well:f32, shadow:f32, crest:f32, ripples:f32}
fn gerrisLeg(base:GerrisWake,p:vec2f,sun:vec2f,hip:vec2f,knee:vec2f,
             foot:vec2f,tip:vec2f,w:f32,weight:f32,age:f32)->GerrisWake {
    let bar=taperedStroke(p,hip,knee,w,0.71*w);
    let ankle=taperedStroke(p,knee,foot,0.73*w,0.49*w);
    let contact=taperedStroke(p,foot,tip,0.,0.);
    let tipDist=contact-0.43*w;
    let leg=min(base.leg,min(bar,min(ankle,tipDist)));
    let r=0.061+0.027*weight;
    let shadow=taperedStroke(p-sun,foot,tip,1.29*r,0.97*r);
    let shade=weight*(1.-smoothstep(-0.029,0.029,shadow));
    let halo=weight*pin(shadow-0.017,0.027);
    let curve=pin(contact-0.057,0.011)*weight;
    let d=length(p-0.5*(foot+tip));
    let ring=pin(d-0.093-0.311*age,0.009)*(1.-age);
    let well=pin(contact,0.047)*weight;
    return GerrisWake(leg,max(well,base.well),max(shade,base.shadow),
                      max(base.crest,halo+curve),base.ripples+ring);
}
fn gerrisRow(p:vec2f,sun:vec2f,a:f32,hit:f32)->GerrisWake {
    let oar=turn(vec2f(1.,0.),0.57*cos(a)-0.093);
    let grip=smoothstep(-0.67,0.071,sin(a));
    let hip=vec2f(0.051,0.037);
    let knee=hip+turn(oar,0.13+0.23*sin(a))*0.391;
    let foot=knee+turn(oar,-0.21)*0.449;
    let tip=foot+turn(oar,-0.37)*0.233;
    let pressure=0.073+0.81*grip+0.113*hit;
    let ripple=0.5+0.5*cos(a+0.53);
    var m=GerrisWake(3.,0.,0.,0.,0.);
    m=gerrisLeg(m,p,sun,hip,knee,foot,tip,0.017,pressure,ripple);
    let lead=vec2f(0.049,0.179);
    let wrist=vec2f(0.247+0.041*sin(a),0.391);
    let pad=vec2f(0.291+0.057*cos(a),0.53+0.031*sin(a));
    m=gerrisLeg(m,p,sun,lead,wrist,pad,pad+vec2f(-0.041,0.11),0.017,0.57,0.83);
    let tail=vec2f(0.051,-0.037);
    let elbow=vec2f(0.241,-0.421);
    let hind=elbow+turn(vec2f(0.171,-0.309),0.17*sin(a-1.37));
    m=gerrisLeg(m,p,sun,tail,elbow,hind,hind+vec2f(0.041,-0.13),0.013,0.83,1.-ripple);
    return m;
}

fn gerrisBack(p:vec2f,t:f32,b:vec3f,aa:f32,light:f32,hat:f32)->vec3f {
    let ink=vec3f(0.003,0.004,0.013);
    let petrol=vec3f(0.009,0.027,0.073);
    let violet=vec3f(0.37,0.049,0.73);
    let copper=vec3f(0.831,0.279,0.019);
    let aqua=vec3f(0.071,1.39,1.13);
    let gold=vec3f(1.51,0.871,0.231);
    let q=vec2f(abs(p.x),p.y);
    let proboscis=vec2f(0.071,0.337);
    let tip=vec2f(0.171,0.491+0.043*sin(3.73*t+p.x*3.17));
    let whisker=min(taperedStroke(q,vec2f(0.023,0.291),proboscis,0.009,0.007),
                    taperedStroke(q,proboscis,tip,0.007,0.003));
    var c=mix(ink,b,smoothstep(-aa,aa,whisker));
    if q.x>0.181 || q.y>0.33 || q.y< -0.491 {return c;}
    let head=oval(q-vec2f(0.,0.239),vec2f(0.071,0.073));
    let body=oval(q-vec2f(0.,0.111),vec2f(0.089,0.137));
    let abdomen=oval(q+vec2f(0.,0.197),vec2f(0.079+0.043*q.y,0.271));
    let pupil=q-vec2f(0.061,0.251);
    let eye=oval(pupil,vec2f(0.031,0.051));
    let shell=min(head,min(body,abdomen));
    let segment=pin(sin(q.y*61.7+0.39*cos(q.x*43.7)),0.319);
    let silk=0.51+0.49*cos(19.71*q.y+33.91*q.x+0.73*t);
    let chitin=mix(violet,aqua,silk);
    let coat=petrol+chitin*(0.071+0.21*segment)*smoothstep(-0.091,-0.011,shell);
    let strip=pin(q.x+0.031*sq(q.y)-0.049,0.011);
    let goldLine=0.21*segment+strip*(0.57+0.37*silk);
    let glint=pin(p.x+0.021+0.009*sin(q.y*13.7),0.011);
    let shine=gold*goldLine+chitin*glint*0.29;
    let shadow=pin(shell,0.013);
    let joint=pin(q.y-0.179,0.013)+pin(q.y-0.061,0.019);
    let sheen=(coat+shine*(0.39+0.31*light)*(1.-shadow))*(1.-0.71*joint);
    c=mix(sheen,c,smoothstep(-aa,aa,shell));
    let back=turn(q-vec2f(0.029,-0.14),-0.057);
    let plate=oval(back,vec2f(0.033,0.197));
    let vein=pin(sin(back.y*57.+back.x*71.),0.291);
    let chrome=0.41*glint+0.27*vein+0.23*strip;
    let enamel=petrol+chitin*chrome*(0.41+0.39*light);
    c=mix(enamel,c,smoothstep(-aa,aa,plate));
    c+=gold*pin(plate,0.0037)*(0.11+0.23*light);
    c+=aqua*pin(q.x,0.005)*pin(q.y-0.13,0.097)*(0.11+0.29*hat);
    let facets=0.5+0.5*cos(171.*pupil.x)*cos(191.*pupil.y);
    let lens=ink+violet*0.217*facets+copper*pin(eye,0.006)*0.37;
    let sun=pin(length(pupil+vec2f(0.011,-0.019)),0.007);
    c=mix(lens+sun*aqua*(0.57+hat),c,smoothstep(-aa,aa,eye));
    return c+gold*pin(shell,0.004)*0.11*light;
}

@fragment fn gerris(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,220u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let aa=fieldPixel();
    let t=s.orbit.x;
    let heading=gerrisPose();
    let delta=p-heading.xy;
    let v=turn(delta,-heading.z)*1.09;
    let pan=tanh(p.x);
    let kick=front(0u,vec4f(0.49*length(v)),0.29,0.39,pan);
    let clap=front(2u,vec4f(0.37*abs(v.x)),0.31,0.41,pan);
    let hat=front(4u,vec4f(0.31*abs(v.y)),0.27,0.313,pan);
    let key=height(127.*(0.51+0.39*pan),0);
    let light=0.29+0.37*kick+0.49*clap+0.53*key;
    let phase=TAU*s.wheel.y/4.;
    let row=phase+0.29*sin(phase);
    let sun=turn(vec2f(0.117,-0.141),-heading.z);
    let legs=gerrisRow(vec2f(abs(v.x),v.y),vec2f(sign(v.x)*sun.x,sun.y),row,kick);
    let black=vec3f(0.001,0.003,0.011);
    let night=vec3f(0.003,0.039,0.079);
    let jade=vec3f(0.019,0.37,0.231);
    let blue=vec3f(0.019,0.119,0.471);
    let gold=vec3f(1.57,0.871,0.217);
    let mint=vec3f(0.27,1.21,0.73);
    let white=vec3f(1.39,1.571,1.73);

    let drift=vec2f(0.091*cos(0.17*t),0.131*t);
    let pond=p+drift;
    let depth=weaveCloud(1.71*pond);
    let stone=weaveCloud(7.13*pond+1.11*depth);
    let root=pin(stone-0.39,0.071)*sq(depth);
    let bed=mix(blue,jade,depth)*(0.13+sq(stone))+gold*root*0.13;
    let wave=weaveCloud(vec2f(3.17,2.371)*pond-0.131*t);
    let lens=weaveCloud(2.73*pond+wave+vec2f(0.231,-0.117)*t);
    let caustic=pin(lens-0.49,0.031)*pin(wave-0.57,0.13);
    let beam=pin(wave-0.391,0.039)*pin(lens-0.53,0.131);
    let bubble=caustic+0.71*beam;
    let silhouette=oval(v-1.11*sun+vec2f(0.,0.061),vec2f(0.113,0.41));
    let occlusion=max(legs.shadow,1.-smoothstep(-0.07,0.07,silhouette));
    var c=night+bed*(0.57+0.51*light)+mint*bubble*sq(depth)*(0.57+light);
    c*=1.-0.91*occlusion;
    c+=mint*legs.crest*(0.19+0.39*light);
    c+=white*legs.ripples*(0.17+0.39*hat);
    // Set the light on the near edge of a foot and draw tight threads
    // of reflected sky in the surface between strokes.
    let film=weaveCloud(vec2f(6.17,11.19)*p-0.39*t+1.31*lens);
    let shine=pin(film-0.69,0.051);
    c+=mix(mint,gold,depth)*shine*sq(wave)*(0.21+0.47*hat);
    c=mix(c,night+mint*0.11*shine,0.71*legs.well);
    c+=gold*dust(13.71*pond+0.37*film,t)*(0.57+0.49*hat);
    let rim=pin(legs.leg,0.004);
    let cobalt=black+blue*0.091;
    c=mix(cobalt,c,smoothstep(-aa,aa,legs.leg));
    c+=gold*rim*(0.117+0.17*light)+mint*legs.well*rim*0.31;
    return expose(q,gerrisBack(v,t,c,aa,light,hat));
}
