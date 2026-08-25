<?php
declare(strict_types=1);

final class CaptionBuilder
{
    /** @return array<int, array{sequence_no:int,start_ms:int,end_ms:int,text:string,source_segment_id:int,confidence:?float}> */
    public static function fromTranscriptRows(array $rows, int $clipStartMs, int $clipEndMs, int $maxWords = 4): array
    {
        if ($clipEndMs <= $clipStartMs) {
            throw new InvalidArgumentException('Caption interval must have positive duration.');
        }
        $maxWords = max(1, min(8, $maxWords));
        $timedWords = [];
        $segments = [];
        foreach ($rows as $row) {
            $segmentId = (int)$row['transcript_segment_id'];
            if (!isset($segments[$segmentId])) {
                $segments[$segmentId] = [
                    'id' => $segmentId,
                    'start_ms' => (int)$row['segment_start_ms'],
                    'end_ms' => (int)$row['segment_end_ms'],
                    'text' => (string)$row['segment_text'],
                    'confidence' => isset($row['segment_confidence']) ? (float)$row['segment_confidence'] : null,
                    'words' => [],
                ];
            }
            if (($row['word_text'] ?? null) !== null) {
                $segments[$segmentId]['words'][] = [
                    'start_ms' => (int)$row['word_start_ms'],
                    'end_ms' => (int)$row['word_end_ms'],
                    'text' => trim((string)$row['word_text']),
                    'probability' => isset($row['word_probability']) ? (float)$row['word_probability'] : null,
                ];
            }
        }
        foreach ($segments as $segment) {
            if ($segment['end_ms'] <= $clipStartMs || $segment['start_ms'] >= $clipEndMs) continue;
            $words = $segment['words'];
            if (!$words) {
                $tokens = preg_split('/\s+/u', trim($segment['text']), -1, PREG_SPLIT_NO_EMPTY) ?: [];
                $span = max(1, $segment['end_ms'] - $segment['start_ms']);
                foreach ($tokens as $index => $token) {
                    $words[] = [
                        'start_ms' => $segment['start_ms'] + (int)round($span * $index / count($tokens)),
                        'end_ms' => $segment['start_ms'] + (int)round($span * ($index + 1) / count($tokens)),
                        'text' => $token,
                        'probability' => isset($segment['confidence']) ? (float)$segment['confidence'] : null,
                    ];
                }
            }
            foreach ($words as $word) {
                if ($word['end_ms'] <= $clipStartMs || $word['start_ms'] >= $clipEndMs || $word['text'] === '') continue;
                $start = max($clipStartMs, $word['start_ms']);
                $end = min($clipEndMs, $word['end_ms']);
                if ($end > $start) $timedWords[] = ['start_ms' => $start, 'end_ms' => $end, 'text' => $word['text'], 'segment_id' => $segment['id'], 'probability' => $word['probability'] ?? null];
            }
        }
        usort($timedWords, static fn(array $a, array $b): int => [$a['start_ms'], $a['end_ms']] <=> [$b['start_ms'], $b['end_ms']]);
        $cues = [];
        foreach (array_chunk($timedWords, $maxWords) as $phrase) {
            $probabilities = array_values(array_filter(array_column($phrase, 'probability'), static fn($value): bool => $value !== null));
            $cues[] = [
                'sequence_no' => count($cues) + 1,
                'start_ms' => $phrase[0]['start_ms'] - $clipStartMs,
                'end_ms' => $phrase[count($phrase) - 1]['end_ms'] - $clipStartMs,
                'text' => implode(' ', array_column($phrase, 'text')),
                'source_segment_id' => $phrase[0]['segment_id'],
                'confidence' => $probabilities ? array_sum($probabilities) / count($probabilities) : null,
            ];
        }
        return $cues;
    }
}
