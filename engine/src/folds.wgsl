// The current spectrum and its history form one continuous, two-sided surface.
// x sweeps from high frequencies through the bass to high frequencies again.
// z runs away from the live rim through roughly four seconds of audio.
// Coordinates here are in the same space as the luminous material.
struct Fold {
    xy: vec2f,
    depth: f32,
    hue: f32,
}

// A tight projection can hide the attack of a very quiet new note.
// Open the first part of its travel, keeping the exact zero and a
// limited displacement on strong sustained tones.
fn flexNote(pressure:f32)->f32 {
    return pressure+0.042*pressure/(0.031+max(pressure,0.));
}

fn foldShape(id: u32, x: f32, z: f32, pressure: f32) -> Fold {
    let t = s.orbit.x;
    let u = abs(x);
    let side = sign(x);
    let beat = s.chapter.w;
    let breath = s.feeling.w;
    let radiant = s.style.x;
    let swell = sin(PI*z);
    let drag = 1.-z;
    let free = sin(PI*u);
    let theta = PI*x;
    let pulse = pressure*(0.83+0.21*drag);
    // A single long switch can lose the incoming contour on software
    // Vulkan. Bound each table so both sides follow the same curve.
    if id>=192u {return foldShape192(id,x,z,pulse);}
    if id>=128u {return foldShape128(id,x,z,pulse);}
    if id>=64u {return foldShape64(id,x,z,pulse);}
    switch id {
        case 0u: {return seraphFold(x,z,pulse);}
        case 1u: {
            // Spiral corolla threading the enamel tunnel.
            let rot = -0.086*t+0.27*sin(0.34*t)+1.28*z;
            let flair = cos(7.*theta+3.*z+0.39*t);
            let radius = (0.82-0.61*z)*(1.+(0.12+0.115*radiant)*flair);
            let r = radius+0.063*beat+pulse*(0.84-0.32*z);
            let phi = theta+rot+0.18*sin(3.*theta+0.31*t)*swell;
            let xy = vec2f(cos(phi), sin(phi))*r;
            return Fold(xy,0.61+0.39*flair,1.36+2.3*u-3.8*z+0.41*flair);
        }
        case 2u: {return quasarFold(x,z,pulse);}
        case 3u: {
            let tt=t*0.82;
            let bell=bellPose(tt,0.);
            let arc=theta-0.5*PI;
            let lip=vec2f(cos(arc),sin(arc));
            let moon=PI*min(u,1.-u)*side;
            let spread=lip.x*(bell.span+0.162*pulse+0.12*z);
            let motion=sin(tt*1.16-5.3*z+2.21*lip.x)*z;
            let y=bellEdge(bell,tt,moon,lip.y)+(lip.y*0.26-1.09)*z+0.105*swell*sin(7.*arc);
            let edge=y-pulse*(0.64-0.32*lip.y);
            let silk=vec2f(spread+0.19*motion+0.12*lip.y*motion*radiant,edge);
            return Fold(bellPoint(bell,tt,silk),0.61-0.37*lip.y,0.44+2.2*u+0.27*lip.y+1.9*z);
        }
        case 4u: {return lotusFold(theta,z,pulse);}
        case 5u: {
            // The upper and lower lids of a dreaming eye.
            let tt=t*0.57;
            let lens=0.57+0.061*sin(0.78*tt)-0.052*breath-0.025*beat;
            let sideweight=sin(theta-PI*0.5);
            let axis=cos(theta-PI*0.5);
            let edge=axis*sqrt(max(0.,0.84*0.84-lens*lens));
            let rim=sqrt(max(0.,0.84*0.84-edge*edge))-lens;
            let flap=1.26+0.91*z+0.12*radiant*swell*cos(4.*theta+0.24*t);
            let dx=edge*flap;
            let dy=sign(sideweight)*rim*(flap+0.68*z)-0.031*sin(abs(dx)*4.-0.41*tt);
            let xy=vec2f(dx,dy)+vec2f(axis,sideweight)*pulse*0.67;
            return Fold(turn(xy+vec2f(0.,0.042),-0.15*sin(0.39*tt)),0.73+0.27*sideweight,3.5*u-0.49+1.8*z);
        }
        case 13u: {
            let shape=flightContour(x,z,pulse);
            let fade = (0.069+0.159*smoothstep(0.046,0.129,u))*(1.-smoothstep(0.,0.11,z))+0.79*smoothstep(0.117,0.241,u);
            let depth=(0.51+0.27*free+0.159*curlWing(u))*fade;
            return Fold(shape,depth,1.36+3.4*u+1.14*z+0.71*side);
        }
        case 15u: {return atlasFold(x,z,pulse);}
        case 16u: {return myceliumFold(x,z,pulse);}
        case 17u: {return strixFold(x,z,pulse);}
        case 18u: {return orreryFold(x,z,pulse);}
        case 19u: {return koiFold(x,z,pulse);}
        case 20u: {return vesperFold(x,z,pulse);}
        case 21u: {return mercuryFold(x,z,pulse);}
        case 22u: {return breakerFold(x,z,pulse);}
        case 23u: {return galaxyFold(x,z,pulse);}
        case 24u: {return lunaFold(x,z,pulse);}
        case 25u: {return stillpointFold(x,z,pulse);}
        case 26u: {return juliaFold(x,z,pulse);}
        case 27u: {return neonFold(x,z,pulse);}
        case 28u: {return dracoFold(x,z,pulse);}
        case 29u: {return helixFold(x,z,pulse);}
        case 30u: {return plumeFold(x,z,pulse);}
        case 31u: {return divinerFold(x,z,pulse);}
        case 32u: {return facetFold(x,z,pulse);}
        case 33u: {return mirageFold(x,z,pulse);}
        case 34u: {return labyrinthFold(x,z,pulse);}
        case 35u: {return majesticFold(x,z,pulse);}
        case 36u: {return leviathanFold(x,z,pulse);}
        case 37u: {return arborFold(x,z,flexNote(pulse));}
        case 38u: {return citadelFold(x,z,flexNote(pulse));}
        case 39u: {return coronaFold(x,z,pulse);}
        case 41u: {return synapseFold(x,z,flexNote(pulse));}
        case 42u: {return opalFold(x,z,flexNote(pulse));}
        case 43u: {return mirrorFold(x,z,pulse);}
        case 44u: {return pumaFold(x,z,flexNote(pulse));}
        case 45u: {return chladniFold(x,z,pulse);}
        case 46u: {return grottoFold(x,z,flexNote(pulse));}
        case 48u: {return paperflightFold(x,z,flexNote(pulse));}
        case 49u: {return switchyardFold(x,z,flexNote(pulse));}
        case 50u: {return barqueFold(x,z,flexNote(pulse));}
        case 51u: {return counterflowFold(x,z,flexNote(pulse));}
        case 52u: {return wisteriaFold(x,z,flexNote(pulse));}
        case 53u: {return pendulumFold(x,z,flexNote(pulse));}
        case 54u: {return tidepoolFold(x,z,flexNote(pulse));}
        case 55u: {return arcadeFold(x,z,flexNote(pulse));}
        case 56u: {return bismuthFold(x,z,flexNote(pulse));}
        case 57u: {return mantaFold(x,z,flexNote(pulse));}
        case 58u: {return voltageFold(x,z,flexNote(pulse));}
        case 59u: {return cassiniFold(x,z,flexNote(pulse));}
        case 60u: {return beaconFold(x,z,flexNote(pulse));}
        case 61u: {return ferrofluidFold(x,z,flexNote(pulse));}
        case 62u: {return damaskFold(x,z,flexNote(pulse));}
        case 63u: {return slipstreamFold(x,z,flexNote(pulse));}
        default: {
            // Flow through the pigment with a tilted double curl.
            let tt=t*0.374;
            let x1=x*1.89;
            let rise=0.183*sin(2.8*x1+0.81*tt)+0.071*sin(4.1*x1-1.09*tt);
            let angle=1.01*tt+3.27*x1+3.72*z;
            let spiral=vec2f(cos(angle),sin(angle));
            let p=vec2f(x1,rise+0.29*cos(2.77*x-0.71*tt));
            let xy=p+spiral*((0.22+0.1*radiant)*free+0.42*z+pulse);
            return Fold(xy,0.7+0.295*spiral.y,2.71*x-0.24+2.2*z);
        }
    }
}
fn foldShape64(id:u32,x:f32,z:f32,pulse:f32)->Fold {
    switch id {
        case 64u: {return reliquaryFold(x,z,flexNote(pulse));}
        case 65u: {return strataFold(x,z,flexNote(pulse));}
        case 66u: {return borealisFold(x,z,flexNote(pulse));}
        case 67u: {return rillFold(x,z,flexNote(pulse));}
        case 68u: {return palmetteFold(x,z,flexNote(pulse));}
        case 69u: {return haloclineFold(x,z,flexNote(pulse));}
        case 70u: {return reversibleFold(x,z,flexNote(pulse));}
        case 71u: {return antiphonFold(x,z,flexNote(pulse));}
        case 72u: {return redshiftFold(x,z,flexNote(pulse));}
        case 73u: {return lanternFold(x,z,flexNote(pulse));}
        case 74u: {return inkfallFold(x,z,flexNote(pulse));}
        case 75u: {return harmonographFold(x,z,flexNote(pulse));}
        case 76u: {return chambersFold(x,z,flexNote(pulse));}
        case 77u: {return sandglassFold(x,z,flexNote(pulse));}
        case 78u: {return fathomFold(x,z,flexNote(pulse));}
        case 79u: {return knotworkFold(x,z,flexNote(pulse));}
        case 80u: {return scorpioFold(x,z,flexNote(pulse));}
        case 81u: {return siderealFold(x,z,flexNote(pulse));}
        case 82u: {return confluenceFold(x,z,flexNote(pulse));}
        case 83u: {return undertowFold(x,z,flexNote(pulse));}
        case 84u: {return skyfallFold(x,z,flexNote(pulse));}
        case 85u: {return khepriFold(x,z,flexNote(pulse));}
        case 86u: {return stepwellFold(x,z,flexNote(pulse));}
        case 87u: {return octaveFold(x,z,flexNote(pulse));}
        case 88u: {return sumiFold(x,z,flexNote(pulse));}
        case 89u: {return thunderheadFold(x,z,flexNote(pulse));}
        case 90u: {return hartFold(x,z,flexNote(pulse));}
        case 91u: {return cascadeFold(x,z,flexNote(pulse));}
        case 92u: {return paradoxFold(x,z,flexNote(pulse));}
        case 93u: {return offeringFold(x,z,flexNote(pulse));}
        case 94u: {return starlingFold(x,z,flexNote(pulse));}
        case 95u: {return geodeFold(x,z,flexNote(pulse));}
        case 96u: {return argusFold(x,z,flexNote(pulse));}
        case 97u: {return hypnosFold(x,z,flexNote(pulse));}
        case 98u: {return iridescenceFold(x,z,flexNote(pulse));}
        case 99u: {return calderaFold(x,z,flexNote(pulse));}
        case 100u: {return zephyrFold(x,z,flexNote(pulse));}
        case 101u: {return villarceauFold(x,z,flexNote(pulse));}
        case 102u: {return minogameFold(x,z,flexNote(pulse));}
        case 103u: {return foxfireFold(x,z,flexNote(pulse));}
        case 104u: {return aureoleFold(x,z,flexNote(pulse));}
        case 105u: {return attractorFold(x,z,flexNote(pulse));}
        case 106u: {return pagodaFold(x,z,flexNote(pulse));}
        case 107u: {return babelFold(x,z,flexNote(pulse));}
        case 108u: {return odonataFold(x,z,flexNote(pulse));}
        case 109u: {return siroccoFold(x,z,flexNote(pulse));}
        case 110u: {return tempestFold(x,z,flexNote(pulse));}
        case 111u: {return radiolariaFold(x,z,flexNote(pulse));}
        case 112u: {return tesseraeFold(x,z,flexNote(pulse));}
        case 113u: {return hanabiFold(x,z,flexNote(pulse));}
        case 114u: {return musicboxFold(x,z,flexNote(pulse));}
        case 115u: {return faradayFold(x,z,flexNote(pulse));}
        case 116u: {return glacierFold(x,z,flexNote(pulse));}
        case 117u: {return chiropteraFold(x,z,flexNote(pulse));}
        case 118u: {return walkerFold(x,z,flexNote(pulse));}
        case 119u: {return leapfrogFold(x,z,flexNote(pulse));}
        case 120u: {return dionaeaFold(x,z,flexNote(pulse));}
        case 121u: {return redwoodFold(x,z,flexNote(pulse));}
        case 122u: {return systoleFold(x,z,flexNote(pulse));}
        case 123u: {return organFold(x,z,flexNote(pulse));}
        case 124u: {return scintillaFold(x,z,flexNote(pulse));}
        case 125u: {return whirlFold(x,z,flexNote(pulse));}
        case 126u: {return habitatFold(x,z,flexNote(pulse));}
        case 127u: {return vinylFold(x,z,flexNote(pulse));}
        default: {return Fold(vec2f(0.),0.,0.);}
    }
}
fn foldShape128(id:u32,x:f32,z:f32,pulse:f32)->Fold {
    switch id {
        case 128u: {return hippocampusFold(x,z,flexNote(pulse));}
        case 129u: {return parhelionFold(x,z,flexNote(pulse));}
        case 130u: {return ascentFold(x,z,flexNote(pulse));}
        case 131u: {return harlequinFold(x,z,flexNote(pulse));}
        case 132u: {return mementoFold(x,z,flexNote(pulse));}
        case 133u: {return actiniaFold(x,z,flexNote(pulse));}
        case 134u: {return ariadneFold(x,z,flexNote(pulse));}
        case 135u: {return aerostatFold(x,z,flexNote(pulse));}
        case 136u: {return plasmaFold(x,z,flexNote(pulse));}
        case 137u: {return ophanimFold(x,z,flexNote(pulse));}
        case 138u: {return prominenceFold(x,z,flexNote(pulse));}
        case 139u: {return cenoteFold(x,z,flexNote(pulse));}
        case 140u: {return rosetteFold(x,z,flexNote(pulse));}
        case 141u: {return oxbowFold(x,z,flexNote(pulse));}
        case 142u: {return sarusFold(x,z,flexNote(pulse));}
        case 143u: {return lenticularFold(x,z,flexNote(pulse));}
        case 144u: {return pappusFold(x,z,flexNote(pulse));}
        case 145u: {return noctilucaFold(x,z,flexNote(pulse));}
        case 146u: {return janusFold(x,z,flexNote(pulse));}
        case 147u: {return monsoonFold(x,z,flexNote(pulse));}
        case 148u: {return rimeFold(x,z,flexNote(pulse));}
        case 149u: {return parallaxFold(x,z,flexNote(pulse));}
        case 150u: {return blackwaterFold(x,z,flexNote(pulse));}
        case 151u: {return caravanFold(x,z,flexNote(pulse));}
        case 152u: {return millefioriFold(x,z,flexNote(pulse));}
        case 153u: {return cordilleraFold(x,z,flexNote(pulse));}
        case 154u: {return vernationFold(x,z,flexNote(pulse));}
        case 155u: {return tachyonFold(x,z,flexNote(pulse));}
        case 156u: {return moiraiFold(x,z,flexNote(pulse));}
        case 157u: {return skybridgeFold(x,z,flexNote(pulse));}
        case 158u: {return siphonophoreFold(x,z,flexNote(pulse));}
        case 159u: {return limelightFold(x,z,flexNote(pulse));}
        case 160u: {return anubisFold(x,z,flexNote(pulse));}
        case 161u: {return chromatogramFold(x,z,flexNote(pulse));}
        case 162u: {return karstFold(x,z,flexNote(pulse));}
        case 163u: {return counterphaseFold(x,z,flexNote(pulse));}
        case 164u: {return alkahestFold(x,z,flexNote(pulse));}
        case 165u: {return shoalFold(x,z,flexNote(pulse));}
        case 166u: {return myriapodFold(x,z,flexNote(pulse));}
        case 167u: {return dichroicFold(x,z,flexNote(pulse));}
        case 168u: {return windhorseFold(x,z,flexNote(pulse));}
        case 169u: {return hypostyleFold(x,z,flexNote(pulse));}
        case 170u: {return dewpointFold(x,z,flexNote(pulse));}
        case 171u: {return rasterFold(x,z,flexNote(pulse));}
        case 172u: {return salinasFold(x,z,flexNote(pulse));}
        case 173u: {return thalassaFold(x,z,flexNote(pulse));}
        case 174u: {return triskelionFold(x,z,flexNote(pulse));}
        case 175u: {return bengalFold(x,z,flexNote(pulse));}
        case 176u: {return wayfinderFold(x,z,flexNote(pulse));}
        case 177u: {return azimuthFold(x,z,flexNote(pulse));}
        case 178u: {return sarabandeFold(x,z,flexNote(pulse));}
        case 179u: {return cataractFold(x,z,flexNote(pulse));}
        case 180u: {return interlockFold(x,z,flexNote(pulse));}
        case 181u: {return psalteryFold(x,z,flexNote(pulse));}
        case 182u: {return lamassuFold(x,z,flexNote(pulse));}
        case 183u: {return kintsugiFold(x,z,flexNote(pulse));}
        case 184u: {return votiveFold(x,z,flexNote(pulse));}
        case 185u: {return phospheneFold(x,z,flexNote(pulse));}
        case 186u: {return orchidFold(x,z,flexNote(pulse));}
        case 187u: {return umbraFold(x,z,flexNote(pulse));}
        case 188u: {return liftoffFold(x,z,flexNote(pulse));}
        case 189u: {return odeonFold(x,z,flexNote(pulse));}
        case 190u: {return isochronFold(x,z,flexNote(pulse));}
        case 191u: {return chameleonFold(x,z,flexNote(pulse));}
        default: {return Fold(vec2f(0.),0.,0.);}
    }
}
fn foldShape192(id:u32,x:f32,z:f32,pulse:f32)->Fold {
    switch id {
        case 192u: {return ebruFold(x,z,flexNote(pulse));}
        case 193u: {return interchangeFold(x,z,flexNote(pulse));}
        case 194u: {return basaltFold(x,z,flexNote(pulse));}
        case 195u: {return kelirFold(x,z,flexNote(pulse));}
        case 196u: {return cantorFold(x,z,flexNote(pulse));}
        case 197u: {return palimpsestFold(x,z,flexNote(pulse));}
        case 198u: {return cadenzaFold(x,z,flexNote(pulse));}
        case 199u: {return foundryFold(x,z,flexNote(pulse));}
        case 200u: {return tenementFold(x,z,flexNote(pulse));}
        case 201u: {return alpenglowFold(x,z,flexNote(pulse));}
        case 202u: {return zoetropeFold(x,z,flexNote(pulse));}
        case 203u: {return anamorphFold(x,z,flexNote(pulse));}
        case 204u: {return belfryFold(x,z,flexNote(pulse));}
        case 205u: {return jacquardFold(x,z,flexNote(pulse));}
        case 206u: {return mantisFold(x,z,flexNote(pulse));}
        case 207u: {return theiaFold(x,z,flexNote(pulse));}
        case 208u: {return flotillaFold(x,z,flexNote(pulse));}
        case 209u: {return helianthusFold(x,z,flexNote(pulse));}
        case 210u: {return polderFold(x,z,flexNote(pulse));}
        case 211u: {return afterturnFold(x,z,flexNote(pulse));}
        case 212u: {return attaFold(x,z,flexNote(pulse));}
        case 213u: {return alembicFold(x,z,flexNote(pulse));}
        case 214u: {return pelagosFold(x,z,flexNote(pulse));}
        case 215u: {return doubletFold(x,z,flexNote(pulse));}
        case 216u: {return accretionFold(x,z,flexNote(pulse));}
        case 217u: {return interferometerFold(x,z,flexNote(pulse));}
        case 218u: {return najaFold(x,z,flexNote(pulse));}
        case 219u: {return lierneFold(x,z,flexNote(pulse));}
        case 220u: {return ignitionFold(x,z,flexNote(pulse));}
        case 221u: {return talbotFold(x,z,flexNote(pulse));}
        case 222u: {return toriiFold(x,z,flexNote(pulse));}
        case 223u: {return kaleidocycleFold(x,z,flexNote(pulse));}
        case 224u: {return tyrantFold(x,z,flexNote(pulse));}
        case 225u: {return gerrisFold(x,z,flexNote(pulse));}
        case 226u: {return thermalFold(x,z,flexNote(pulse));}
        case 227u: {return ouchiFold(x,z,flexNote(pulse));}
        case 228u: {return chankilloFold(x,z,flexNote(pulse));}
        case 229u: {return turbofanFold(x,z,flexNote(pulse));}
        case 230u: {return sepiaFold(x,z,flexNote(pulse));}
        case 231u: {return karmanFold(x,z,flexNote(pulse));}
        case 232u: {return velodromeFold(x,z,flexNote(pulse));}
        case 233u: {return anabasisFold(x,z,flexNote(pulse));}
        default: {return Fold(vec2f(0.),0.,0.);}
    }
}

// The voice leaves a concentrated highlight in the actual bands occupied
// by its fundamental and upper partials. Evaluate each timestamp before
// interpolation so an octave leap does not invent a swept intermediate note.
fn sing(note:vec4f,q:f32,level:f32)->vec2f {
    let x=q-note.x;
    let widen=1.+0.41*abs(note.z)+0.38*note.w;
    let root=pin(x,0.014*widen);
    let over=0.81*pin(x-0.11039,0.012*widen)+0.72*pin(x-0.17495,0.011*widen)
            +0.46*pin(x-0.22078,0.009*widen)+0.32*pin(x-0.25632,0.008*widen);
    let pulse=smoothstep(0.082,0.73,note.y)*(0.71+0.34*note.y);
    let sounded=smoothstep(0.015,0.64,level);
    return pulse*vec2f(root*(0.36+0.64*sounded),over*sounded)*(0.83+0.54*note.w);
}

fn singing(q:f32,age:f32,level:f32)->vec2f {
    if age<=0. {return sing(bands.rows[0].pitch,q,level);}
    let t=clamp(age+1.-s.transport.y,0.,238.);
    let a=sing(bands.rows[u32(row(i32(t)))].pitch,q,level);
    let b=sing(bands.rows[u32(row(i32(t)+1))].pitch,q,level);
    return mix(a,b,fract(t));
}

fn songMetal(brilliance:f32)->vec3f {
    return mix(vec3f(1.94,0.57,0.124),vec3f(0.41,1.55,1.83),satur(brilliance));
}

// Map the physical centre frequency of this FFT slice onto the folded
// pitch profile. The degree is continuous across B/C and across octaves.
fn bandNote(u:f32)->f32 {
    return 23.623683+109.62851*(u*127.+0.5)/128.;
}
fn degree(u:f32)->f32 {
    return pitchLight(bandNote(u));
}
fn pitchLight(pitch:f32)->f32 {
    let index=u32(pitch)%12u;
    let next=(index+1u)%12u;
    let first=s.notes[index/4u][index%4u];
    let second=s.notes[next/4u][next%4u];
    return mix(first,second,smoothstep(0.13,0.87,fract(pitch)));
}
// Real impacts travel across the fabric in two dimensions. Each of the
// lanes can sustain four overlapping waves, with a lifetime just below
// four times its minimum inter-onset interval. A new stroke never cuts
// off the tail of the previous one.
fn fronts(i:u32,d:vec4f,width:f32,span:f32)->vec4f {
    let age=s.marks[i]/span;
    let phase=(age-d)/width;
    let wave=max(vec4f(0.),1.-phase*phase);
    let fall=1.-smoothstep(vec4f(0.136),vec4f(1.),age);
    // The line already moves at the first hop. Roll the broader secondary
    // wash onto the glass over two frames, particularly on overlapping coils.
    let onset=select(0.19,0.53,i==4u);
    let opening=onset+(1.-onset)*smoothstep(vec4f(0.),vec4f(0.042),s.marks[i]);
    return s.marks[i+1u]*opening*fall*wave*wave;
}
fn front(i:u32,d:vec4f,width:f32,span:f32,side:f32)->f32{
    return dot(fronts(i,d,width,span),1.+s.side[i/2u]*side);
}
// Split the moving fronts into total energy and signed stereo energy.
// The fold bends before its position on the screen is known. Colour
// and width follow its final position, even when the two wings cross.
struct Strokes { energy:vec3f, balance:vec3f }
fn strokes(x:f32,z:f32)->Strokes {
    let q=abs(x);
    let root=0.091+0.077*s.tone.x;
    let thump=length(vec2f(0.81*(q-root),0.89*z));
    let crack=abs(q-0.61)*1.28+0.73*z;
    // A high strike splits into two fronts around its own measured
    // frequency. Starting at the mesh seam hides the initial impact.
    let glint=abs(s.glint-q)*2.24+1.13*z;
    let a=fronts(0u,vec4f(thump),0.31,0.407);
    let b=fronts(2u,vec4f(crack),0.181,0.318);
    let c=fronts(4u,glint,0.244,0.221);
    let full=vec4f(1.);
    let energy=vec3f(dot(a,full),dot(b,full),dot(c,full));
    let pan=vec3f(dot(a,s.side[0]),dot(b,s.side[1]),dot(c,s.side[2]));
    return Strokes(energy*s.transport.w,pan*s.transport.w);
}
fn speaker(pos:vec2f)->f32 {
    return clamp(3.31*pos.x*s.view.x/min(s.view.x,s.view.y),-1.,1.);
}
// The live FFT itself forms a temporary hinge between two instruments.
// Each hinge keeps all frequencies in order on both stereo wings.
fn crossingShape(x:f32,z:f32,pressure:f32,t:f32,phase:f32)->vec2f {
    let angle=s.variant.w;
    let family=u32(s.variant.z);
    let u=PI*x;
    let sweep=0.94*(phase-0.5);
    let angle2=sign(angle)*sweep;
    let bright=pressure*(1.16-0.18*z);
    let taper=1.-0.63*z;
    let a=u+angle2-0.94*z;
    let d=vec2f(cos(a),sin(a));
    var path=vec2f(0.);
    if family==0u {
        // Run the two channels up either side of the flower. Invert
        // the fluting on the opening so the two rims curl together.
        let petals=select(5.,7.,abs(angle)>0.54);
        let az=u-0.5*PI+angle2+0.23*sin(2.*u-0.371*t+3.17*z);
        let p=petals*(az-angle);
        let rib=1.+0.246*cos(p-t*0.39)+0.037*cos(2.*p+0.24*t);
        let ray=(0.62+0.57*bright+0.21*sweep+0.027*z)/rib;
        path=vec2f(1.279*cos(az),sin(az))*ray*taper;
    }else if family==1u {
        let q=sin(0.5*u);
        let arch=cos(0.5*u);
        let p=1.58*q*(1.-0.47*z);
        let wave=0.187*sin(3.6*p+t*0.77)+0.071*sin(8.7*p-0.39*t);
        path=turn(vec2f(p,-0.61*wave+arch*(bright+0.28*cos(3.61*p+3.3*z+0.47*t)+0.29*s.melody.x)-0.45*z),-angle*0.52);
    }else if family==2u {
        let spiral=sin(3.*u-0.55*t+4.1*z);
        let ray=0.651+0.182*spiral+bright;
        let theta=a+sign(angle)*(1.4*spiral+z+0.22*t);
        path=vec2f(1.27*cos(theta),sin(theta))*ray*taper;
    }else if family==3u {
        let reach=0.74+bright;
        let oct=sin(u);
        let v=vec2f(sweep*0.87+0.57*sin(2.*u+3.5*z+0.46*t)*reach,1.24*oct*reach);
        path=turn(v,-angle*0.81)*taper;
    }else if family==4u {
        let diamond=0.19*abs(cos(4.*a-1.64*z));
        path=d*taper*(0.568+diamond+bright+0.41*sweep);
    }else if family==5u{
        let star=0.91+0.116*sin(4.*a+0.217*t)+bright-0.27*sweep;
        path=turn(vec2f(1.17*sin(a),0.585*sin(2.*a)),0.41*angle-z)*star*taper;
    }else if family==6u{
        // A chord of upright reeds joined by a continuous travelling edge.
        let col=sin(6.*u+0.53*t-2.19*z);
        let rise=col*(0.33+bright)+0.89*sweep;
        path=turn(vec2f(1.11*x,rise+0.133*sin(3.*u-2.91*z)),-0.61*angle)*taper;
    }else if family==7u{
        let arc=u*2.-1.713*z+0.21*t;
        let e=0.657+0.267*x+0.106*sin(3.*u-0.89*t)+bright;
        path=vec2f(1.26*cos(arc),sin(arc))*e*taper;
    }else if family==8u{
        let v=sin(3.*u+3.6*z+0.177*t);
        let q=0.781+0.17*cos(2.*u-t*0.327)+bright;
        path=turn(vec2f(1.226*sin(u),v*0.579),angle*0.377+0.319*z)*q*taper;
    }else if family==9u{
        let theta=angle-0.17*t+sign(angle)*(0.571*x+2.39*sweep)-1.61*z;
        let vane=vec2f(cos(theta),sin(theta));
        path=vane*sin(u)*(1.17+bright)*taper;
    }else if family==10u{
        let tooth=abs(fract(3.11*x+0.183*sin(t*0.39))-0.5)-0.25;
        let v=vec2f((tooth*1.01+bright+0.47*sweep)*sign(angle),x);
        path=turn(v,-angle*0.61+0.31*z)*taper;
    }else if family==11u {
        let offset=sin(3.31*u-1.31*z+0.371*t);
        let brush=0.241*sin(1.13*u+0.33*t+2.*z)+0.163*offset;
        path=turn(vec2f(1.31*x,brush+bright-0.311*z+0.81*sweep),-angle*0.61);
    }else if family==12u {
        let ears=0.42+0.21*s.stereo.y;
        let looped=vec2f(2.*ears*sin(u),0.49*sin(2.*u+0.67*z));
        path=turn(looped*(1.+bright+0.34*sweep)*taper,-0.61*angle);
    }else{
        let coil=0.61+0.37*x+bright+0.26*sweep;
        let theta=2.*u-sign(angle)*(0.72*log(max(0.1,coil))+0.09*t)-1.38*z;
        path=vec2f(cos(theta),sin(theta))*coil*taper;
    }
    return path;
}

// A broad, pitched plane curls back into paired wings. Both projections
// share the live ridge and the same spectrum history down the cloth.
fn spectrumSheet(x:f32,z:f32,pressure:f32,broad:f32)->vec3f {
    let t=s.orbit.x;
    let q=abs(x);
    let wing=s.sheet.y;
    let twist=s.sheet.z;
    let sweep=0.45*t-4.2*z;
    let billow=sin(5.4*q+sweep+0.48*sin(3.7*x+0.39*t));
    let roll=cos(9.1*q-0.71*t+3.2*z);
    let crest=(0.93*pressure+0.16*broad)*(1.-0.37*z);
    let span=1.04-0.34*z+0.12*billow*z;
    let pleat=sin(6.1*x+1.6*z+0.37*t);
    let plane=vec2f(x*span+0.19*(z-0.36)*twist,
        -0.46+0.87*z+0.21*billow+0.091*roll+crest+0.16*x*s.sheet.w+0.53*twist*pleat*(z-0.4));
    let theta=PI*q+sin(PI*q)*(0.63*twist+0.86*z-0.32);
    let fan=vec2f(sign(x)*sin(theta),-cos(theta));
    let lobes=cos(5.*theta+2.4*z-0.53*t);
    let radius=(0.54+0.17*lobes+0.11*roll+0.87*crest)*(1.-0.61*z);
    let feather=fan*radius+vec2f(0.31*sin(PI*x),0.21*billow+0.26*(z-0.5));
    let shape=mix(plane,feather,wing);
    let depth=0.51-z+0.17*billow+0.23*crest;
    // Bank the whole fabric, including its receding edge. Compress only
    // the outer folds to leave room for bass recoil and stereo drift.
    let bank=0.23*s.sheet.w+0.12*s.poise.x;
    let projected=center()*0.62+turn(shape,bank)*(1.+0.18*depth);
    let over=max(abs(projected)-0.69,vec2f(0.));
    let fitted=projected-sign(projected)*over*over/(0.29+over);
    return vec3f(fitted,depth);
}

// An open sheet can be sewn to the moving object instead of flattening
// it. Keep the live edge on the silhouette and let its history billow.
fn seamMount(id:u32)->vec3f {
    switch id {
        case 44u: {return vec3f(1.,0.,-0.53);}
        case 13u,14u,47u: {return vec3f(0.881,0.,0.781);}
        case 17u,35u,85u: {return vec3f(0.951,1.,0.);}
        case 28u,29u,70u,71u,74u,88u,95u,98u,105u,111u,115u,119u,131u: {return vec3f(0.837,0.,0.27);}
        case 48u,50u,53u,55u,57u,67u,77u,80u,84u,87u,89u,90u,94u,96u,99u,100u,102u,104u,106u,113u,114u,116u,117u,118u,120u,122u,123u,124u,126u,127u,129u,130u,132u,133u,135u,139u,142u,144u,150u,153u,157u,159u,162u,165u,168u,170u,176u,181u,184u,187u,195u,200u,201u,205u,208u,210u,212u,217u,222u,226u,228u,232u: {return vec3f(0.941,0.,-1.);}
        case 60u,66u,68u,78u,97u,109u,112u,138u,141u,146u,147u,151u,154u,158u,161u,164u,166u,171u,177u,179u,183u,188u,191u,194u,196u,198u,199u,204u,206u,213u,218u,220u,224u,225u,230u,231u: {return vec3f(0.917,0.,1.);}
        case 49u,52u,58u,61u,62u,65u,69u,79u,103u: {return vec3f(0.71,0.,0.77);}
        case 54u,59u,63u,64u,73u,76u,81u,92u,93u,108u,110u,125u,128u,137u,140u,145u,148u,152u,160u,169u,173u,175u,178u,182u,186u,189u,193u,202u,207u,209u,211u,214u,216u,219u,223u,229u: {return vec3f(0.95,1.,0.);}
        case 51u,56u,72u,75u,82u,83u,86u,91u,101u,107u,121u,134u,136u,143u,149u,155u,156u,163u,167u,172u,174u,180u,185u,190u,192u,197u,203u,215u,221u,227u,233u: {return vec3f(0.784,1.,0.);}
        default: {return vec3f(0.);}
    }
}
fn mountedSheet(mount:vec3f,pt:vec2f,open:vec2f,x:f32,z:f32,pressure:f32,broad:f32)->vec2f{
    if mount.x==0. {return open;}
    let swell=sin(PI*z);
    let twist=s.sheet.z;
    let fold=cos(6.1*x-3.4*z+0.41*s.orbit.x);
    let aspect=vec2f(s.view.x/s.view.y,1.);
    let a=(pt-center())*aspect;
    let pull=swell*(0.328+0.171*fold+0.18*broad);
    let plane=vec2f(x*pull+twist*0.47*z,mount.z*(0.29*swell+0.27*pressure)+0.23*fold*z);
    let spinning=turn(a,0.71*twist*z+0.17*swell*fold)*(1.+pull)-a;
    let wind=mix(plane,spinning,mount.y);
    let blown=pt+wind/aspect;
    let over=max(abs(blown)-0.74,vec2f(0.));
    let soft=blown-sign(blown)*over*over/(0.29+over);
    return mix(open,soft,mount.x*(1.-0.331*z)*(1.-0.49*s.sheet.y));
}

// Both halves of the spectrum meet at the treble seam. Keep the newest
// samples on the inner rim. Each older row travels out along a curved
// axis, so a bass hit opens the mouth and then runs down the walls.
const WRAP_FOCUS=0.54;
fn wrappedSpectrum(x:f32,z:f32,pressure:f32,broad:f32)->vec3f {
    let t=s.orbit.x;
    let tunnel=s.wrap.y;
    let petals=s.wrap.z;
    let bank=s.wrap.w;
    let a=PI*x;
    let rib=mix(cos(3.*a+0.39*t-3.7*z),cos(6.*a-0.51*t+4.2*z),petals);
    let curl=sin(2.*a-0.27*t+2.71*z);
    let note=flexNote(pressure)+0.083*broad;
    let twist=bank*(0.63+1.57*z)+0.22*curl+0.27*sin(0.31*t);
    let angle=a+twist+lean();
    let ray=vec2f(sin(angle),-cos(angle));
    let shell=0.47+0.41*z+0.134*rib+0.12*curl+0.89*note;
    let throat=(0.236+0.045*rib+0.044*curl)*exp(2.51*z)+0.81*note;
    let radius=mix(shell,throat,tunnel);
    let tilt=cos(a+2.54*z+0.21*t);
    let wide=1.16+0.29*tilt*(1.-tunnel);
    let bent=vec2f(0.26*sin(0.42*t-3.71*z),0.18*cos(0.37*t+3.25*z));
    let axis=bent*(0.23+tunnel)*(1.-z)+0.15*z*s.poise.xy;
    // Fold opposite quadrants across one another. A quarter-turn keeps
    // the bass and treble at the two outer tips, clear of the crossover.
    let braid=(1.-tunnel)*smoothstep(-0.16,0.54,-bank);
    let loopAngle=a+0.41*curl+0.81*z;
    let loopXY=vec2f(1.65*cos(loopAngle),0.83*sin(2.*loopAngle));
    let ribbon=turn(loopXY,0.31*sin(0.34*t)+0.73*(z-0.5));
    let p=axis+radius*mix(ray*vec2f(wide,0.91+0.14*tilt),ribbon,braid);
    let aspect=s.view.x/s.view.y;
    let fit=vec2f(1./aspect,1.)*min(aspect,1.);
    return vec3f(center()*WRAP_FOCUS+fit*p,1.47*z-0.69+0.29*tilt);
}

// Stitch the newest notes to the drawing. The rest of the fabric rolls
// into the moving shell. On a landscape the loose edge runs with the
// horizon. On a closed contour the same movement spirals around its axis.
fn mountedWrap(mount:vec3f,pt:vec2f,shell:vec2f,x:f32,z:f32)->vec2f {
    if mount.x==0. {return shell;}
    let fit=vec2f(s.view.y/s.view.x,1.)*min(1.,s.view.x/s.view.y);
    let axis=center();
    let tail=sin(PI*z);
    let turnIn=0.61*s.wrap.w+0.39*cos(3.13*x-4.71*z+0.43*s.orbit.x);
    let radial=turn((pt-axis)/fit,turnIn*tail)*(1.+0.47*tail);
    let planar=vec2f(turnIn,mount.z*(0.41+0.27*s.wrap.z))*tail;
    let lip=mix(pt+fit*planar,axis+fit*radial,mount.y);
    let slack=smoothstep(0.039,0.91,z)*(0.47+0.47*s.wrap.y);
    let hold=mount.x*(1.-slack)*(0.89+0.11*s.wrap.z);
    // Both ends of one strand live at the shell's parallax depth.
    // Otherwise a gentle pan pulls the two ends at different speeds.
    return mix(shell,lip-(1.-WRAP_FOCUS)*axis,hold);
}

// Each row is a different instant of the spectrum. The newest row
// traces the rim while older notes fan out behind it in perspective.
fn flightSheet(x:f32,z:f32,note:f32)->vec2f {
    let phase=s.flight.y;
    let a=PI*x;
    let reach=z*(0.77+0.31*s.flight.w);
    var angle=a+0.83*reach+0.57*phase;
    var radius=0.29+0.81*reach+0.23*note;
    var tilt=0.78;
    if s.flight.x==1. {
        // Golden thread at the pupil. As the iris opens, the older
        // rows shear away into the tilted plane of the accretion disc.
        radius=0.091+0.234*phase+reach*(0.36+0.81*phase)+0.107*note;
        tilt=1.-0.87*smoothstep(0.04,0.82,z)*phase;
        angle=a+phase*1.63+reach*(0.37+2.87*phase);
    } else if s.flight.x==2. {
        // Unfurl six lobes into a pair of arms. Keep x=0 pinned to the
        // shared heart, including as the arms exchange depth.
        let arm=abs(x);
        let petal=0.47-0.37*cos(6.*a);
        let open=smoothstep(0.17,0.82,phase);
        radius=mix(petal,1.27*arm,open)+0.31*reach*smoothstep(0.,0.16,arm)+0.18*note;
        angle=mix(a,clamp(9.*x,-1.,1.)*PI*0.5,open)+0.31*s.orbit.x
            -open*5.91*radius/(0.73+0.43*radius)+reach*1.79;
        tilt=0.91-0.27*open;
    } else if s.flight.x==3. {
        // Water curls back under the arch. Space rows exponentially so
        // that the closest vault accelerates past the viewer.
        let roundness=smoothstep(0.14,0.91,phase);
        let theta=a+0.71*reach*roundness;
        let hoop=vec2f(sin(theta),cos(theta));
        let column=hoop/max(0.54,abs(hoop.x));
        let arch=select(hoop,column,hoop.y<0.);
        let lip=vec2f(0.73*arch.x,max(-0.46,arch.y));
        let frame=mix(lip,hoop,roundness);
        let bay=0.109*exp(2.63*reach+0.47*phase)+0.17*note;
        let wake=0.037*sin(29.*x+31.*z+s.orbit.x*2.)*(1.-roundness);
        return frame*bay+vec2f(0.,wake*smoothstep(0.,0.37,-hoop.y));
    } else {
        let flutes=3.+floor(s.variant.z*0.49);
        radius+=0.069*cos(flutes*a+3.91*reach+s.orbit.x*0.46);
        angle+=s.variant.w*(2.74*reach+phase);
        // Alternate between a fluted throat, folded wings and a twisting
        // double wave without dropping the original crossing on either side.
        let style=u32(s.variant.z)%3u;
        if style==1u {
            tilt=0.58+0.33*cos(3.*a+reach*4.);
            angle+=0.43*sin(2.*a-reach*3.);
        } else if style==2u {
            tilt=0.91;
            radius+=0.137*sin(2.*a+reach*6.1);
        }
    }
    let ray=vec2f(cos(angle),sin(angle)*tilt);
    return ray*radius;
}

fn tide(u:f32,z:f32) -> Point {
    let x = u*2.-1.;
    let age = 218.*z*(0.147+0.853*z)*s.style.w;
    let q = abs(x);
    let tonal = sampleHistory(q,age);
    let info = detailHistory(q,age);
    let balance=info.x*2.-1.;
    let attack = info.z;
    let level = clamp(tonal,0.,1.28);
    let song = singing(q,age,level);
    let held = degree(q)*smoothstep(0.031,0.421,level)*s.tonality.z;
    let lead = song.x+song.y;
    let edge = select(0.,1.,z==0.);
    let live = s.orbit.z;
    let flow = s.orbit.x;
    let zeta = z*(1.58/(1.+0.58*z));
    let stroke=strokes(x,zeta);
    let strike=stroke.energy;
    let pulse=dot(strike,vec3f(0.152,0.071,0.032));
    let curl = sin(TAU*(2.1*q-0.6*z)+0.27*flow);
    let voicePressure=lead*(0.271+0.174*s.melody.z+0.107*s.diction.y);
    let volume = mix(tonal,info.w,0.28)+0.092*attack+voicePressure+0.081*held+pulse;
    let pressure = s.view.w*volume*(0.28+0.061*curl)*(1.-0.39*zeta);
    // Evaluate both contours at the same call site. Some Vulkan drivers
    // lose a case in the second inlined scene switch during arrivals.
    let count=select(1u,2u,s.form.x!=s.form.y);
    var a:Surface;
    var b:Surface;
    for(var i=0u;i<count;i++) {
        let layer=surface(u32(s.form[i]),x,zeta,pressure,info);
        if i==0u {a=layer;} else {b=layer;}
    }
    var fold = a;
    if count==2u {
        let blend = shapeBlend();
        let inside = blend*(1.-blend);
        let knot=4.*inside;
        let flower=s.variant.z==0.;
        let delta = b.pos.xy-a.pos.xy;
        // Travel on arcs rather than reducing opposing curves to a point.
        let curlPath = 0.91+0.22*cos(2.*PI*x-4.6*zeta+0.36*flow);
        let direction = select(-1.,1.,s.form.x<s.form.y);
        let arc = vec2f(-delta.y,delta.x)*direction*curlPath*inside*select(1.,1.-0.77*knot,flower);
        let ribbon=mix(a.pos,b.pos,blend)+vec3f(arc,0.);
        let bridge=crossingShape(x,zeta,pressure,flow,blend);
        let both=hasInlay(u32(s.form.x)) && hasInlay(u32(s.form.y));
        let solid=select(0.,1.,both);
        let span=select(vec2f(1.39,1.134),vec2f(1.131,1.037),flower);
        let shell=turn(bridge*span,solid*(0.81*zeta-0.27));
        let passage=mix(bridge,shell,solid);
        let stretch=knot*knot*select(0.858-0.146*zeta,0.959-0.111*zeta,flower);
        let hill=0.41*sin(PI*x*3.+4.61*zeta+0.59*flow);
        let raw=mix(ribbon.xy,passage,stretch);
        // Keep a tall or broad intermediate sculpture within the view.
        // The immersive tunnel deliberately extends through the edges.
        let limit=(1.-abs(center()))*vec2f(s.view.x/s.view.y,1.)/lensScale();
        let local=raw/limit;
        let d=sqrt(sqrt(dot(local*local,local*local)));
        let excess=max(0.,d-0.689);
        let margin=1.-excess*excess/(max(d,0.01)*(0.241+excess));
        let tunnel=select(0.,1.,s.form.x==12. || s.form.y==12.);
        let size=mix(1.,margin,knot*(1.-tunnel*smoothstep(0.04,0.74,zeta)));
        let position=vec3f(raw*size,ribbon.z+solid*hill*knot);

        var color = mix(a.color,b.color,blend);
        if !hasInlay(u32(s.form.x)) {color=b.color;}
        if !hasInlay(u32(s.form.y)) {color=a.color;}
        let shadow=mix(vec3f(0.19,0.026,1.38),vec3f(1.41,0.38,0.037),0.5+hill);
        color+=solid*knot*(0.17+0.11*tonal)*shadow;
        let value = mix(a.value,b.value,blend)*(1.+knot*select(0.31*solid-0.075,0.329*solid-0.19,flower));
        fold = Surface(position,mix(a.hue,b.hue,blend),color,value);
    }
    let phrasing = s.transport.w*s.gesture.z;
    let lift = 0.18*phrasing*s.poise.y;
    let torque = sin(PI*x)*(0.061*strike.x-0.026*strike.y+0.139*s.pose.z*(1.-zeta)*s.transport.w);
    let contour=pin(q-0.417,0.178)*(0.14*s.melody.x+0.069*s.melody.y);
    let phraseLift=contour*s.transport.w*(1.-zeta)*(1.-worldWeight(13.)-worldWeight(14.));
    let shape = turn(fold.pos.xy,lean()+torque)+vec2f(0.,lift+phraseLift);
    var pt = center()+shape*lensScale()*vec2f(s.view.y/s.view.x,1.);
    // Lean both copies of the same note toward its source. A surface
    // can invert several times between the bass and treble ends.
    pt.x+=0.031*info.w*balance*min(1.,s.view.y/s.view.x)*(1.-zeta)*s.transport.w;
    let cave = worldWeight(46.);
    if cave>0. {pt=grottoFit(pt,cave);}
    // Preserve the contours of worlds where the grid itself carries
    // the engraved artwork. Their native shapes already enclose space.
    let hero = sculptureWeight();
    let wrap=s.wrap.x*(1.-0.77*hero);
    let sheet=max(s.sheet.x,wrap);
    var depth=fold.pos.z;
    if sheet>0. {
        let mount=mix(seamMount(u32(s.form.x)),seamMount(u32(s.form.y)),shapeBlend());
        let seam=pt;
        // A second, broader ridge travels across the grid in one second.
        // At z=0 both taps use the current FFT, with no temporal averaging.
        let relief=detailHistory(q,z*60.*s.style.w).w;
        if s.sheet.x>0. && wrap<1. {
            let open=spectrumSheet(x,z,pressure,relief);
            let weight=s.sheet.x*(0.72+0.16*z+0.11*abs(s.sheet.z));
            let drape=mountedSheet(mount,pt,open.xy,x,z,pressure,relief);
            pt=mix(pt,drape,weight);
            depth=mix(depth,open.z,weight);
        }
        if wrap>0. {
            let shell=wrappedSpectrum(x,z,pressure,relief);
            pt=mix(pt,mountedWrap(mount,seam,shell.xy,x,zeta),wrap);
            depth=mix(depth,shell.z,wrap);
        }
    }
    // The flight already eases in and out. A second S-curve compressed
    // the visible change into a short lurch on either side of the peak.
    let lock=satur(s.flight.z);
    if lock>0. {
        let rim=flightSheet(x,zeta,pressure);
        let plane=turn(rim,lean())+vec2f(0.,lift);
        let projected=center()+plane*lensScale()*vec2f(s.view.y/s.view.x,1.);
        pt=mix(pt,projected,lock);
        depth=mix(depth,0.73-1.5*zeta,lock);
    }
    // Bend the sounding edge around the throat. Older rows climb the
    // walls, shrinking the visible chord into a far-away ring of light.
    if s.descent.x>0. {
        let d=s.descent;
        let radius=0.157*exp(2.42*zeta)+0.22*pressure*(1.+zeta);
        let angle=PI*x+d.z*(0.43*d.y+log2(radius)*0.53);
        let ray=vec2f(cos(angle),sin(angle));
        let fluting=1.+0.086*sin(6.*angle+0.57*d.y)+0.057*cos(3.*angle-4.*zeta);
        pt=mix(pt,center()+ray*radius*fluting*vec2f(s.view.y/s.view.x,1.),d.x);
        depth=mix(depth,1.71*zeta-0.77,d.x);
    }
    let side=speaker(pt);
    let hit=stroke.energy+0.79*side*stroke.balance;
    let pan=balance*side;
    let gate=satur(2.13*tonal+0.79*attack+0.871*info.w);
    // Saturated threads have less white light to carry a pan. Increase
    // their left/right contrast while leaving centred sounds unchanged.
    let liftSide=1.+(0.71+0.25*s.silks[0].w)*gate*pan;
    // The two fish carry independent spectra. Fade both the thread and
    // reflected accents across the hidden bridge between their mouths.
    let fish=mix(1.,smoothstep(0.015,0.033,q),worldWeight(19.));
    // The three whiskers meet at hidden roots. Suppress the segments
    // on either side of a return, including the cubic filter footprint.
    let step=fract(q*3.);
    let bird=mix(1.,smoothstep(0.012,0.031,q),worldWeight(47.));
    let connected=bird*fish*mix(1.,smoothstep(0.032,0.069,min(step,1.-step)),worldWeight(44.));
    let join=wrap*wrap;
    let presence = mix(mix(1.-smoothstep(0.91,1.,q),1.,hero)*connected,1.,join)*(0.17+0.83*live);
    let flare = 0.5+0.5*cos(13.1*q-5.312*z+0.61*flow+1.07*curl);
    // A pitch keeps its colour on both wings. The older rows travel
    // through the same gradient with a delay, like oil on a folded film.
    let phase = 0.91*q - 0.57*zeta + 0.043*flow + 0.074*curl
        + 0.05*level + 0.039*pan + 0.051*held + 0.028*attack;
    let radiant = silkAt(phase+0.041*sin(fold.hue));
    let pearl = vec3f(1.34,1.15,1.18);
    let spec = pow(flare,6.);
    let tint = mix(mix(radiant,fold.color,0.43*hero),pearl,0.009+0.088*spec+0.047*level+0.23*attack);
    let metal = songMetal(0.66*s.diction.x+0.43*song.y-0.194*s.melody.x);
    let wake=0.41*s.melody.w*pin(z-0.354,0.22);
    let sheen = metal*(0.28*song.x+0.19*song.y)*(1.-z*z)*(0.91+0.59*s.melody.z+wake);
    let body = (0.049+0.161*level+0.098*spec+0.13*attack)*(1.-smoothstep(0.05,1.,zeta));
    let rim = 0.203+0.428*level+0.18*spec+0.41*attack;
    let energy = mix(body,rim,edge)*presence*fold.value;
    let fabric = mix(tint*energy,fold.color*(0.15+0.85*live)*fold.value,hero);
    let width = 0.423+0.115*level+edge*(0.573+0.43*level+0.37*attack)+0.41*lead;
    let light = mix(vec3f(0.071,0.851,1.13),vec3f(1.68,0.718,0.086),0.5+0.5*s.chord.x);
    let accent = held*(0.088+0.163*s.chord.z+0.19*s.chord.w)*(1.-zeta);
    let ember=vec3f(1.89,0.51,0.036)*hit.x+vec3f(0.38,1.29,1.69)*hit.y+vec3f(1.12,0.29,1.97)*hit.z;
    let sheenKit=ember*(0.086+0.18*level+0.173*attack+0.18*spec)*(1.-z*z)*(1.-0.38*worldWeight(9.));
    let glint=max(0.,pan)*gate*(0.061+0.219*edge)*(1.-zeta)*(1.+0.82*s.silks[0].w);
    let shine = ((sheen+light*accent)*liftSide+sheenKit+glint*metal)*presence;
    let silver=hit.z*edge*connected*(0.32-0.14*live)*vec3f(0.91,0.81,1.73);
    let fine=1.-smoothstep(491.,1179.,s.view.x);
    let silk=1.-worldWeight(30.)*fine*(0.777-0.071*edge);
    let wire = (tint*energy*liftSide+shine*(0.31+0.89*edge)+silver)*(1.-0.12*cave*(1.-edge))*silk;
    let cloth = fabric*liftSide+shine*(1.36+0.44*s.lead.w);
    if sheet==0. && lock==0. {
        return Point(pt,width+0.33*max(hit.x,hit.y),flare,threadColor(wire,radiant),level,cloth,depth);
    }
    let dye=silkAt(phase+0.18*z+0.056*flare);
    let satin=mix(dye,pearl,0.032+0.19*attack+0.13*spec);
    let fade=mix(smoothstep(0.26,1.,z),smoothstep(0.58,1.,z),wrap*s.wrap.y);
    let glow=(0.18+0.23*level+0.29*attack+0.12*spec)*(1.-fade);
    let gain=1.-0.19*wrap*(1.-edge)*(1.-s.wrap.y);
    let yarn=(satin*(glow+0.54*edge)*presence*liftSide+shine)*gain;
    let gold=vec3f(1.78,0.671,0.083);
    let core=select(satin,gold,s.flight.x==1. || s.flight.x==3.);
    let thread=mix(core,dye,smoothstep(0.,0.69,z))*(0.21+0.31*level+0.87*edge);
    let strandLight=mix(mix(wire,yarn,sheet),thread*presence+shine,lock);
    let silkLight=mix(cloth,yarn,0.88*sheet);
    return Point(pt,width+0.33*max(hit.x,hit.y)+sheet*0.14,flare,threadColor(strandLight,mix(radiant,dye,max(sheet,lock))),level,silkLight,depth);
}
