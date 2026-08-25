<?php
declare(strict_types=1);

final class ProjectSettings
{
    public const KEYS = ['target_platform','objective','min_duration_ms','max_duration_ms','edit_intensity'];

    public static function normalize(array $values, bool $partial = true): array
    {
        $result = [];
        foreach ($values as $key => $value) {
            if (!in_array($key, self::KEYS, true)) continue;
            if (in_array($key, ['min_duration_ms','max_duration_ms'], true)) {
                $value = filter_var($value, FILTER_VALIDATE_INT);
                if ($value === false || $value < 1000 || $value > 90000) throw new InvalidArgumentException($key);
                $result[$key] = (int)$value;
            } elseif ($key === 'edit_intensity') {
                $value = trim((string)$value);
                if (!in_array($value, ['calm','balanced','energetic'], true)) throw new InvalidArgumentException($key);
                $result[$key] = $value;
            } else {
                $max = $key === 'target_platform' ? 40 : 120;
                $value = mb_substr(trim((string)$value), 0, $max);
                if ($value === '') throw new InvalidArgumentException($key);
                $result[$key] = $value;
            }
        }
        if (!$partial) {
            $result += ['target_platform' => 'All platforms','objective' => 'Grow reach','min_duration_ms' => 15000,'max_duration_ms' => 45000,'edit_intensity' => 'balanced'];
        }
        $min = $result['min_duration_ms'] ?? null;
        $max = $result['max_duration_ms'] ?? null;
        if ($min !== null && $max !== null && $max < $min) throw new InvalidArgumentException('max_duration_ms');
        return $result;
    }

    public static function resolveValues(array $defaults, array $overrides): array
    {
        $defaults = self::normalize($defaults, false);
        $overrides = self::normalize($overrides, true);
        $resolved = [];
        foreach (self::KEYS as $key) {
            $resolved[$key] = [
                'value' => array_key_exists($key, $overrides) ? $overrides[$key] : $defaults[$key],
                'source' => array_key_exists($key, $overrides) ? 'overridden' : 'inherited',
            ];
        }
        if ($resolved['max_duration_ms']['value'] < $resolved['min_duration_ms']['value']) throw new InvalidArgumentException('max_duration_ms');
        return $resolved;
    }

    public static function snapshot(array $effective, int $revision, array $requestOverrides = []): array
    {
        $requestOverrides = self::normalize($requestOverrides, true);
        $snapshot = ['schema_version' => 'project-settings.v1','project_defaults_revision' => $revision];
        foreach (self::KEYS as $key) {
            $snapshot[$key] = array_key_exists($key, $requestOverrides) ? $requestOverrides[$key] : $effective[$key]['value'];
            $snapshot[$key . '_source'] = array_key_exists($key, $requestOverrides) ? 'request' : ($effective[$key]['source'] === 'overridden' ? 'video' : 'project');
        }
        if ($snapshot['max_duration_ms'] < $snapshot['min_duration_ms']) throw new InvalidArgumentException('max_duration_ms');
        return $snapshot;
    }

    public static function effective(PDO $pdo, int $projectId, int $videoId): array
    {
        $defaultsStatement = $pdo->prepare('SELECT revision,target_platform,objective,min_duration_ms,max_duration_ms,edit_intensity FROM project_defaults WHERE project_id=?');
        $defaultsStatement->execute([$projectId]);
        $defaults = $defaultsStatement->fetch();
        if (!$defaults) throw new RuntimeException('Project defaults are missing.');
        $revision = (int)$defaults['revision'];
        unset($defaults['revision']);
        $overrideStatement = $pdo->prepare('SELECT setting_key,value_json FROM project_video_setting_overrides WHERE video_id=?');
        $overrideStatement->execute([$videoId]);
        $overrides = [];
        foreach ($overrideStatement->fetchAll() as $row) $overrides[$row['setting_key']] = json_decode($row['value_json'], true, 16, JSON_THROW_ON_ERROR);
        return ['project_id' => $projectId,'video_id' => $videoId,'project_defaults_revision' => $revision,'settings' => self::resolveValues($defaults, $overrides)];
    }
}
