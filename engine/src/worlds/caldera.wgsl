// A fountain of basalt. Time since the attack is the position of the
// incandescent rock on its ballistic arc. Nothing runs ahead of the sound.
fn calderaLip()->vec2f{
    let w=0.243*s.orbit.x+0.71*edition(99.);
    return vec2f(0.179*sin(w)+0.057*s.poise.x,-0.079+0.043*cos(1.71*w));
}
fn calderaTrace(u:f32,track:u32)->Stroke{
    let index=f32(track);
    let t=s.orbit.x;
    let spray=fract(0.618034*index+0.311*edition(99.));
    let arc=fract(0.42313*index+0.735);
    let direction=select(-1.,1.,(track%2u)==0u);
    let band=0.047+0.909*fract(index*0.147+0.173);
    let strength=sampleHistory(band,73.*u+6.1*arc*u);
    let peak=max(0.,strength-sampleHistory(band,73.*u+6.1*arc*u+3.73));
    let speed=0.307+0.707*arc;
    let reach=0.271+0.971*spray+0.073*cos(0.371*t+index);
    let drift=0.137*sin(0.271*t+0.53*index)*speed;
    let source=direction*(0.013+0.081*spray);
    let v=vec2f(direction*reach+drift,3.771*speed);
    let g=vec2f(0.037*s.poise.x,4.*speed+0.41);
    let p=calderaLip()+vec2f(source,0.)+u*v-u*u*g;
    let tangent=v-2.*u*g;
    let grains=sq(sin(61.*u-6.21*t+17.3*spray));
    let tail=pin(1.-u,0.067);
    let pulse=front(0u,vec4f(u*2.91),0.191,0.397,direction);
    let dusting=grains*(0.051+0.347*strength)+0.071*tail;
    let heating=1.79*peak+0.791*pulse;
    let ember=vec3f(1.171,0.047,0.006);
    let flare=vec3f(1.89,1.091,0.191);
    let color=mix(ember,flare,satur(2.19*heating+0.391*strength+0.271*(1.-u)));
    let heat=dusting+heating+0.069*(1.-u);
    return Stroke(p,tangent,color*heat,0.931+1.031*strength+0.931*grains+1.53*heating);
}

fn calderaLine(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let vent=calderaLip();
    let r=abs(x);
    let knoll=sin(11.3*x+0.39*t+3.171*z);
    let sag=0.41*r+0.071*r*knoll;
    let flow=0.097*sin(5.7*x-0.531*t+1.191*z);
    let width=(1.411+0.391*z)*x+flow*z;
    let y=0.013-sag+0.71*note-0.077*z;
    return vent+vec2f(width,y);
}
fn calderaFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(calderaLine(x,z,note),0.931-0.21*z+0.039*x,1.51*x+0.71*z);
}
fn calderaOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return calderaLine(2.*u-1.,k*0.47,0.31*note+scatter);
}

fn calderaFlow(p:vec2f,smoke:f32,crust:f32)->vec3f{
    let t=s.orbit.x;
    let y=max(0.,-p.y);
    let rock=vec3f(0.023,0.013,0.059);
    let red=vec3f(1.141,0.043,0.009);
    let sulfur=vec3f(2.39,0.81,0.069);
    let gold=vec3f(2.417,1.51,0.213);
    let relief=noise2(vec2f(p.x*31.,y*9.71));
    let bend=sin(9.173*y+3.17*smoke);
    let path=p.x/(0.19+1.711*y)+0.069*bend+0.117*crust+0.031*relief;
    // The broadest channels stay in place as the much finer crust slides
    // down them. A low note feeds fresh light into the central fork.
    let stream=0.079*t;
    let x=path+0.047*cos(11.*path+5.7*y);
    let flow=vec2f(6.31*x,2.11*y-stream);
    let ribs=weaveCloud(flow*vec2f(3.81,1.113));
    let split=sin(1.371*flow.x+0.731*crust+0.49*ribs+0.213*relief);
    let channel=pin(split,0.31);
    let veins=pin(sin(21.*flow.x+3.1*ribs+4.71*crust)*sq(0.39+crust),0.11);
    let shade=pin(x,0.451);
    let foam=weaveCloud(vec2f(21.*path+1.47*crust,17.*(y-stream*2.1)));
    let impact=front(0u,vec4f(y),0.231,0.519,p.x);
    let bubble=pin(foam+0.187*ribs-0.57,0.097);
    let iron=rock*(0.39+1.131*crust+0.81*relief);
    let heat=0.271+0.621*abs(sin(17.*ribs+0.391*t))+0.41*impact;
    let ash=red*(veins*0.17+channel*0.139+0.31*bubble*smoke);
    let molten=mix(red,sulfur,foam)*heat*(0.317+0.91*bubble);
    let burn=gold*pin(split,0.079+impact*0.071)*sq(bubble);
    return iron+ash*shade+(0.091+shade)*(1.57*molten*channel+1.391*burn);
}

@fragment fn caldera(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,94u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p-calderaLip();
    let t=s.orbit.x;
    let r=length(p);
    let swirl=weaveCloud(2.41*p-vec2f(0.017,0.193)*t);
    let haze=weaveCloud(3.11*p+2.31*swirl-vec2f(0.187,0.49)*t);
    let ground=weaveCloud(9.33*p);
    let grain=weaveCloud(3.131*p+7.);
    let storm=0.069+0.931*sq(haze+0.031);
    let wind=0.23*p.y+0.391*p.y*sin(0.291*t+edition(99.));
    let ash=pin(p.x-wind+(haze-0.5)*0.237,0.157+0.591*abs(p.y));
    let spark=vec3f(1.731,0.417,0.031);
    let red=vec3f(1.219,0.039,0.021);
    let ink=vec3f(0.091,0.049,0.231);
    let flash=front(0u,vec4f(0.917*r),0.29,0.417,p.x);
    let field=pin(r,0.713);
    let halo=field*(0.731+0.317*s.rhythm.x+0.513*flash+0.417*s.poise.z);
    var c=ink*(0.117+0.879*storm)+red*halo*storm;
    c+=mix(red,ink,0.29+0.237*swirl)*ash*storm*halo*2.41;
    c+=spark*ash*halo*pin(haze-0.531,0.081)*(0.217+0.347*s.kit.x);
    let backdrop=0.087*weaveCloud(11.*p+7.11)+0.029*noise2(41.*p);
    let far=-0.31+backdrop+0.177*grain+0.093*ground;
    c+=ink*pin(p.y-far,0.117)*0.729;
    let glow=pin(p.y-far,0.019)*0.34;
    c+=vec3f(0.239,0.041,0.43)*glow;
    c*=0.11+0.89*smoothstep(far-0.013,far+0.013,p.y);
    let slope=-0.047-0.231*abs(p.x)-0.419*min(0.41,abs(p.x));
    let ridge=slope+0.147*(grain-0.5)+0.091*(ground-0.31);
    let cone=1.-smoothstep(ridge-0.007,ridge+0.007,p.y);
    c=mix(c,calderaFlow(p,haze,ground),cone);
    c+=red*pin(p.y-ridge,0.043)*field*0.51;
    let rise=pin(r,0.253);
    let sparks=dust(15.3*p-vec2f(0.31,0.631)*t,t)+dust(8.1*p-vec2f(-0.39,0.917)*t,t*1.73);
    c+=spark*(rise+s.kit.z)*sparks*2.41;
    c+=recordedLight(q.p,94u);
    c+=spark*rise*rise*(0.613+1.337*flash+0.371*haze);
    return expose(q,c/(1.+0.271*c));
}
