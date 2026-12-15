// Skyward • a suspended sanctuary under the moving sheet of music.
// Five storeys light in sequence across the low-to-high pitch profile.
fn sanctuaryLight(p:vec2f,scale:f32,index:f32,base:vec3f)->vec3f{
    let q=vec2f(abs(p.x),p.y);
    let px=fieldPixel()/scale;
    let gold=vec3f(1.96,0.61,0.087);
    let copper=vec3f(1.29,0.184,0.024);
    let violet=vec3f(0.081,0.017,0.154);
    let dark=vec3f(0.004,0.001,0.027);
    let story=select(5.,select(3.,1.,index==2.),index>0.);
    let d=0.144;
    let roofline=0.047+d*(story-1.);
    let apex=roofline+0.229;
    let crest=apex+0.116;
    if q.x>0.53 || q.y< -0.028 || q.y>crest+0.24 {return base;}
    let fade=(1.-smoothstep(0.42,0.52,q.x))*(1.-smoothstep(crest+0.063,crest+0.19,q.y));
    var light=base;
    let glow=0.58+0.831*s.melody.z+0.27*s.kit.y;
    let width=0.006+0.017*pin(q.y-apex,0.033);
    let spire=max(q.x-width,max(roofline-q.y,q.y-crest-0.055));
    let path=max(q.x-0.307,abs(q.y-0.021)-0.031);
    let foot=1.-smoothstep(-px,px,min(spire,path));
    let pediment=0.41*pin(q.y-0.043,0.005)+0.17*pin(q.y-0.013,0.006);
    light=mix(light,violet+gold*pediment,foot);
    let jewel=length(q-vec2f(0.,crest));
    let sun=1.24*sq(pin(jewel,0.018))+0.27*pin(jewel,0.051);
    let bead=sq(0.51+0.49*cos(195.*(q.y-apex)));
    let finial=0.44*pin(q.x,0.017)*bead*stroke(q.y-apex-0.049,0.061,px);
    light+=gold*(sun*2.18+finial)*glow;
    // Tier height is independent of the width. Upper roofs have steeper
    // ridges and the bell hanging on each corner twinkles on its own note.
    for(var i=0;i<5;i++){
        let n=f32(i);
        let h=q.y-(0.053+d*n);
        if n>=story || h< -0.043 || h>0.251 {continue;}
        let size=1.-0.133*n;
        let last=n==story-1.;
        let f=15.+n*19.+11.*index;
        let value=height(f,0);
        let line=s.melody.z*pin(s.gesture.w-f/127.,0.104);
        let spark=0.319+1.272*value+1.19*line;
        let column=q.x/size;
        let wall=max(q.x-0.171*size,abs(h-0.058)-0.081);
        let solid=1.-smoothstep(-px,px,wall);
        let y=h-0.032;
        let panel=column*18.;
        let n0=u32(clamp(3.+sign(p.x)*floor(panel+0.5)+2.*n,0.,14.))%12u;
        let key=s.notes[n0/4u][n0%4u];
        let space=abs(fract(panel+0.5)-0.5);
        let arch=2.24*sq(space);
        let pane=stroke(y+0.009*arch,0.023,px)*stroke(column,0.154,px);
        let torch=mix(copper,gold,satur(0.51+0.61*key+0.24*line));
        let bar=stroke(space,0.313,px*6.1)*(1.-0.71*stroke(y,0.001,px));
        let door=stroke(q.x,0.034,px)*stroke(h-0.021,0.037,px);
        let open=select(0.,door,n==0.);
        let window=torch*((0.53+1.46*key)*bar*pane+0.083*pin(y,0.049))*spark;
        let interior=mix(dark+window,gold*(0.571+0.39*glow),open);
        light=mix(light,interior,solid);
        let balcony=max(q.x-0.223*size,abs(h+0.003)-0.008);
        let pillars=stroke(column-0.176,0.008,px)*stroke(h-0.029,0.037,px);
        light=mix(light,dark+copper*0.29,pillars);
        light=mix(light,violet+0.17*gold*pin(h,0.006),1.-smoothstep(-px,px,balcony));
        let x=column/0.368;
        let curl=pow(min(1.081,x),4.19);
        let eave=0.067+0.013*(1.-x)+0.081*curl;
        let crown=select(0.111,0.161,last);
        let top=eave+0.019+crown*sq(max(0.,1.-x));
        let roof=max(max(eave-h,h-top),q.x-0.368*size);
        let tiles=0.5+0.5*cos(108.*x+17.*h);
        let cross=smoothstep(-px,px,sin(107.*x+17.*h));
        let color=dark+vec3f(0.046,0.061,0.137)*tiles*(0.34+0.66*cross);
        let rim=vec3f(0.21,0.481,0.641)*pin(h-top,0.0057);
        let roofLight=color+rim+violet*pin(h-eave-0.018,0.0071);
        light=mix(light,roofLight,1.-smoothstep(-px,px,roof));
        let soffit=stroke(h-eave,0.0033,px)*stroke(x,0.972,0.026);
        let band=stroke(h-eave-0.017,0.0013,px)*stroke(x,0.991,0.043);
        let tip=length(vec2f(q.x-0.357*size,h-0.146));
        let drop=length(vec2f(q.x-0.331*size,h-0.079));
        let cord=stroke(q.x-0.331*size,0.0017,px)*stroke(h-0.104,0.021,px);
        let lamp=pin(drop,0.008)+0.154*pin(drop,0.027);
        light+=gold*(soffit*0.14+0.076*band+0.94*pin(tip,0.006)+0.23*cord+1.14*lamp)*spark;
    }
    return mix(base,light,fade);
}

fn skyIsland(p:vec2f,t:f32,scale:f32,index:f32,base:vec3f)->vec3f{
    // Local coordinates measured in island half-widths.
    if abs(p.x)>1.61 || p.y>1.41 {return base;}
    let px=fieldPixel()/scale;
    let hero=select(0.,1.,index==0.);
    let x=p.x;
    let y=p.y;
    let u=abs(x);
    let drive=s.chapter.w;
    let a=vec3f(0.057,0.729,1.17);
    let b=vec3f(0.95,0.082,0.509);
    let gold=vec3f(1.71,0.44,0.089);
    let rim=1.-smoothstep(1.15,1.47,u);
    // Above the pine silhouettes only the architecture and its halo
    // can be visible. Skip the rock, waterfalls and ground textures.
    var light=base;
    let red=pin(length(vec2f(x,(y-0.314)*0.84)),0.403);
    light+=gold*red*rim*(0.113+0.133*s.melody.z)*(1.-smoothstep(0.81,1.33,y));
    if y> -0.013 {
        light=sanctuaryLight(p,scale,index,light);
    }
    if y>0.723+px {return light;}
    let quartz=weaveCloud(vec2f(7.8*x+index*83.,18.41*index));
    let grass=weaveCloud(vec2f(24.*x+index*63.,16.41*index));
    let lip=0.051*sq(u)+0.151*(quartz-0.54)+0.031*(grass-0.5);
    let shelf=lip*smoothstep(0.25,0.54,u);
    let point=sq(satur(1.-0.91*abs(x-0.046)));
    let baseRock=0.111+0.72*point+0.264*quartz+0.216*grass;
    let lo=-baseRock*(1.-smoothstep(0.58,0.982,u));
    let cut=max(max(y-shelf,lo-y+0.091*sq(u)),u-1.01+0.046*grass);
    if cut<px {
        let slant=x+0.079*y+0.112*(quartz-0.5);
        let rough=weaveCloud(vec2f(slant*8.11,1.47*y+index*17.));
        let face=smoothstep(0.411,0.79,rough);
        let dark=vec3f(0.007,0.003,0.041);
        let sky=mix(b,a,0.48+0.42*sin(2.*slant+0.481*t));
        let moss=pin(shelf-y,0.059)*sq(grass)*(1.72+0.83*drive);
        let ridge=pin(lo-y,0.0083)*0.23;
        let stripe=pin(sin(43.*slant+3.1*rough),0.083);
        let stone=sky*(0.039+0.354*stripe)*sq(face)*(0.37+0.53*u);
        light=mix(light,dark+stone+sky*(moss+ridge+0.033*hero),1.-smoothstep(-px,px,cut));
    }
    let down=max(0.,shelf-y);
    if y<shelf+0.031 && u<1.14 {
        let stream=x+0.017*down*sin(7.*y+t+index);
        let v=stream+0.031*(grass-0.51);
        let veil=pin(abs(v)-0.541,0.036)+0.53*pin(abs(v+0.151)-0.742,0.021);
        let curtain=veil*smoothstep(-0.031,0.019,shelf-y)*exp(-1.06*down);
        let gleam=noise2(vec2f(v*218.,y*4.37+t*1.42));
        let sparks=0.14+1.23*sq(gleam);
        let flume=mix(a,b,sq(satur(0.46+0.61*sin(4.3*v-0.376*t))));
        light+=flume*curtain*(sparks+0.36*drive+0.49*s.lead.z);
    }
    // Ragged pine canopy at each rim.
    let arm=pin(u-0.612,0.11)+0.81*pin(u-0.761,0.139);
    let woods=shelf+arm*(0.046+0.119*grass+0.104*noise2(vec2f(x*149.,31.)));
    let pine=max(max(y-woods,shelf-y-0.021),max(0.381-u,u-0.917));
    let canopy=vec3f(0.013,0.006,0.062)+a*pin(y-woods,0.011)*0.213;
    return mix(light,canopy,1.-smoothstep(-px,px,pine));
}

// Each stone in the winding approach is lit by one pitch class.
// The tiny delay in the gold along the edge comes from the spectrum ring.
fn suspendedStair(p:vec2f,t:f32,scale:f32,base:vec3f)->vec3f {
    if p.y>0.036 || p.y< -1.374 || abs(p.x)>0.861 {return base;}
    let px=fieldPixel()/scale;
    let depth=max(0.,0.033-p.y);
    let step=(sqrt(0.019*0.019+0.0172*depth)-0.019)/0.0086;
    let index=clamp(floor(step+0.5),0.,16.);
    let height=0.019+0.0086*index;
    let lag=1.89*index;
    let phase=0.89*sin(t*0.419)+0.39*s.melody.y;
    let path=(index*0.0043+0.019)*index;
    let z=(depth-path)/height;
    let d=path+height*clamp(z,-0.343,0.109)*0.49;
    let x=d*0.382*sin(5.41*d+phase);
    let width=0.066+0.266*d;
    let u=(p.x-x)/width;
    let side=abs(u);
    let k=u32(index)%12u;
    let note=s.notes[k/4u][k%4u];
    let strike=sampleHistory(0.091+0.051*index,lag);
    let warm=vec3f(1.891,0.421,0.064);
    let cold=vec3f(0.263,0.872,1.39);
    let hot=0.087+1.03*note+0.691*strike;
    let rim=1.-smoothstep(0.82,1.233,depth);
    let fade=rim*(1.-smoothstep(0.654,0.83,abs(p.x)))*smoothstep(0.,0.023,depth);
    let off=depth*0.382*sin(5.41*depth+phase);
    let fog=pin(p.x-off,1.08*(0.066+0.266*depth));
    let haze=warm*(0.054+0.119*s.melody.z)*fog;
    let edge=max((side-1.)*width,(abs(z)-0.321)*height);
    let grain=noise2(vec2f(13.7*u,7.*z+index));
    let rock=mix(vec3f(0.041,0.009,0.091),vec3f(0.009,0.004,0.037),satur(0.5+z));
    let top=stroke(z+0.114,0.148,px/height)*(0.23+0.77*hot);
    let drop=length(vec2f((side-0.94)*width,(z+0.094)*height));
    let glint=pin(drop,0.0051+0.002*hot+0.043*height);
    let tread=pin(z-0.071,0.035+0.41*px/height);
    let trim=mix(warm,cold,0.5+0.371*sin(0.731*index+0.17*t));
    let glass=rock+trim*(0.089*tread+0.081*hot*sq(side)+0.081*grain*top)+warm*top*0.168;
    let block=mix(base,glass,1.-smoothstep(-px,px,edge));
    let votive=vec3f(2.71,1.43,0.391)*glint*(0.23+0.96*hot)*stroke(z,0.18,0.243);
    return mix(base,block+haze+votive,fade);
}

// An unfurling canticle meets the floating cloth above the finial.
// The relative range of the melody guides it even across different keys.
fn shrineSong(p:vec2f,t:f32)->vec3f{
    let phrase=s.gesture.z;
    let y=p.y;
    if y<0. || y>0.89 || abs(p.x)>0.561 {return vec3f(0.);}
    let life=satur(s.lead.z+0.46*s.melody.w);
    let height=0.277+0.31*life+0.09*s.melody.x;
    if y>=height {return vec3f(0.);}
    let u=y/height;
    let fade=smoothstep(0.,0.1,u)*(1.-smoothstep(0.317,1.,u));
    let phase=0.73*t+9.*y+0.38*s.pose.z;
    let roll=0.041*s.pose.x+0.19*s.melody.y+0.027*s.gesture.x;
    let wind=y*(0.527*sin(phase*0.46)-0.11+roll);
    let angle=phase*1.47-3.57*t+0.34*sin(67.*y);
    let width=0.016+0.13*sq(u)+0.041*phrase;
    let axis=p.x-wind;
    let curl=axis-width*sin(angle);
    let other=axis+0.818*width*sin(angle+1.03);
    let halo=pin(curl,0.033)+pin(other,0.017);
    let silver=pin(curl,0.0031)+pin(other,0.0037);
    let hot=pin(sin(79.*y-8.13*t),0.236);
    let flame=vec3f(1.83,0.416,0.041);
    let ray=vec3f(0.157,0.891,1.47);
    let tint=mix(flame,ray,satur(1.31*u));
    let strength=0.037+0.573*life+0.271*s.diction.y;
    return tint*(0.171*halo+silver*(0.47+hot*1.14))*strength*fade;
}

// Lanterns occupy a distinct depth plane. The fixed cell IDs keep their
// silhouettes stable while the lift and warmth follow connected phrases.
fn skyLanterns(p:vec2f,t:f32,k:f32)->vec3f {
    let scale=1.08+1.36*k;
    let drift=vec2f(0.074*sin(t*0.519+p.y),-t*(0.063+0.031*k));
    let a=p*vec2f(1.36,1.)*scale+drift+vec2f(0.71,0.33)*k;
    let cell=floor(a);
    let id=seedAt(cell+vec2f(7.13,47.71)*k);
    let bias=fract(vec2f(391.8,519.4)*id);
    let c=fract(a)-0.5-(bias-0.5)*0.582;
    if id<=0.21 || dot(c,c)>=0.196*0.196 {return vec3f(0.);}
    let phase=187.*id+1.13*t;
    let q=turn(c,0.159*sin(phase));
    let r=length(c);
    let plump=(1.-0.27*k)*(0.61+0.56*bias.x);
    let shape=length(q/vec2f(0.022,0.024));
    let light=pin(shape,plump*0.47)+0.43*pin(r,0.034*plump);
    let body=max(abs(q.y)-0.019*plump,abs(q.x)-0.015*plump);
    let core=(1.-smoothstep(0.,0.004*scale,body))*(0.27+0.73*pin(q.y+0.008,0.009));
    let gleam=pin(q.y+0.013*plump,0.004)*pin(q.x,0.016*plump);
    let raised=smoothstep(0.267,0.797,abs(p.x))*smoothstep(-1.26,-0.71,p.y);
    let apparent=0.263+raised;
    let end=1.-smoothstep(0.107,0.196,r);
    let fill=smoothstep(0.21,0.74,id)*end*apparent;
    let tone=0.5+0.5*sin(phase);
    let heat=(0.51+0.26*tone+0.19*s.kit.z+0.59*s.melody.z)*(1.-0.47*k);
    let amber=vec3f(1.94,0.412,0.024);
    let coral=vec3f(1.71,0.127,0.181);
    let shade=mix(coral,amber,bias.y);
    return (shade*(light+core)+amber*gleam)*heat*fill;
}

fn skyward(p:vec2f,t:f32,band:f32)->vec3f{
    let drift=0.162*sin(0.241*t)+0.097*cos(2.39996*edition(11.));
    let centre=vec2f(drift,-0.518+0.027*sin(0.481*t)+0.029*s.poise.y);
    let life=0.44+0.27*band+0.41*s.chapter.w;
    let moon=vec3f(0.391,0.091,1.021);
    let teal=vec3f(0.009,0.813,1.1);
    let sky=vec3f(0.003,0.006,0.052);
    let x=p.x+0.079*sin(0.13*t);
    let y=p.y;
    let spire=length(p-centre-vec2f(0.,0.191));
    let c=weaveCloud(vec2f(1.76*x+0.109*t,y*4.13+0.33));
    let veil=weaveCloud(vec2f(x*3.1+0.21*t,6.*y)+c*0.71);
    let window=pin(y+0.267-0.09*c,0.272);
    let haze=mix(moon,teal,0.5+0.431*sin(x*2.31+y*3.11-t*0.15));
    var light=sky+haze*(0.16+0.571*sq(veil))*window*life;
    let back=vec3f(1.037,0.23,0.312)*pin(spire,0.294);
    light+=back*(0.39+0.271*c+0.127*s.kit.y);
    light+=dust(p*13.41,t)*vec3f(0.63,0.79,1.21);
    for(var i=0;i<3;i++){
        let n=f32(i);
        let layer=3.4*x+0.73*n+0.117*drift*n;
        let mountain=weaveCloud(vec2f(layer,127.1*n+21.2));
        let rock=noise2(vec2f(17.74*layer,55.84*n+41.5));
        let peak=-0.529+0.464*mountain+0.047*rock-0.181*n+0.181*abs(x-centre.x);
        let mountainColor=mix(haze*0.147,sky,n*0.471);
        let fog=0.051*veil+0.413*sq(c);
        let far=mountainColor*(0.71+fog)+haze*pin(y-peak,0.021)*0.061;
        light=mix(light,far,1.-smoothstep(-0.017,0.006,y-peak));
    }
    let cloud=pin(y+0.713-0.293*c,0.174)*sq(veil)*life;
    light+=haze*cloud*0.627;
    let west=vec2f(-1.01+drift*0.37,-0.134+0.039*cos(0.31*t));
    let east=vec2f(0.949-drift*0.43,-0.274+0.059*sin(t*0.47));
    light=skyIsland((p-west)/0.174,t,0.174,1.,light);
    light=skyIsland((p-east)/0.217,t,0.217,2.,light);
    let scale=0.534+0.011*s.pose.y;
    light=skyIsland((p-centre)/scale,t,scale,0.,light);
    light=suspendedStair((p-centre)/scale,t,scale,light);
    light+=shrineSong(p-centre-vec2f(0.,scale*0.968),t);
    light+=0.71*skyLanterns(p,t,0.)+0.94*skyLanterns(p,t,1.);
    let nebula=pin(y+0.976-0.15*c,0.171);
    light+=nebula*sq(veil)*(0.143*moon+0.041*teal);
    return light;
}
