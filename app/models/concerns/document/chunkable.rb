# frozen_string_literal: true

require "pragmatic_segmenter"

module Document::Chunkable
  extend ActiveSupport::Concern

  private

  def chunk_document(content, source_file)
    sections = parse_markdown_structure(content)
    chunks = []
    chunk_index = 0

    sections.each do |section|
      section_chunks = chunk_section(section[:content], section[:heading_path], source_file, chunk_index)
      chunks.concat(section_chunks)
      chunk_index += section_chunks.size
    end

    chunks
  end

  def parse_markdown_structure(content)
    lines = content.lines
    sections = []
    current_section = { heading_path: "", content: "", level: 0 }
    heading_stack = []

    lines.each do |line|
      if (match = line.match(/^(\#{1,6})\s+(.+)$/))
        sections << current_section.dup if current_section[:content].strip.present?

        level = match[1].length
        heading_text = match[2].strip
        heading_stack = heading_stack[0...level - 1]
        heading_stack << heading_text

        current_section = { heading_path: heading_stack.join(" > "), content: "", level: level }
      else
        current_section[:content] += line
      end
    end

    sections << current_section if current_section[:content].strip.present?
    sections
  end

  def chunk_section(content, heading_path, source_file, start_index)
    cleaned_content = clean_content(content)
    content_token_count = count_tokens(cleaned_content)

    if content_token_count <= chunking_chunk_size
      return [ {
        content: cleaned_content,
        source_file: source_file,
        heading_path: heading_path,
        chunk_index: start_index,
        metadata: { token_count: content_token_count, is_complete_section: true }
      } ]
    end

    chunks = []
    paragraphs = split_into_paragraphs(cleaned_content)
    current_chunk = ""
    current_index = start_index

    paragraphs.each do |para|
      current_tokens = count_tokens(current_chunk)
      para_tokens = count_tokens(para)

      if para_tokens > chunking_chunk_size
        if current_chunk.strip.present?
          chunks << build_chunk(current_chunk.strip, source_file, heading_path, current_index, false)
          current_index += 1
          current_chunk = ""
        end

        clean_para = para.encode("UTF-8", invalid: :replace, undef: :replace, replace: "")
        tokens = chunking_tokenizer.encode(clean_para)
        (0...tokens.length).step(chunking_chunk_size - chunking_overlap) do |i|
          sub_tokens = tokens[i, chunking_chunk_size]
          begin
            sub_text = chunking_tokenizer.decode(sub_tokens)
          rescue Tiktoken::UnicodeError => e
            Rails.logger.warn("Failed to decode tokens, using original text slice: #{e.message}")
            char_per_token = clean_para.length / tokens.length
            start_char = (i * char_per_token).to_i
            end_char = ((i + chunking_chunk_size) * char_per_token).to_i
            sub_text = clean_para[start_char...end_char] || clean_para
          end

          chunks << build_chunk(sub_text.strip, source_file, heading_path, current_index, false, { is_forced_split: true })
          current_index += 1
        end
        next
      end

      if current_tokens + para_tokens > chunking_chunk_size && current_chunk.present?
        chunks << build_chunk(current_chunk.strip, source_file, heading_path, current_index, false)
        current_chunk = get_overlap_text(current_chunk) + para + "\n\n"
        current_index += 1
      else
        current_chunk += para + "\n\n"
      end
    end

    chunks << build_chunk(current_chunk.strip, source_file, heading_path, current_index, false) if current_chunk.strip.present?
    chunks.compact
  end

  def build_chunk(content, source_file, heading_path, chunk_index, is_complete, extra_metadata = {})
    return nil if content.blank?

    {
      content: content,
      source_file: source_file,
      heading_path: heading_path,
      chunk_index: chunk_index,
      metadata: { token_count: count_tokens(content), is_complete_section: is_complete }.merge(extra_metadata)
    }
  end

  def clean_content(content)
    content.gsub(/\[\[_TOC_\]\]/, "").gsub(/\n{3,}/, "\n\n").strip
  end

  def split_into_paragraphs(content)
    natural_paragraphs = content.split(/\n\n+/).map(&:strip).reject(&:blank?)
    result = []

    natural_paragraphs.each do |para|
      if para.length < 100
        result << para
        next
      end

      current_group = []
      current_length = 0

      segment_sentences(para).each do |sentence|
        if current_length > 0 && current_length + sentence.length > 500
          result << current_group.join(" ")
          current_group = [ sentence ]
          current_length = sentence.length
        else
          current_group << sentence
          current_length += sentence.length
        end
      end

      result << current_group.join(" ") if current_group.any?
    end

    result.reject(&:blank?)
  end

  def segment_sentences(text)
    PragmaticSegmenter::Segmenter.new(text: text, language: normalized_chunking_language).segment
  rescue StandardError => e
    Rails.logger.warn("Sentence segmentation failed: #{e.message}, falling back to simple split")
    text.split(/[.!?]+\s+|[。！？；]+/).map(&:strip).reject(&:blank?)
  end

  def normalize_language(lang)
    case lang.to_s.downcase
    when "zh", "chinese", "中文" then :zh
    when "ja", "japanese", "日本語" then :ja
    when "ko", "korean", "한국어" then :ko
    when "es", "spanish", "español" then :es
    when "fr", "french", "français" then :fr
    when "de", "german", "deutsch" then :de
    else :en
    end
  end

  def get_overlap_text(text)
    clean_text = text.encode("UTF-8", invalid: :replace, undef: :replace, replace: "")
    tokens = chunking_tokenizer.encode(clean_text)
    return text if tokens.length <= chunking_overlap

    begin
      chunking_tokenizer.decode(tokens[-chunking_overlap..]) + "\n\n"
    rescue Tiktoken::UnicodeError => e
      Rails.logger.warn("Failed to decode overlap tokens: #{e.message}")
      char_count = (clean_text.length * chunking_overlap / tokens.length).to_i
      (clean_text[-char_count..] || clean_text) + "\n\n"
    end
  rescue StandardError => e
    Rails.logger.error("Error in get_overlap_text: #{e.message}")
    "\n\n"
  end

  def count_tokens(text)
    return 0 if text.blank?

    clean_text = text.encode("UTF-8", invalid: :replace, undef: :replace, replace: "")
    chunking_tokenizer.encode(clean_text).length
  rescue StandardError => e
    Rails.logger.warn("Token counting failed: #{e.message}, using character length / 4 as estimate")
    text.length / 4
  end

  def chunking_chunk_size = @chunking_chunk_size ||= RagConfig[:chunk_size]
  def chunking_overlap = @chunking_overlap ||= RagConfig[:chunk_overlap]
  def chunking_tokenizer = @chunking_tokenizer ||= Tiktoken.encoding_for_model("gpt-3.5-turbo")
  def normalized_chunking_language = @normalized_chunking_language ||= normalize_language(language)
end
