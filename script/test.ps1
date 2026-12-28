param([ValidateSet('standard','music','graphics','motion','expression','transitions','loopback','window')][string]$Suite = 'standard')
. "$PSScriptRoot\env.ps1"
if (-not (Test-Path -LiteralPath $cargo)) { & "$PSScriptRoot\bootstrap.ps1" }
$env:TIDE_SHADER_DIR = $null
$base = @('test','--manifest-path',$manifest,'--release','--locked','--offline','--features','windows-app')
if ($Suite -eq 'standard') {
    Invoke-PsykadeliaCargo @base --lib --bin Psykadelia
    exit
}
$target = @('--lib')
$filters = switch ($Suite) {
    music { 'rhythm::lab:: harmony::tests:: vocalise::tests:: long_memory afterimage_track afterimage_dynamics song_phrases composition:: arrangement_lab tempo_changes studio::listening:: layered_attacks attack_support' }
    graphics { 'first_light live_atlas onset_pixels clock_seams event_to_frame background_compilation cancel_startup musical_reach instrument_response instrument_pitch instrument_geometry sculpture_projection currents_follow_only_submitted_frames stereo_wave_overlay' }
    motion { 'subpixel_walk instrument_motion special_motion special_highlights' }
    expression { 'response::equal_energy' }
    transitions { 'transition_endpoints special_handoffs stereo_lighting room_lighting' }
    loopback { $target = @('--bin','Psykadelia'); 'prepare_loopback' }
    window { $target = @('--bin','Psykadelia'); 'window_smoke' }
}
$names = $filters.Split(' ')
Invoke-PsykadeliaCargo @base @target '--' --ignored --nocapture --test-threads=1 @names
