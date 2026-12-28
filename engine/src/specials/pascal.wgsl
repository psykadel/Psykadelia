// Pascal. A pair of woven fronts grow away from the live seam.
// The cloth is woven anew from the stereo history before this pass.
// Rule 90 spreads and cancels seeds in Sierpinski triangles.
const PS_FIG=vec3f(0.057,0.013,0.039);
const PS_OBSIDIAN=vec3f(0.021,0.029,0.037);
const PS_EMBER=vec3f(1.223,0.137,0.057);
const PS_TURQUOISE=vec3f(0.053,0.631,0.677);
const PS_GRASS=vec3f(0.413,0.837,0.513);
const PS_SAND=vec3f(1.113,0.739,0.337);
const PS_WOOL=vec3f(1.157,1.119,0.837);

fn psCell(q:vec2i,ear:u32)->f32 {
    let c=u32(q.x&63);
    let r=clamp(q.y,0,27);
    let word=bands.cloth[r][ear*2u+c/32u];
    return f32((word>>(c%32u))&1u);
}
fn psDye(k:f32)->vec3f {
    let warm=mix(PS_EMBER,PS_SAND,smoothstep(0.27,0.73,k));
    let cool=mix(PS_TURQUOISE,PS_GRASS,smoothstep(0.,0.39,k));
    return mix(cool,warm,smoothstep(0.377,0.43,k));
}

// Fold the two lengths about a common dyed edge. The loom reads
// bass at one end and treble at the other, even during the wide shot.
struct Pascal {
    cloth:vec2f,
    seam:f32, key:f32, flight:f32, ear:u32,
}
fn psFrame(uv:vec2f)->Pascal {
    let t=s.special.y;
    let a=s.view.x/s.view.y;
    let id=s.special.z*0.371;
    let open=smoothstep(0.19,8.31,t);
    let flight=smoothstep(9.11,15.41,t);
    let end=smoothstep(18.71,25.49,t);
    let point=(uv-0.5)*2.;
    let p=select(point,vec2f(-point.y,point.x),a<1.);
    let roll=0.071*cos(0.39*t+id)*(1.-flight);
    let lens=mix(0.49,1.,open)*(1.+1.913*end);
    let aspect=max(a,1./a);
    let stretch=max(1.,aspect/1.951);
    let width=vec2f(aspect,1.);
    let q=turn(p*width,roll)/width;
    let tiles=vec2f(stretch,0.971*max(1.,1.417/aspect));
    let aim=q*lens*tiles+vec2f(0.31*(1.-open)*sin(id),0.);
    let x=1.-4.*abs(fract(0.25+0.25*aim.x)-0.5);
    let arc=0.091*sin(t*0.631+PI*x+id);
    let fold=0.111*(0.417-abs(x));
    let coord=aim.y-mix(arc,fold,flight)*(1.-end);
    let y=2.*fract(0.5+0.5*coord)-1.;
    let ear=select(0u,1u,y>0.);
    let z=abs(y)*17.31;
    let tex=vec2f(32.+x*31.,z);
    let key=satur(0.5+0.491*x);
    return Pascal(tex,z,key,flight,ear);
}

// Keep finished rows attached to the cloth. Instead of moving the
// whole field at 15 Hz, a shuttle replaces a single row on each side.
// Twenty rows divide the 60-step ring exactly.
fn psWeft(c:vec2i,ear:u32,t:f32)->f32 {
    let mark=i32(s.transport.x)/4;
    let age=(mark+20-c.y)%20;
    let q=vec2i(c.x,age);
    let a=psCell(q,ear);
    if age>0 {return a;}
    return mix(psCell(q+vec2i(0,20),ear),a,smoothstep(0.,1.,t));
}

fn psCloth(p:Pascal)->vec3f {
    let grid=p.cloth;
    let cell=vec2i(floor(grid));
    let local=fract(grid)-0.5;
    let sign=select(-1.,1.,p.ear==1u);
    let clock=(f32(u32(s.transport.x)%4u)+s.transport.y)*0.25;
    let a=psWeft(cell,p.ear,clock);
    let b=psWeft(cell+vec2i(1,1),p.ear,clock);
    let c=psWeft(cell+vec2i(-1,1),p.ear,clock);
    let left=step(0.,local.x+local.y);
    let right=step(0.,local.y-local.x);
    let flag=mix(mix(a,c,right),mix(b,a,right),left);
    let tile=vec2i(floor(grid/3.));
    let check=f32((tile.x+tile.y)&1);
    let braid=sin(0.41*grid.x+(TAU/10.)*grid.y);
    let base=mix(PS_FIG,PS_OBSIDIAN,check);
    let dye=psDye(fract(0.037*floor(grid.x/3.)+0.1*f32(tile.y)+0.231*sign));
    let warp=mix(base,dye,0.079+0.831*flag);
    let thread=pin(abs(local.x)-abs(local.y),0.057);
    let path=0.59+0.171*braid+0.81*check;
    let edge=pin(max(abs(local.x),abs(local.y))-0.5,0.043);
    let layer=warp*path+thread*0.137*PS_WOOL;
    return layer*(1.-0.29*edge);
}

// The same figure faces two different ends of the cloth. A diamond
// chest, hooked beak and rows of flight feathers share the live yarn.
fn psBird(q:vec2f,p:Pascal,pattern:vec3f,live:f32,residue:f32)->vec4f {
    let x=abs(q.x);
    let y=q.y;
    let tan=PS_SAND;
    let cord=PS_OBSIDIAN;
    let rust=mix(PS_EMBER,PS_SAND,0.41);
    let tip=mix(PS_WOOL,PS_GRASS,0.39);
    let mid=mix(PS_TURQUOISE,PS_FIG,0.33);
    let green=vec3f(0.013,0.857,0.43);
    let plum=vec3f(1.213,0.023,0.317);
    let shade=select(plum,green,p.ear==1u);
    let sun=select(PS_EMBER,PS_TURQUOISE,p.ear==1u);
    let sky=mix(sun,shade,p.flight);
    let black=PS_OBSIDIAN*0.59;
    var silk=vec3f(0.);
    var present=0.;
    // Stagger the lengths of neighboring feathers. Each pair
    // spans two bins and receives its own spectral attack.
    let root=1.113+0.219*floor(x);
    let u=fract(x*0.5);
    let span=4.13+2.419*live+1.173*residue;
    let v=y-root;
    let index=floor(0.5*x);
    let cap=min(14.917-root,span+0.591*sin(index*PI*0.5));
    let border=0.091+0.239*smoothstep(cap-1.,cap,v);
    let t=fract(v*0.673);
    let opposite=mix(mid,select(vec3f(0.017,0.19,0.77),PS_SAND,p.ear==1u),p.flight);
    let trim=select(opposite,sky,(i32(index)&1)==0);
    if v>=0. && v<cap && x<30. {
        silk=mix(trim,pattern,0.339)*(0.79+0.971*live);
        if v<1.17 {silk=tan;}
        if v<0.611 {silk=black;}
        if v>cap-1.531 {silk=mix(rust,tip,0.53*live);}
        if v>cap-0.631 {silk=tip;}
        if min(u,1.-u)<border && v>1.17 {silk=cord;}
        if abs(u-0.5)<0.091 {silk=tip*(0.411+live);}
        if abs(v-cap*0.53)+abs(u-0.5)*1.47<0.581 { silk=mix(black,tip,live); }
        let stitch=step(abs(t-0.5),0.071);
        silk+=tan*stitch*0.131;
        present=1.;
    }
    let chest=abs(y-4.271)*1.291+x;
    if chest<6.713 && y>0.731 {
        silk=select(black,tan,chest<6.113);
        if chest<5.49 {silk=mix(sky,pattern,0.431);}
        if chest<4.11 {silk=cord;}
        if chest<3.391 {silk=PS_WOOL;}
        if chest<2.11 {silk=sky;}
        if chest<1.11 {silk=black;}
        let yaw=atan2(y-4.271,q.x+0.00001);
        let pitch=u32(fract(yaw/TAU+0.25)*12.)%12u;
        let voice=s.notes[pitch/4u][pitch%4u];
        let hook=step(3.071,chest)*step(chest,5.831);
        silk+=hook*voice*(sky*1.71+PS_SAND*0.61);
        if chest<0.613+1.511*s.rhythm.z {silk=mix(sky,tip,s.rhythm.z);}
        present=1.;
    }
    // The two throats join the chest before the head turns back.
    let f=floor(q*2.);
    let i=f.x;
    let j=f.y;
    let neck=i>=-7. && i<=1. && j>=12.+0.511*i && j<=21.;
    let head=i>=-6. && i<=5. && j>=18. && j<=25. && abs(i+1.)+abs(j-22.)<=7.;
    let hook=i>3. && i<=10. && j<=26.-floor(0.67*(i-3.)) && j>=min(21.,30.-i*1.419);
    let crest=i<=-3. && i>=-12. && j>=24.+floor((i+3.)*0.5) && j<=26.+floor((i+3.)*0.5);
    if neck || head || hook || crest {
        silk=cord;
        if neck {
            let ribs=(i32(i)+10)%3;
            silk=select(trim,rust,ribs==0);
            if i==-7. {silk=tip;}
            if abs(j-15.+abs(i+2.)*0.53)<1. {silk=tan;}
            if j<14. {silk=mix(black,silk,0.37);}
        }
        if crest {
            silk=select(tan,rust,i< -8.);
        }
        if head {
            silk=mix(PS_WOOL,pattern,0.179);
            if j<=19. {silk=rust;}
        }
        if hook {
            silk=PS_EMBER;
            if j>=20. && i<9. {silk=PS_SAND;}
            if j==21. && i<8. {silk=cord;}
        }
        let pupil=abs(i-1.)+abs(j-22.);
        if pupil<=3. {silk=cord;}
        if pupil<=2. {silk=sky;}
        if pupil<=1. {silk=cord;}
        if pupil==0. {silk=PS_WOOL*(1.131+2.23*s.rhythm2.y);}
        present=1.;
    }
    return vec4f(silk,present);
}
// A weft thread floats over then under alternating bundles of
// warp. Suppress subpixel ribs as the camera moves away from the cloth.
fn psThread(grid:vec2f)->f32 {
    let v=grid*vec2f(5.,8.);
    let area=fwidth(v);
    let cell=floor(v);
    let above=f32((i32(cell.x)+i32(cell.y))&1);
    let height=sin(fract(v)*PI);
    let weave=mix(height.y,height.x,above);
    let lit=1.-smoothstep(0.191,0.651,max(area.x,area.y));
    let woof=sin(grid.y*TAU*4.);
    let fine=1.-smoothstep(0.61,1.571,area.y);
    return 1.+0.41*(weave-0.63)*lit+0.107*fine*woof;
}

@fragment fn pascalCloth(pixel:Pixel)->@location(0) vec4f {
    let p=psFrame(pixel.uv);
    let sign=select(-1.,1.,p.ear==1u);
    let grid=p.cloth;
    let local=sampleDetail(127.*p.key,0);
    let energy=sampleHistory(p.key,0.);
    let gain=1.+0.91*sign*(local.x*2.-1.);
    let live=satur((sqrt(energy)*(0.713+0.83*p.key)+0.41*local.z)*gain);
    let level=sqrt(sampleHistory(p.key,4.*p.seam));
    let panel=psCloth(p);
    let rise=smoothstep(1.21,7.071,s.special.y);
    let q=vec2f((grid.x-32.)*sign,p.seam);
    let bird=psBird(q,p,panel,live,level);
    let aura=pin(p.seam-6.,4.31);
    let earth=mix(PS_FIG,PS_OBSIDIAN,aura);
    let ground=mix(earth,panel,0.281-0.171*rise);
    let stage=mix(ground,bird.rgb,bird.a*(0.191+0.809*rise));
    let line=1.-smoothstep(0.051,0.091,p.seam);
    let middle=mix(PS_EMBER,PS_SAND,live);
    let selvedge=mix(middle,PS_WOOL,line);
    let seam=1.-smoothstep(0.331+0.439*live,0.447+0.439*live,p.seam);
    let fiber=psThread(p.cloth);
    let hem=pin(p.seam-15.31,0.171);
    let rhombus=abs(fract(q.x*0.25)-0.5)+abs(p.seam-16.51)*0.51;
    let yarn=select(PS_FIG,PS_SAND,rhombus<0.49 && rhombus>0.259);
    let border=select(stage,yarn,p.seam>15.31);
    let color=mix(border+0.53*hem*PS_EMBER,selvedge,seam);
    return vec4f(color*(0.791+0.371*level)*fiber,1.);
}
