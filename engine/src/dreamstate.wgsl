// Dreamstate. Work in the live HDR image, before lens recoil, palette
// mapping and the native spectrum lines. Everything here is procedural.
fn dreamValue(c:vec3f)->f32 {
    return dot(c,vec3f(0.34,0.52,0.14));
}

fn dreamLight(uv:vec2f)->f32 {
    let l=dreamValue(textureSampleLevel(mist,linearClamp,uv,0.).rgb);
    return l/(0.098+l);
}

// An iris is also a small lens looking back at the current scene. The
// pupil follows a bass attack and the catchlight follows the upper kit.
fn dreamIris(v:vec2f, aperture:f32, shade:vec3f, seed:f32, centerUV:vec2f)->vec3f {
    let t=s.orbit.x;
    let pupil=0.34+0.11*s.pressure[1].w+0.037*sin(0.68*t+seed*TAU);
    let ray=v-vec2f(0.11*s.poise.w,0.091*s.poise.y);
    // On some irises the pupil closes to a vertical slit between kicks.
    let narrow=smoothstep(0.58,0.88,seed)*(1.-s.pressure[1].w);
    let r=length(ray);
    let apertureRadius=pupil*(1.-0.57*narrow*abs(ray.x)/(r+0.001));
    let a=atan2(ray.y,ray.x+0.0001);
    let u=(r-apertureRadius)/(1.-apertureRadius);
    let petal=cos(9.*a+seed*TAU+0.49*t+1.69*r);
    let fibre=sin(31.*a+petal*1.73+3.72*r);
    let fire=vec3f(1.57,0.47,0.049);
    let opal=vec3f(0.031,0.87,1.24);
    let hue=mix(opal,fire,smoothstep(0.21,0.83,seed-0.21*s.climate.x));
    let ring=pin(u-0.31-0.11*petal,0.099);
    let flare=pin(u-0.034,0.057);
    let bright=0.57-0.43*v.y;
    let pigment=mix(hue,shade,0.71);
    let iris=pigment*bright*(0.41+0.18*petal+0.16*fibre+ring*0.53+0.81*flare);
    let echo=textureSampleLevel(ink,linearClamp,centerUV+ray*vec2f(0.71,-0.71),0.).rgb;
    let well=vec3f(0.001,0.001,0.013)+0.23*echo*pin(u+0.23,0.108);
    let gem=mix(well,iris,smoothstep(-0.045,0.057,u));
    let spot=pin(length(ray-vec2f(-0.21,0.24)),0.098);
    let fleck=pin(length(ray-vec2f(0.386,-0.13)),0.047);
    let glint=vec3f(1.61,1.54,1.37)*(sq(spot)+0.23*spot+0.49*fleck)*(1.07+0.65*s.kit.z);
    let limb=pin(r-0.907,0.038);
    return (gem*(1.-smoothstep(0.71,1.01,r))+0.32*limb*mix(fire,shade,0.71)+glint)*aperture;
}

// Each motif bends the source image along its contours. The pull is
// expressed in local coordinates until the common cell transform.
struct DreamFold {
    color:vec3f,
    cover:f32,
    pull:vec2f,
}

// The cap and the underside share an elliptical lip. The gills fan
// out from the stem as the veil opens on a sustained note.
fn dreamMushroom(p:vec2f,tint:vec3f,seed:f32,open:f32)->DreamFold {
    let t=s.orbit.x;
    let sway=sin(0.64*t+TAU*seed);
    let q=vec2f(p.x+0.23*p.y*sway,p.y+0.066-0.14*open);
    let x=q.x/(0.497+0.222*open);
    let h=q.y+0.062*x*x+0.022*sin(7.*x+0.53*t);
    let roof=length(vec2f(x,h/(0.39+0.24*seed)));
    let lip=length(vec2f(x,h/(0.091+0.096*open)));
    let dome=(1.-smoothstep(0.94,1.03,roof))*smoothstep(-0.043,0.018,h);
    let skirt=1.-smoothstep(0.88,1.04,lip);
    let silk=mix(tint,vec3f(0.62,1.13,1.44),0.43);
    let dye=mix(vec3f(1.57,0.145,0.049),vec3f(0.21,0.71,1.32),smoothstep(0.48,0.8,seed));
    let enamel=mix(tint,dye,0.47);
    let dots=cos(16.*x+1.7*sin(13.*h))+cos(30.*h+3.*x*x+seed*TAU);
    let dew=smoothstep(0.93,1.64,dots);
    let varnish=pin(roof-0.82,0.093)*(0.51-0.29*x);
    let ripple=sin(28.*roof+0.48*t+2.*dots);
    let cap=enamel*(0.19+varnish+0.23*roof+0.092*ripple)+silk*(0.74*dew+0.64*pin(roof-0.95,0.045));
    let spokes=cos(27.*atan2(h*3.4,x+0.001)+2.6*lip)*smoothstep(0.13,0.49,lip);
    let gills=silk*(0.071+0.27*sq(0.5+0.5*spokes)+0.76*pin(lip-0.91,0.104));
    let root=q.x+0.079*sin(7.*q.y)*sway;
    let width=0.083+0.18*sq(q.y+0.21);
    let stalk=(1.-smoothstep(width-0.027,width+0.027,abs(root)))*(1.-smoothstep(-0.091,0.,q.y));
    let stem=silk*(0.12+0.62*pin(root+0.037,0.045)+0.33*pin(abs(root)-width,0.028));
    let threads=pin(abs(root)-width-0.053-0.043*sin(17.*q.y+t),0.015)*pin(q.y+0.51,0.21);
    let color=mix(mix(cap,gills,skirt),stem,stalk)+0.41*silk*threads;
    let cover=max(max(dome,skirt),max(stalk,0.57*threads));
    return DreamFold(color,cover,vec2f(x*0.25,h)*pin(lip-0.97,0.79));
}

// Mirror a pair of scalloped wings around a narrow thorax. A second
// pair of smaller eyespots lives in the tails.
fn dreamMoth(p:vec2f,tint:vec3f,seed:f32,open:f32)->DreamFold {
    let t=s.orbit.x;
    let flutter=0.06*sin(t*2.2+seed*TAU)+0.083*s.kit.z;
    let x=abs(p.x)/(0.69+0.3*open+flutter);
    let y=p.y+0.066-0.23*x;
    let angle=atan2(y,x+0.001);
    let r=length(vec2f(x,y));
    let upper=length(vec2f((x-0.36)*1.24,(y-0.52*x)*3.36));
    let lower=length(vec2f((x-0.246)*1.53,(y+0.27)*1.93));
    let margin=min(upper-0.51,lower-0.457)+0.026*sin(19.*angle+seed*TAU);
    let wing=1.-smoothstep(-0.026,0.094,margin);
    let stud=min(length(vec2f(x-0.427,y-0.215)),length(vec2f(x-0.31,y+0.26))*1.41);
    let lace=cos(24.*angle+sin(17.*r+seed*TAU)+0.44*t);
    let opal=mix(tint,vec3f(0.039,1.12,0.84),0.42);
    let copper=mix(tint.brg,vec3f(1.44,0.45,0.12),0.54);
    let veins=pin(margin+0.071,0.021)+0.53*pin(margin+0.157,0.023);
    let silk=mix(opal,copper,0.5+0.48*sin(14.*r+2.4*margin+0.52*t));
    let scales=silk*(0.143+0.245*sq(lace)+0.6*veins);
    let jewel=copper*pin(stud-0.116,0.025)+opal*pin(stud-0.071,0.019);
    let body=pin(x,0.037)*pin(p.y,0.33);
    let feeler=pin(x-1.42*sq(p.y-0.19),0.022)*pin(p.y-0.4,0.136);
    let color=scales*smoothstep(0.086,0.156,stud)+jewel+opal*(body+0.7*feeler);
    return DreamFold(color,max(wing,max(body,feeler)),vec2f(p.x*0.35,y*0.46)*veins);
}

// Interleaved spiral petals. Integer counts close the angular seam.
fn dreamBloom(p:vec2f,tint:vec3f,seed:f32,open:f32)->DreamFold {
    let r=length(p);
    let a=atan2(p.y,p.x+0.0001);
    let count=5.+floor(5.*seed);
    let turnRate=select(-1.,1.,seed>0.5);
    let phase=turnRate*(4.1*r+0.35*s.orbit.x)+s.dream.y;
    let spoke=cos(count*(a+0.38*phase));
    let braid=sin((count+3.)*(a-0.233*phase)+2.19*spoke);
    let edge=r-0.4-0.126*spoke-0.086*braid-0.09*open;
    let petals=pin(edge,0.041)+0.48*pin(edge+0.14,0.035);
    let iris=pin(r-0.142-0.048*braid,0.036);
    let silk=mix(tint,tint.gbr,0.41+0.36*braid);
    let color=silk*(0.112+0.67*petals)+mix(tint,vec3f(1.5,0.77,0.18),0.6)*iris;
    let pull=vec2f(-p.y,p.x)*turnRate*(0.31+0.37*spoke);
    return DreamFold(color,1.-smoothstep(0.04,0.29,edge),pull);
}

// Fold two halves of a feather into a face. At low energy the grooves
// remain closed. Each pair opens at a different point in a phrase.
fn dreamFace(p:vec2f,tint:vec3f,id:vec2f,seed:f32,open:f32,pulse:f32,centerUV:vec2f)->DreamFold {
    let t=s.orbit.x;
    let pair=smoothstep(0.34,0.42,seedAt(id-3.9));
    let mirror=vec2f(abs(p.x),p.y);
    let socket=vec2f(0.332,0.142)*pair;
    let eye=turn(mirror-socket,-pair*(0.136+0.117*pulse));
    let span=mix(0.51,0.267,pair);
    let v=eye/span;
    let line=0.017+0.767*open;
    let lid=line*(1.-0.766*sq(v.x))-abs(v.y);
    let angle=atan2(eye.y,eye.x+0.0001);
    let d=length(eye);
    let flow=4.17*d+0.59*t+4.81*seed;
    let rib=cos(8.*angle+flow);
    let ridge=sin(29.*d+1.23*rib+0.72*flow);
    let fan=sin(29.*angle+11.*d+2.39*ridge);
    let gold=mix(vec3f(1.53,0.48,0.093),tint,0.67);
    let silk=mix(tint,tint.brg,0.43+0.35*ridge);
    let brow=pin(v.y-1.23+sq(v.x)*0.49,0.171);
    let tuft=sin(34.*angle+4.3*ridge+0.33*flow);
    let filaments=0.21+0.12*sq(rib)+0.11*fan+0.09*ridge+0.063*tuft;
    let plume=(silk*0.79+gold*0.24)*filaments;
    let rim=pin(lid+0.089,0.076)+0.41*pin(lid+0.319,0.061);
    var pigment=plume*(0.94+0.71*brow)+gold*(0.364*rim+0.17*brow);
    let socketMask=smoothstep(-0.079,0.043,lid);
    if socketMask>0. {
        let eyeColor=dreamIris(vec2f(v.x*sign(p.x),v.y)*1.06,open,tint,seed,centerUV);
        pigment=mix(pigment,eyeColor,socketMask);
    }
    // Soft muzzle with a wet, heart-shaped nose at the join.
    let snout=vec2f(mirror.x,p.y+0.154);
    let nose=vec2f(snout.x*0.81,snout.y-0.26*snout.x);
    let button=length(nose)/0.117;
    let cheek=length((snout-vec2f(0.117,-0.13))*vec2f(1.01,1.28));
    let whisker=sin(51.*cheek+0.93*rib+0.11*t);
    let chin=pin(cheek-0.104,0.127);
    let mouth=pin(cheek-0.25,0.024)*(1.-smoothstep(-0.14,0.,snout.y));
    let face=(0.52*gold+0.48*silk)*(0.28+0.17*whisker+0.32*chin)*(1.-0.91*mouth);
    let fleck=pin(length(nose-vec2f(0.048,0.065)),0.031);
    let tip=vec3f(0.002,0.014,0.022)+tint*(0.27*fleck+0.094*pin(button-0.76,0.177));
    let snub=mix(tip,face,smoothstep(0.82,1.13,button));
    let muzzle=1.-smoothstep(0.14,0.415,length(snout*vec2f(0.99,1.08)));
    pigment=mix(pigment,snub,pair*muzzle*(1.-socketMask));
    let alpha=0.64+0.21*open+0.15*socketMask;
    // Blend the two pulls across the nose to keep the sampled image continuous.
    let side=2.*smoothstep(-0.13,0.13,p.x)-1.;
    let normal=p-vec2f(side*socket.x,socket.y);
    let ridgePull=pin(lid+0.26,0.57)+0.55*pin(lid+0.91,0.48);
    return DreamFold(max(pigment,vec3f(0.)),alpha,normal*ridgePull);
}

// The outline of a singing profile is also the wall of a vessel.
// Transfer the light across this shared edge as the voice opens.
// A wider stereo image gives each face a different light.
fn dreamDuet(p:vec2f,tint:vec3f,seed:f32,open:f32)->DreamFold {
    let t=s.orbit.x;
    let vowel=s.lead.z*s.lead.w;
    let word=0.56*s.poise.z+0.36*vowel+0.08*s.diction.y*s.lead.z;
    let song=smoothstep(0.04,0.853,word);
    let wide=smoothstep(0.049,0.51,s.stereo.y);
    let side=clamp(11.*p.x,-1.,1.);
    // Let the chin move with the lower lip, keeping the nose still.
    let part=0.051*song;
    let x=abs(p.x);
    let y=p.y+0.014+part*smoothstep(0.101,0.286,-p.y);
    if abs(y)>=0.572 || x>=0.71 {return DreamFold();}
    let lip=y+0.118;
    let bridge=0.076*(1.-smoothstep(-0.03,0.159,y));
    let nose=(bridge+0.051*pin(y-0.012,0.042))*smoothstep(-0.069,-0.008,y);
    let mouth=0.069*pin(lip-0.019+0.007*song,0.024)+0.069*pin(lip+0.023+part,0.029);
    let brow=0.039*pin(y-0.204,0.076);
    let chin=0.089*pin(y+0.289,0.087);
    let base=0.209+0.016*sin(seed*TAU)+0.029*(1.-open);
    let contour=base+0.152*smoothstep(0.245,0.539,y)+0.218*smoothstep(0.315,0.509,-y);
    let d=x-contour+brow+mouth+chin+nose;
    let veil=smoothstep(-0.026,0.026,d);

    let high=1.-smoothstep(0.35,0.572,abs(y));
    let hum=0.5+0.5*sin(1.12*t+TAU*seed+1.93*s.dream.y);
    let shift=0.5+side*(0.41*wide+0.23*s.poise.w);
    let solo=satur(0.063+0.684*song+0.269*hum+0.28*shift);
    let amber=mix(tint,vec3f(1.47,0.475,0.107),0.446);
    let opal=mix(tint,vec3f(0.074,0.91,1.48),0.49);
    let enamel=mix(amber,opal,0.19+shift*0.577);
    let band=cos(y*26.+2.18*cos(6.*x+1.91*y)+0.576*t);
    let vessel=opal*(0.083+0.57*pin(d+0.067,0.046)+0.094*sq(band)+0.613*pin(y-0.334,0.019))*high;
    let silhouette=mix(0.074,1.,solo)*enamel*(0.043+0.63*pin(d-0.049,0.062)+0.16*sq(band)+0.18*pin(d-0.173,0.087));
    let eye=vec2f(x-0.304,y-0.132-0.071*(x-0.304));
    let lid=eye.y-2.7*sq(eye.x)+0.016;
    let shadow=pin(lid-0.021,0.061)*pin(eye.x,0.089);
    let lashes=pin(lid,0.011)*pin(eye.x,0.081);
    let browLight=pin(eye.y-0.093+3.*sq(eye.x),0.014)*pin(eye.x-0.046,0.104);
    let kiss=pin(lip+0.52*part,0.012+0.024*song)*pin(d-0.021,0.061);
    let jewel=pin(length(eye-vec2f(0.018,0.117)),0.028);
    let profile=silhouette*(1.-0.91*shadow)*(1.-0.93*kiss)+solo*high*
        (opal*(1.31*lashes+0.647*browLight)+amber*(0.61*jewel+0.081*kiss));
    let rim=pin(d,0.019)*high;
    let wick=pin(x,0.034)*pin(y-0.257-0.146*song,0.114);
    let color=mix(vessel*(1.31-1.12*solo)+amber*(1.09+0.67*s.diction.y)*wick,profile,veil)
        +mix(amber,opal,solo)*0.674*rim*(1.-0.953*kiss);
    let coverage=high*(1.-smoothstep(0.49,0.71,x));
    let pull=vec2f(side*(0.24+0.094*band),y*0.21);
    return DreamFold(color,coverage,pull*pin(d,0.115)*coverage);
}

fn dreamMask(cell:vec2f,axis:f32,id:vec2f,tint:vec3f,depth:f32,centerUV:vec2f)->DreamFold {
    let seed=seedAt(id);
    let lens=0.73+0.29*seedAt(id+7.32);
    let pulse=0.5+0.5*cos(0.63*s.orbit.x+TAU*seed+0.7*s.dream.y);
    let rise=smoothstep(0.25,0.96,depth+0.32*pulse-0.374*seed);
    let size=lens*mix(0.735,1.,rise);
    let feather=1.-smoothstep(0.34,0.976,length(cell)/size);
    // Stagger changes over eight bars. Let each motif recede fully
    // before the next arrives, including at the 384-bar clock wrap.
    let clock=s.wheel.z*0.125+seedAt(id+0.793);
    let phase=fract(clock);
    let strength=feather*rise*smoothstep(0.,0.067,min(phase,1.-phase));
    if strength<=0. {return DreamFold();}
    let spin=0.81*(seedAt(id-13.5)-0.5);
    let p=turn(vec2f(cell.x,-cell.y),axis+spin)/size;
    let open=smoothstep(0.26,0.97,rise+0.15*s.poise.z);
    let cycle=floor(clock)-48.*floor(clock/48.);
    let kind=seedAt(id+vec2f(3.04,cycle+1.93));
    var fold:DreamFold;
    // Take a few cells from the eyes and flowers. The other seeds keep
    // their positions and their original eight-bar cycle.
    if kind<0.094 || kind>=0.943 {
        fold=dreamDuet(p,tint,seed,open);
    } else if kind<0.36 {
        fold=dreamFace(p,tint,id,seed,open,pulse,centerUV);
    } else if kind<0.63 {
        fold=dreamMushroom(p,tint,seed,open);
    } else if kind<0.82 {
        fold=dreamMoth(p,tint,seed,open);
    } else {
        fold=dreamBloom(p,tint,seed,open);
    }
    return DreamFold(fold.color,fold.cover*strength,turn(fold.pull,-spin)*strength);
}

fn dreamBud(v:vec2f,id:vec2f,seed:f32,open:f32,shade:vec3f,centerUV:vec2f)->vec4f {
    let r=length(v);
    let fade=open*(1.-smoothstep(0.79,0.99,r));
    if fade<=0. {return vec4f(0.);}
    if seedAt(id+0.26)<0.42 {
        let a=atan2(v.y,v.x+0.0001);
        let rays=cos((5.+floor(4.*seed))*a+0.86*s.orbit.x+4.7*r);
        let star=pin(r-0.26-0.29*sq(0.5+0.5*rays)*open,0.061);
        let flame=mix(shade,shade.brg,0.48+0.38*rays);
        let core=pin(r,0.091);
        return vec4f(flame*(0.61*star+0.71*core),fade*(0.25+0.75*max(star,core)));
    }
    let lid=(0.116+0.39*open)*(1.-1.64*sq(v.x))-abs(v.y);
    let alpha=fade*smoothstep(-0.24,0.019,lid);
    if alpha<=0. {return vec4f(0.);}
    let iris=dreamIris(v*1.93,open,shade,seed,centerUV);
    let rim=pin(lid+0.076,0.073)*mix(shade,shade.gbr,0.42);
    return vec4f(iris+0.43*rim,alpha);
}

@fragment fn dreamstate(pixel:Pixel)->@location(0) vec4f {
    let depth=s.dream.x;
    if depth<=0. {return vec4f(0.);}
    let uv=pixel.uv;
    let scale=vec2f(s.view.y/s.view.x,-1.);
    let centerUV=0.5+0.5*center()*vec2f(1.,-1.);
    let point=2.*(uv-centerUV)/scale;
    let t=s.orbit.x;

    // Two bands of contrast separate fine filaments from broad folds.
    // Use the local brightness slope to bend the coordinates into the paint.
    let step=0.018*scale;
    let x=vec2f(step.x,0.);
    let y=vec2f(0.,step.y);
    let right=dreamLight(uv+x);
    let left=dreamLight(uv-x);
    let top=dreamLight(uv+y);
    let bottom=dreamLight(uv-y);
    let gradient=vec2f(right-left,top-bottom);
    let broad=(right+left+top+bottom)*0.25;
    let raw=textureSampleLevel(ink,linearClamp,uv,0.).rgb;
    let veil=textureSampleLevel(mist,linearClamp,uv,0.).rgb;
    let inkValue=dreamValue(raw);
    let fine=inkValue/(0.19+inkValue);
    let relief=length(gradient)+abs(fine-broad);
    let mass=smoothstep(0.033,0.34,broad+0.16*relief);
    let p=point-0.061*gradient;
    let r=length(p);
    let edge=smoothstep(0.14,0.448,r);
    if edge<=0. {return vec4f(0.);}

    let a=atan2(p.y,p.x+0.00001);
    let bend=0.117*sin(3.*a+2.56*r+0.31*t)+0.032*cos(7.*a-0.27*t);
    let wake=0.054*s.pressure[1].w;
    // A log-polar spiral gives successively smaller families of motifs.
    // Stagger the rings, fading to zero before crossing each cell boundary.
    let sectors=9.;
    let z=(sectors/TAU)*log(r)+0.68*bend+0.184*s.dream.y-0.264*s.dream.z-wake;
    let drift=0.071*sin(3.34*r-0.19*t)+0.31*s.dream.w+0.83*s.dream.z;
    let theta=sectors*a/TAU+drift+0.038*sin(5.*a+0.61*t);
    let field=vec2f(theta,z);
    let row=floor(field.y);
    let grid=field+vec2f(0.5*row,0.);
    let column=floor(grid.x);
    let id=vec2f(column-sectors*floor(column/sectors),row);
    let local=2.*fract(grid)-1.;
    let axis=a+0.25*TAU-local.x*(TAU*0.5/sectors);
    let source=0.55*raw+veil;
    let shade=(source+vec3f(0.011,0.008,0.034))/(0.038+dreamValue(source));
    let tissue=smoothstep(0.04,0.47,0.69*fine+0.65*broad);
    // Only the soft glow drives growth. A bright narrow line crossing
    // the face can change its colour without making the whole eye jump.
    let growth=depth-0.147+0.188*smoothstep(0.053,0.44,broad);
    let mask=dreamMask(local,axis,id,shade,growth,centerUV);
    // High phrases fill the gaps with tiny irises and spinning starbursts.
    // Use the finer cell's own angle so a large cell seam cannot cut an eye.
    var bud=vec4f(0.);
    let budDepth=depth-0.089*(1.-mass);
    if budDepth>0.54 && mask.cover<0.97 {
        let small=field*2.+vec2f(0.32,0.51);
        let tile=floor(small);
        let period=2.*sectors;
        let motif=vec2f(tile.x-period*floor(tile.x/period),tile.y+11.);
        let seed=seedAt(motif);
        let q=2.*fract(small)-1.;
        let openness=smoothstep(0.54,0.96,budDepth-0.266*seed);
        // Rotation preserves the radius. Skip closed and invisible buds.
        if openness>0. && dot(q,q)<1. {
            let v=turn(vec2f(q.x,-q.y),a+0.25*TAU-q.x*(TAU*0.5/period)+seed-0.5);
            bud=dreamBud(v,motif,seed,openness,shade,centerUV);
        }
    }

    // Echo the painting along its own contours. Re-sampling the current
    // frame keeps the filaments attached through hard cuts and bass recoil.
    let curl=0.72*sin(9.*a+3.7*r+0.5*t)+sin(7.*r+13.*a-0.73*t);
    let flow=0.93*curl+8.1*broad+0.91*fine+0.33*sin(11.*r+4.*a+1.7*curl-0.39*t);
    let knot=cos(21.*r+18.*a+2.36*flow+3.4*mask.cover);
    let ripple=sin(5.6*fine+1.39*knot+flow);
    let vein=cos(36.*r+2.14*knot+1.93*flow+0.437*t);
    let strand=pin(ripple-0.57,0.29)+0.47*pin(vein+0.37,0.25);
    // Draw the actual scene into each motif. Thin bright
    // details cross in front, while quieter features follow its relief.
    let canal=uv+scale*(gradient*0.019+0.008*vec2f(vein,knot)-0.166*min(r,1.4)*mask.pull);
    let groove=textureSampleLevel(ink,linearClamp,canal,0.).rgb;
    let sheen=mix(shade,shade.gbr,0.26+0.19*ripple);
    let grain=0.29+0.71*smoothstep(0.02,0.53,relief+0.33*broad);
    let lace=groove*(0.39+1.17*mask.cover)+sheen*(0.034+0.31*strand)*grain;
    let filigree=bud.a*(1.-mask.cover)*0.711;
    let cloth=mix(lace,bud.rgb,filigree);
    let value=mix(cloth,mask.color,mask.cover);
    let opacity=mix(0.261+0.67*filigree,1.,mask.cover);
    let exposure=1.-0.259*smoothstep(0.52,0.93,fine);
    let weight=0.89*edge*depth*mix(0.199,0.924,mass)*exposure;
    // In the shadows let the threads travel farther than the eyes.
    let roots=(1.-tissue)*pin(vein+0.27*ripple,0.186)*(0.34+0.66*strand);
    let pigment=value*mix(0.375,1.,tissue)+sheen*roots*0.112;
    // Pack two units of linear light into the normalized texture.
    return vec4f(0.5*weight*pigment,weight*opacity);
}
