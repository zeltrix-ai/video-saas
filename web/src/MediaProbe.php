<?php
declare(strict_types=1);

final class MediaProbe
{
    private static function rawInspect(string $path): array
    {
        $ffprobe = getenv('CLIP_FFPROBE') ?: 'ffprobe';
        $command = [$ffprobe, '-v', 'error', '-show_streams', '-show_format', '-of', 'json', $path];
        $pipes = [];
        $process = proc_open($command, [1 => ['pipe', 'w'], 2 => ['pipe', 'w']], $pipes, null, null, ['bypass_shell' => true]);
        if (!is_resource($process)) throw new RuntimeException('ffprobe could not start.');
        $stdout = stream_get_contents($pipes[1]);
        $stderr = stream_get_contents($pipes[2]);
        fclose($pipes[1]);
        fclose($pipes[2]);
        $exitCode = proc_close($process);
        if ($exitCode !== 0) throw new InvalidArgumentException('The uploaded file is not readable: ' . trim($stderr));
        return json_decode($stdout ?: '{}', true, 64, JSON_THROW_ON_ERROR);
    }

    public static function inspect(string $path): array
    {
        $data = self::rawInspect($path);
        $video = null;
        foreach ($data['streams'] ?? [] as $stream) {
            if (($stream['codec_type'] ?? null) === 'video') {
                $video = $stream;
                break;
            }
        }
        $durationSeconds = (float)($data['format']['duration'] ?? 0);
        if (!$video || $durationSeconds <= 0) {
            throw new InvalidArgumentException('The uploaded file must contain a non-empty video stream.');
        }
        return [
            'duration_ms' => (int)round($durationSeconds * 1000),
            'width_px' => (int)($video['width'] ?? 0),
            'height_px' => (int)($video['height'] ?? 0),
            'video_codec' => (string)($video['codec_name'] ?? ''),
            'streams' => $data['streams'] ?? [],
        ];
    }

    public static function inspectAudio(string $path): array
    {
        $data = self::rawInspect($path);
        $audio = null;
        foreach ($data['streams'] ?? [] as $stream) {
            if (($stream['codec_type'] ?? null) === 'audio') { $audio = $stream; break; }
        }
        $durationSeconds = (float)($data['format']['duration'] ?? 0);
        if (!$audio || $durationSeconds <= 0) throw new InvalidArgumentException('The uploaded file must contain a non-empty audio stream.');
        return [
            'duration_ms' => (int)round($durationSeconds * 1000),
            'audio_codec' => (string)($audio['codec_name'] ?? ''),
            'sample_rate_hz' => (int)($audio['sample_rate'] ?? 0),
            'channel_count' => (int)($audio['channels'] ?? 0),
            'streams' => $data['streams'] ?? [],
        ];
    }
}
