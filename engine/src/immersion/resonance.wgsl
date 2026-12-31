// Shared by the room and the mesh pipeline. All coordinates are in the
// recentered OpenXR space, independent of the viewer's current gaze.
struct Resonance {
    section:vec4f, low:vec4f, high:vec4f,
    ages:vec4f, weights:vec4f, sound:vec4f,
    drive:vec4f, // kick, snare, treble envelopes and distance along -Z
}
fn concertColour(field:Resonance, hue:f32)->vec3f {
    return mix(field.low.rgb,field.high.rgb,.5-.5*cos(hue*6.2831853));
}
// Each attack propagates out from the route, independent of head turns.
// A broad, bounded crest can light the rim, tunnel and motes at the same
// point in space without brightening the entire field of view at once.
fn concertWave(field:Resonance, p:vec3f)->f32 {
    let path=abs(p.z+field.drive.w)+.32*max(0.,length(p.xy)-1.);
    let delta=(path-field.ages*9.)*1.16;
    let falloff=max(vec4f(0.),1.-field.ages*.59);
    return min(1.,1.48*dot(field.weights*falloff,1./(1.+delta*delta)));
}
fn concertLight(field:Resonance, p:vec3f)->vec3f {
    let wave=concertWave(field,p);
    let below=clamp(.5-.22*p.y,0.,1.);
    let sound=field.sound;
    let tint=concertColour(field,.24+.24*sin(p.x*.68+p.z*.32+sound.w));
    return tint*(.09+1.04*wave+.24*sound.z)
        +field.low.rgb*(.36*below*sound.x)+field.high.rgb*(.31*(1.-below)*sound.y);
}

// Both pipelines share an 8 cm near plane and a 100 m far plane.
fn concertDepth(z:f32)->f32 {
    return (z-.08)*(100./99.92);
}
