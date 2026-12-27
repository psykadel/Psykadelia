// On the branch of a rain tree. The chameleon changes colour in bands
// as the lead rises. The toes clasp opposite sides, the eye scans the
// canopy, and the tip of the tail winds tighter than its root.
fn chameleonPortrait()->f32 {
    return 1.-smoothstep(0.63,1.49,s.view.x/s.view.y);
}
fn chameleonLean()->f32 {
    return 0.71*chameleonPortrait()+0.071*sin(0.391*s.orbit.x+2.37*edition(191.))-0.053*s.pose.x;
}
fn chameleonBranch(x:f32)->f32 {
    return -0.347+0.079*x+0.031*cos(4.31*x);
}
fn chameleonFold(x:f32,z:f32,note:f32)->Fold {
    let u=x*1.63;
    let y=chameleonBranch(u)-0.21-0.71*z+0.33*note-0.17*cos(5.3*u+1.37*z)-0.19*chameleonPortrait();
    let p=turn(vec2f(u,y),chameleonLean());
    return Fold(p,0.51-0.29*z,4.31*x+1.87*z);
}
fn chameleonOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let x=u*2.91-1.39;
    let y=0.73+0.13*x-0.31*x*x+0.21*k+0.13*note+scatter;
    return turn(vec2f(x,y),chameleonLean());
}

fn chameleonTail(p:vec2f,t:f32)->f32 {
    let wind=0.49+0.47*cos(0.71*t);
    let hub=vec2f(-0.893,-0.191+0.057*wind);
    let v=p-hub;
    let r=length(v);
    let a=atan2(v.y,v.x);
    let phase=fract((a-1.21)/TAU);
    var d=taperedStroke(p,hub+vec2f(0.153,0.403),vec2f(-0.437,0.239),0.079,0.093);
    // Restrict the response to the turns under the belly. Keep the
    // connection to the spine fixed when the tail curls.
    for(var i=0;i<3;i++) {
        let turnIndex=f32(i)+phase;
        let arc=0.431-(0.151+0.021*wind)*turnIndex;
        let width=0.017+0.147*max(0.,arc);
        let spiral=max(abs(r-arc)-width,0.021-arc);
        d=min(d,spiral);
    }
    return d;
}
fn chameleonFoot(p:vec2f,hip:vec2f,knee:vec2f,x:f32)->f32 {
    let hold=vec2f(x,chameleonBranch(x)+0.081);
    let upper=taperedStroke(p,hip,knee,0.083,0.041);
    let lower=taperedStroke(p,knee,hold,0.051,0.023);
    let v=p-hold;
    let hand=vec2f(abs(v.x),v.y);
    let heel=taperedStroke(hand,vec2f(0.),vec2f(0.071,-0.039),0.039,0.027);
    let toe=taperedStroke(hand,vec2f(0.071,-0.039),vec2f(0.057,-0.131),0.027,0.009);
    let claw=taperedStroke(hand,vec2f(0.057,-0.131),vec2f(0.031,-0.14),0.009,0.003);
    return min(min(heel,min(toe,claw)),roundJoin(upper,lower,0.037));
}
fn chameleonSkin(p:vec2f,pitch:f32,aa:f32)->vec2f {
    let uv=vec2f(p.x,p.y*1.13)*pitch;
    let lattice=vec2f(uv.x+0.5*floor(uv.y),uv.y);
    let id=seedAt(floor(lattice));
    let v=fract(lattice)-0.5+0.13*(fract(vec2f(21.,43.)*id)-0.5);
    let r=length(v);
    let soften=aa*pitch;
    let shine=pin(length(v-vec2f(-0.13,0.19)),0.13+0.31*soften);
    let light=1.-smoothstep(0.29-soften,0.47+soften,r);
    let scale=0.31+0.63*light*id+0.19*shine;
    return vec2f(mix(scale,0.53,smoothstep(0.23,0.71,soften)),shine);
}
fn chameleonEye(p:vec2f,c:vec3f,t:f32,spark:f32,aa:f32)->vec3f {
    let black=vec3f(0.003,0.007,0.011);
    let yellow=vec3f(1.61,0.93,0.091);
    let red=vec3f(0.93,0.11,0.017);
    let aqua=vec3f(0.039,0.83,0.71);
    let white=vec3f(1.73,1.71,1.37);
    let look=1.73*sin(0.67*t+0.39*sin(1.31*t))+0.43*s.poise.y;
    let offset=vec2f(0.043*cos(look),0.053*sin(look));
    let v=p-offset;
    let r=length(p);
    let l=length(v);
    let a=atan2(v.y,v.x);
    let pattern=sin(23.*a+2.37*cos(11.*a)+11.73*l);
    let crease=pin(sin(83.*l+0.31*pattern),0.29);
    let shade=satur(0.47+3.37*p.y-2.91*p.x);
    let eyelid=chameleonSkin(v,51.,aa).x;
    let skin=mix(aqua,red,0.5+0.49*pattern);
    let iris=mix(skin,yellow,pin(l-0.047,0.021));
    var col=mix(c,black,0.91*pin(r-0.149,0.023));
    let ridge=0.47*pin(r-0.139,0.007);
    let turret=iris*eyelid*(shade+0.21*crease)+yellow*ridge*(shade+spark);
    col=mix(turret,col,smoothstep(0.141-aa,0.141+aa,r));
    let pupil=0.037+0.009*s.lead.z;
    col=mix(black,col,smoothstep(pupil-aa,pupil+aa,l));
    return col+white*pin(length(v-vec2f(-0.011,0.013)),0.006)*(0.97+spark);
}

@fragment fn chameleon(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,186u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let aa=fieldPixel();
    let p=turn(q.p,-chameleonLean())*(1.097+0.13*chameleonPortrait())-vec2f(0.11,0.);
    let x=p.x;
    let y=p.y;
    let pan=tanh(x);
    let night=vec3f(0.003,0.023,0.031);
    let indigo=vec3f(0.043,0.039,0.39);
    let teal=vec3f(0.019,0.53,0.47);
    let leaf=vec3f(0.071,0.71,0.13);
    let lime=vec3f(0.63,1.39,0.13);
    let amber=vec3f(1.53,0.61,0.019);
    let rust=vec3f(0.47,0.093,0.023);
    let sky=vec3f(0.031,0.83,1.19);
    let white=vec3f(1.61,1.43,0.73);
    let branch=y-chameleonBranch(x);
    let pulse=front(0u,vec4f(0.61*abs(branch)),0.27,0.43,pan);
    let light=front(4u,vec4f(0.49*abs(x-0.71)),0.29,0.23,pan);
    let hit=front(2u,vec4f(0.51*abs(x)),0.31,0.33,pan);
    let note=height(127.*satur(0.53+0.41*x),0);
    let phase=0.39*t+edition(191.)*2.71;
    let wind=0.73*sin(phase);
    let air=q.p+vec2f(0.19*wind,0.);
    let grove=weaveCloud(air*vec2f(4.71,2.13));
    let frond=weaveCloud(air*vec2f(9.31,3.17)+grove);
    let sun=pin(x-0.39*y+0.71*wind,0.71);
    var c=night+teal*sq(grove)*frond+leaf*sq(frond)*sq(sun)*0.43;
    let slit=pin(sin(13.*x+3.91*y+1.37*wind+4.31*grove),0.37);
    c+=sky*sq(grove)*sq(frond)*slit*0.49+lime*dust(air*5.17,t)*grove;
    let bark=weaveCloud(vec2f(7.31*x,71.31*branch));
    let grain=weaveCloud(p*43.71);
    let wood=abs(branch)-0.081+0.039*(0.5-bark);
    let tree=rust*sq(bark)+teal*sq(grain)*pin(branch-0.057,0.039);
    c=mix(tree,c,smoothstep(-aa,aa,wood))+amber*pin(wood,0.007)*sq(bark)*(0.53+pulse);
    let breath=0.013*sin(1.31*t)+0.017*s.lead.z;
    let v=p-vec2f(0.,breath);
    let tail=chameleonTail(p,t);
    let thigh=chameleonFoot(p,vec2f(-0.39,0.13+breath),vec2f(-0.19,0.019),-0.41);
    let arm=chameleonFoot(p,vec2f(0.41,0.091+breath),vec2f(0.317,-0.093),0.61);
    let feet=min(thigh,arm);
    let dorsal=turn(v-vec2f(-0.029,0.193),-0.11);
    let spine=oval(dorsal,vec2f(0.691,0.373+breath));
    let points=(0.021+0.013*grain)*abs(fract(27.13*x)-0.5)*2.;
    let crest=spine-points*smoothstep(0.21,0.43,y);
    let tailBase=roundJoin(tail,crest,0.131);
    let nod=0.13*sin(0.71*t)+0.039*s.pose.y;
    let h=turn(v-vec2f(0.43,0.19),nod);
    let jaw=oval(turn(h-vec2f(0.311,0.019),0.31),vec2f(0.37,0.131));
    let throat=oval(h-vec2f(0.151,-0.019),vec2f(0.219,0.243+breath))-0.63*points;
    let top=h.y-0.679+1.21*h.x-0.41*h.x*h.x;
    let left=0.413*h.y-h.x-0.21+0.043*sin(9.31*h.y);
    let casque=max(-roundJoin(-top,-left,0.167),-h.y+0.041);
    let head=roundJoin(roundJoin(jaw,throat,0.089),casque,0.047);
    let outline=roundJoin(tailBase,head,0.057);
    let eye=h-vec2f(0.303,0.179);
    let dark=pin(outline,0.043);
    let marking=weaveCloud(vec2f(6.31*x,5.37*y)+13.71*edition(191.));
    let skin=chameleonSkin(p+0.027*marking+0.013*grain,43.,aa);
    let bend=21.37*x-4.71*y+3.91*marking+0.47*sin(7.31*y);
    let stripes=smoothstep(-0.33,0.29,sin(bend));
    let heat=0.47+0.41*sin(3.71*x+phase+0.71*s.poise.y)+0.17*s.lead.z;
    let hue=mix(teal,amber,satur(heat));
    let shift=mix(indigo,leaf,0.53+0.43*sin(phase+3.71*y+1.31*s.lead.z));
    let face=1.-smoothstep(-0.051,0.091,head);
    let colour=mix(shift,hue,stripes);
    let backLight=0.37+0.31*marking+0.31*grain+0.23*note+0.19*hit;
    let roundness=0.37+0.53*pin(y-0.371,0.23)+0.17*skin.y+0.19*dark;
    let scale=0.033+skin.x*backLight*roundness;
    let pattern=pin(sin(3.71*y-1.31*x+0.39*marking),0.27);
    let slash=pin(h.x-0.191-0.47*h.y,0.037);
    var coat=mix(colour,mix(hue,indigo,0.83*slash),face)*scale;
    coat+=sky*pattern*sq(skin.x)*(0.41+0.41*note+0.53*light);
    coat+=lime*pin(spine+0.043,0.051)*sq(skin.x)*(0.53+light);
    coat+=amber*pin(top+0.071,0.037)*face*sq(skin.x);
    coat+=white*skin.y*dark*(0.11+0.37*light);
    let gullet=pin(h.y+0.151-0.29*h.x,0.047);
    coat*=1.-0.79*gullet*face;
    let lip=pin(h.y+0.119-0.27*h.x-0.071*sq(h.x),0.009)*smoothstep(0.151,0.331,h.x);
    let nostril=pin(length(h-vec2f(0.547,0.113)),0.017);
    coat=mix(coat,night,satur(lip+nostril));
    if length(eye)<0.29 {coat=chameleonEye(eye,coat,t,light,aa);}
    coat*=1.-0.81*pin(feet,0.029);
    c=mix(coat,c,smoothstep(-aa,aa,outline));
    c+=lime*pin(outline,0.005)*sq(grain)*(0.53+hit+0.47*chameleonPortrait());
    let joint=0.71+0.23*pin(feet+0.031,0.017)+0.21*sin(93.*y+marking);
    let knuckle=mix(hue,lime,0.37)*scale*joint+teal*stripes*skin.x*0.29;
    c=mix(knuckle,c,smoothstep(-aa,aa,feet));
    c+=sky*pin(feet,0.007)*sq(skin.x)*(0.53+light+pulse);
    c+=white*dust(q.p*11.93-vec2f(0.39*t,0.19*t),t)*sq(grove)*0.71;
    return expose(q,c);
}
