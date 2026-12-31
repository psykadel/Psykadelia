// Sculptures are projected in object space and refracted with their sky.
// Both halves of a transition share an atlas. Indices match the sorted draw plan.
@group(0) @binding(11) var projections:texture_2d_array<f32>;
const PLATE=vec2f(1.55,1.24);
struct CarvedCorner {
    @builtin(position) clip:vec4f,
    @location(0) normal:vec3f,
    @location(1) pos:vec3f,
    @location(2) local:vec3f,
    @location(3) @interpolate(flat) finish:u32,
    @location(4) @interpolate(flat) aura:f32,
    @location(5) @interpolate(flat) air:f32,
    @location(6) @interpolate(flat) scene:u32,
}

struct Joint {
    p:vec3f, n:vec3f, glow:f32,
}
fn rotateJoint(j:Joint, angles:vec3f)->Joint {
    return Joint(pose(j.p,angles.x,angles.y,angles.z),pose(j.n,angles.x,angles.y,angles.z),j.glow);
}

@vertex fn sculpt(@location(0) point:vec4i,@location(1) n:vec4f,@location(2) codes:vec4u,
                  @builtin(instance_index) serial:u32)->CarvedCorner{
    return carvedPose(point,n,codes,serial);
}

fn carvedPose(point:vec4i,n:vec4f,codes:vec4u,serial:u32)->CarvedCorner{
    let scene=serial/MODEL_INSTANCES;
    let repeat=serial%MODEL_INSTANCES;
    var air=0.;
    let p=(2./32767.)*vec3f(point.xyz);
    var j=Joint(p,n.xyz,0.);
    var local=p;
    switch scene {
        case 12u: {j=raisePlumes(j,codes.yzw);}
        case 23u: {j=singDraco(j,codes.yzw);}
        case 24u: {j=viperFlare(j,codes.yzw);}
        case 30u: {j=crownLight(j,codes.yzw);}
        case 45u: {j=sailOn(j,codes.yzw);}
        case 48u: {j=swingCenser(j,codes.yzw);}
        case 50u: {
            let phase=archTravel(repeat);
            j=stepThrough(j,codes.yzw,phase);
            air=phase*0.125;
        }
        case 55u: {j=prismTower(j,codes.yzw);}
        case 59u: {j=cutOrbit(j,codes.yzw);}
        case 62u: {j=liftRill(j,codes.yzw);}
        case 63u: {j=openFan(j,codes.yzw);}
        case 66u: {j=reeds(j,codes.yzw,repeat);}
        case 68u: {j=raiseVault(j,codes.yzw);}
        case 71u: {j=coilShell(j,codes.yzw);}
        case 72u: {j=invertGlass(j,codes.yzw);}
        case 75u: {j=sting(j,codes.yzw);}
        case 80u: {j=dawnWings(j,codes.yzw);}
        case 82u: {j=swimOctave(j,codes.yzw);}
        case 85u: {j=raiseHart(j,codes.yzw);}
        case 88u: {j=offerCrystal(j,codes.yzw);}
        case 89u: {j=soar(j,codes.yzw,repeat);}
        case 92u: {j=dreamBronze(j,codes.yzw);}
        case 95u: {j=driftSeed(j,codes.yzw);}
        case 96u: {j=linkOrbits(j,codes.yzw);}
        case 97u: {j=paddleMino(j,codes.yzw);}
        case 98u: {j=growFoxfire(j,codes.yzw,repeat);}
        case 101u: {j=pagodaTurn(j,codes.yzw);}
        case 103u: {j=flyOdo(j,codes.yzw);}
        case 106u: {j=driftSilica(j,codes.yzw);}
        case 107u: {
            j=raiseStone(j,codes.yzw);
            local=tesseraMark(p,codes.yzw);
        }
        case 109u: {j=playComb(j,codes.yzw);}
        case 112u: {j=batFlight(j,codes.yzw);}
        case 113u: {j=takeStep(j,codes.yzw);}
        case 115u: {
            j=stirDionaea(j,codes.yzw);
            // Keep the original facing of the trap when the leaf turns over.
            if codes.x==7u {local.z=n.z;}
        }
        case 116u: {j=liftSequoia(j,codes.yzw,repeat);}
        case 117u: {j=heartTurn(j,codes.yzw);}
        case 118u: {
            j=organBow(j,codes.yzw);
            if codes.x==6u {local.z=(p.y+0.347)/(0.01*f32(codes.w));}
        }
        case 120u: {j=samaraDance(j,codes.yzw);}
        case 121u: {j=swingHabitat(j,codes.yzw);}
        case 122u: {j=turnVinyl(j,codes.yzw);}
        case 123u: {
            j=seaDance(j,codes.yzw,repeat);
            air=f32(repeat);
        }
        case 125u: {
            j=climbAscent(j,codes.yzw);
            air=select(0.5*f32(codes.z),-1.,codes.y==1u);
        }
        case 127u: {j=singMemento(j,codes.yzw);}
        case 128u: {
            j=swingActinia(j,codes.yzw);
            if codes.y!=0u {local.z=f32(codes.w)/255.;}
        }
        case 130u: {
            j=aerostatDrift(j,codes.yzw,repeat);
            air=f32(repeat);
        }
        case 132u: {
            j=turnOphanim(j,codes.yzw);
            if codes.x==3u {
                local=ophanimLens(p,codes.yzw);
                air=f32(codes.z);
            }
        }
        case 213u: {
            j=raiseNaja(j,codes.yzw);
            air=f32(codes.y);
            if codes.y==0u {local.y=f32(codes.w)/255.;}
        }
        case 215u: {
            j=crankTurn(j,codes.yzw,repeat);
            air=firingPhase(repeat);
        }
        case 218u: {
            j=kaleidocycleTurn(j,repeat);
            air=f32(repeat);
        }
        case 219u: {j=tyrantTurn(j,codes.yzw);}
        case 221u: {
            j=thermalBank(j,repeat,codes.y);
            air=f32(repeat);
        }
        case 224u: {
            j=turboTurn(j,codes.yzw);
            air=f32(codes.y);
        }
        case 225u: {
            j=sepiaSwim(j,codes.yzw);
            air=f32(codes.y);
        }
        case 227u: {
            j=ride(j,codes.yzw);
            air=f32(codes.y);
        }
        case 228u: {
            j=rollUphill(j,codes.yzw);
            air=f32(codes.y);
        }
        default: {}
    }
    let d=1.-0.249*j.p.z;
    // Use an affine clip depth on the record. Large flat triangles in the
    // platter and lacquer must remain parallel after the perspective divide.
    let depth=select((0.5-0.171*j.p.z)*d,0.5*d-0.171*j.p.z,scene==122u || scene==218u);
    let clip=vec4f(j.p.xy/PLATE,depth,d);
    return CarvedCorner(clip,j.n,j.p,local,codes.x,j.glow,air,scene);
}

// Square-root packing holds linear values up to four in the two
// projection layers. inlay() unwinds it before combining with the sky.
fn enamel(color:vec3f)->vec4f{
    return vec4f(0.5*sqrt(clamp(color,vec3f(0.),vec3f(4.))),1.);
}

// A pair of broad strips and a grazing key light travel over the actual facet
// normals. A fine coating shifts from petrol to violet toward the silhouette.
@fragment fn gilding(x:CarvedCorner)->@location(0) vec4f{
    return carvedLight(x);
}

fn carvedLight(x:CarvedCorner)->vec4f{
    return carvedLightFrom(x,vec3f(0.,0.,4.));
}

fn carvedLightFrom(x:CarvedCorner,observer:vec3f)->vec4f{
    let n=normalize(x.normal);
    let v=normalize(observer-x.pos);
    let r=reflect(-v,n);
    let rim=sq(1.-satur(dot(n,v)));
    // Some worlds light the entire surface themselves. Skip the shared
    // metal and glass calculations when the material is already complete.
    switch x.scene {
        case 82u: {return enamel(octopusSkin(x,n,r,rim));}
        case 89u: {return enamel(starlingInk(x,r));}
        case 98u: {return enamel(foxfireLight(x,rim,r));}
        case 107u: {return enamel(tesseraStone(x,r));}
        case 115u: {return enamel(flytrapDye(x,rim,r));}
        case 116u: {return enamel(sequoiaBark(x,rim,r));}
        case 117u: {return enamel(systoleGlass(x,rim,r));}
        case 118u: {return enamel(organDye(x,rim,r));}
        case 120u: {return enamel(samaraSilk(x,rim,r));}
        case 121u: {return enamel(habitatDye(x,rim,r));}
        case 122u: {return enamel(vinylDye(x,rim,r));}
        case 123u: {return enamel(seaBrocade(x,rim,r));}
        case 125u: {return enamel(ascentDye(x,rim,r));}
        case 127u: {return enamel(vanitasDye(x,rim,r));}
        case 128u: {return enamel(actiniaGlass(x,rim,r));}
        case 130u: {return enamel(aerostatSilk(x,rim,r));}
        case 132u: {return enamel(ophanimWatch(x,rim,r));}
        case 213u: {return enamel(najaSkin(x,n,r,rim));}
        case 215u: {return enamel(engineLight(x,n,r,rim));}
        case 218u: {return enamel(kaleidocycleColor(x,n,r,rim));}
        case 219u: {return enamel(tyrantSkin(x,n,r,rim));}
        case 221u: {return enamel(thermalSilk(x,n,r,rim));}
        case 224u: {return enamel(turboFinish(x,n,r,rim));}
        case 225u: {return enamel(sepiaSkin(x,n,r,rim));}
        case 227u: {return enamel(riderInk(x,n,r,rim));}
        case 228u: {return enamel(rollerGlaze(x,n,r,rim));}
        default: {}
    }
    let t=s.orbit.x;
    let band=0.671*r.x+0.737*r.y;
    let strip=pin(band-0.59-0.17*sin(t*0.127),0.098);
    let amber=pin(band+0.54,0.151);
    let gold=vec3f(1.48,0.621,0.079);
    let ice=vec3f(0.351,0.739,1.247);
    let flank=pin(r.z+0.22,0.139);
    let hood=0.051+0.21*max(r.y,0.)+0.029*r.z;
    let light=vec3f(hood)+ice*(2.02*strip+0.371*flank)+gold*(0.89*amber+0.31*flank);
    let edge=0.51+0.49*cos(vec3f(0.,2.091,4.188)+5.79*rim+1.48*r.y+0.74*x.local.z+1.4*s.chord.x);
    let luster=(0.043+0.37*x.aura+0.719*rim)*edge;
    let lamp=pin(dot(r,vec3f(-0.54,0.69,0.48))-1.,0.053);
    let sky=lamp*(0.39+0.417*s.feeling.z);
    var c=vec3f(0.);
    switch x.finish {
        case 0u: {c=vec3f(0.051,0.064,0.124)*light+0.147*luster+0.13*flank+0.274*sky;}
        case 1u: {c=gold*(light+0.197+0.233*x.aura)+0.573*strip+0.21*luster+sky;}
        case 2u: {c=vec3f(0.031,0.428,0.47)*light+0.336*luster+0.137*rim+0.437*sky;}
        case 3u: {c=vec3f(0.064,1.27,1.799)*(0.563+1.81*x.aura)+0.379*light;}
        case 4u: {c=vec3f(1.563,0.253,0.06)*(0.55+1.96*x.aura)+0.441*light;}
        case 5u: {
            let ray=x.local+0.24*r;
            let veil=sin(16.4*ray.z+7.2*ray.y+1.17*sin(19.*ray.x+0.37*t));
            let inclusion=pin(veil,0.216);
            let veins=pin(veil+0.11*cos(71.*ray.y+31.*ray.x),0.043);
            let void=pin(length(x.pos.xy),0.193);
            let fire=vec3f(0.114,0.79,1.76)*inclusion+gold*veins+edge*0.451;
            let bevel=pin(1.-abs(dot(normalize(x.local),n)),0.051);
            let split=pin(0.27*r.z+0.531*r.y+0.116,0.101);
            c=vec3f(0.271,0.087,0.473)*light+fire*(0.061+0.791*void+0.676*x.aura);
            c*=0.45+0.25*bevel+0.67*split;
            c+=0.517*strip+0.379*rim+sky+0.391*ice*split;
        }
        case 7u: {
            let uv=x.local.xz*vec2f(0.869565,1.0989);
            let radius=length(uv);
            let angle=atan2(uv.y,uv.x);
            let spines=sin(23.*angle+4.31*radius+1.41*sin(5.*angle+radius));
            let grain=cos(41.*angle+7.97*radius+1.87*sin(9.*angle-0.71*radius));
            let crosswave=cos(29.*radius-0.51*t+1.71*x.local.y+0.443*spines);
            let capillary=pin(grain+0.661*spines,0.163);
            let shell=vec3f(0.47,0.061,0.29);
            let shift=0.5+0.5*sin(7.11*radius+0.291*t+3.413*rim+2.04*x.aura);
            let mantle=mix(shell,vec3f(0.023,0.423,0.367),shift);
            let vein=0.13+0.071*grain+0.46*capillary+0.07*crosswave;
            let fire=vec3f(1.31,0.153,0.071)*pin(crosswave-0.683,0.19);
            c=mantle*(light+vein)+edge*(0.413*rim+0.21*vein);
            c+=(fire+0.71*edge)*(0.119+0.931*x.aura)*(0.281+vein);
            c+=0.41*sky+0.191*strip+0.511*gold*sq(rim);
        }
        case 8u: {
            // A moving star atlas lives in the unpleated coordinates so
            // the meridians meet again when the guards slide together.
            let p=x.local.xy;
            let d=p-vec2f(0.,0.997);
            let phi=atan2(d.y,d.x);
            let a=atan2(p.x,p.y);
            let radius=length(d);
            let h=sin(8.*phi+3.01*radius-0.15*t);
            let grid=pin(sin(19.1*radius+0.031*h+0.041*t),0.067);
            let cut=pin(h,0.093);
            let node=grid*cut;
            let halo=pin(radius-0.213,0.027)+pin(radius-0.241,0.007);
            let tide=sin(3.91*a+0.417*t+0.791*sin(8.41*radius));
            let eclipse=0.71+0.291*cos(1.3*t+0.487*h+2.11*a);
            let paint=mix(vec3f(0.027,0.061,0.271),vec3f(0.131,0.477,0.341),sq(tide));
            let ink=paint*(0.17+0.17*rim+0.613*light);
            let leaf=gold*(0.273*grid+0.173*cut+0.39*halo)*eclipse;
            let stars=ice*(0.77*node+0.39*grid*halo+0.173*cut*tide*tide);
            c=ink+(leaf+stars)*(0.73+0.871*s.lead.y+0.371*s.tone.z);
            c+=0.139*sky+vec3f(0.027,0.231,0.307)*pin(tide,0.13);
        }
        default: {c=vec3f(0.591,0.737,0.969)*light+0.6*luster;}
    }
    // Keep two stops of headroom for the glow pass.
    if x.air>0. {
        c=mix(c,vec3f(0.104,0.109,0.271),0.67*smoothstep(0.53,0.97,x.air));
        c*=0.201+0.431*pin(x.air-0.49,0.229);
        if x.finish==3u {
            c*=0.114+0.91*sky+0.329*strip+0.199*edge;
        }
    }
    if x.scene==23u {
        let jade=jadeStone();
        let crack=cos(89.*x.local.x+2.113*sin(65.*x.local.y));
        let veins=0.653+0.211*crack+0.17*cos(119.*x.local.y+0.71*crack);
        if x.finish==2u {
            let arc=sin(x.local.x*121.+0.317*cos(37.*x.local.z)+2.*sin(x.local.y*131.));
            let scales=pin(arc-0.621,0.321);
            c=jade.jade*(0.093+0.59*light*veins)+0.31*luster+0.31*jade.gilt*rim;
            c+=jade.gilt*sq(veins)*scales*0.29;
        }
        if x.finish==1u {
            c=jade.gilt*(0.157+0.371*veins+light*0.677)+0.379*strip+0.39*sky;
        }
        if x.finish==3u {
            let iris=x.local.xy-vec2f(0.184,0.057);
            let rays=0.681+0.317*sin(27.*atan2(iris.y,iris.x)+0.731*t);
            let radius=length(iris*vec2f(0.91,1.));
            let ring=pin(radius-0.043,0.0041);
            let depth=smoothstep(0.011,0.031,radius)*(1.-smoothstep(0.043,0.059,radius));
            let highlight=pin(length(iris-vec2f(0.021,0.019)),0.0061);
            c=jade.fire*(0.817*ring+0.079+rays*depth*(0.631+0.611*x.aura));
            c+=jade.gilt*0.23*ring+0.317*sky+vec3f(2.31)*highlight;
        }
        if x.finish==0u {c*=0.33;}
    }
    if x.scene==12u {
        if x.finish==0u {
            let ridge=pin(abs(x.local.x)-0.039-0.071*x.local.y,0.017);
            c=0.711*c+ridge*ice*0.391+gold*(0.073+0.219*rim);
        }
        if x.finish==1u {c*=0.613+0.413*x.aura;}
    }
    if x.scene==30u {
        if x.finish==5u && x.local.y<0. {
            let rings=sin(53.*x.local.y-11.13*abs(x.local.x));
            let pearl=vec3f(0.791,0.517,0.313)+0.341*edge;
            c=pearl*(0.151+0.091*rings+0.71*light+rim*0.173)+0.317*sky;
        }
        if x.finish==1u {c*=0.563+0.511*x.aura;}
    }
    if x.scene==75u {
        let wave=sin(57.*x.local.x+3.19*sin(39.*x.local.y)+1.19*sin(31.*x.local.z));
        let glint=pin(wave-0.817,0.27);
        let enamel=mix(vec3f(0.039,0.191,0.467),vec3f(0.037,0.639,0.617),rim);
        if x.finish==2u {
            c=(0.793*light+0.137*edge+glint*(0.193+0.289*x.aura))*enamel+0.149*sky;
        }
        if x.finish==1u {
            c=c*(0.517+0.143*wave+0.127*x.aura)+rim*ice*0.591;
        }
        if x.finish==5u {c+=ice*glint*sq(x.aura);}
        if x.finish==3u {c*=0.417+0.721*x.aura;}
    }
    if x.scene==80u {c=khepriInlay(x,c,rim,r);}
    if x.scene==72u && x.finish==5u {c=hourDust(x,light,rim,edge);}
    if x.scene==71u {
        if x.finish==2u {c=motherOfPearl(x.local,r,rim,light,x.aura);}
        if x.finish==6u {c*=vec3f(0.319,0.347,0.571)+0.411*x.aura;}
    }
    if x.scene==68u {
        let depth=length(x.local.xy);
        let shade=0.37+0.24*sq(sin(2.171*depth-0.37*t))+0.137*rim;
        c*=shade+0.339*x.aura;
        if x.finish==3u {
            // Recessed glass catches very little light until its note sounds.
            c*=0.11+1.77*x.aura;
            c+=gold*sq(x.aura)+vec3f(0.041,0.071,0.213)*strip;
        }
    }
    if x.scene==85u {c=hartGilt(x,c,rim,r);}
    if x.scene==88u {c=offeringSkin(x,c,rim,r);}
    if x.scene==92u {c=hypnosPatina(x,c,rim,r);}
    if x.scene==95u {c=zephyrPearl(x,c,rim);}
    if x.scene==96u {c=villarceauGilt(x,c,rim,r);}
    if x.scene==97u {c=minoPatina(x,c,rim,r);}
    if x.scene==101u {c=pagodaGlaze(x,c,rim,r);}
    if x.scene==103u {c=odoWings(x,c,rim,r);}
    if x.scene==106u {c=radioGlass(x,c,rim,r);}
    if x.scene==109u {c=musicBrass(x,c,rim,r);}
    if x.scene==112u {c=bloodGlass(x,c,rim,r);}
    if x.scene==113u {c=pilgrimGilt(x,c,rim,r);}
    let film=x.scene==103u && x.finish==5u;
    let alpha=select(1.-smoothstep(0.843,0.996,x.air),0.611+0.369*rim,film);
    return enamel(c)*alpha;
}

fn projectedSample(uv:vec2f,id:u32)->vec4f {
    let layer=select(1,0,id==u32(min(s.chapter.x,s.chapter.y)));
    let d=vec2f(0.439)/vec2f(textureDimensions(projections));
    return 0.25*(textureSampleLevel(projections,tileGrid,uv+d,layer,0.)+
        textureSampleLevel(projections,tileGrid,uv-d,layer,0.)+
        textureSampleLevel(projections,tileGrid,uv+vec2f(d.x,-d.y),layer,0.)+
        textureSampleLevel(projections,tileGrid,uv+vec2f(-d.x,d.y),layer,0.));
}

fn inlay(p:vec2f,id:u32,bg:vec3f)->vec3f {
    let uv=p*vec2f(0.5,-0.5)/PLATE+0.5;
    if any(uv<=vec2f(0.)) || any(uv>=vec2f(1.)) {return bg;}
    let sample=projectedSample(uv,id);
    let lit=bg*(1.-sample.a)+4.*sample.rgb*sample.rgb/max(sample.a,0.001);
    let edge=max(abs(uv.x-0.5),abs(uv.y-0.5));
    return mix(lit,bg,smoothstep(0.456,0.498,edge));
}
