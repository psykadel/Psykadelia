// Echo. A singing broadside. Cut the word from four soft blocks.
// The type in the middle is happening now. Its impressions up and down
// the sheet are the notes that passed here before it.
struct EchoColumn {
    @builtin(position) pos:vec4f,
    @location(0) at:vec2f,
    @location(1) live:vec4f,
    @location(2) high:vec4f,
    @location(3) low:vec4f,
    @location(4) crest:vec4f,
    @location(5) trough:vec4f,
}

fn echoTap(key:f32,delay:f32)->vec4f {
    let a=sampleHistory(key,delay);
    let d=detailHistory(key,delay);
    return vec4f(1.119*a+0.17*d.w,2.*d.x-1.,d.z,d.y*satur(1.71*a+0.47*d.w));
}

@vertex fn echoColumn(@builtin(vertex_index) i:u32)->EchoColumn {
    let key=f32(i/2u)/512.;
    let uv=vec2f(key,f32(i%2u))*2.-1.;
    return EchoColumn(vec4f(uv,0.,1.),uv,echoTap(key,0.),echoTap(key,31.),
        echoTap(key,55.),echoTap(key,97.),echoTap(key,172.));
}

fn ecBlock(p:vec2f,size:vec2f,r:f32)->f32 {
    let d=abs(p)-size+r;
    return min(0.,max(d.x,d.y))+length(max(d,vec2f(0.)))-r;
}
fn ecCut(a:f32,b:f32,r:f32)->f32 {
    let x=max(0.,r-abs(a+b));
    return max(a,-b)+x*x*(0.25/r);
}

fn echoGlyph(p:vec2f,id:u32,w:f32,stress:f32)->f32 {
    // Give the convex and concave corners different radii, like a
    // round engraving tool cutting back into the shoulder of a stroke.
    let arch=p.y+sin(p.x*4.71+stress)*0.019;
    let hole=vec2f(p.x-0.031*stress,arch);
    let stem=vec2f(p.x+0.023*sin(4.*arch+stress),p.y);
    let face=vec2f(0.431,0.439);
    switch id {
        case 0u: {
            let edge=ecBlock(stem,face,0.127);
            let notch=vec2f(p.x-0.39,abs(arch)-0.157-0.009*cos(8.*p.x+stress));
            return ecCut(edge,ecBlock(notch,vec2f(0.539,0.059-w),0.039),0.091);
        }
        case 1u: {
            let edge=ecBlock(p,face,0.342);
            let inside=ecBlock(hole,vec2f(0.163,0.218)-w,0.137);
            let cut=ecBlock(vec2f(p.x-0.359,arch),vec2f(0.371,0.083-w),0.049);
            let open=-ecCut(-inside,cut,0.141);
            return ecCut(edge,open,0.081);
        }
        case 2u: {
            let edge=ecBlock(stem,face,0.131);
            let cut=ecBlock(vec2f(hole.x,abs(arch)-0.519),vec2f(0.107-w,0.391),0.071);
            return ecCut(edge,cut,0.093);
        }
        default: {
            let edge=ecBlock(p,face,0.381);
            let counter=vec2f(hole.x+stress*p.y*0.19,hole.y);
            return ecCut(edge,ecBlock(counter,vec2f(0.131,0.217)-w,0.12),0.079);
        }
    }
}

@fragment fn echoType(p:EchoColumn)->@location(0) vec4f {
    let t=s.special.y;
    let spin=s.special.z*1.38;
    let curve=smoothstep(3.17,10.13,t)*(1.-smoothstep(15.31,23.7,t));
    let a=0.91+0.47*curve;
    let skew=-0.039*s.stereo.x;
    let x=p.at.x*2.021;
    let aspect=s.view.x/s.view.y;
    let y=p.at.y*clamp(1.89/aspect,1.14,1.91)+a*0.089*sin(2.31*x-0.49*t+spin)
        +0.051*cos(3.91*x+t*0.713);
    let strike=0.017*s.rhythm.x+0.0031*s.rhythm.z;
    let h=(0.497+0.51*curve+0.073*sin(t*0.43)-strike)*y+(0.51+0.17*curve)*y*y*y;
    let line=floor(h+0.5);
    let count=abs(line);
    let echo=select(select(p.trough,p.crest,line>0.),select(p.low,p.high,line>0.),count<1.5);
    let signal=select(echo,p.live,count<0.5);
    // Left impressions develop upward, right downward. In mono the
    // phrase bleeds equally into both margins of the poster.
    let channel=1.-0.79*sign(line)*signal.y;
    let light=satur((signal.x+0.79*signal.z)*channel);
    let pan=signal.y*light;
    let tilt=0.139*a*sin(3.31*y+0.371*t+spin)+0.057*sin(7.81*y-t*0.63);
    let room=1.-p.at.x*p.at.x;
    let qx=x+(tilt-0.021*pan+skew+curve*y*0.231)*room;
    let id=u32(fract(0.5+qx*0.25)*4.);
    let q=vec2f(fract(qx)-0.5,h-line);
    let weight=0.014*light-0.006;
    let stress=sin(t*0.57+spin+f32(id)*1.7+line);
    let glyph=echoGlyph(q,id,weight,stress)-weight;
    let feather=clamp(fwidth(glyph)*0.61,0.0003,0.053);
    let saffron=vec3f(1.513,0.709,0.019);
    let ruby=vec3f(1.17,0.011,0.061);
    let iris=vec3f(0.109,0.018,0.49);
    let jade=vec3f(0.019,1.13,0.79);
    let navy=vec3f(0.012,0.0021,0.047);
    let paper=vec3f(1.83,1.49,0.73);
    let orchid=vec3f(1.17,0.017,0.39);
    let field=0.5+0.5*cos(1.91*x+1.73*h-t*0.59+spin);
    let ground=mix(navy,iris,field*0.51);
    let cut=u32(s.special.z)%3u;
    let delay=select(select(orchid,jade,line>0.),select(saffron,orchid,line>0.),cut==2u);
    let sunny=mix(saffron,paper,0.093+0.091*field);
    let bright=select(sunny,jade,cut==2u);
    let acid=select(bright,delay,count>0.);
    let principal=select(mix(ruby,orchid,curve),mix(iris,jade,0.29*curve),cut==2u);
    let body=select(principal,iris,count>0.);
    // Draw a second, lighter ink with a gapped halftone screen.
    // Out-of-phase sound slips the dot screen out of register with
    // the engraved contours. Let the offset travel with each note.
    let u=turn(vec2f(qx,1.44*h),0.417)*18.+signal.w*vec2f(0.41,0.39);
    let dist=length(fract(u)-0.5);
    let sw=length(fwidth(u));
    let size=clamp(sw*0.37,0.01,0.47);
    let halftone=mix(1.-smoothstep(0.31-size,0.31+size,dist),0.301,smoothstep(0.57,1.13,sw));
    let split=0.5+0.5*cos(3.71*h+1.79*x-t*0.79);
    let spot=0.4*halftone+0.57*split+0.26*light;
    let bias=smoothstep(0.37,0.81,spot);
    let walls=mix(body,acid,bias);
    let feather2=satur(feather*41.);
    let rings=0.5+0.5*cos(156.*glyph-4.17*t+4.31*light-2.871*signal.w);
    let groove=mix(smoothstep(0.71-feather2,0.77+feather2,rings),0.34,smoothstep(0.013,0.023,feather));
    let carve=1.-smoothstep(-0.051,-0.031,glyph);
    let stripe=mix(navy,paper,0.15+0.78*smoothstep(0.47,0.59,field));
    let fill=mix(walls,stripe,0.79*carve*groove);
    let focus=1./(1.+count*0.613);
    let fade=mix(0.673,1.31,light)+0.53*signal.z*channel;
    var rgb=ground;
    rgb=mix(rgb,acid*focus,1.-smoothstep(0.023-feather,0.023+feather,glyph));
    rgb=mix(rgb,navy,1.-smoothstep(0.013-feather,0.013+feather,glyph));
    rgb=mix(rgb,fill*focus*fade,1.-smoothstep(-feather,feather,glyph));
    let grain=0.91+0.18*seedAt(floor(p.pos.xy));
    return vec4f(rgb*grain,1.);
}
