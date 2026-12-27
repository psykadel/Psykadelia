# Native Windows equivalent of replay.sh gallery and contrasts.swift.
. "$PSScriptRoot\env.ps1"
if (-not (Test-Path -LiteralPath $cargo)) { & "$PSScriptRoot\bootstrap.ps1" }
$env:TIDE_SHADER_DIR = $null
$env:REPLAY_DIR = Join-Path $tools ("gallery-" + [guid]::NewGuid())
$env:RESPONSE_DIR = Join-Path $tools 'pairs'
New-Item -ItemType Directory -Force -Path $env:REPLAY_DIR,$env:RESPONSE_DIR | Out-Null
$env:WIDTH = '1920'
$env:HEIGHT = '1200'
$env:SCORE = '2'
$env:GALLERY_STILLS = '1'
$env:BRIDGE = '0'
$env:EDITION = '0'
try {
    Invoke-PsykadeliaCargo test --manifest-path $manifest --offline --release --locked --lib --features windows-app '--' --ignored --test-threads=1 verification::studio::replay response::equal_energy
} finally { $env:GALLERY_STILLS = $null }

$frames = @(Get-ChildItem -LiteralPath $env:REPLAY_DIR -Filter '*.bgra' -File | Sort-Object Name | ForEach-Object Name)
$rows = [Math]::Ceiling($frames.Count / 6)
function Write-PsykadeliaSheet($files, $layout, $output) {
    $inputFiles = 'concat:' + ($files -join '|')
    ffmpeg.exe -nostdin -v error -y -f rawvideo -pixel_format bgra -video_size 1920x1200 -i $inputFiles -vf $layout -frames:v 1 -q:v 2 $output
    if ($LASTEXITCODE) { throw "Could not render $output" }
}
Push-Location $env:REPLAY_DIR
try {
    Write-PsykadeliaSheet $frames "scale=408:-2:flags=lanczos,tile=6x${rows}:padding=5:color=0x080715" "$root\Verification\Loom\gallery.jpg"
    Write-PsykadeliaSheet $frames[14,162,207,232] 'scale=800:-2:flags=lanczos,tile=2x2:padding=6:color=0x080715' "$root\docs\screenshots.jpg"
} finally { Pop-Location }

# Match the Mac comparison layout with unscaled, opaque 800x500 frames.
Add-Type -AssemblyName System.Drawing
$comparisons = @(
    @('direction-14','CANTICLE','#e9a6ff','The voice bends down','The voice bends up'),
    @('bass-slide-36','LEVIATHAN','#80e6ff','The bass slides from 44 to 35 Hz','The bass slides from 44 to 65 Hz'),
    @('instrument-pan-139','CENOTE','#96efca','A note leans left','The same note leans right'),
    @('instrument-polarity-177','AZIMUTH','#ffbc7b','A note in phase on both channels','The note inverted on the right'),
    @('instrument-cymbal-pitch-162','KARST','#9fceff','A pulse at 6,581 Hz','A pulse at 8,934 Hz'),
    @('kick-99','CALDERA','#ff9385','A bass note holds','A kick drum joins the same note')
)
$sheet = [Drawing.Bitmap]::new(1712, (240 + 580 * $comparisons.Count))
$graphics = [Drawing.Graphics]::FromImage($sheet)
$graphics.TextRenderingHint = [Drawing.Text.TextRenderingHint]::AntiAliasGridFit
$graphics.Clear([Drawing.ColorTranslator]::FromHtml('#090815'))
function Write-PsykadeliaLabel($text, $left, $top, $size, $color, $family = 'Segoe UI Semibold') {
    $font = [Drawing.Font]::new($family,$size,[Drawing.GraphicsUnit]::Pixel)
    $brush = [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml($color))
    $graphics.DrawString($text,$font,$brush,[float]$left,[float]$top)
    $font.Dispose()
    $brush.Dispose()
}
$white = '#f4f0ff'
Write-PsykadeliaLabel 'P S Y K A D E L I A    /    2.0' 44 36 20 '#72eddc'
Write-PsykadeliaLabel 'How the spectrum moves' 40 62 52 $white 'Segoe UI Black'
Write-PsykadeliaLabel 'Each pair uses the same scene, clock, backing track and overall sound level.' 44 137 25 '#bab6d9' 'Segoe UI'
$format = [Drawing.Imaging.PixelFormat]::Format32bppRgb
for ($i = 0; $i -lt $comparisons.Count; $i++) {
    $row = $comparisons[$i]
    $top = 209 + $i * 580
    for ($j = 0; $j -lt 2; $j++) {
        $x = 44 + $j * 824
        Write-PsykadeliaLabel $row[1] $x ($top+6) 18 $row[2]
        Write-PsykadeliaLabel $row[3+$j] ($x+160) $top 26 $white
        $file = '{0}-{1}.bgra' -f $row[0],'ab'[$j]
        $bytes = [IO.File]::ReadAllBytes((Join-Path $env:RESPONSE_DIR $file))
        if ($bytes.Length -ne 1600000) { throw "Invalid frame $file" }
        $image = [Drawing.Bitmap]::new(800,500,$format)
        $bits = $image.LockBits([Drawing.Rectangle]::new(0,0,800,500),'WriteOnly',$format)
        [Runtime.InteropServices.Marshal]::Copy($bytes,0,$bits.Scan0,$bytes.Length)
        $image.UnlockBits($bits)
        $graphics.DrawImageUnscaled($image,$x,($top+49))
        $image.Dispose()
    }
}
$graphics.Dispose()
$codec = [Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object MimeType -eq 'image/jpeg'
$quality = [Drawing.Imaging.EncoderParameters]::new(1)
$quality.Param[0] = [Drawing.Imaging.EncoderParameter]::new([Drawing.Imaging.Encoder]::Quality,[long]96)
$sheet.Save("$root\Verification\Loom\response.jpg",$codec,$quality)
$quality.Dispose()
$sheet.Dispose()
