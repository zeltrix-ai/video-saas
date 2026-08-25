USE clip_saas;

CREATE TABLE IF NOT EXISTS transcript_words (
  transcript_word_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  transcript_segment_id BIGINT UNSIGNED NOT NULL,
  sequence_no INT UNSIGNED NOT NULL,
  start_ms BIGINT UNSIGNED NOT NULL,
  end_ms BIGINT UNSIGNED NOT NULL,
  word_text VARCHAR(255) NOT NULL,
  probability DECIMAL(6,5) NULL,
  UNIQUE KEY uq_transcript_word_sequence (transcript_segment_id, sequence_no),
  CONSTRAINT fk_transcript_word_segment FOREIGN KEY (transcript_segment_id) REFERENCES transcript_segments(transcript_segment_id) ON DELETE CASCADE,
  CONSTRAINT ck_transcript_word_time CHECK (end_ms > start_ms)
) ENGINE=InnoDB;
