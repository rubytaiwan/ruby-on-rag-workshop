require "redcarpet"
require "yaml"

module ApplicationHelper
  # Render Markdown content to HTML
  # @param text [String] Markdown text to render
  # @return [String] HTML-safe rendered content
  def markdown(text)
    return "" if text.blank?

    # Extract and remove YAML front matter if present
    content = text.dup
    if content.start_with?("---")
      parts = content.split(/^---\s*$/, 3)
      if parts.length >= 3
        # parts[0] is empty, parts[1] is YAML, parts[2] is content
        content = parts[2].strip
      end
    end

    renderer = Redcarpet::Render::HTML.new(
      filter_html: false,
      hard_wrap: true,
      link_attributes: { target: "_blank", rel: "noopener noreferrer" }
    )

    markdown = Redcarpet::Markdown.new(
      renderer,
      autolink: true,
      tables: true,
      fenced_code_blocks: true,
      strikethrough: true,
      superscript: true,
      highlight: true,
      quote: true,
      footnotes: true,
      no_intra_emphasis: true
    )

    markdown.render(content).html_safe
  end

  # Extract YAML front matter from markdown text
  # @param text [String] Markdown text with optional YAML front matter
  # @return [Hash, nil] Parsed YAML metadata or nil if not present
  def extract_frontmatter(text)
    return nil if text.blank? || !text.start_with?("---")

    parts = text.split(/^---\s*$/, 3)
    return nil if parts.length < 3

    begin
      YAML.safe_load(parts[1], permitted_classes: [ Date, Time, Symbol ], aliases: true)
    rescue Psych::SyntaxError, Psych::DisallowedClass => e
      Rails.logger.warn("Failed to parse YAML front matter: #{e.message}")
      nil
    end
  end
end
