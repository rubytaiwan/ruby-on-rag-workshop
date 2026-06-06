require "yaml"

class DocumentsController < ApplicationController
  def index
    @documents = Document.order(created_at: :desc).includes(:document_chunks)
    @stats = Document.get_statistics
  end

  def show
    @document = Document.find(params[:id])

    if @document.file.attached?
      raw_content = @document.file.download
      @content = raw_content.force_encoding("UTF-8")

      # Extract metadata from YAML front matter
      @metadata = extract_document_metadata(@content)
    else
      flash[:alert] = "Document file not found: #{@document.filename}"
      @content = ""
      @metadata = nil
    end
  rescue StandardError => e
    Rails.logger.error("Error reading document #{@document.filename}: #{e.message}")
    flash[:alert] = "Error reading document: #{e.message}"
    @content = ""
    @metadata = nil
  end

  def create
    uploaded_files = params[:file]
    auto_index = params[:auto_index] == "1"
    language = params[:language].presence || RagConfig[:default_document_language]

    if uploaded_files.blank?
      redirect_to documents_path, alert: "Please select files to upload"
      return
    end

    uploaded_files = [ uploaded_files ] unless uploaded_files.is_a?(Array)

    success_count = 0
    error_messages = []
    created_document_ids = []

    uploaded_files.each do |file|
      next if file.blank?

      unless file.original_filename.end_with?(".md", ".markdown")
        error_messages << "#{file.original_filename}: Not a Markdown file"
        next
      end

      begin
        # 1. Read file content and force UTF-8 encoding
        content = file.read.force_encoding("UTF-8")
        file_hash = Digest::SHA256.hexdigest(content)

        # 2. Fix: Force immediate physical disk write by using create_and_upload!
        # This completely bypasses Rails transaction/after_commit delays that cause blank storage in Docker.
        blob = ActiveStorage::Blob.create_and_upload!(
          io: StringIO.new(content),
          filename: file.original_filename,
          content_type: "text/markdown"
        )

        # 3. Create the document record and directly link the already-persisted blob
        document = Document.create!(
          filename: file.original_filename,
          file_hash: file_hash,
          language: language,
          status: :created,
          file: blob
        )

        created_document_ids << document.id
        success_count += 1
      rescue ActiveRecord::RecordInvalid => e
        error_messages << "#{file.original_filename}: #{e.message}"
      rescue StandardError => e
        error_messages << "#{file.original_filename}: Upload failed - #{e.message}"
        Rails.logger.error("File upload error: #{e.message}\n#{e.backtrace.first(5).join("\n")}")
      end
    end

    # Trigger auto-indexing if requested (parallel processing)
    if auto_index && created_document_ids.any?
      created_document_ids.each do |document_id|
        IndexDocumentJob.perform_later(document_id)
      end
    end

    # Prepare flash message
    if success_count > 0 && error_messages.empty?
      message = "Successfully uploaded #{success_count} file(s)"
      message += ", indexing in progress..." if auto_index
      redirect_to documents_path, notice: message
    elsif success_count > 0 && error_messages.any?
      message = "Successfully uploaded #{success_count} file(s)"
      message += ", but #{error_messages.size} failed:\n#{error_messages.join("\n")}"
      redirect_to documents_path, alert: message
    else
      redirect_to documents_path, alert: "Upload failed:\n#{error_messages.join("\n")}"
    end
  end

  def reindex_selected
    document_ids = params[:document_ids] || []

    if document_ids.empty?
      respond_to do |format|
        format.html { redirect_to documents_path }
        format.turbo_stream { head :ok }
      end
      return
    end

    # Enqueue parallel jobs for each selected document
    document_ids.each do |document_id|
      IndexDocumentJob.perform_later(document_id)
    end

    respond_to do |format|
      format.html { redirect_to documents_path }
      format.turbo_stream { head :ok }
    end
  end

  def destroy
    @document = Document.find(params[:id])
    @document.destroy!
    redirect_to documents_path, status: :see_other
  end

  private

  def extract_document_metadata(text)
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
