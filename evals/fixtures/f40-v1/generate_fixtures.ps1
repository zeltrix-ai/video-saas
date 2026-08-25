[CmdletBinding()]
param(
    [string]$Ffmpeg = 'E:\Clip SAAS\tools\ffmpeg\bin\ffmpeg.exe'
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path

function Invoke-FrozenFfmpeg([string[]]$Arguments) {
    & $Ffmpeg -hide_banner -loglevel error -y @Arguments
    if ($LASTEXITCODE -ne 0) { throw "FFmpeg fixture generation failed with exit code $LASTEXITCODE." }
}

Invoke-FrozenFfmpeg @('-f','lavfi','-i','testsrc2=size=320x180:rate=24:duration=3','-f','lavfi','-i','sine=frequency=880:sample_rate=16000:duration=3','-shortest','-c:v','libx264','-preset','ultrafast','-crf','32','-pix_fmt','yuv420p','-c:a','aac','-b:a','48k',(Join-Path $root 'gaming-en-very-short.mp4'))
Invoke-FrozenFfmpeg @('-f','lavfi','-i','testsrc=size=240x240:rate=12:duration=12','-f','lavfi','-i','sine=frequency=360:sample_rate=16000:duration=12','-f','lavfi','-i','sine=frequency=540:sample_rate=16000:duration=12','-filter_complex','[1:a][2:a]amix=inputs=2:normalize=0[a]','-map','0:v','-map','[a]','-shortest','-c:v','libx264','-preset','ultrafast','-crf','32','-pix_fmt','yuv420p','-c:a','aac','-b:a','48k',(Join-Path $root 'podcast-en-two-speaker.mp4'))
Invoke-FrozenFfmpeg @('-f','lavfi','-i','testsrc=size=320x180:rate=5:duration=20','-f','lavfi','-i','sine=frequency=440:sample_rate=16000:duration=20','-shortest','-c:v','libx264','-preset','ultrafast','-crf','32','-pix_fmt','yuv420p','-c:a','aac','-b:a','48k',(Join-Path $root 'education-bn-screenshare.mp4'))
Invoke-FrozenFfmpeg @('-f','lavfi','-i','smptebars=size=180x320:rate=10:duration=45','-f','lavfi','-i','anoisesrc=color=pink:sample_rate=16000:duration=45:amplitude=0.05','-shortest','-c:v','libx264','-preset','ultrafast','-crf','32','-pix_fmt','yuv420p','-c:a','aac','-b:a','48k',(Join-Path $root 'commentary-es-noisy-vertical.mp4'))
Invoke-FrozenFfmpeg @('-f','lavfi','-i','testsrc2=size=320x180:rate=8:duration=60','-f','lavfi','-i','sine=frequency=660:sample_rate=16000:duration=60','-shortest','-c:v','libx264','-preset','ultrafast','-crf','32','-pix_fmt','yuv420p','-c:a','aac','-b:a','48k',(Join-Path $root 'product-en-medium.mp4'))
Invoke-FrozenFfmpeg @('-f','lavfi','-i','color=c=black:size=160x90:rate=1:duration=600','-an','-c:v','libx264','-preset','ultrafast','-crf','36','-pix_fmt','yuv420p',(Join-Path $root 'unclear-none-long-silent.mp4'))

Get-ChildItem -LiteralPath $root -Filter '*.mp4' | Sort-Object Name | ForEach-Object {
    [pscustomobject]@{ name=$_.Name; bytes=$_.Length; sha256=(Get-FileHash -Algorithm SHA256 -LiteralPath $_.FullName).Hash }
}
