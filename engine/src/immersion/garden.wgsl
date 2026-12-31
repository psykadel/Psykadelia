// LOCAL is right handed. -Z is the audience's initial forward direction.
// Music animates the instruments, never the view or horizon.
struct Score {
    eye:vec4f, rotation:vec4f, fov:vec4f, pulse:vec4f, song:vec4f,
    current:vec4f, following:vec4f, instrument:vec4f, special:vec4f,
    bands:array<vec4f,128>,
}
@group(0) @binding(0) var<uniform> s:Score;
@group(0) @binding(1) var paint:texture_2d<f32>;
@group(0) @binding(2) var silk:sampler;

const tau = 6.2831853;
struct V {
    @builtin(position) clip:vec4f,
    @location(0) point:vec3f,
    @location(1) uv:vec2f,
    @location(2) aura:vec4f,
    @location(3) @interpolate(flat) role:u32,
}

fn rotate(q:vec4f,p:vec3f)->vec3f{
    return p+2.*cross(q.xyz,cross(q.xyz,p)+q.w*p);
}
fn hash(x:f32)->f32 {
    let k=fract(x*.1031);
    return fract(k*(k+33.33)*(k+k));
}
fn pigment(uv:vec2f)->vec3f {
    return textureSampleLevel(paint,silk,uv,0.).rgb;
}
fn prism(h:f32)->vec3f {
    let tint=.52+.48*cos(vec3f(.08,.42,.73)*tau+h*tau);
    return tint*tint;
}
// Local coordinates along the tangent, vertical axis and inward normal.
// Common endpoints keep the ribs attached through a phrase handoff.
fn shape(a:vec4f, t:f32, phase:f32, amp:f32)->vec3f {
    let arch=sin(t*3.141593);
    let k=t*tau;
    let r=phase*a.z+tau*a.y;
    let p=k+r;
    switch u32(a.x) {
        case 0u: { return vec3f(.53*sin(p), .55*cos(k),1.3*arch+.35*cos(r)); }
        case 1u: { return vec3f(1.4*sin(k),.76*cos(k)+.38*sin(r),.46*cos(p)); }
        case 2u: { return vec3f(.11*sin(p*3.),2.*t-.72+.54*cos(r),.42*arch); }
        case 3u: { return vec3f(.57*sin(2.*k+r),.65*cos(2.*k+r),.91*sin(p)); }
        case 4u: { return vec3f(t-.5,.7*sin(p)+.4*cos(k),.9*cos(p)); }
        case 5u: { return vec3f(2.3*(t-.5),.33*sin(r)+.27*sin(k),.4*cos(p)); }
        case 6u: { return vec3f(.53*(2.*t-1.),1.-abs(2.*t-1.)+.32*sin(r),.33*sin(3.*k)); }
        case 7u: { return vec3f(.36*sin(4.*k+r),arch*cos(r),.48*cos(3.*k+r)); }
        case 8u: { return vec3f(.17*sin(p),.3*sin(r)+amp*.36*sin(k*3.),1.75*(t-.5)); }
        case 9u: { return vec3f(.32*sin(p),1.4*t-.6+.4*sin(r),.48*sin(3.*k+r)); }
        case 10u:{ return vec3f(.68*abs(2.*t-1.),.82*sin(k)+.4*cos(r),.7*arch); }
        default: { return vec3f(sin(k)*arch,.68*cos(p),.58*sin(2.*p)); }
    }
}
// A closed surface with the same poles through every handoff. Longitude
// counts are integral so the back of the sculpture has no seam.
fn shell(form:vec4f, az:f32, lat:f32, phase:f32)->f32 {
    let petals=cos(az*form.z+phase);
    let lace=sin(lat*form.z+phase);
    let folds=sin(az*3.+lat*5.+phase);
    switch u32(form.x) {
        case 0u: { return .28*petals-.26*cos(lat*4.); }
        case 1u: { return .22*sin(lat*7.)+.12*folds; }
        case 2u: { return .31*abs(petals)-.24*cos(lat*6.); }
        case 3u: { return .27*folds+.19*lace; }
        case 4u: { return .23*lace+.15*petals; }
        case 5u: { return .29*abs(lace)+.12*cos(az*4.); }
        case 6u: { return .25*abs(petals)+.24*abs(lace); }
        case 7u: { return .32*petals*lace; }
        case 8u: { return .31*petals+.09*folds; }
        case 9u: { return .22*folds+.18*lace; }
        case 10u:{ return .34*abs(folds)+.15*abs(petals); }
        default: { return .32*cos(az*2.)-.24*cos(lat*5.); }
    }
}
fn grid(id:u32,cols:u32,rows:u32)->vec2f {
    let n=id%6u;
    let x=select(0u,1u,n==1u || n==4u || n==5u);
    let y=select(0u,1u,n==2u || n==3u || n==5u);
    return vec2f(f32((id/6u)%cols+x)/f32(cols),f32(id/(cols*6u)+y)/f32(rows));
}

@vertex fn vertex(@builtin(vertex_index) id:u32,@builtin(instance_index) instance:u32)->V {
    var o:V;
    let time=s.pulse.x;
    let motion=s.pulse.w;
    let f=s.fov;
    if instance==0u {
        let q=vec2f(f32((id<<1u)&2u),f32(id&2u));
        o.clip=vec4f(2.*q-1.,1.,1.);
        o.point=rotate(s.rotation,vec3f(mix(f.xz,f.yw,q),-1.));
        return o;
    }
    var p:vec3f;
    if instance==1u {
        // The live pigment becomes a scalloped, concave relief. Fine
        // changes in luminance affect light more than physical depth.
        let uv=grid(id,144u,88u);
        let q=uv*2.-1.;
        let c=pigment(uv);
        let lift=dot(c,vec3f(.22,.65,.13));
        let theta=q.x*1.15;
        let d=4.58-.59*lift+.36*q.y*q.y+.16*cos(5.*theta)*cos(q.y*4.);
        p=vec3f(d*sin(theta),-q.y*3.05,-d*cos(theta));
        o.uv=uv;
        o.role=1u;
    } else if instance<146u {
        let solo=instance>=130u;
        let n=select(instance-2u,instance-130u,solo);
        let uv=grid(id,select(28u,80u,solo),6u);
        let u=uv.x;
        let span=select(f32(n)/128.,u,solo);
        let band=s.bands[min(u32(128.*span),127u)];
        let amp=min(band.x+.22*band.w,1.);
        let wave=band.y*.25*motion;
        let corner=select(1.,-1.,(n&1u)==1u);
        let stripe=f32(n%8u);
        let phase=select(tau*span,(u-.5)*2.52+select(0.,3.141593,n>=8u),solo);
        let radial=vec3f(sin(phase),0.,-cos(phase));
        let side=vec3f(cos(phase),0.,sin(phase));
        let bend=phase+time*.078;
        var point=mix(shape(s.current,u,bend,amp),shape(s.following,u,bend,amp),s.following.w);
        if solo {
            let fresh=shape(vec4f(4.,.2,4.,0.),u,phase+.14*stripe+time*.08,amp);
            let lead=shape(s.instrument,u,bend+.14*stripe,amp);
            point=mix(fresh,lead,s.instrument.w);
        }
        point=mix(point,shape(s.special,u,bend+.12*stripe,amp),s.special.w);
        let sweep=sin(u*3.141593);
        let edge=uv.y*tau;
        var width=(.022+.062*sweep+.03*amp*motion)*(.68+.58*hash(f32(n)));
        var dist=6.65+1.1*cos(phase*7.)-point.z;
        var height=corner*(1.64+1.7*u+point.y+.18*amp*motion);
        var lateral=point.x+wave;
        if solo {
            dist=2.64+.115*stripe-.23*point.z;
            height=-1.15-.085*stripe+.29*point.y+(.08+.47*motion)*amp+.15*wave;
            lateral=.16*point.x;
            width=(.009+.012*amp)*sweep;
        }
        p=radial*(dist+width*cos(edge))+side*lateral;
        p.y=height+width*sin(edge);
        let tint=pigment(vec2f(.08+.84*span,.3+.4*hash(f32(n))));
        let colour=prism(.64+stripe*.038+span*.19+.077*cos(time*.1)+.12*band.y);
        o.aura=vec4f(.47*tint+.59*colour,amp+.25*band.z);
        o.uv=uv;
        o.role=select(2u,3u,solo);
    } else if instance>=2194u {
        let n=instance-2194u;
        let uv=grid(id,72u,40u);
        let az=uv.x*tau;
        let lat=(uv.y-.5)*3.141593;
        let phase=f32(n)*1.7+.11*time;
        let a=1.36+f32(n)*.89;
        let radial=vec3f(sin(a),0.,-cos(a));
        let tangent=vec3f(cos(a),0.,sin(a));
        let up=vec3f(0.,1.,0.);
        let pole=n>=5u;
        let fixed=select(5.55*radial+up*(.32+.38*sin(3.*a)),select(6.7,-6.7,n==6u)*up,pole);
        let band=s.bands[(n*19u+9u)%128u];
        var form=mix(shell(s.current,az,lat,phase),shell(s.following,az,lat,phase),s.following.w);
        form=mix(form,shell(s.instrument,az,lat,phase),s.instrument.w);
        form=mix(form,shell(s.special,az,lat,phase),s.special.w);
        let size=select(1.23,2.52,pole)*(1.+.055*band.x*motion+cos(lat)*form);
        let normal=cos(lat)*(cos(az)*tangent+sin(az)*up)-sin(lat)*radial;
        let flower=cos(lat)*(cos(az)*tangent+sin(az)*radial)+sin(lat)*up;
        p=fixed+select(normal,flower,pole)*size;
        let spectrum=prism(.53+.04*f32(n)+.14*sin(lat*2.+phase)+.05*s.song.x);
        let dye=pigment(vec2f(.5+.44*cos(az)*cos(lat),.5+.44*sin(az)*cos(lat)));
        o.aura=vec4f(.41*dye+.71*spectrum,band.x+.28*band.z);
        o.uv=uv;
        o.role=select(5u,6u,n==2u);
    } else {
        let n=f32(instance-146u);
        let uv=grid(id,1u,1u)*2.-1.;
        let a=hash(n)*tau;
        let height=hash(n+37.)*2.-1.;
        let band=s.bands[instance%128u];
        let lift=sin(.19*time+n)*.035+band.x*.028*motion;
        let r=3.+10.*hash(n+11.);
        let dir=vec3f(cos(a)*sqrt(1.-height*height),height,sin(a)*sqrt(1.-height*height));
        p=dir*r+vec3f(0.,lift,0.);
        p+=rotate(s.rotation,vec3f(uv*(.025+.039*hash(3.*n)),0.));
        o.aura=vec4f(prism(.56+.45*hash(4.*n)),band.w);
        o.uv=uv;
        o.role=4u;
    }
    o.point=p;
    let v=rotate(vec4f(-s.rotation.xyz,s.rotation.w),p-s.eye.xyz);
    let z=-v.z;
    let ndc=(2.*v.xy-z*(f.yw+f.xz))/(f.yw-f.xz);
    o.clip=vec4f(ndc,(z-.08)*1.002,z);
    return o;
}

// Seamless celestial curtains and a stationary, level pool underfoot.
fn sky(ray:vec3f)->vec3f {
    let d=normalize(ray);
    let t=s.pulse.x*.08;
    let knots=sin(d.x*8.+sin(d.z*7.+t)+t);
    let haze=sin(d.z*6.+knots*2.-t);
    let arc=d.y-.27-.095*knots-.13*haze;
    let aurora=.24/(1.+arc*arc*23.)+.12/(1.+arc*arc*550.);
    let thread=.52+.48*cos(65.*d.x+71.*d.z+6.*knots+4.*haze);
    let spray=sin(11.*knots+13.*haze+28.*d.y);
    let veil=cos(21.*d.y+5.*knots+3.*haze+1.3*spray);
    let crown=pow(max(0.,1.-abs(veil)),4.);
    let ink=pigment(vec2f(.5+.45*d.x,.52-.41*d.y));
    let nebula=mix(vec3f(.09,.38,.88),vec3f(.84,.13,.54),.5+.5*haze);
    var col=vec3f(.014,.008,.047)+(.44*ink+nebula)*(.04+aurora*(.43+.34*thread+.53*crown));
    if d.y < -.02 && s.eye.y > -1.55 {
        let hit=s.eye.xz+d.xz*((-1.65-s.eye.y)/d.y);
        let r=length(hit);
        let rings=abs(fract(r*.62)-.5);
        let water=.06+.17/(1.+rings*rings*870.)+.12/(1.+abs(r-2.6)*12.);
        let ripples=sin(14.*r+knots*2.+haze);
        col+=(water+.031*ripples+.03)*nebula*smoothstep(.025,.3,-d.y);
    }
    return col;
}

@fragment fn light(o:V)->@location(0) vec4f {
    var colour:vec3f;
    var opacity=1.;
    let dist=length(o.point-s.eye.xyz);
    let edge=smoothstep(.85,1.65,dist);
    if o.role==0u {
        colour=sky(o.point);
    } else if o.role==1u {
        let q=o.uv*2.-1.;
        let a=q*q;
        let iris=dot(a,a)+.09*sin(q.x*8.)*cos(q.y*7.);
        opacity=(1.-smoothstep(.39,1.,iris))*edge;
        colour=pigment(o.uv)*.94;
    } else if o.role>=5u {
        let n=normalize(cross(dpdx(o.point),dpdy(o.point)));
        let angle=abs(dot(n,normalize(o.point-s.eye.xyz)));
        let glaze=pow(1.-angle,2.);
        let uv=o.uv*tau;
        let filigree=sin(9.*uv.x+2.*sin(6.*uv.y+s.pulse.x*.21));
        let cells=abs(cos(8.*uv.y+filigree)*sin(9.*uv.x));
        let wire=.018/(.018+cells*cells);
        let hot=pow(max(0.,1.-cells),8.);
        let glint=pow(abs(dot(n,normalize(vec3f(.59,.68,.74)))),14.);
        colour=o.aura.rgb*(.16+.32*angle+.68*glaze+.42*wire+.31*o.aura.w);
        let glimmer=.39*glint+.24*hot+.29*glaze;
        colour+=glimmer*vec3f(.89,.92,1.);
        // The rear lantern dissolves when a rigged mesh takes its place.
        opacity=edge*select(1.,1.-smoothstep(0.,.72,s.song.w),o.role==6u);
    } else if o.role==4u {
        let r=dot(o.uv,o.uv);
        opacity=(1.-smoothstep(.02,1.,r))*edge;
        colour=(.46+o.aura.rgb)*(.72+.45*o.aura.w)/(1.+10.*r);
    } else {
        let rim=abs(cos(o.uv.y*tau));
        let filament=pow(rim,10.);
        let shine=pow(.5+.5*cos(12.57*o.uv.y+o.uv.x*8.+s.pulse.x*.35),9.);
        colour=o.aura.rgb*(.27+.48*rim+.36*o.aura.w)+(.43*filament+.24*shine)*(.48+o.aura.rgb);
        opacity=edge*select(.87,.96,o.role==3u);
    }
    if opacity<.005 { discard; }
    // Soft highlight shoulder, including on sudden percussion attacks.
    colour=colour/(1.+.26*colour*colour);
    return vec4f(colour*s.eye.w,opacity);
}
