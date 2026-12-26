// Dreamstate. Work in the live HDR image, before lens recoil, palette
// mapping and the native spectrum lines. Reliefs are lit by the live scene.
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

// Layer order follows sculpt() in script/sculpture/dreamstate.py.
// Each surface stores its projected normal, lustre and coverage. Light,
// translucency, colour and the eyes inside the folds are generated live.
@group(0) @binding(12) var reliefs:texture_2d_array<f32>;

fn dreamRelief(p:vec2f,kind:f32,tint:vec3f,seed:f32,open:f32,centerUV:vec2f,lod:f32)->DreamFold {
    let phase=seed*TAU+0.51*s.orbit.x;
    let breath=sin(phase+1.23*s.dream.y);
    let floatUp=0.073*breath+0.061*s.poise.z;
    let wave=sin(6.3*p.y+phase+1.77*p.x);
    let mirror=select(1.,-1.,seed>0.5);
    var q=vec2f(mirror*p.x+0.055*wave,p.y-floatUp+0.033*cos(phase-6.1*p.x));
    var layer=3;
    var pore=vec2f(0.);
    var radius=0.;
    if kind<0.36 {
        // Eyelashes become feathered gills as the lid unfurls.
        layer=select(3,5,kind<0.199);
        q.y*=1.+0.52*(1.-open)+0.116*breath;
        if kind>0.287 {
            // Reflect the feathered lid into a face. Let the inner lashes
            // meet at a bridge whose outline tracks the turning head.
            q=turn(vec2f(abs(q.x)-0.311,q.y-0.093),-0.18-0.12*breath)*1.81;
        }
        radius=select(0.217,0.136,layer==5);
    } else if kind<0.63 {
        layer=select(0,1,kind>0.506);
        q.x+=0.15*breath*q.y;
        q.y=0.89*q.y+0.061*sq(q.x)+0.066*(1.-open);
        // A second pupil grows where the stipe divides into gills.
        pore=select(vec2f(0.,0.164),vec2f(-0.132,0.31),layer==1);
        radius=select(0.107,0.069,layer==1)*smoothstep(0.32,0.94,open);
    } else if kind<0.82 {
        layer=select(2,4,kind>0.724);
        if layer==2 {
            q.x=abs(q.x)*(1.12+0.18*breath-0.14*s.melody.y);
            q.y+=sq(q.x)*(0.28*wave-0.19*open);
            pore=vec2f(0.46,0.29);
            radius=0.09;
        } else {
            q=turn(q,0.76*breath+0.57*dot(q,q));
            pore=vec2f(0.045,0.104);
            radius=0.064;
        }
    } else {
        layer=select(6,7,kind>0.882);
        q=turn(q,phase+dot(q,q)*(0.77*breath+0.51*s.melody.z));
        radius=0.159;
    }

    let uv=0.5+vec2f(0.5,-0.5)*q;
    let relief=textureSampleLevel(reliefs,linearClamp,uv,layer,lod);
    let delta=q-pore;
    let eye=smoothstep(0.,0.041,radius)*(1.-smoothstep(radius*0.71,radius+0.013,length(delta)));
    // Bend a faint, larger imprint around the same pore. The negative
    // spaces between gills become finer gills when the music sustains.
    let spiral=turn(delta,0.42*breath+0.49*dot(delta,delta));
    let echoUV=0.5+vec2f(0.5,-0.5)*(pore+spiral*(0.72+0.06*wave));
    let echo=textureSampleLevel(reliefs,linearClamp,echoUV,layer,lod+0.5);
    let ghost=echo.b*open*(0.32+0.24*wave);
    if relief.a+eye+ghost<=0. {return DreamFold();}
    let slope=(relief.rg-128./255.)*2.;
    let sheen=relief.b;
    let lit=dot(slope,vec2f(cos(phase),0.75+0.24*s.melody.w));
    let arc=9.*q.y+5.*q.x+1.58*wave+phase;
    let tide=sin(arc+3.7*sheen+lit);
    let glint=pin(lit+0.29*tide-0.47,0.162);
    let pearl=mix(tint,tint.gbr,0.35+0.28*tide);
    let hues=mix(vec3f(0.064,0.66,1.17),vec3f(1.23,0.18,0.066),0.5+0.5*cos(arc+lit));
    let glaze=mix(pearl,hues,0.42);
    let thread=pin(sheen+0.21*tide-0.72,0.096);
    var color=glaze*(0.072+0.47*sq(sheen)+0.34*glint)+tint*(0.16*lit+0.22*thread);
    var cover=relief.a*(0.62+0.19*tide+0.18*sheen);
    let fringe=ghost*(1.-cover);
    color+=fringe*(0.66*pearl+0.21*hues);
    cover+=fringe;
    if eye>0. {
        let iris=dreamIris(delta/max(0.024,radius),open,tint,seed,centerUV);
        color=mix(color,iris,eye);
        cover=mix(cover,1.,eye);
    }
    return DreamFold(max(color,vec3f(0.)),cover,vec2f(mirror,1.)*(slope*0.132+fringe*(echo.rg-0.5)*0.22));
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

fn dreamMask(cell:vec2f,axis:f32,id:vec2f,tint:vec3f,depth:f32,lod:f32,centerUV:vec2f)->DreamFold {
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
    let spin=0.67*(seedAt(id-13.5)-0.5);
    let p=turn(vec2f(cell.x,-cell.y),axis+spin)/size;
    let open=smoothstep(0.26,0.97,rise+0.15*s.poise.z);
    let cycle=floor(clock)-48.*floor(clock/48.);
    let kind=seedAt(id+vec2f(3.04,cycle+1.93));
    var fold:DreamFold;
    if kind<0.094 || kind>=0.943 {
        fold=dreamDuet(p,tint,seed,open);
    } else {
        fold=dreamRelief(p,kind,tint,seed,open,centerUV,lod-log2(size));
    }
    return DreamFold(fold.color,fold.cover*strength,turn(fold.pull,-spin)*strength);
}

fn dreamBud(v:vec2f,id:vec2f,seed:f32,open:f32,shade:vec3f,centerUV:vec2f)->vec4f {
    let r=length(v);
    let fade=open*(1.-smoothstep(0.79,0.99,r));
    if fade<=0. {return vec4f(0.);}
    let strain=seedAt(id+0.26);
    if strain<0.68 {
        // Fold a travelling vein back over itself. Each branch has its
        // own handedness and number of lobes, even within the same ring.
        let a=atan2(v.y,v.x+0.0001);
        let lobes=2.+floor(6.*fract(4.2*strain));
        let turnRate=17.*(strain-0.34);
        let curl=a*lobes+turnRate*r+TAU*seed+0.43*s.orbit.x;
        let rib=sin(curl+1.36*sin(6.8*r-0.69*s.orbit.x));
        let vein=pin(r-0.42-0.218*rib,0.059);
        let lace=pin(r-0.57-0.116*rib-0.095*cos(3.*curl),0.048);
        let glass=mix(shade,shade.brg,0.47+0.37*rib);
        return vec4f(glass*(0.42*vein+0.31*lace),fade*(vein+lace)*0.44);
    }
    let lid=(0.116+0.39*open)*(1.-1.64*sq(v.x))-abs(v.y);
    let alpha=fade*smoothstep(-0.24,0.019,lid);
    if alpha<=0. {return vec4f(0.);}
    let iris=dreamIris(v*1.93,open,shade,seed,centerUV);
    let rim=pin(lid+0.076,0.073)*mix(shade,shade.gbr,0.42);
    return vec4f(iris+0.43*rim,alpha);
}

fn reverie(pixel:Pixel)->vec4f {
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
    // Estimate cell size before any branches. The pass is capped at 409600 pixels.
    let height=min(s.view.y,640.*sqrt(s.view.y/s.view.x));
    let lod=log2(256./(0.349*height*r));
    let mask=dreamMask(local,axis,id,shade,growth,lod,centerUV);
    // High phrases fill the gaps with tiny irises and spiral fronds.
    // Use the finer cell's own angle so a large cell seam cannot cut an eye.
    var bud=vec4f(0.);
    let budDepth=depth-0.089*(1.-mass);
    if budDepth>0.54 && mask.cover<0.97 {
        let small=field*2.+vec2f(0.32,0.51)+0.103*vec2f(broad+sin(6.*a+r*7.+0.32*t),gradient.y);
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
    let value=mix(cloth,mask.color+0.21*groove,mask.cover*0.86);
    let opacity=mix(0.261+0.67*filigree,1.,mask.cover);
    let exposure=1.-0.259*smoothstep(0.52,0.93,fine);
    let weight=0.89*edge*depth*mix(0.199,0.924,mass)*exposure;
    // In the shadows let the threads travel farther than the eyes.
    let roots=(1.-tissue)*pin(vein+0.27*ripple,0.186)*(0.34+0.66*strand);
    let pigment=value*mix(0.375,1.,tissue)+sheen*roots*0.112;
    // Pack two units of linear light into the normalized texture.
    return vec4f(0.5*weight*pigment,weight*opacity);
}

// The last three complete paintings, held entirely on the GPU. Distance
// increases toward the vanishing point, so a fixed memory grows as we fall.
@group(0) @binding(13) var paintings:texture_2d_array<f32>;

fn visionTile(grid:vec2f, variation:f32)->vec4f {
    let row=floor(grid.y);
    let cell=vec2f(grid.x+0.5*row,grid.y);
    let local=2.*fract(cell)-1.;
    let sector=floor(cell.x);
    let rank=u32((sector+row)-3.*floor((sector+row)/3.));
    let count=s.memories.w;
    let point=vec2f(local.x*(0.83+0.15*local.y),local.y+0.19*local.x*local.x);
    let coords=0.5+point*vec2f(0.407,-0.5);
    var surface=vec3f(0.);
    if count>0u {
        let layer=s.memories[rank%count];
        surface=textureSampleLevel(paintings,linearClamp,coords,i32(layer),0.).rgb;
    } else {
        surface=textureSampleLevel(ink,linearClamp,coords,0.).rgb;
    }
    let fade=1.-smoothstep(0.49,1.,max(abs(local.x),abs(local.y)));
    let luster=pin(length(point)-0.88-variation,0.039);
    let pigmentLift=1.+0.53/(1.+4.*dreamValue(surface));
    return vec4f(surface*(pigmentLift+0.37*luster),fade);
}

fn well(pixel:Pixel)->vec4f {
    let d=s.descent;
    let uv=pixel.uv;
    let aspect=vec2f(s.view.x/s.view.y,1.);
    let ray=((uv-0.5)*vec2f(2.,-2.)-center())*aspect;
    let bend=vec2f(0.219*sin(1.17*d.y+2.7*d.z),0.181*cos(0.87*d.y));
    let p=ray+bend*smoothstep(0.12,1.47,length(ray));
    let r=max(length(p),0.0001);
    let depth=-log2(r);
    let angle=atan2(p.y,p.x+0.00001);
    let roll=d.z*(0.53*depth-0.43*d.y);
    let a=angle+roll+0.091*sin(angle*3.+1.31*depth+0.61*d.y);
    let lobe=sin(6.*a+0.71*d.y);
    let curl=0.113*lobe+0.057*sin(3.*a-1.37*depth+1.9*d.y);
    let pulse=s.pressure[1].w;
    let z=depth+d.y+curl+0.057*pulse;
    // The aperture closes from the periphery. The live world stays
    // visible ahead, behind layer after layer of rotating memories.
    let throat=mix(1.84,0.085,d.x)*min(1.,aspect.x);
    let cover=smoothstep(throat*0.65,throat*1.51,r)*smoothstep(0.,0.48,d.x);
    let ripple=0.066*sin(9.*a+1.43*z)+0.049*cos(13.*a+2.04*z);
    let grid=vec2f(a*(6./TAU)+0.13*sin(2.7*z),0.79*z);
    let first=visionTile(grid,ripple);
    let behind=visionTile(vec2f(-grid.x+0.38,grid.y+0.5),-ripple);
    // Fade both edges of each panel before changing texture layers.
    let fabric=mix(behind.rgb*behind.a,first.rgb,first.a);
    let seam=sin(PI*grid.y+0.67*lobe+ripple);
    let ridge=pin(seam,0.075)+0.36*pin(abs(seam)-0.16,0.035);
    let veins=pin(sin(9.*a+2.14*z+0.53*lobe),0.093);
    let dusk=0.5+0.5*cos(2.24*z-3.*a);
    let pearl=mix(vec3f(0.12,0.57,1.48),vec3f(1.52,0.23,0.39),dusk);
    let haze=0.46+0.54*smoothstep(0.05,0.38,r);
    let shadow=0.84+0.16*cos(TAU*grid.y+0.5*lobe);
    // Sweeping ribs and fine longitudinal currents give the walls a
    // second scale of motion. Fade detail before it can alias at depth.
    let course=PI*(depth+d.y+0.34*curl);
    let contour=sin(course*1.39);
    let rib=pin(contour,0.062);
    let lip=pin(sin(course*1.39+0.24),0.41);
    let shadowBand=pin(sin(course*1.39-0.37),0.54);
    let fibre=pin(sin(18.*a+0.7*sin(6.*a)+1.8*depth),0.12);
    let opal=mix(vec3f(0.083,0.69,1.21),vec3f(1.61,0.47,0.103),0.5+0.5*sin(3.*a+z));
    let rim=opal*(0.073*lip+rib*(0.214+0.39*veins+0.31*fibre));
    let light=pearl*(0.19*ridge+0.174*veins+0.022+0.079*fibre);
    let wall=fabric*shadow*(1.54+0.49*pulse)*(1.-0.71*shadowBand)+(rim+light)*smoothstep(0.043,0.24,r);
    let pupil=pin(r-0.115,0.046);
    let glow=vec3f(0.12,0.69,1.52)*(0.13*pupil+0.39*pin(r,0.071));
    let color=(wall*haze+glow)*(1.+0.81*s.sheet.x);
    // See the current world far below rather than cropping a hole in it.
    let window=(1.-cover)*smoothstep(0.43,0.97,d.x);
    var far=vec3f(0.);
    if window>0. {
        let portal=0.5+0.5*(center()+p/aspect*(0.98/throat))*vec2f(1.,-1.);
        far=textureSampleLevel(ink,linearClamp,portal,0.).rgb+glow;
    }
    return vec4f(0.5*(color*cover+far*window),cover+window);
}

fn hallucination(pixel:Pixel)->vec4f {
    if s.descent.x<=0. { return reverie(pixel); }
    let wall=well(pixel);
    if wall.a>=1. {return wall;}
    return wall+(1.-wall.a)*reverie(pixel);
}

@fragment fn dreamstate(pixel:Pixel)->@location(0) vec4f {
    let silk=afterglow(pixel.uv);
    let layer=hallucination(pixel);
    let base=vec4f(layer.rgb+0.5*silk*(1.-layer.a),layer.a);
    if s.waves.w<=0. {return base;}
    // Project the second instrument through the shadows of the first.
    // The most luminous parts of the subject come back in front of the
    // ribbons. The live spectrum is still drawn last at native resolution.
    let uv=pixel.uv;
    let p=(uv-waveOrigin())*waveScale();
    let radius=length(p);
    let aperture=smoothstep(0.105,0.67,radius);
    let shade=dreamValue(textureSampleLevel(ink,linearClamp,uv,0.).rgb);
    let coverage=s.waves.w*(0.21+0.79*aperture)*(1.-0.83*smoothstep(0.03,0.31,shade));
    let dye=waveGlass(uv);
    let weight=coverage*smoothstep(0.,0.43,dreamValue(dye));
    return base*(1.-0.42*weight)+vec4f(0.38*coverage*dye,0.42*weight);
}
