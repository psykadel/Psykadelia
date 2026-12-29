// Spectral Tide. History is a 60 Hz ring, row zero is the live edge.
struct Scene {
    view: vec4f, spectrum: vec4f, transport: vec4f, style: vec4f,
    balance:vec4f, path:vec4f, timbre:vec4f, passage:vec4f,
    rhythm:vec4f, rhythm2:vec4f, stereo:vec4f, orbit:vec4f,
    chapter:vec4f, feeling:vec4f, rings:vec4f, weights:vec4f, form:vec4f,
    lead:vec4f, diction:vec4f, gesture:vec4f, poise:vec4f,
    chord:vec4f, tonality:vec4f, notes:array<vec4f,3>, upper:array<vec4f,3>, inks:array<vec4f,7>, silks:array<vec4f,7>,
    marks:array<vec4f,6>, pressure:array<vec4f,3>, side:array<vec4f,3>, glint:vec4f,
    pose:vec4f, tone:vec4f, kit:vec4f, sync:vec4f, dynamics:vec4f, melody:vec4f,
    climate:vec4f, variant:vec4f, wheel:vec4f, dream:vec4f, sheet:vec4f, wrap:vec4f,
    flight:vec4f, camera:vec4f, descent:vec4f, memories:vec4u,
    currents:array<vec4f,3>, waves:vec4f,
    hueLight:vec4f, hueFocus:vec4f, hueTrail:array<vec4f,2>, hueEcho:vec4f,
    solo:vec4f, framing:vec4f, special:vec4f, rig:vec4f,
    clouds:vec4u, strikes:vec4u, plumes:vec4u, particles:vec4u
}
@group(0) @binding(0) var<uniform> s: Scene;
struct AtlasRow {
    level: array<f32,128>,
    detail: array<u32,128>,
    pitch: vec4f,
}
struct Atlas {
    rows: array<AtlasRow,241>,
    waveform: array<vec2f,256>,
    cloth: array<vec4u,28>,
    contacts: array<vec4f,171>,
    beads: array<vec4f,540>,
    relief: array<u32,8192>,
    gait: array<vec2u,4096>,
}
@group(0) @binding(1) var<storage, read> bands: Atlas;
@group(0) @binding(2) var ink: texture_2d<f32>;
@group(0) @binding(3) var linearClamp: sampler;
@group(0) @binding(4) var glow: texture_2d<f32>;

// Tetrahedral interpolation on a unit RGB cube extended along each ray.
// The neutral component is independent of the saturated seams on the cube.
fn pigment(rgb:vec3f)->vec3f {
    let low=min(rgb.r,min(rgb.g,rgb.b));
    let mid=max(min(rgb.r,rgb.g),min(rgb.b,max(rgb.r,rgb.g)));
    let a=max(vec3f(0.),rgb-mid);
    let b=max(vec3f(0.),mid-rgb);
    let primary=s.inks[0].rgb*a.x+s.inks[1].rgb*a.y+s.inks[2].rgb*a.z;
    let secondary=s.inks[3].rgb*b.x+s.inks[4].rgb*b.y+s.inks[5].rgb*b.z;
    let dye=primary+secondary;
    let light=max(dye.r,max(dye.g,dye.b));
    let smoke=min(dye.r,min(dye.g,dye.b));
    let value=max(rgb.r,max(rgb.g,rgb.b))-low;
    let scale=clamp((0.44*value+0.63*light)/(0.00003+light-0.81*smoke),0.811,2.06);
    return (dye-0.86*smoke)*scale+s.inks[6].rgb*low;
}

fn row(age: i32) -> i32 {
    return select(1 + (i32(s.transport.x) + 240 - age) % 240,0,age==0);
}
fn amplitude(i:i32, r:i32) -> f32 {
    return bands.rows[u32(r)].level[u32(clamp(i,0,127))];
}
// R = pan, G = difference power, B = instant attack, A = broad spectral mass.
fn sampleDetail(x:f32,r:i32)->vec4f {
    let j=u32(clamp(x,0.,126.));
    return mix(unpack4x8unorm(bands.rows[u32(r)].detail[j]),unpack4x8unorm(bands.rows[u32(r)].detail[j+1u]),satur(x-f32(j)));
}
fn detailHistory(u:f32,age:f32)->vec4f {
    let x = u*127.;
    if age<=0. {return sampleDetail(x,0);}
    let t=clamp(age+1.-s.transport.y,0.,238.);
    return mix(sampleDetail(x,row(i32(t))),sampleDetail(x,row(i32(t)+1)),fract(t));
}
fn height(x:f32, r:i32) -> f32 {
    let i=i32(floor(x));
    let a=amplitude(i-1,r);
    let b=amplitude(i,r);
    let c=amplitude(i+1,r);
    let d=amplitude(i+2,r);
    // C2 interpolation. Slightly broader bass crests give way to crisp highs.
    let t=fract(x);
    let l=1.-t;
    let cubic=(a*l*l*l+b*(4.-6.*t*t+3.*t*t*t)+
               c*(4.-6.*l*l+3.*l*l*l)+d*t*t*t)/6.;
    let bass=0.25*mix(a+2.*b+c,b+2.*c+d,t);
    return mix(bass,cubic,smoothstep(8.,58.,x));
}
fn sampleHistory(u:f32,age:f32)->f32{
    let x=u*127.;
    if age<=0. {return height(x,0);}
    let t=clamp(age+1.-s.transport.y,0.,238.);
    return mix(height(x,row(i32(t))),height(x,row(i32(t)+1)),fract(t));
}
// Smooth the tail of the melody without delaying the live syllable.
// The first five rows transition from linear to quadratic interpolation.
fn phraseAt(lag:f32)->vec4f{
    let age=clamp(lag+smoothstep(0.,1.,lag)*(1.-s.transport.y),0.,237.);
    let i=i32(age);
    let u=fract(age);
    let a=bands.rows[u32(row(i))].pitch;
    let b=bands.rows[u32(row(i+1))].pitch;
    let c=bands.rows[u32(row(i+2))].pitch;
    let bend=0.5*(sq(1.-u)*a+sq(u)*c)+(0.5+u-u*u)*b;
    return mix(mix(a,b,u),bend,smoothstep(0.,5.,lag));
}
const TAU = 6.28318530718;
const PI = 3.14159265359;
const ROW_WIDTH = STEPS+1u;
const SEA = ROWS*ROW_WIDTH;
const CIRCLES = ORBITS*ROW_WIDTH;
struct Point { pos:vec2f, width:f32, shimmer:f32, rgb:vec3f, pad:f32, pigment:vec3f, depth:f32 }
@group(0) @binding(5) var<storage, read_write> nodes: array<Point>;
@group(0) @binding(6) var<storage, read> knots: array<Point>;

fn center()->vec2f{return focus();}
fn soloCenter()->vec2f{return 0.61*center()+s.framing.xy;}
fn gem(p:f32, refraction:f32) -> vec3f {
    let l=0.5+0.5*sin(p+s.style.y);
    let amber=s.passage.y;
    let cyan=mix(vec3f(0.009,0.77,1.65),vec3f(0.035,1.42,0.95),amber);
    let amethyst=mix(vec3f(0.30,0.043,1.45),vec3f(0.071,0.089,1.12),amber);
    let ruby=mix(vec3f(1.59,0.014,0.58),vec3f(1.61,0.15,0.063),amber);
    let sun=mix(vec3f(1.93,0.49,0.19),vec3f(1.86,1.05,0.21),amber);
    let shadow=mix(cyan,amethyst,smoothstep(0.09,0.44,l));
    let hot=mix(ruby,sun,smoothstep(0.69,1.,l)*smoothstep(0.35,1.,refraction));
    return mix(shadow,hot,smoothstep(0.42,0.75,l));
}

// A circular gradient shared by the live edge, sheet and orbital threads.
// Sample only while weaving the mesh. Keep scene lighting in the reflections.
fn silkAt(phase:f32)->vec3f {
    let t=6.*fract(phase+0.15915494*s.style.y);
    let i=min(u32(t),5u);
    let f=t-f32(i);
    return mix(s.silks[i].rgb,s.silks[i+1u].rgb,f*f*(3.-2.*f));
}
fn threadColor(rgb:vec3f,dye:vec3f)->vec3f {
    // Keep the white specular core but pull excess white out of coloured
    // fringes before overlapping threads accumulate on the display.
    let lit=mix(rgb,pigment(rgb),0.14);
    let lo=min(lit.r,min(lit.g,lit.b));
    let hi=max(lit.r,max(lit.g,lit.b));
    let strand=1.09*lit-0.52*lo*smoothstep(0.12*hi,0.63*hi+0.0001,hi-lo);
    // Let the attack and the scene light vary the brightness while keeping
    // the hue of the note. The weight follows the scene crossfade.
    let peak=max(dye.r,max(dye.g,dye.b));
    let toned=dye*(1.14*hi/max(peak,0.001));
    return mix(strand,toned,0.92*s.silks[0].w);
}

// Native-resolution spectral arcs threaded through the procedural material.
// The newest FFT displaces the first thread. Its neighbors look progressively
// further back, so an audible attack leaves a moving line in the same shape.
fn orbitPoint(id:u32, u:f32, k:f32, note:f32, scatter:f32)->vec2f {
    let t=s.orbit.x;
    let a=TAU*u;
    let d=vec2f(cos(a),sin(a));
    let pulse=s.chapter.w;
    let travel=0.09*k+scatter;
    let f=0.87+0.31*note;
    let v=sin(7.*a+t*0.24);
    // A single long switch can lose the incoming contour on software
    // Vulkan. Bound each table so both sides follow the same curve.
    if id>=192u {return orbitPoint192(id,u,k,note,scatter);}
    if id>=128u {return orbitPoint128(id,u,k,note,scatter);}
    if id>=64u {return orbitPoint64(id,u,k,note,scatter);}
    switch id {
        case 0u:{
            let h=plumage();
            let lens=0.731+0.391*k+0.139*note+scatter;
            let anchor=h.axis.x+0.413*h.unison;
            let slide=2.1*anchor*lens*d.x;
            let rise=0.417*lens*h.height*sin(2.*a)+0.267*h.roll*d.x*d.x;
            let scroll=vec2f(slide,rise+h.axis.y+0.101*sin(3.*a+t*0.53+3.*k));
            let ring=d*(0.39+0.39*k+0.093*note+scatter+0.061*v);
            return mix(scroll,ring*vec2f(1.19,0.93),h.unison);
        }
        case 1u:{
            let r=0.199+0.946*k+0.107*note+scatter;
            let phase=a+0.104*t+0.32*log(r)+0.247*sin(1.51*log(r)+0.29*t);
            return d*r*(1.+0.14*cos(7.*phase)+0.043*sin(14.*phase));
        }
        case 2u: {return quasarOrbit(d,k,note,scatter);}
        case 3u:{
            let tt=t*0.82;
            let bell=bellPose(tt,0.);
            let side=cos(a);
            let lip=bellEdge(bell,tt,asin(clamp(side,-1.,1.)),sin(a));
            let brim=vec2f(side*bell.span*(0.98+0.11*k+0.05*note),lip+0.033*v-0.096*note);
            let flow=vec2f(0.051*sin(tt+4.*k),-k*(0.42+0.12*note));
            return bellPoint(bell,tt,brim+flow)+scatter*d/1.094;
        }
        case 4u:{return lotusOrbit(a,k,note,scatter);}
        case 6u:{
            let tt=t*0.374;
            let x=d.x*1.89;
            let wave=0.183*sin(2.8*x+0.81*tt)+0.071*sin(4.1*x-1.09*tt);
            let y=wave+d.y*(0.08+0.41*k+0.068*note+scatter)+0.036*sin(14.*x+t*0.39);
            return vec2f(x,y);
        }
        case 8u:{
            return flightContour(u*2.-1.,0.071+0.86*k,0.17*note+0.36*scatter);
        }
        case 9u: {
            return singFrom()+d*(0.51+0.41*k+0.097*note);
        }
        case 10u: {return atlasOrbit(u,k,note,scatter);}
        case 11u: {return myceliumOrbit(u,k,note,scatter);}
        case 12u: {return strixOrbit(u,k,note,scatter);}
        case 13u: {return orreryOrbit(u,k,note,scatter);}
        case 14u: {return koiOrbit(u,k,note,scatter);}
        case 15u: {return vesperOrbit(u,k,note,scatter);}
        case 16u: {return mercuryOrbit(u,k,note,scatter);}
        case 17u: {return breakerOrbit(u,k,note,scatter);}
        case 18u: {return galaxyOrbit(u,k,note,scatter);}
        case 19u: {return lunaOrbit(u,k,note,scatter);}
        case 20u: {return stillpointOrbit(u,k,note,scatter);}
        case 21u: {return juliaOrbit(u,k,note,scatter);}
        case 22u: {return neonOrbit(u,k,note,scatter);}
        case 23u: {return dracoOrbit(u,k,note,scatter);}
        case 24u: {return helixOrbit(u,k,note,scatter);}
        case 25u: {return plumeOrbit(u,k,note);}
        case 26u: {return divinerOrbit(u,k,note,scatter);}
        case 27u: {return facetOrbit(u,k,note,scatter);}
        case 28u: {return mirageOrbit(u,k,note,scatter);}
        case 29u: {return labyrinthOrbit(u,k,note,scatter);}
        case 30u: {return majesticOrbit(u,k,note,scatter);}
        case 31u: {return leviathanOrbit(u,k,note,scatter);}
        case 35u: {return balletOrbit(u,k,note,scatter);}
        case 42u: {return phoenixOrbit(u,k,note,scatter);}
        case 32u: {return arborOrbit(u,k,note,scatter);}
        case 33u: {return citadelOrbit(u,k,note,scatter);}
        case 34u: {return coronaOrbit(u,k,note,scatter);}
        case 36u: {return synapseOrbit(u,k,note,scatter);}
        case 37u: {return opalOrbit(u,k,note,scatter);}
        case 38u: {return mirrorOrbit(u,k,note,scatter);}
        case 39u: {return pumaOrbit(u,k,note,scatter);}
        case 40u: {return chladniOrbit(u,k,note,scatter);}
        case 41u: {return grottoOrbit(u,k,note,scatter);}
        case 43u: {return paperflightOrbit(u,k,note,scatter);}
        case 44u: {return switchyardOrbit(u,k,note,scatter);}
        case 45u: {return barqueOrbit(u,k,note,scatter);}
        case 46u: {return counterflowOrbit(u,k,note,scatter);}
        case 47u: {return wisteriaOrbit(u,k,note,scatter);}
        case 48u: {return pendulumOrbit(u,k,note,scatter);}
        case 49u: {return tidepoolOrbit(u,k,note,scatter);}
        case 50u: {return arcadeOrbit(u,k,note,scatter);}
        case 51u: {return bismuthOrbit(u,k,note,scatter);}
        case 52u: {return mantaOrbit(u,k,note,scatter);}
        case 53u: {return voltageOrbit(u,k,note,scatter);}
        case 54u: {return cassiniOrbit(u,k,note,scatter);}
        case 55u: {return beaconOrbit(u,k,note,scatter);}
        case 56u: {return ferrofluidOrbit(u,k,note,scatter);}
        case 57u: {return damaskOrbit(u,k,note,scatter);}
        case 58u: {return slipstreamOrbit(u,k,note,scatter);}
        case 59u: {return reliquaryOrbit(u,k,note,scatter);}
        case 60u: {return strataOrbit(u,k,note,scatter);}
        case 61u: {return borealisOrbit(u,k,note,scatter);}
        case 62u: {return rillOrbit(u,k,note,scatter);}
        case 63u: {return palmetteOrbit(u,k,note,scatter);}
        default:{
            let tt=t*0.57;
            let lid=0.57+0.061*sin(0.78*tt)-0.052*s.feeling.w-0.025*s.chapter.w;
            let x=cos(a)*sqrt(max(0.,0.84*0.84-lid*lid));
            let h=sqrt(max(0.,0.84*0.84-x*x))-lid;
            let y=sign(d.y)*h-0.031*sin(abs(x)*4.-0.41*tt);
            let contour=vec2f(x,y)*(1.04+0.83*k+0.143*note+scatter);
            return turn(contour+vec2f(0.,0.042),-0.15*sin(0.39*tt));
        }
    }
}
fn orbitPoint64(id:u32,u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    switch id {
        case 64u: {return haloclineOrbit(u,k,note,scatter);}
        case 65u: {return reversibleOrbit(u,k,note,scatter);}
        case 66u: {return antiphonOrbit(u,k,note,scatter);}
        case 67u: {return redshiftOrbit(u,k,note,scatter);}
        case 68u: {return lanternOrbit(u,k,note,scatter);}
        case 69u: {return inkfallOrbit(u,k,note,scatter);}
        case 70u: {return harmonographOrbit(u,k,note,scatter);}
        case 71u: {return chambersOrbit(u,k,note,scatter);}
        case 72u: {return sandglassOrbit(u,k,note,scatter);}
        case 73u: {return fathomOrbit(u,k,note,scatter);}
        case 74u: {return knotworkOrbit(u,k,note,scatter);}
        case 75u: {return scorpioOrbit(u,k,note,scatter);}
        case 76u: {return siderealOrbit(u,k,note,scatter);}
        case 77u: {return confluenceOrbit(u,k,note,scatter);}
        case 78u: {return undertowOrbit(u,k,note,scatter);}
        case 79u: {return skyfallOrbit(u,k,note,scatter);}
        case 80u: {return khepriOrbit(u,k,note,scatter);}
        case 81u: {return stepwellOrbit(u,k,note,scatter);}
        case 82u: {return octaveOrbit(u,k,note,scatter);}
        case 83u: {return sumiOrbit(u,k,note,scatter);}
        case 84u: {return thunderheadOrbit(u,k,note,scatter);}
        case 85u: {return hartOrbit(u,k,note,scatter);}
        case 86u: {return cascadeOrbit(u,k,note,scatter);}
        case 87u: {return paradoxOrbit(u,k,note,scatter);}
        case 88u: {return offeringOrbit(u,k,note,scatter);}
        case 89u: {return starlingOrbit(u,k,note,scatter);}
        case 90u: {return geodeOrbit(u,k,note,scatter);}
        case 91u: {return argusOrbit(u,k,note,scatter);}
        case 92u: {return hypnosOrbit(u,k,note,scatter);}
        case 93u: {return iridescenceOrbit(u,k,note,scatter);}
        case 94u: {return calderaOrbit(u,k,note,scatter);}
        case 95u: {return zephyrOrbit(u,k,note,scatter);}
        case 96u: {return villarceauOrbit(u,k,note,scatter);}
        case 97u: {return minogameOrbit(u,k,note,scatter);}
        case 98u: {return foxfireOrbit(u,k,note,scatter);}
        case 99u: {return aureoleOrbit(u,k,note,scatter);}
        case 100u: {return attractorOrbit(u,k,note,scatter);}
        case 101u: {return pagodaOrbit(u,k,note,scatter);}
        case 102u: {return babelOrbit(u,k,note,scatter);}
        case 103u: {return odonataOrbit(u,k,note,scatter);}
        case 104u: {return siroccoOrbit(u,k,note,scatter);}
        case 105u: {return tempestOrbit(u,k,note,scatter);}
        case 106u: {return radiolariaOrbit(u,k,note,scatter);}
        case 107u: {return tesseraeOrbit(u,k,note,scatter);}
        case 108u: {return hanabiOrbit(u,k,note,scatter);}
        case 109u: {return musicboxOrbit(u,k,note,scatter);}
        case 110u: {return faradayOrbit(u,k,note,scatter);}
        case 111u: {return glacierOrbit(u,k,note,scatter);}
        case 112u: {return chiropteraOrbit(u,k,note,scatter);}
        case 113u: {return walkerOrbit(u,k,note,scatter);}
        case 114u: {return leapfrogOrbit(u,k,note,scatter);}
        case 115u: {return dionaeaOrbit(u,k,note,scatter);}
        case 116u: {return redwoodOrbit(u,k,note,scatter);}
        case 117u: {return systoleOrbit(u,k,note,scatter);}
        case 118u: {return organOrbit(u,k,note,scatter);}
        case 119u: {return scintillaOrbit(u,k,note,scatter);}
        case 120u: {return whirlOrbit(u,k,note,scatter);}
        case 121u: {return habitatOrbit(u,k,note,scatter);}
        case 122u: {return vinylOrbit(u,k,note,scatter);}
        case 123u: {return hippocampusOrbit(u,k,note,scatter);}
        case 124u: {return parhelionOrbit(u,k,note,scatter);}
        case 125u: {return ascentOrbit(u,k,note,scatter);}
        case 126u: {return harlequinOrbit(u,k,note,scatter);}
        case 127u: {return mementoOrbit(u,k,note,scatter);}
        default: {return vec2f(0.);}
    }
}
fn orbitPoint128(id:u32,u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    switch id {
        case 128u: {return actiniaOrbit(u,k,note,scatter);}
        case 129u: {return ariadneOrbit(u,k,note,scatter);}
        case 130u: {return aerostatOrbit(u,k,note,scatter);}
        case 131u: {return plasmaOrbit(u,k,note,scatter);}
        case 132u: {return ophanimOrbit(u,k,note,scatter);}
        case 133u: {return prominenceOrbit(u,k,note,scatter);}
        case 134u: {return cenoteOrbit(u,k,note,scatter);}
        case 135u: {return rosetteOrbit(u,k,note,scatter);}
        case 136u: {return oxbowOrbit(u,k,note,scatter);}
        case 137u: {return sarusOrbit(u,k,note,scatter);}
        case 138u: {return lenticularOrbit(u,k,note,scatter);}
        case 139u: {return pappusOrbit(u,k,note,scatter);}
        case 140u: {return noctilucaOrbit(u,k,note,scatter);}
        case 141u: {return janusOrbit(u,k,note,scatter);}
        case 142u: {return monsoonOrbit(u,k,note,scatter);}
        case 143u: {return rimeOrbit(u,k,note,scatter);}
        case 144u: {return parallaxOrbit(u,k,note,scatter);}
        case 145u: {return blackwaterOrbit(u,k,note,scatter);}
        case 146u: {return caravanOrbit(u,k,note,scatter);}
        case 147u: {return millefioriOrbit(u,k,note,scatter);}
        case 148u: {return cordilleraOrbit(u,k,note,scatter);}
        case 149u: {return vernationOrbit(u,k,note,scatter);}
        case 150u: {return tachyonOrbit(u,k,note,scatter);}
        case 151u: {return moiraiOrbit(u,k,note,scatter);}
        case 152u: {return skybridgeOrbit(u,k,note,scatter);}
        case 153u: {return siphonophoreOrbit(u,k,note,scatter);}
        case 154u: {return limelightOrbit(u,k,note,scatter);}
        case 155u: {return anubisOrbit(u,k,note,scatter);}
        case 156u: {return chromatogramOrbit(u,k,note,scatter);}
        case 157u: {return karstOrbit(u,k,note,scatter);}
        case 158u: {return counterphaseOrbit(u,k,note,scatter);}
        case 159u: {return alkahestOrbit(u,k,note,scatter);}
        case 160u: {return shoalOrbit(u,k,note,scatter);}
        case 161u: {return myriapodOrbit(u,k,note,scatter);}
        case 162u: {return dichroicOrbit(u,k,note,scatter);}
        case 163u: {return windhorseOrbit(u,k,note,scatter);}
        case 164u: {return hypostyleOrbit(u,k,note,scatter);}
        case 165u: {return dewpointOrbit(u,k,note,scatter);}
        case 166u: {return rasterOrbit(u,k,note,scatter);}
        case 167u: {return salinasOrbit(u,k,note,scatter);}
        case 168u: {return thalassaOrbit(u,k,note,scatter);}
        case 169u: {return triskelionOrbit(u,k,note,scatter);}
        case 170u: {return bengalOrbit(u,k,note,scatter);}
        case 171u: {return wayfinderOrbit(u,k,note,scatter);}
        case 172u: {return azimuthOrbit(u,k,note,scatter);}
        case 173u: {return sarabandeOrbit(u,k,note,scatter);}
        case 174u: {return cataractOrbit(u,k,note,scatter);}
        case 175u: {return interlockOrbit(u,k,note,scatter);}
        case 176u: {return psalteryOrbit(u,k,note,scatter);}
        case 177u: {return lamassuOrbit(u,k,note,scatter);}
        case 178u: {return kintsugiOrbit(u,k,note,scatter);}
        case 179u: {return votiveOrbit(u,k,note,scatter);}
        case 180u: {return phospheneOrbit(u,k,note,scatter);}
        case 181u: {return orchidOrbit(u,k,note,scatter);}
        case 182u: {return umbraOrbit(u,k,note,scatter);}
        case 183u: {return liftoffOrbit(u,k,note,scatter);}
        case 184u: {return odeonOrbit(u,k,note,scatter);}
        case 185u: {return isochronOrbit(u,k,note,scatter);}
        case 186u: {return chameleonOrbit(u,k,note,scatter);}
        case 187u: {return ebruOrbit(u,k,note,scatter);}
        case 188u: {return interchangeOrbit(u,k,note,scatter);}
        case 189u: {return basaltOrbit(u,k,note,scatter);}
        case 190u: {return kelirOrbit(u,k,note,scatter);}
        case 191u: {return cantorOrbit(u,k,note,scatter);}
        default: {return vec2f(0.);}
    }
}
fn orbitPoint192(id:u32,u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    switch id {
        case 192u: {return palimpsestOrbit(u,k,note,scatter);}
        case 193u: {return cadenzaOrbit(u,k,note,scatter);}
        case 194u: {return foundryOrbit(u,k,note,scatter);}
        case 195u: {return tenementOrbit(u,k,note,scatter);}
        case 196u: {return alpenglowOrbit(u,k,note,scatter);}
        case 197u: {return zoetropeOrbit(u,k,note,scatter);}
        case 198u: {return anamorphOrbit(u,k,note,scatter);}
        case 199u: {return belfryOrbit(u,k,note,scatter);}
        case 200u: {return jacquardOrbit(u,k,note,scatter);}
        case 201u: {return mantisOrbit(u,k,note,scatter);}
        case 202u: {return theiaOrbit(u,k,note,scatter);}
        case 203u: {return flotillaOrbit(u,k,note,scatter);}
        case 204u: {return helianthusOrbit(u,k,note,scatter);}
        case 205u: {return polderOrbit(u,k,note,scatter);}
        case 206u: {return afterturnOrbit(u,k,note,scatter);}
        case 207u: {return attaOrbit(u,k,note,scatter);}
        case 208u: {return alembicOrbit(u,k,note,scatter);}
        case 209u: {return pelagosOrbit(u,k,note,scatter);}
        case 210u: {return doubletOrbit(u,k,note,scatter);}
        case 211u: {return accretionOrbit(u,k,note,scatter);}
        case 212u: {return interferometerOrbit(u,k,note,scatter);}
        case 213u: {return najaOrbit(u,k,note,scatter);}
        case 214u: {return lierneOrbit(u,k,note,scatter);}
        case 215u: {return ignitionOrbit(u,k,note,scatter);}
        case 216u: {return talbotOrbit(u,k,note,scatter);}
        case 217u: {return toriiOrbit(u,k,note,scatter);}
        case 218u: {return kaleidocycleOrbit(u,k,note,scatter);}
        case 219u: {return tyrantOrbit(u,k,note,scatter);}
        case 220u: {return gerrisOrbit(u,k,note,scatter);}
        case 221u: {return thermalOrbit(u,k,note,scatter);}
        case 222u: {return ouchiOrbit(u,k,note,scatter);}
        case 223u: {return chankilloOrbit(u,k,note,scatter);}
        case 224u: {return turbofanOrbit(u,k,note,scatter);}
        case 225u: {return sepiaOrbit(u,k,note,scatter);}
        case 226u: {return karmanOrbit(u,k,note,scatter);}
        case 227u: {return velodromeOrbit(u,k,note,scatter);}
        case 228u: {return anabasisOrbit(u,k,note,scatter);}
        default: {return vec2f(0.);}
    }
}
fn orbit(u:f32,row:u32)->Point {
    let x=f32(row)/f32(ORBITS-1u);
    let q=x*x;
    let k=0.61*q+0.39*x;
    let angle=TAU*u;
    let pitch=0.5-0.49*cos(3.*angle+0.38*sin(s.orbit.x*0.49)+2.1*k);
    let age=s.style.w*x*48.;
    let note=sampleHistory(pitch,age);
    let phase=0.41*s.orbit.x+10.7*k+angle*3.;
    let voice=0.5+0.5*cos(phase);
    let emphasis=smoothstep(0.05,0.93,note);
    let motion=s.transport.w;
    let draw=note*(0.19+0.68*motion);
    let ripple=0.016*sin(phase*2.+1.38*sin(angle*7.));
    // As in tide(), share one contour lookup across the handoff.
    let count=select(1u,2u,s.chapter.x!=s.chapter.y);
    var point=vec2f(0.);
    for(var i=0u;i<count;i++) {
        let layer=orbitPoint(u32(s.chapter[i]),u,k,draw,ripple);
        if i==0u {point=layer;}
        else {point=mix(point,layer,smoothstep(0.07,0.86,s.chapter.z));}
    }
    let lift=0.18*s.gesture.z*s.transport.w*s.poise.y;
    let pt=center()+(turn(point,lean())+vec2f(0.,lift))*lensScale()*vec2f(s.view.y/s.view.x,1.);
    let thickness=0.39+0.23*emphasis+0.21*pow(voice,8.);
    let tint=silkAt(phase*0.15915494+0.17*s.feeling.y+0.11*note);
    let pearl=vec3f(1.42,0.93,0.54);
    let flare=pow(voice,5.)*(0.17+0.83*emphasis);
    let power=(0.12+0.88*s.orbit.z)*(0.75+0.25*s.rhythm.w);
    let gain=(0.011+0.028*voice+0.15*emphasis+0.28*flare)*power;
    let color=mix(tint,pearl,voice*0.26)*gain;
    let bird = worldWeight(13.);
    // Numerous trails end under the same shoulder. Shade them into the
    // feathers so overlapping ends do not leave a bright triangular join.
    let shoulder = mix(1.,smoothstep(0.128,0.37,abs(u*2.-1.)),bird);
    let presence = (1. - sculptureWeight())*shoulder;
    return Point(pt,thickness,voice,threadColor(color,tint)*presence,note*presence,vec3f(0.),0.);
}

@compute @workgroup_size(64)
fn weave(@builtin(global_invocation_id) tid:vec3u) {
    let id=tid.x;
    if id<SEA {
        nodes[id]=tide(f32(id%ROW_WIDTH)/f32(STEPS),f32(id/ROW_WIDTH)/f32(ROWS-1u));
    }
}
@compute @workgroup_size(64)
fn orbits(@builtin(global_invocation_id) tid:vec3u) {
    let i=tid.x;
    if i<CIRCLES {
        nodes[SEA+i]=orbit(f32(i%ROW_WIDTH)/f32(STEPS),i/ROW_WIDTH);
    }
}
// Caustics on the true three-dimensional spectrum. Adjacent nodes supply a
// continuous normal at each vertex, including very thin grazing folds.
struct Film {
    @builtin(position) pos: vec4f,
    @location(0) light: vec3f,
    @location(1) opacity: f32,
    @location(2) uv: vec2f,
    @location(3) stone: vec4f
}
fn fabricAt(rowId:u32,col:u32)->vec3f {
    let k=knots[rowId*ROW_WIDTH+col];
    return vec3f(k.pos*vec2f(s.view.x/s.view.y,1.),k.depth);
}
@vertex fn membrane(@builtin(vertex_index) v:u32,@builtin(instance_index) r:u32)->Film{
    let rowId = r + (v&1u);
    let col = v/2u;
    let k = knots[rowId*ROW_WIDTH+col];
    let du = fabricAt(rowId,min(STEPS,col+1u))-fabricAt(rowId,max(1u,col)-1u);
    let dz = fabricAt(min(ROWS-1u,rowId+1u),col)-fabricAt(max(1u,rowId)-1u,col);
    let n = cross(du,dz);
    let normal = n * inverseSqrt(max(dot(n,n),1e-11));
    let z = f32(rowId)/f32(ROWS-1u);
    let x = 2.*f32(col)/f32(STEPS)-1.;
    let t = s.orbit.x;
    let facing = abs(normal.z);
    let rim = 1.-facing;
    let tilt = dot(normal,vec3f(0.55,-0.73,0.4));
    let a = 0.5+0.5*sin(7.83*x+11.63*z+0.61*t+1.81*sin(8.8*abs(x)-7.5*z+0.39*t));
    let spec = pow(0.5+0.5*sin(2.91*tilt+0.18*t+4.3*z+2.53*abs(x)),9.);
    let tone = mix(k.pigment,k.pigment.gbr,0.055+0.27*rim*a);
    let energy = 0.29+0.37*k.pad+0.29*spec;
    let weight = 0.18+0.63*rim*rim+0.31*a+0.51*spec;
    let highlight = min(tone+vec3f(0.024*spec*k.pad),vec3f(1.1));
    let atmospheric = highlight*weight*energy*(0.447+0.52*exp(-77.*z));
    let hero = sculptureWeight();
    let view = select(-normal,normal,normal.z>0.);
    let luminous = max(0.,dot(view,vec3f(-0.45,0.31,0.828)));
    let torch = pow(luminous,27.);
    let sparks = pow(max(0.,dot(view,vec3f(0.41,0.80,0.428))),16.);
    let reflection = k.pigment.bgr*(0.026+0.21*spec)+vec3f(1.29,1.06,0.92)*torch;
    let facet = 0.5+0.5*cos(50.*z+5.*sin(x*TAU*3.+z*7.74+t*0.36));
    let lit = (0.17+0.36*abs(tilt)+0.57*rim*rim+0.34*facet+0.36*spec);
    let material = tone*lit*(0.55+0.55*k.pad+0.29*facet)+reflection*0.27+tone*sparks;
    let depth = satur(0.65+0.35*k.depth);
    let toEdge = 1.-smoothstep(0.96,1.,z);
    let flux = 0.04+0.96*s.orbit.z;
    let absorbed = hero*toEdge*flux*(0.051+0.21*depth+0.12*rim);
    // A tightly wound shell can overlay itself many times. Filter the light
    // transmitted through the glass without damping the newest spectrum.
    let shell=worldWeight(9.);
    let nave=worldWeight(12.);
    let sail=worldWeight(8.)+worldWeight(11.);
    let opacity=absorbed*(1.+0.38*shell+0.13*nave);
    let bounce=(1.-0.164*shell-0.227*nave+0.104*sail);
    let color = material*(0.21+0.236*depth)*toEdge*flux*bounce;
    let under=k.pigment*toEdge*(0.424+0.645*depth)*(1.-0.213*shell-0.252*nave+0.11*sail);
    return Film(vec4f(k.pos,0.,1.),mix(atmospheric*(1.-s.solo.x),color,hero),opacity,vec2f(x,z),vec4f(under,k.pad));
}
@fragment fn thinfilm(w:Film)->@location(0) vec4f{
    let hero = sculptureWeight();
    let foot = fwidth(w.uv);
    if hero < 0.002 {return vec4f(w.light,w.opacity);}
    let detail = patina(w.uv,foot);
    let bright = w.stone.w;
    let edge = 0.22+0.79*bright;
    let inked = mix(w.stone.rgb,w.stone.gbr,0.041*detail.prism);
    let goldleaf = mix(vec3f(1.91,0.46,0.025),vec3f(1.63,1.13,0.266),detail.prism);
    let counterlight = mix(inked.gbr,inked.brg,detail.prism);
    let silica = 0.129*counterlight+0.091*goldleaf;
    let veins = (0.36*silica+(0.52+edge)*inked)*detail.vein;
    let pearls = (0.12+edge)*(0.55*counterlight+0.40*goldleaf)*satur(2.15*detail.pearl)*detail.pearl;
    let falloff = (1.-smoothstep(0.91,1.,w.uv.y))*s.orbit.z;
    let lacquer = 0.39*detail.dye+0.91*sq(smoothstep(0.39,1.27,detail.dye));
    // Let the luminous vault show through the spectrum. Its glass
    // already carries a moving inlay. Additional engraving obscures it.
    let nave=worldWeight(12.);
    // Only a transition between two sculptures needs both finishes.
    let paired=hasInlay(u32(s.form.x)) && hasInlay(u32(s.form.y));
    let corridor=s.form.x==12. || s.form.y==12.;
    let gate=select(smoothstep(0.061,0.831,nave),1.,corridor && !paired);
    var portal=vec4f(0.);
    if gate>0. {
        // Fade layers seen edge-on before several reduce to a single pixel.
        let cover=pin(foot.x+foot.y,1./121.);
        let style=w.light*(0.021+0.49*lacquer)+(0.46*veins+0.16*pearls+w.stone.rgb*0.058)*falloff;
        let stained=style-0.72*min(style.r,min(style.g,style.b));
        portal=vec4f(mix(w.light,stained*cover,hero),w.opacity*(0.76*cover));
        if gate>=1. {return portal;}
    }
    // An interference band follows the scale of the inlay. The derivative
    // gate attenuates only detail that would shimmer in motion.
    let u=w.uv.x;
    let z=w.uv.y;
    let phi=PI*u;
    let theta=24.7*z+1.61*sin(6.*phi+0.46*s.orbit.x+7.3*z);
    let curve=4.6*sin(theta+2.1*sin(8.*phi+z*9.1-0.31*s.orbit.x));
    let angle=1.46*theta+11.*phi+curve;
    let sampleFoot=foot.x*130.+foot.y*123.;
    let v=cos(angle)*sin(7.*phi-2.*theta+0.24*s.orbit.x);
    let glint=thread(v-0.24,0.067,sampleFoot);
    let fine=thread(sin(3.*angle+sin(8.*theta)),0.141,sampleFoot*3.8);
    let tendril=glint*(0.57+0.58*detail.vein)+0.22*fine;
    let shine=(0.28*inked+0.11*goldleaf+0.54*counterlight)*tendril;
    let carved = engraving(w.uv,foot,inked,detail.prism,bright);
    let enamel=w.light*lacquer+(veins+pearls+shine)*falloff;
    let shell=worldWeight(9.);
    let entering=nave*(1.-nave);
    let radiance=enamel*carved.a + carved.rgb*falloff;
    let gray=min(radiance.r,min(radiance.g,radiance.b));
    // Preserve the inlay colour on overlapping panels. The incoming spiral
    // spans most of the picture before the previous surface has closed.
    let light = (radiance-gray*(0.62*nave+0.37*shell))*(1.-1.18*entering);
    let alpha = w.opacity+0.15*hero*falloff*(1.-satur(detail.vein+detail.pearl));
    // The two wings share a mesh, but light must never pass across the
    // interpolated strip that joins the left and right half at the root.
    let wings=mix(1.,smoothstep(0.012,0.031,abs(u)),worldWeight(47.));
    return mix(vec4f(mix(w.light,light,hero),alpha)*wings,portal,gate);
}

struct Wire { @builtin(position) pos:vec4f, @location(0) rgb:vec3f, @location(1) offset:f32, @location(2) width:f32, @location(3) halo:f32 }
// Threads and sparks are drawn at native resolution after the HDR image.
// Invert the framing in finish() so a shake moves every layer together.
const BASS_PUSH=0.115;
fn camera(point:vec2f)->vec4f {
    let drift=s.pressure[2];
    let push=BASS_PUSH*s.pressure[1].w;
    let q=point+(point-center())*(push/(1.-push))+drift.xy*vec2f(-2.,2.);
    return vec4f((q+q.yx*drift.zw)/(1.-drift.z*drift.w),0.,1.);
}
// The cave and the moving shell coil many subpixel lines around the
// same turn. Cover both edges with the same footprint as the live wire.
const STRAND_FILTER=0.31;
fn coilWeight()->f32 {return max(worldWeight(46.),s.wrap.x);}
// One triangle strip per strand gives adjacent segments the same end points.
// Retain the original columns as the centre of each group of three.
fn column(r:u32, c:u32)->u32{
    let stride = STEPS / LONGITUDES;
    let centre=r*ROW_WIDTH+(c%LONGITUDES)*stride+stride/2u;
    if c<LONGITUDES {return centre;}
    let step=stride/3u;
    return select(centre-step,centre+step,c>=2u*LONGITUDES);
}
@vertex fn strand(@builtin(vertex_index) v:u32,@builtin(instance_index) instance:u32) -> Wire {
    let k=v>>1u;
    var i:u32;
    var a:u32;
    var b:u32;
    var alpha=1.;
    let lines = ROWS + ORBITS - 1u;
    if instance<lines {
        let rowId=lines-instance;
        let count=STEPS;
        let start=rowId*ROW_WIDTH;
        i=start+k;
        a=start+max(1u,k)-1u;
        b=start+min(k+1u,count);
    } else {
        let col=instance-lines;
        let grid=max(s.sheet.x,s.wrap.x);
        if col>=LONGITUDES && grid==0. {
            return Wire(vec4f(-2.,-2.,0.,1.),vec3f(0.),0.,0.,0.);
        }
        i=column(k,col);
        a=column(max(1u,k)-1u,col);
        b=column(min(ROWS-1u,k+1u),col);
        let base=select(0.,0.39,col<LONGITUDES);
        alpha=mix(base,0.94,grid)*(1.-smoothstep(10.,f32(ROWS),f32(k)));
    }
    let p=knots[i];
    // Old trails become a veil around a face or figure. The live edge
    // has its own pass below and keeps its full attack and thickness.
    let screen=s.framing.w*max(s.sheet.x,s.wrap.x)*(1.-s.descent.x);
    if screen>0. {
        let lens=(p.pos-center())*vec2f(s.view.x/s.view.y,1.)/lensScale();
        let mask=vec2f(0.89,1.29)*lens;
        let window=1.-smoothstep(0.13,1.131,dot(mask,mask));
        let fine=1.-smoothstep(451.,1061.,min(s.view.x,s.view.y));
        alpha*=1.-screen*(0.51+0.33*fine)*window;
    }
    let before=(p.pos-knots[a].pos)*s.view.xy;
    let after=(knots[b].pos-p.pos)*s.view.xy;
    let u=before*inverseSqrt(max(dot(before,before),1e-6));
    let w=after*inverseSqrt(max(dot(after,after),1e-6));
    // Capping a sharp miter also squeezes the strip across the bend.
    // Scale its light by the surviving width so a folded tip can't put
    // a whole strand's brightness into one pixel during a slow pan.
    let miter=1.+dot(u,w);
    let tangent=(u+w)/max(0.5,miter);
    alpha*=satur(2.*miter);
    let width=p.width*clamp(s.view.y/1140.,0.79,2.1);
    let off=select(-1.,1.,(v&1u)==1u)*(width+0.81+STRAND_FILTER*coilWeight());
    let xy=p.pos+2.*vec2f(-tangent.y,tangent.x)*off/s.view.xy;
    return Wire(camera(xy),p.rgb*alpha*(1.-0.37*s.descent.x),off,width,0.);
}
// Cubic position and derivative give a stable, continuous foreground strip
// even at steep harmonic peaks. In-between vertices are spatial only.
@vertex fn trace(@builtin(vertex_index) vertex:u32,@builtin(instance_index) layer:u32)->Wire{
    let sample=vertex>>1u;
    let i=min(sample>>2u,STEPS-1u);
    let x=f32(sample-4u*i)*0.25;
    let p=knots[i];
    let q=knots[i+1u];
    let a=knots[max(1u,i)-1u].pos;
    let b=p.pos;
    let c=q.pos;
    let d=knots[min(i+2u,STEPS)].pos;
    let u=0.5*(c-a);
    let v=0.5*(2.*a-5.*b+4.*c-d);
    let w=0.5*(3.*(b-c)+d-a);
    let pos=b+x*(u+x*(v+x*w));
    let velocity=(u+x*(2.*v+3.*x*w))*s.view.xy;
    let normal=vec2f(-velocity.y,velocity.x)*inverseSqrt(max(0.000001,dot(velocity,velocity)));
    let width=mix(p.width,q.width,x)*clamp(s.view.y/1130.,0.79,2.1);
    // Draw all soft shadows before any of the core. At a sharp peak
    // the broad silhouettes can cross without cutting into the trace.
    let core=layer==1u;
    let off=select(-1.,1.,(vertex&1u)==1u)*select(6.3*width,width+0.81+STRAND_FILTER*coilWeight(),core);
    let xy=pos+2.*off*normal/s.view.xy;
    let color=mix(p.rgb,q.rgb,x);
    return Wire(camera(xy),color,off,width,select(1.,0.,core));
}

@fragment fn filament(w:Wire) -> @location(0) vec4f {
    let d=abs(w.offset);
    let coil=coilWeight();
    let r=0.8+STRAND_FILTER*coil;
    let coverage=1.-smoothstep(w.width-r,w.width+r,d)-coil*smoothstep(-r,r,-w.width-d);
    // Premultiplied core and soft ink outline for the direct spectrum.
    // The far lines are emitted first. Near strands absorb a little light.
    let shadow=w.halo*(1.-smoothstep(0.,w.width*6.23,d));
    let soft=0.114*shadow*shadow;
    let glow=mix(coverage,soft,w.halo);
    let color=w.rgb*glow;
    let power=max(w.rgb.x,max(w.rgb.y,w.rgb.z));
    let opacity=smoothstep(0.007,0.115,power);
    return vec4f((1.-exp(-2.19*color)),max(shadow*0.115,0.025*coverage)*opacity)*(1.-s.solo.x);
}
struct Gem {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(flat) rgb:vec3f,
    @location(1) @interpolate(linear) uv:vec2f,
    @location(2) @interpolate(flat) core:f32
}
// Approximate the convolution of a Gaussian highlight with a
// one-pixel box. The variance increases by 1/12 pixel squared.
// Compensate for the wider core so a slow pan preserves energy.
fn pointCore(area:f32)->f32 {
    return max(0.23,area/(area+2.*19./12.));
}
fn cloudLight(v:u32,p:vec3f,hue:vec3f,r:f32,strength:f32)->Gem{
    let tilt=lean();
    let lift=0.18*s.gesture.z*s.poise.y*s.transport.w;
    let ratio=vec2f(s.view.y/s.view.x,1.);
    let point=center()+ratio*lensScale()*(turn(p.xy,tilt)+vec2f(0.,lift));
    let uv=2.*vec2f(f32(v&1u),f32(v>>1u))-1.;
    let size=r*clamp(s.view.y/1200.,0.617,2.19);
    let edge=max(abs(point.x),abs(point.y));
    let energy=strength*(1.-smoothstep(0.93,1.03,edge));
    let frame=smoothstep(320.,1230.,s.view.y);
    let dim=0.43+0.57*frame;
    let rgb=pigment(hue)*energy*dim*s.orbit.z;
    // Trim the part of a faint point that would round to zero on the
    // 8-bit drawable. Scale the UV extent as well as the screen quad so
    // the core keeps its original profile. Leave headroom for rounding.
    let peak=max(max(rgb.x,rgb.y),rgb.z);
    let cut=0.00099/max(0.000001,peak);
    let reach=sqrt(1.-min(0.55,sqrt(max(0.,(cut-0.00021)/0.28))));
    let offset=select(vec2f(0.),uv*reach,peak>0.00074);
    return Gem(vec4f(point+2.*size*offset/s.view.xy,0.,1.),rgb,offset,pointCore(sq(size)));
}
fn random(index:u32)->f32{
    let x=index*747796405u+2891336453u;
    let v=((x>>((x>>28u)+4u))^x)*277803737u;
    return f32((v>>22u)^v)/4294967296.;
}
// Four populations share one instanced quad draw. Peaks lift off from the
// foreground, overtones follow their contour, and only real strikes launch
// expanding rings. The depth projection runs from far to near in musical time.
@vertex fn spark(@builtin(vertex_index) v:u32,@builtin(instance_index) id:u32)->Gem{
    var g=particle(v,id);
    // Glints and the vocal trace belong to the old fold. Stars and
    // the illustration's own particles stay in the room.
    if id<1472u || (id>=2400u && id<4816u) {g.rgb*=1.-s.solo.x;}
    if id>=2400u && (id<4048u || id>=4816u) { g.rgb*=1.-s.descent.x; }
    g.pos=camera(g.pos.xy);
    return g;
}
// Dense clouds can hand their light to one another a few groups at
// a time. Keep the small accents attached to their parent silhouettes.
fn cloudParticle(v:u32,j:u32,world:u32)->Gem{
    if world==29u{return helixDust(v,j);}
    if world==30u{return plumeDust(v,j);}
    if world==32u{return facetDust(v,j);}
    if world==37u{return arborDust(v,j);}
    if world==39u{return coronaDust(v,j);}
    if world==41u{return axonDust(v,j);}
    if world==45u{return nodalDust(v,j);}
    return stardust(v,j);
}
fn particle(v:u32,id:u32)->Gem{
    if id>=4816u {
        let n=id-4816u;
        let second=n>=s.clouds.y;
        let world=select(s.clouds.x,s.clouds.z,second);
        let j=n-select(0u,s.clouds.y,second);
        if world==3u{return medusaDust(v,j);}
        if world==9u{return nacreDust(v,j);}
        if world==40u{return dancerDust(v,j);}
        if world==46u{return grottoDust(v,j);}
        if world==47u{return phoenixDust(v,j);}
        // Each block of 48 is a full set of stereo rungs in Helix.
        // A fixed golden-ratio order spreads the fade across the whole
        // cloud. No frame noise or resampling of the fractal addresses.
        let weight=worldWeight(f32(world));
        let rank=fract((f32(j/48u)+0.5)*0.618034);
        let density=0.23+0.94*weight;
        let fade=smoothstep(-0.17,0.17,density-rank);
        if weight==0. || fade==0. {
            return Gem(vec4f(-2.,-2.,0.,1.),vec3f(0.),vec2f(0.),1.);
        }
        var c=cloudParticle(v,j,world);
        if weight==1. {return c;}
        // Rebalance the thinning cloud without amplifying its last few
        // glints. Both sides turn in the direction set by the phrase.
        c.rgb*=fade/clamp(density,0.33,1.);
        let loose=world==23u || world==29u || world==30u;
        let roll=s.variant.w*select(1.,-1.,second);
        let bend=(1.-weight)*s.transport.w;
        let spin=select(0.17,0.55,loose)+0.23*rank;
        let radius=1.-select(0.09,0.21,loose)*bend;
        let aspect=vec2f(s.view.x/s.view.y,1.);
        let pivot=center();
        let uv=(c.pos.xy-pivot)*aspect;
        c.pos=vec4f(pivot+turn(uv,roll*bend*spin)*radius/aspect,0.,1.);
        return c;
    }
    let ring=id>=4048u;
    let seed=select(id,(id-4048u)%192u+4048u,ring);
    let a=random(seed+17u);
    let b=random(seed+1031u);
    let c=random(seed+3001u);
    let d=random(seed+11071u);
    let live=s.orbit.z;
    let drift=s.transport.w;
    let t=s.orbit.x;
    let heat=s.rhythm2.y;
    let ratio=vec2f(s.view.y/s.view.x,1.);
    let white=vec3f(1.38,1.52,1.79);
    var tint=vec3f(0.);
    var point=vec2f(0.);
    var radius=1.;
    var streak=1.;
    // A fixed lookup per note avoids crawling along the circumference.
    if id<832u {
        let age=fract(c+t*(0.16+0.13*b));
        let p=knots[u32(f32(ROWS-1u)*a*a)*ROW_WIDTH+1u+u32(f32(STEPS-2u)*b)];
        let amp=smoothstep(0.03,0.64,p.pad);
        let lift=sq(sin(PI*age));
        let height=age*age*(0.31+0.7*a);
        point=p.pos+height*vec2f(0.12*sin(5.*age+c*6.28+t),0.84);
        radius=1.15+3.9*amp+1.09*c;
        tint=mix(p.rgb,white,0.34)*lift*(0.031+0.96*amp)*(0.69+0.67*s.rhythm.w);
    } else if id<1472u {
        // Pin a family of points to the syllable that was actually
        // sounding at this row's time. Interpolate along the fold so
        // pitch bends do not hop from one mesh vertex to the next.
        let j=u32(floor(f32(ROWS-1u)*sq(a)));
        let v=f32(j)/f32(ROWS-1u);
        let offset=218.*v*(0.147+0.853*v)*s.style.w;
        let ago=clamp(offset+1.-s.transport.y,0.,238.);
        let note=bands.rows[u32(row(i32(ago)))].pitch;
        let last=bands.rows[u32(row(i32(ago)+1))].pitch;
        let follow=1.-smoothstep(0.024,0.071,abs(note.x-last.x));
        let pitch=mix(note.x,last.x,follow*fract(ago));
        let height=mix(note.y,last.y,fract(ago));
        let band=select(0.,select(0.11039,0.17495,b>0.855),b>0.54);
        let side=select(-1.,1.,d>0.5);
        let column=satur(0.5+side*(pitch+band)*0.5)*f32(STEPS);
        let k=min(u32(column),STEPS-1u)+j*ROW_WIDTH;
        let core=mix(knots[k].pos,knots[k+1u].pos,fract(column));
        let z=fract(c+t*(0.38+0.206*b));
        let trail=vec2f(cos(61.*a+TAU*z),sin(53.*d+TAU*z));
        let breath=s.diction.z*(1.-v);
        let tail=s.melody.w*smoothstep(0.01,0.46,v);
        let reach=(0.017+0.033*note.w+0.128*breath+0.073*v+0.147*tail)*z;
        let arc=0.078*s.melody.y+0.119*tail;
        point=core+(trail*reach+vec2f(0.,arc*z))*ratio;
        let heard=smoothstep(0.08,0.76,height);
        let gain=(0.239+0.33*note.w+0.32*knots[k].pad+0.23*s.melody.z+0.71*tail)*(1.-v);
        tint=mix(songMetal(s.diction.x),white,b)*heard*gain*sq(sin(PI*z));
        radius=1.31+3.13*c+1.71*note.w+1.91*breath;
        streak=1.+1.44*breath+1.19*note.w;
    } else if id<2400u {
        let age=fract(c+t*(0.017+0.023*b));
        let z=1.04-age*0.95;
        let angle=TAU*a+0.047*t*(d-0.29)+0.33*age;
        let ray=vec2f(cos(angle),sin(angle));
        let dust=ray*(0.152+1.23*b*b)/z;
        point=center()+dust*ratio;
        var fade=sq(sin(PI*age));
        if s.descent.x>0. {
            let driftAge=fract(c+0.31*s.descent.y);
            let along=0.117*exp(2.94*driftAge);
            let stream=turn(ray,s.descent.z*(0.43*s.descent.y+0.53*log2(along)));
            // Each spark changes orbit while dark, including at wrap.
            let handoff=s.descent.x-0.15-0.57*b;
            if handoff>0. {
                point=center()+stream*along*ratio;
                fade=sq(sin(PI*driftAge));
            }
            fade*=smoothstep(0.,0.15,abs(handoff));
        }
        let shine=sq(sin(t*0.74+37.*c));
        let bright=pow(d,12.);
        let power=(0.088+0.78*bright)*(0.422+0.71*shine+0.21*heat);
        tint=mix(white,gem(7.1*b+0.21*t,0.74),0.44)*(power*fade);
        radius=(1.46+2.84*bright)*(0.85+0.62/(z+0.19));
        streak=1.+0.37*age+0.61*heat+s.descent.x*age*3.1;
    } else if !ring {
        let column=u32(f32(STEPS-1u)*b);
        let row=u32((f32(ORBITS)-0.01)*a);
        let surface = sculptureWeight();
        let sample = u32(f32(ROWS-1u)*a*a)*ROW_WIDTH+column;
        let orbit=knots[SEA+row*ROW_WIDTH+column];
        let fold=knots[sample];
        let start=mix(orbit.pos,fold.pos,surface);
        let shine=mix(orbit.shimmer,fold.shimmer,surface);
        let amp=mix(orbit.pad,fold.pad,surface);
        let age=fract(c+t*(0.13+0.08*d));
        let rise=0.81*age*age*age;
        point=start+(start-center())*rise+ratio*(0.009+0.094*rise)*vec2f(cos(d*21.),sin(d*21.));
        let power=smoothstep(0.031,0.62,amp);
        let gleam=0.029+0.48*power+0.111*shine;
        let sparkle=sq(sin(PI*age))*gleam*(0.41+1.29*heat);
        tint=mix(white,gem(0.26*t+9.*d,0.69),0.692)*sparkle*(1.-0.31*surface);
        radius=1.47+2.4*power+0.82*a;
    } else {
        let index=(id-4048u)/192u;
        let age=s.rings[index];
        let gain=s.weights[index];
        let az=TAU*a+0.18*t+0.36*age;
        let ray=vec2f(sin(az),cos(az));
        let fall=1.-smoothstep(0.03,0.61,age);
        let reach=(0.123+age*(1.13+1.24*d))*(1.+0.096*cos(7.*az-0.27*t));
        point=center()+ray*reach*ratio;
        radius=1.66+2.73*b*b;
        streak=1.+2.47*d*fall;
        let pulse=gain*fall*(0.21+0.83*gain)*smoothstep(0.,0.046,age);
        tint=mix(gem(az+0.29*t,0.94),white,0.35)*pulse*(0.24+0.76*c);
    }
    let uv=vec2f(f32(v&1u),f32(v>>1u))*2.-1.;
    let ray=point-center();
    let axis=normalize(ray/ratio+vec2f(0.000001));
    let perp=vec2f(-axis.y,axis.x);
    let pixels=radius*clamp(s.view.y/1040.,0.78,2.14);
    let offset=(axis*uv.x*streak+perp*uv.y)*pixels;
    let pos=point+2.*offset/s.view.xy;
    let fade=1.-smoothstep(0.89,1.02,max(abs(point.x),abs(point.y)));
    return Gem(vec4f(pos,0.,1.),pigment(tint)*(fade*live*drift),uv,pointCore(sq(pixels)*streak));
}
@fragment fn point_light(p:Gem)->@location(0) vec4f{
    let r=dot(p.uv,p.uv);
    let a=max(0.,1.-r);
    let f=p.core;
    return vec4f(1.-exp(-1.76*p.rgb*(a*a*0.28+f*exp(-19.*f*r))),0.);
}
struct Pixel { @builtin(position) pos:vec4f,@location(0) uv:vec2f }
@vertex fn screen(@builtin(vertex_index) i:u32)->Pixel{
    let uv=vec2f(f32((i<<1u)&2u),f32(i&2u));
    return Pixel(vec4f(uv*vec2f(2.,-2.)+vec2f(-1.,1.),0.,1.),uv);
}
@fragment fn down(p:Pixel)->@location(0) vec4f{
    let e=1./vec2f(textureDimensions(ink));
    let f=vec2f(e.x,-e.y);
    let avg=textureSample(ink,linearClamp,p.uv+e)+textureSample(ink,linearClamp,p.uv-e)
            +textureSample(ink,linearClamp,p.uv+f)+textureSample(ink,linearClamp,p.uv-f);
    return avg*0.25;
}
@group(0) @binding(7) var mist:texture_2d<f32>;
@group(0) @binding(10) var visions:texture_2d<f32>;
fn quad(uv:vec2f,d:vec2f)->vec3f {
    let f=vec2f(d.x,-d.y);
    return 0.25*(textureSample(glow,linearClamp,uv+d).rgb+textureSample(glow,linearClamp,uv-d).rgb+
            textureSample(glow,linearClamp,uv+f).rgb+textureSample(glow,linearClamp,uv-f).rgb);
}
@fragment fn diffuse(p:Pixel)->@location(0) vec4f {
    let e=1./vec2f(textureDimensions(glow));
    let near=quad(p.uv,e*1.36);
    let mid=quad(p.uv,e*vec2f(3.85,1.42))+quad(p.uv,e*vec2f(1.73,3.49));
    let far=quad(p.uv,e*vec2f(7.61,5.49))+quad(p.uv,e*vec2f(4.49,7.85));
    let glowColor=near*0.136+mid*0.077+far*0.037;
    let xy=(p.uv-0.5)*vec2f(2.,-2.);
    let haze=exp(-dot(xy*xy,vec2f(1.6,1.83)));
    let point=xy-center();
    let aura=exp(-dot(point*point,vec2f(2.6,3.4)));
    let skylight=mix(vec3f(0.023,0.047,0.091),vec3f(0.072,0.025,0.039),s.passage.y);
    let sky=vec3f(0.003,0.003,0.013)+vec3f(0.011,0.004,0.046)*haze+
            skylight*(aura*s.balance.w*0.322);
    return vec4f(glowColor*s.style.z+sky,1.);
}
// Camera movement is affine. Transform the three corners once and let
// rasterization carry the same displacement to every refracted layer.
@vertex fn lensPlane(@builtin(vertex_index) i:u32)->Pixel {
    let corner=vec2f(f32((i<<1u)&2u),f32(i&2u));
    let drift=s.pressure[2];
    let uv=corner+drift.xy+(corner.yx-0.5)*drift.zw;
    return Pixel(vec4f(corner*vec2f(2.,-2.)+vec2f(-1.,1.),0.,1.),uv);
}
// Project the lamp, sweep or depth ring into the same screen space as
// the moving light. The projection stays fixed when the camera kicks.
fn lampOffset(point:vec2f,aspect:vec2f,radial:vec2f,f:vec4f)->vec2f {
    let stretch=1.-0.94*max(vec2f(f.w,-f.w),vec2f(0.));
    return (point-f.xy)*aspect*stretch-radial*f.z;
}

// Tapered light between two recent lamp positions.
fn lampStrand(a:vec2f,b:vec2f)->f32 {
    let v=b-a;
    let t=satur(-dot(a,v)/max(0.00001,dot(v,v)));
    let q=a+t*v;
    let r2=dot(q,q);
    return (1.-0.46*t)*(0.58/(1.+r2*70.)+1.22/(1.+r2*4200.));
}

struct LightWave { shift:vec2f, glow:vec3f }
fn roomWave(uv:vec2f)->LightWave {
    let aspect=vec2f(s.view.x/s.view.y,1.);
    let point=(uv-0.5)*vec2f(2.,-2.);
    let p=point*aspect;
    let radial=p*(length(aspect)*inverseSqrt(max(dot(p,p),0.0001)));
    let head=lampOffset(point,aspect,radial,s.hueFocus);
    let near=lampOffset(point,aspect,radial,s.hueTrail[0]);
    let far=lampOffset(point,aspect,radial,s.hueTrail[1]);
    let phase=s.hueEcho.w;
    // Sweeps span the frame. A depth ring also grows in circumference
    // as it travels out, so give the fine crest more weight than the wash.
    let spread=max(abs(s.hueFocus.w)*0.65,satur(2.*s.hueFocus.z));
    let power=s.hueLight.a*(1.-0.20*spread);
    // Let the wave follow the handoff while the hot core lands immediately.
    let r=length(near);
    let normal=near/max(0.045,r);
    // Split the travelling wave into a fluted lip and coloured echo.
    // Both lobes die away at the beat boundary before the next wave.
    let spin=6.2831853*phase;
    let flute=sin(8.*p.x+4.*p.y+spin)*sin(6.*p.y-3.*p.x-spin);
    let front=r+0.066*flute-0.055-0.78*phase;
    let envelope=16.*sq(phase*(1.-phase));
    let crest=envelope*pin(front,0.061);
    let lip=envelope*pin(front,0.012);
    let ripple=envelope*pin(front+0.080+0.042*flute,0.017);
    let rr=dot(head,head);
    let hot=1./(1.+rr*130.);
    let pool=1./(1.+rr*6.);
    let trail=max(lampStrand(head,near),0.54*lampStrand(near,far))*s.style.w*(1.-0.48*spread);
    // Refract the existing image across the crest. Pull the trail along
    // the last handoff and bound the displacement on a long jump.
    let drift=near-head;
    let pull=drift*inverseSqrt(0.08+dot(drift,drift));
    let shift=normal*(0.055*crest-0.028*ripple)+0.022*pull*trail;
    let lamp=s.hueLight.rgb;
    let white=min(lamp.r,min(lamp.g,lamp.b));
    // Give white chases a cool leading edge and violet afterglow so they
    // stay legible against the bright parts of a scene.
    let lead=mix(lamp,vec3f(0.02,0.78,1.),white);
    let tail=mix(s.hueEcho.rgb,vec3f(0.57,0.04,1.),white);
    let core=lamp*(1.36*hot+0.18*pool+1.18*lip);
    let halo=lead*(0.36*pool+0.72*crest)+tail*(1.32*trail+0.84*ripple);
    return LightWave(power*shift*vec2f(0.5,-0.5)/aspect,power*(core+halo));
}

@fragment fn finish(p:Pixel)->@location(0) vec4f {
    // Push the entire scene at once, then send a compression wave through
    // the image. Use the existing three focal planes for the refracted wake.
    let force=s.pressure[1];
    var uv=p.uv;
    var wake=vec2f(0.);
    var edge=0.;
    var crest=0.;
    if any(force>vec4f(0.)) {
        let delta=uv-0.5-center()*vec2f(0.5,-0.5);
        let r=length(delta*s.view.xy)*(2./min(s.view.x,s.view.y));
        let d=(vec3f(r)-s.pressure[0].xyz)*3.1;
        let band=max(vec3f(0.),1.-d*d);
        let profile=band*band;
        crest=dot(profile,force.xyz);
        let shift=delta*crest/(0.48+r);
        uv-=delta*(BASS_PUSH*force.w)+shift*0.185;
        wake=shift*0.095;
        // Each kick brightens its own side of the wave. Keep the lens
        // radial and the vertical recoil independent of the stereo mix.
        let bearing=clamp(3.43*delta.x*2.*s.view.x/min(s.view.x,s.view.y),-1.,1.);
        let tail=clamp(1.63-2.08*r,0.26,1.);
        let light=force.xyz*(1.+s.side[0].xyz*(0.837*bearing*tail));
        edge=dot(profile*profile*profile,light);
        crest=dot(profile,light);
    }
    var wave:LightWave;
    if s.hueLight.a>0. {
        wave=roomWave(p.pos.xy/s.view.xy);
        uv-=wave.shift;
        wake+=wave.shift*0.37;
    }
    let wire=textureSample(ink,linearClamp,uv).rgb;
    let light=textureSample(glow,linearClamp,uv+wake).rgb;
    let veil=textureSample(mist,linearClamp,uv+2.*wake).rgb;
    let flare=vec3f(0.14,0.56,0.87)*edge+vec3f(0.48,0.09,0.24)*crest;
    let color=max(vec3f(0.),wire*(1.96+0.9*crest)+light*s.style.z*(0.235+1.2*edge)+veil+flare*(0.06+veil));
    let layer=textureSample(visions,linearClamp,uv);
    let art=pigment(color*(1.-layer.a)+layer.rgb*2.);
    let shade=mix(0.64*s.sheet.x,0.36+0.24*s.wrap.y,s.wrap.x);
    let shading=mix(shade,0.513,s.solo.x);
    var room=art*(1.-shading);
    if s.solo.x>0. {
        // Reserve headroom behind the soloist. Roll off only bright
        // areas of the illustration, leaving the dark detail in place.
        let delta=uv*2.-1.-soloCenter()*vec2f(1.,-1.);
        let focus=1.-smoothstep(0.23,1.31,dot(delta,delta));
        let value=dot(room,vec3f(0.27,0.59,0.14));
        room/=1.+0.91*s.solo.x*focus*max(0.,value-0.079);
        // Hold one lighting treatment for the entire phrase. Some
        // performances pull the scenery back under the notes. On an
        // open stage the last group leaves just a few points of light.
        // Protect a figure that is already framed beside the soloist.
        if s.solo.z>=60. {
            let point=delta/s.framing.z;
            let radius=dot(point,point);
            let cone=0.91+0.131*s.feeling.x-0.37*s.feeling.w;
            let outside=smoothstep(0.13,cone*1.731,radius);
            let band=sq(max(0.,1.-abs(0.911*cone-radius)));
            let spill=outside*(0.49+0.51*s.feeling.z);
            let face=0.37*s.framing.w*outside;
            let hue=mix(s.silks[1].rgb,s.silks[5].rgb,satur(0.5+0.47*point.x));
            let twilight=0.031+face+(0.33+0.37*band)*spill;
            let gloss=(0.073+0.19*s.feeling.w)*band;
            let halo=(vec3f(0.061,0.113,0.31)+0.39*hue)*gloss*(0.13+value);
            let night=select(0.,1.-s.framing.w,s.solo.z>=84.);
            let light=mix(room*twilight+halo,room*(0.011+0.006*outside),night);
            room=mix(room,light,sq(s.solo.x));
        }
    }
    let scene=1.-exp(-(room+wave.glow));
    return vec4f(waveDuet(uv,scene),1.);
}
