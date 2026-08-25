param(
    [string]$ProjectRoot = "E:\Clip SAAS"
)

$ErrorActionPreference = "Stop"

$source = Join-Path $ProjectRoot "data\inputs\video1.mp4"
$ass = Join-Path $ProjectRoot "data\exports\video1-new-reasoning-hook-subtitles-fixed.ass"
$full = Join-Path $ProjectRoot "data\exports\video1-new-reasoning-hook-subtitles-fixed.mp4"
$mobile = Join-Path $ProjectRoot "data\exports\video1-new-reasoning-hook-subtitles-fixed-mobile.mp4"

foreach ($required in @($source, $ass)) {
    if (-not (Test-Path -LiteralPath $required)) {
        throw "Required file is missing: $required"
    }
}

$assFilterPath = $ass.Replace("\", "/").Replace(":", "\:").Replace("'", "\'")

# The result-first section is intentionally reordered. A small continuous camera
# move prevents static source pauses from looking like a stalled render. CFR and
# a one-second closed GOP keep playback responsive on phones and tablets.
$filter = @"
[0:v]split=3[vbase0][vbase1][vbase2];
[vbase0]trim=start=11.96:end=16.56,setpts=PTS-STARTPTS,fps=25[v0];
[vbase1]trim=start=0:end=11.96,setpts=PTS-STARTPTS,fps=25[v1];
[vbase2]trim=start=22.02:end=32.56,setpts=PTS-STARTPTS,fps=25[v2];
[v0][v1][v2]concat=n=3:v=1:a=0[vcat];
[vcat]zoompan=z='if(lt(on,115),1+0.00050*on,if(lt(on,414),1.01+0.00020*(on-115),1.02+0.00016*(on-414)))':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=1:s=1080x608:fps=25,split=2[vbg][fg];
[vbg]scale=270:480:force_original_aspect_ratio=increase,crop=270:480,boxblur=12:6,scale=1080:1920:flags=bilinear,eq=brightness=-0.42:saturation=0.72[bg];
[bg][fg]overlay=(W-w)/2:(H-h)/2,ass='$assFilterPath',drawbox=x=0:y=0:w=iw:h=ih:color=white@0.14:t=fill:enable='between(t,4.60,4.70)+between(t,16.56,16.66)',fps=25,setsar=1[vout];
[0:a]asplit=3[abase0][abase1][abase2];
[abase0]atrim=start=11.96:end=16.56,asetpts=PTS-STARTPTS[a0];
[abase1]atrim=start=0:end=11.96,asetpts=PTS-STARTPTS[a1];
[abase2]atrim=start=22.02:end=32.56,asetpts=PTS-STARTPTS[a2];
[a0][a1][a2]concat=n=3:v=0:a=1,aresample=async=1:first_pts=0,loudnorm=I=-16:TP=-1.5:LRA=11[aout]
"@ -replace "`r?`n", ""

& ffmpeg -y -hide_banner `
    -ss 1110.41 -t 32.56 -i $source `
    -filter_complex $filter `
    -map "[vout]" -map "[aout]" `
    -c:v libx264 -preset medium -crf 20 -pix_fmt yuv420p `
    -profile:v main -level:v 4.0 -bf 0 -g 25 -keyint_min 25 -sc_threshold 0 `
    -c:a aac -b:a 128k -ar 48000 `
    -movflags +faststart -t 27.10 $full

if ($LASTEXITCODE -ne 0) {
    throw "Full-resolution render failed with exit code $LASTEXITCODE"
}

& ffmpeg -y -hide_banner -i $full `
    -vf "scale=720:1280:flags=lanczos,fps=25" `
    -c:v libx264 -preset medium -crf 23 -pix_fmt yuv420p `
    -profile:v main -level:v 3.1 -bf 0 -g 25 -keyint_min 25 -sc_threshold 0 `
    -c:a aac -b:a 96k -ar 48000 `
    -movflags +faststart $mobile

if ($LASTEXITCODE -ne 0) {
    throw "Mobile render failed with exit code $LASTEXITCODE"
}

Get-Item -LiteralPath $full, $mobile | Select-Object FullName, Length, LastWriteTime
