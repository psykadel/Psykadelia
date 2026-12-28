// Nightline. A rapid transit diagram for a city built of sound.
// Both sides receive the same dispatch at their origin. Farther along
// the route each train carries the stereo field from when it set out.
const NT_BLACK=vec3f(0.004,0.003,0.019);
const NT_IVORY=vec3f(1.47,1.23,0.83);

fn ntDye(line:f32)->vec3f {
    switch u32(line) {
        case 0u: {return vec3f(1.47,0.023,0.119);}
        case 1u: {return vec3f(1.61,0.741,0.051);}
        case 2u: {return vec3f(1.57,0.317,0.023);}
        case 3u: {return vec3f(1.63,0.077,0.031);}
        case 4u: {return vec3f(0.029,1.01,0.391);}
        case 5u: {return vec3f(0.611,1.29,0.067);}
        case 6u: {return vec3f(0.037,0.31,1.71);}
        case 7u: {return vec3f(0.719,0.051,1.41);}
        case 8u: {return vec3f(1.097,0.017,0.51);}
        case 9u: {return vec3f(1.47,0.513,0.371);}
        case 10u: {return vec3f(0.013,1.19,1.51);}
        default: {return vec3f(0.47,0.133,1.73);}
    }
}

fn ntFormat()->vec2f {
    return min(s.view.x,s.view.y)/s.view.xy;
}

fn ntProject(q:vec2f)->vec2f {
    let t=s.special.y;
    let seed=s.special.z*0.29;
    let orbit=smoothstep(3.3,11.4,t)*(1.-smoothstep(13.57,22.7,t));
    let wave=0.093*sin(0.319*t+seed);
    let sweep=vec2f(1.93*sin(0.337*t+seed),1.41*cos(0.41*t+seed));
    let xy=q-sweep;
    let radius=length(xy);
    let glass=1.-smoothstep(0.,17.73,radius);
    let focus=orbit*glass;
    let twist=wave+1.631*focus;
    let bend=turn(xy,twist)*(1.+focus*0.271);
    let center=mix(q,bend+sweep,0.93);
    let tall=s.view.x<s.view.y*0.87;
    let extent=max(s.view.x,s.view.y)/min(s.view.x,s.view.y);
    let zoom=0.093+0.0037*sin(0.311*t)+0.007*orbit;
    let image=(center-0.47*sweep)*zoom*vec2f(max(1.,extent*0.47),1.)+vec2f(0.053*s.stereo.x,0.);
    return select(image,vec2f(-image.y,image.x),tall);
}

fn ntGlow(i:f32,mile:f32)->vec4f {
    let key=(i+0.5)/12.;
    let current=sampleDetail(key*127.,0);
    let distance=min(233.,abs(mile)*7.21);
    let old=detailHistory(key,distance);
    let speaker=clamp(mile,-1.,1.);
    let gain=1.+0.89*speaker*(2.*old.x-1.);
    let live=sampleHistory(key,0.)+0.39*sampleHistory(key+0.027,0.)+0.39*sampleHistory(key-0.027,0.);
    let turnOn=satur((0.697*live+1.09*current.z)*(1.+0.89*speaker*(2.*current.x-1.)));
    let echo=sampleHistory(key,distance)+0.25*sampleHistory(key+0.027,distance)
        +0.25*sampleHistory(key-0.027,distance);
    let lamp=satur((1.13*echo+0.27*old.z)*gain);
    return vec4f(turnOn,lamp,gain*old.z,current.y);
}

fn ntOpen(i:f32,mile:f32)->f32 {
    let t=s.special.y;
    let m=abs(mile);
    let growth=smoothstep(0.,0.83,t-0.071*m-0.109*i);
    let rest=1.-0.69*smoothstep(21.85,24.97,t-0.113*m+0.039*i);
    return growth*rest;
}

struct NightTrain {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) uv:vec2f,
    @location(1) @interpolate(perspective,centroid) lamp:vec4f,
    @location(2) @interpolate(flat) dye:vec3f,
    @location(3) @interpolate(flat) i:f32,
}

@vertex fn nightRoad(@location(0) point:vec4f,@location(1) route:vec4f)->NightTrain {
    let i=route.x;
    let mile=route.y;
    let light=ntGlow(i,mile);
    let xy=ntProject(point.xy);
    let ahead=ntProject(point.xy+point.zw*0.13);
    let d=ahead-xy;
    let n=vec2f(-d.y,d.x)/max(0.0001,length(d));
    let enter=ntOpen(i,mile);
    let width=0.0129+0.0131*light.x+0.0061*light.y+0.0047*light.w;
    let hum=sin(1.73*mile-4.31*s.special.y);
    let slide=0.007*light.y*hum*route.w;
    let p=(xy+n*enter*(route.z*width+slide))*ntFormat();
    return NightTrain(vec4f(p,0.63-i*0.03,1.),vec2f(route.z,mile),light,ntDye(i),i);
}

fn ntTrain(mile:f32,i:f32)->vec2f {
    // Each onset dispatches up to three articulated cars on this route.
    let pair=2u*min(2u,u32(i/4.));
    let front=s.marks[pair]*8.32-abs(mile);
    let shape=smoothstep(vec4f(-0.07),vec4f(0.047),front)*(1.-smoothstep(vec4f(1.61),vec4f(1.77),front));
    let join=1.-smoothstep(vec4f(0.34),vec4f(0.49),abs(fract(1.73*front)-0.5));
    let glow=s.marks[pair+1u]*(1.+0.89*clamp(mile,-1.,1.)*s.side[pair/2u]);
    return clamp(vec2f(dot(shape*join,glow),dot(glow,1./(1.+front*front*17.))),vec2f(0.),vec2f(1.));
}

@fragment fn nightExpress(p:NightTrain)->@location(0) vec4f {
    let d=abs(p.uv.x);
    let train=ntTrain(p.uv.y,p.i);
    let band=1.-smoothstep(0.691,0.79,d);
    let rails=0.079+0.61*p.lamp.x+0.47*p.lamp.y+pin(d-0.517,0.093)*0.57;
    let light=p.dye*(rails+train.y*1.07+p.lamp.z*1.73);
    let fill=mix(NT_BLACK,light,band);
    let lamp=NT_IVORY*(1.41*train.x+0.671*p.lamp.z);
    return vec4f(fill+lamp*(1.-smoothstep(0.41,0.57,d)),1.);
}

struct NightHub {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) uv:vec2f,
    @location(1) @interpolate(flat) dye:vec3f,
    @location(2) @interpolate(flat) lamp:vec4f,
}

@vertex fn nightStop(@location(0) place:vec4f,@location(1) link:vec4f,
                     @builtin(vertex_index) v:u32)->NightHub {
    let corner=vec2f(f32(v/2u),f32(v%2u))*2.-1.;
    let xy=ntProject(place.xy);
    let a=ntGlow(place.z,place.w);
    let b=ntGlow(link.x,link.y);
    let light=max(a,b);
    let color=mix(ntDye(place.z),ntDye(link.x),0.5+0.39*(b.y-a.y));
    let stop=max(ntOpen(place.z,place.w),ntOpen(link.x,link.y));
    let arrival=max(ntTrain(place.w,place.z).y,ntTrain(link.y,link.x).y);
    let halo=0.0091*light.y+0.0081*light.z+0.007*light.x;
    let pulse=arrival*(0.29+0.71*link.z);
    let size=(0.017+0.015*link.z+halo+0.033*pulse)*stop;
    return NightHub(vec4f((xy+corner*size)*ntFormat(),0.191-link.z*0.11,1.),
        corner,color,vec4f(light.y,light.z,link.z,pulse));
}

@fragment fn nightPlatform(p:NightHub)->@location(0) vec4f {
    let r=length(p.uv);
    if r>1. {discard;}
    let band=1.-smoothstep(0.687,0.779,r);
    let ring=p.lamp.z*smoothstep(0.49,0.613,r);
    let core=NT_IVORY*(0.48+0.611*p.lamp.x+0.77*p.lamp.y);
    let dye=mix(p.dye*(0.17+0.29*p.lamp.x),core,ring);
    let bell=p.lamp.w*pin(r-0.901,0.047)*(0.17*core+1.43*p.dye);
    return vec4f(mix(NT_BLACK,dye,band)+core*pin(r,0.153)+bell,1.);
}

@vertex fn nightBlocks(@builtin(vertex_index) k:u32,@builtin(instance_index) j:u32)->Pixel {
    let q=vec2f(f32(k/2u)-56.,f32(j+k%2u)-32.)*0.641;
    return Pixel(vec4f(ntProject(q)*ntFormat(),0.9,1.),q);
}

@fragment fn nightCity(p:Pixel)->@location(0) vec4f {
    let q=p.uv;
    let grid=turn(q,0.319);
    let blockId=floor(grid);
    let h=seedAt(blockId);
    let plot=abs(fract(grid)-0.5);
    let edge=max(plot.x,plot.y);
    let block=1.-smoothstep(0.391,0.497,edge);
    let alley=1.-smoothstep(0.027,0.093,abs(plot.y-0.193*h));
    let top=1.-smoothstep(0.29,0.36,edge);
    let windows=pin(plot.y-0.327,0.039)*pin(plot.x-0.203,0.051);
    let zone=seedAt(floor(grid*0.25));
    let tint=mix(vec3f(0.031,0.061,0.13),vec3f(0.091,0.019,0.129),zone);
    let stone=tint*block*h*(1.-0.41*top-0.33*alley);
    let sodium=vec3f(0.47,0.31,0.197)*windows*smoothstep(0.63,0.91,h);
    let street=NT_BLACK+stone+sodium;
    let river=q.y-2.7*sin(0.413*q.x)-0.47*cos(0.71*q.x)-q.x*0.13;
    let wake=abs(river);
    let water=vec3f(0.011,0.087,0.147)*(0.83+0.17*sin(5.31*q.x-s.special.y*1.7));
    let banks=vec3f(0.017,0.19,0.23)*pin(wake-0.41,0.057);
    let trail=pin(river,0.073)*pin(fract(q.x*0.293-0.43*s.special.y)-0.5,0.067);
    let col=mix(water,street,smoothstep(0.41,0.55,wake))+banks+0.49*NT_IVORY*trail;
    return vec4f(col,1.);
}
