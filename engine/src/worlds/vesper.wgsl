// Vesper • a continuous flight through a nave of coloured glass.
// Intersect the first visible arch along the ray, then solve for the side
// wall only if the ray passed into a bay. The reflected hall shares the
// same projection and the same test, without a second scene draw.
struct Aisle { eye:f32, horizon:vec2f, turn:f32, march:f32, spacing:f32 }
fn aisle()->Aisle{
    let t=s.orbit.x;
    let nod=TAU*fract(s.wheel.z/8.);
    let eye=0.129*sin(nod+1.3)+0.047*s.pose.x;
    let drift=vec2f(0.123*sin(nod-0.94),-0.084+0.074*cos(nod+0.39)+0.048*s.pose.y);
    let lean=0.094*sin(nod-0.319)+0.047*s.pose.z;
    let travel=0.083333333*s.wheel.x+0.143*t;
    let step=1.476+0.189*cos(2.4*edition(20.));
    return Aisle(eye,drift,lean,travel,step);
}
fn hallProject(p:vec2f,z:f32,room:Aisle)->vec2f{
    let q=(p-vec2f(room.eye,0.))/z;
    return room.horizon+turn(q,room.turn);
}

fn vesperFold(x:f32,z:f32,note:f32)->Fold{
    let room=aisle();
    let t=s.orbit.x;
    let q=abs(x);
    let tip=0.642+0.053*s.tone.x;
    let phi=max(0.,1.-q/tip)*1.285;
    let ray=vec2f(cos(phi),sin(phi));
    let drop=max(0.,q-tip)*3.293;
    let tooth=cos(22.71*q+0.351*t-1.731*z);
    let wave=0.067*tooth+0.031*cos(43.1*q+5.21*z+0.27*t);
    let width=1.39+wave+0.371*z-0.631*note;
    let coord=vec2f(sign(x),1.)*(ray*width+vec2f(-cos(1.285)*width,0.296-drop));
    let zoom=2.08+0.32*cos(0.391*t)-0.174*s.chapter.w;
    let depth=zoom+7.41*z*z+0.53*z*tooth;
    let illuminated=hallProject(coord,depth,room);
    let pulse=sin(9.428*x-0.371*t+4.131*z);
    return Fold(illuminated,0.673+0.18*tooth+0.071*pulse,3.39*q+0.65*tooth+3.11*z);
}
fn vesperOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let a=TAU*u;
    let noteRing=TAU*fract(s.wheel.z/8.);
    let r=0.088+0.19*k+0.161*note+0.039*scatter;
    let petals=cos(8.*a-noteRing)+0.36*cos(16.*a-2.*noteRing);
    return aisle().horizon+vec2f(cos(a),sin(a))*r*(1.+0.231*petals);
}

// Distances are measured along the flat sides and around the curved top.
fn vaultRay(d:vec2f,z:f32,eye:f32)->vec2f{
    let point=d*z+vec2f(eye,0.);
    let y=max(point.y,-1.512-point.y);
    return vec2f(abs(point.x)+0.417,y-0.321);
}
fn vaultRadius(p:vec2f)->f32{
    return length(vec2f(p.x,max(0.,p.y)));
}
fn bayAt(d:vec2f,before:f32,after:f32,eye:f32)->f32{
    // The outside shell is convex on either side of the floor reflection.
    var lo=before;
    var hi=after;
    for(var k=0;k<8;k++){
        let middle=0.5*(lo+hi);
        let radius=vaultRadius(vaultRay(d,middle,eye));
        if radius>1.79 {hi=middle;}else{lo=middle;}
    }
    let v0=vaultRadius(vaultRay(d,lo,eye));
    let v1=vaultRadius(vaultRay(d,hi,eye));
    return mix(lo,hi,satur((1.79-v0)/max(v1-v0,0.00001)));
}

fn tessera(q:vec2f,t:f32,shade:f32,note:f32)->vec3f {
    let point=turn(q,0.079*sin(0.37*t+shade));
    let r=length(point);
    let a=atan2(point.y,point.x);
    let gold=vec3f(1.61,0.751,0.226);
    let lapis=vec3f(0.031,0.133,1.223);
    let ruby=vec3f(1.171,0.017,0.216);
    let mint=vec3f(0.013,0.783,0.827);
    let rim=pin(r-0.941,0.016)+0.417*pin(r-0.869,0.008);
    let jewel=0.5+0.5*sin(shade*1.471+2.39*edition(20.));
    let count=8.+2.*floor(2.997*jewel);
    let phase=fract(a*count/TAU+0.5)-0.5;
    let v=vec2f(cos(phase*TAU/count),sin(phase*TAU/count))*r;
    let u=vec2f((v.x-0.536)*1.13,v.y*count*0.187);
    let petal=length(u);
    let marquise=abs(u.y)+0.86*sq(u.x*1.47);
    let diamond=abs(v.x-0.593)+1.63*abs(v.y);
    let stone=pin(diamond-0.183,0.016);
    let mica=abs(fract(vec2f(v.x+0.55*abs(v.y),v.x-0.55*abs(v.y))*15.)-0.5);
    let cracks=pin(min(mica.x,mica.y)-0.45,0.067);
    let chips=noise2(v*vec2f(21.,17.)+shade);
    let seed=vec2f((u.x-0.037)*1.51,u.y);
    let bead=length(seed);
    let fleck=length(seed-vec2f(-0.046,0.035));
    let burnish=0.5+0.5*cos(a*count+3.71*r-0.213*t);
    let pearls=pin(bead,0.065)+0.67*pin(bead-0.104,0.009)+0.86*pin(fleck,0.017);
    let facet=cos(3.*atan2(seed.y,seed.x)+0.41*t);
    let crystal=0.56+0.39*abs(facet);


    let lead=abs(petal-0.314);
    let brass=pin(lead-0.024,0.005);
    let grout=min(abs(marquise-0.329),abs(diamond-0.316));
    let rim2=pin(petal-0.389,0.009)+0.614*pin(marquise-0.281,0.0081);
    let face=mix(lapis,mint,satur(0.41+0.453*cos(count*a+4.18*r+0.39*t)+0.171*chips));
    let change=0.5+0.5*sin(shade*2.41+0.51*t+2.61*note);
    let fire=mix(mix(ruby,mint,sq(jewel)),gold,change*sq(chips));
    let sheen=0.5+0.5*cos(5.37*shade+0.51*t+9.61*r);
    let wax=mix(fire,face,0.159+0.719*sheen);
    let ray=mix(wax,face,smoothstep(0.326,0.36,petal));
    let base=mix(ray,fire,0.73*pin(diamond,0.147));
    let pane=base*(0.101+0.31*satur(chips+0.29*note)+0.38*note);
    let glass=pane*(0.631+0.51*sq(crystal)+0.31*sq(burnish))*(1.-0.22*cracks);
    let shade0=vec3f(0.014,0.011,0.049);
    let close=smoothstep(0.0061,0.021,min(lead,grout));
    let shadow=mix(shade0,glass,close);
    let sun=0.153+0.42*note+0.261*chips;
    let filigree=gold*(rim+0.61*stone+0.42*rim2+0.414*brass)*sun;
    let key=mix(gold,vec3f(0.217,1.14,1.316),0.77*burnish);
    let halo=filigree+key*pearls*(0.184+0.39*note)*crystal;
    let heart=pin(r-0.186-0.032*cos(count*a-0.13*t),0.011);
    let inset=mix(0.046*lapis+mint*(0.237+0.417*note)*heart,shadow,smoothstep(0.18,0.21,r));
    let gem=pin(r,0.067)*gold;
    return inset+halo+gem;
}

fn vesperGlass(v:f32,walk:f32,t:f32,lit:f32,depth:f32)->vec3f{
    let z=walk;
    let stripe=floor(z)-32.*floor(z/32.);
    let across=fract(z)*2.-1.;
    let upright=(v+1.075)*0.689;
    let row=floor(upright);
    let along=fract(upright)*2.-1.;
    let margin=min(1.-abs(across),1.-abs(along));
    let trim=pin(margin-0.077,0.013)+0.61*pin(margin-0.139,0.009);
    let pane=vec2f(across,along);
    let pattern=7.11*row+3.542*stripe;
    let axis=length(pane);
    let crystal=tessera(pane*1.187,0.427*t,pattern,lit);
    let jade=vec3f(0.021,0.614,0.716);
    let golden=vec3f(1.53,0.741,0.221);
    let gilt=mix(jade,golden,0.53+0.437*cos(3.71*pattern+v));
    let frame=vec3f(0.007,0.004,0.021)+0.189*jade*pin(margin-0.026,0.009);
    let corner=abs(pane)-0.731;
    let cut=abs(corner.x)+abs(corner.y);
    let cornerGem=gilt*(0.069*pin(cut,0.159)+0.57*pin(cut-0.187,0.011));
    let enamel=pin(cut-0.128,0.008)+0.68*pin(cut-0.053,0.0037);
    let spur=length(abs(pane)-vec2f(0.612,0.54));
    let scrolled=pin(spur-0.181,0.008)*smoothstep(0.721,0.941,axis);
    let brace=frame+cornerGem+(0.136*enamel+0.138*scrolled+0.232*trim)*gilt;
    let center=1.-smoothstep(0.757,0.838,axis);
    let wall=mix(brace,crystal,center);
    let border=0.36+0.56*smoothstep(0.013,0.47,margin);
    return wall*border;
}

fn colonnade(x:f32,y:f32,t:f32,lit:f32)->vec3f{
    let v=y+0.57;
    let lamp=vec2f((x-0.179)*1.46,v-0.147);
    let u=satur(x/0.37);
    let a=acos(2.*u-1.);
    let fluting=0.47+0.487*cos(11.*a);
    let rim=pin(x-0.021,0.008)+0.37*pin(x-0.36,0.0031);
    let bevel=pin(cos(5.5*a),0.15);
    let night=vec3f(0.003,0.011,0.027);
    let lapis=vec3f(0.041,0.143,0.287);
    let gold=vec3f(1.6,0.589,0.111);
    let cold=vec3f(0.017,0.719,0.873);
    let air=pin(v+0.237,0.386);
    let metal=mix(night,lapis,0.53*fluting*air);
    let key=0.047+0.696*pin(u-0.292,0.071)+0.384*pin(u-0.631,0.063);
    let silk=gold*(0.114*rim+0.413*key*sq(fluting))+cold*bevel*key*0.35;
    let d=min(abs(v+0.316),abs(v-0.427));
    let dress=gold*(0.417*pin(d,0.017)+0.261*pin(d-0.071,0.0056))*sq(0.14+0.847*sin(a));
    let glow=length(lamp*vec2f(1.,0.54));
    let light=pin(glow,0.037)*(0.553+0.84*lit);
    let gem=abs(lamp.x)+0.39*abs(lamp.y);
    let trim=pin(gem-0.093,0.0047)+0.46*pin(gem-0.121,0.0036);
    let halo=vec3f(1.67,0.396,0.044)*light+gold*trim*0.219;
    let edge=0.24+0.76*smoothstep(0.,0.061,x)*(1.-smoothstep(0.284,0.364,x));
    return metal+(silk+dress+halo)*edge;
}
fn vesperCarving(x:f32,v:f32,key:f32,t:f32,lit:f32)->vec3f{
    let marble=vec2f(x*12.2,v*2.29+key);
    let stone=weaveCloud(marble);
    let groove=cos(7.*x+0.33*t);
    let relief=cos(63.*x+2.04*stone+1.21*sin(4.11*v+0.18*t));
    let scroll=v*11.3+0.31*t+0.57*key;
    let frieze=0.244+0.034*sin(scroll)+0.016*sin(2.*scroll+stone);
    let braid=pin(x-frieze,0.0047)+0.61*pin(x+frieze-0.478,0.0037);
    let bead=pin(x-0.235,0.038)*sq(satur(cos(2.*scroll)));
    let matte=vec3f(0.021,0.012,0.044);
    let shadow=vec3f(0.037,0.041,0.147);
    let lapis=mix(shadow,vec3f(0.019,0.326,0.461),sq(stone));
    let auric=mix(vec3f(0.944,0.237,0.037),vec3f(1.886,1.067,0.19),stone);
    let rose=mix(vec3f(0.777,0.026,0.369),vec3f(0.101,0.136,0.974),satur(0.5+0.51*cos(key+v*3.51)));
    let band=pin(x-0.031,0.011)+0.48*pin(x-0.064,0.0031)+0.54*pin(x-0.174,0.0067)+0.47*pin(x-0.329,0.013);
    let sheen=satur(0.33+0.381*relief+0.191*groove);
    let bevel=sq(satur(0.5+0.49*cos(53.1*x+0.7*stone)));
    let pillar=mix(matte,lapis,sq(sheen))*(0.391+0.94*stone);
    let reflected=pin(v+0.13,0.36)+0.526*pin(v-1.52,0.411);
    let gold=auric*(0.476*band+0.387*braid)*(0.369+0.75*sheen);
    let gem=rose*(0.681*bead+0.64*pin(x-0.115,0.021))*(0.58+lit);
    let warm=auric*0.187*pin(x-0.011,0.063)*reflected;
    let depthShade=0.161+0.861*smoothstep(0.008,0.103,0.37-x);
    let column=(pillar+gold+gem+warm+0.111*bevel*auric)*depthShade;
    let ledge=min(abs(v+0.86),abs(v+0.009));
    let rings=pin(ledge-0.073,0.011)+0.52*pin(ledge-0.036,0.007);
    let cap=column*(0.901-0.58*pin(ledge,0.091))+auric*(0.41*rings+0.17*pin(ledge,0.023));
    let base=colonnade(x,v,t,lit);
    return mix(cap,base,1.-smoothstep(-0.069,0.029,v))+0.16*auric*rings;

}

fn mosaicFloor(floorPos:vec2f,t:f32,under:vec3f,amp:f32)->vec3f {
    let stone=floorPos*vec2f(1.13,1.25);
    let water=noise2(stone*vec2f(7.2,12.8)+vec2f(-0.023*t,0.187*t));
    let tile=abs(fract(stone)-0.5);
    let d=min(0.5-tile.x,0.5-tile.y);
    let metal=pin(d,0.013);
    let onyx=vec3f(0.004,0.009,0.042)*water;
    let line=pin(abs(floorPos.x)-0.77,0.0062)+0.68*pin(abs(floorPos.x)-0.837,0.0041);
    let weave=pin(abs(floorPos.x)-0.277-0.12*cos(stone.y*(TAU*1.2)+0.37*t),0.011);
    let path=pin(floorPos.x,0.261);
    let gold=vec3f(1.361,0.586,0.074);
    let fade=0.61+0.21*water;
    let reflected=under*(0.43+0.37*water)*(1.-0.481*metal);
    let wake=gold*(line*0.477+weave*0.117+0.074*path)*(0.415+amp);
    return onyx+reflected*fade+wake;
}
@fragment fn vesper(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,15u);
    if q.gain<=0.{return vec4f(0.);}
    let t=s.orbit.x;
    let room=aisle();
    let direct=turn(q.p-room.horizon,-room.turn);
    let below=max(0.,-direct.y);
    let floorZ=0.756/max(0.014,below);
    let rough=noise2(vec2f(6.1*direct.x,43.2*direct.y+0.27*t))-0.5;
    let ray=direct+below*0.024*vec2f(rough,0.49*rough);
    let step=room.spacing;
    let first=1.-fract(room.march);
    var depth=13.;
    var pos=vec2f(0.);
    var contact=false;
    for(var i=0;i<7;i++){
        let z=step*(first+f32(i));
        let p=vaultRay(ray,z,room.eye);
        if vaultRadius(p)>1.42 {
            depth=z;
            pos=p;
            contact=true;
            break;
        }
    }
    let r=length(ray);
    let phi=atan2(ray.y,ray.x);
    let glass=tessera(ray*6.3,t,1.7,q.band);
    let rose=0.41+0.58*sq(0.51+0.481*cos(12.*phi+0.41*t));
    let gate=pin(r-0.124-0.04*rose,0.011);
    let zenith=vec3f(0.053,0.41,1.16);
    let source=pin(r,0.216)*zenith;
    let keyhole=1.-smoothstep(0.081,0.14,r);
    let heaven=glass*(1.-0.77*keyhole)+0.473*gate*zenith+0.293*source;

    var rgb=heaven;
    var light=q.band;
    if contact{
        let marble=vaultRadius(pos)-1.42;
        var pane=marble>0.37;
        if pane{
            depth=bayAt(ray,max(0.,depth-step),depth,room.eye);
            pos=vaultRay(ray,depth,room.eye);
        }
        let offset=atan2(max(pos.y,0.),pos.x);
        let v=1.47*offset+min(pos.y,0.);
        let walk=depth/step+room.march;
        let lit=height(127.*satur((v+1.09)*0.345),0);
        light=lit;
        let key=floor(walk+0.5)-32.*floor((walk+0.5)/32.);
        var structure=vec3f(0.);
        if pane{
            structure=vesperGlass(v,walk,t,lit,depth);
        }else{
            structure=vesperCarving(marble,v,key,t,lit);
        }
        let haze=smoothstep(3.62*step,5.98*step,depth);
        let mist=vec3f(0.061,0.027,0.187)*sq(0.19+0.076*depth);
        rgb=mix(structure*(1.04-0.066*depth)+mist,heaven,haze);
    }
    if floorZ<depth {
        let floorPoint=vec2f(room.eye+direct.x*floorZ,floorZ/step+room.march);
        let fog=smoothstep(3.61*step,5.97*step,floorZ);
        let fromWall=smoothstep(0.,0.03,depth-floorZ);
        rgb=mix(rgb,mosaicFloor(floorPoint,t,rgb,light),fromWall*(1.-fog));
    }
    let halo=source*(0.077+0.091*q.band);
    let streak=pin(cos(21.*phi+2.86*sin(7.*phi-0.341*t)),0.214);
    let rayColor=zenith*0.061*streak*pin(r-0.237,0.371);
    let sparks=dust(ray*14.61-vec2f(0.18*t,0.342*t),t)*vec3f(1.61,0.916,0.441);
    return expose(q,rgb+halo+rayColor+sparks);
}
