import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="upload-modal"
export default class extends Controller {
  static targets = ["form", "fileInput", "fileList", "fileItems", "dropzone", "submitButton"]

  connect() {
    this.selectedFiles = []
  }

  open() {
    this.element.classList.remove("hidden")
    document.body.style.overflow = "hidden"
  }

  close() {
    this.element.classList.add("hidden")
    document.body.style.overflow = ""
    this.reset()
  }

  reset() {
    this.selectedFiles = []
    this.fileInputTarget.value = ""
    this.fileListTarget.classList.add("hidden")
    this.fileItemsTarget.innerHTML = ""
    this.submitButtonTarget.disabled = true
  }

  handleDragOver(event) {
    event.preventDefault()
    event.stopPropagation()
    this.dropzoneTarget.classList.add("border-indigo-400", "bg-indigo-50")
  }

  handleDragLeave(event) {
    event.preventDefault()
    event.stopPropagation()
    this.dropzoneTarget.classList.remove("border-indigo-400", "bg-indigo-50")
  }

  handleDrop(event) {
    event.preventDefault()
    event.stopPropagation()
    this.dropzoneTarget.classList.remove("border-indigo-400", "bg-indigo-50")

    const files = Array.from(event.dataTransfer.files).filter(file => 
      file.name.endsWith('.md') || file.name.endsWith('.markdown')
    )

    if (files.length > 0) {
      this.addFiles(files)
    } else {
      alert('Please select Markdown files (.md or .markdown)')
    }
  }

  handleFileSelect(event) {
    const files = Array.from(event.target.files)
    this.addFiles(files)
  }

  addFiles(files) {
    // Add new files to the list (avoid duplicates)
    files.forEach(file => {
      if (!this.selectedFiles.some(f => f.name === file.name && f.size === file.size)) {
        this.selectedFiles.push(file)
      }
    })

    this.updateFileList()
    this.updateSubmitButton()
  }

  removeFile(event) {
    const index = parseInt(event.currentTarget.dataset.index)
    this.selectedFiles.splice(index, 1)
    this.updateFileList()
    this.updateSubmitButton()
  }

  updateFileList() {
    if (this.selectedFiles.length === 0) {
      this.fileListTarget.classList.add("hidden")
      return
    }

    this.fileListTarget.classList.remove("hidden")
    this.fileItemsTarget.innerHTML = this.selectedFiles
      .map((file, index) => this.fileItemTemplate(file, index))
      .join('')

    // Update the file input with current files
    const dataTransfer = new DataTransfer()
    this.selectedFiles.forEach(file => dataTransfer.items.add(file))
    this.fileInputTarget.files = dataTransfer.files
  }

  // HTML template for file list item
  fileItemTemplate(file, index) {
    return `
      <li class="flex items-center justify-between px-4 py-3">
        <div class="flex items-center min-w-0 flex-1">
          ${this.fileIconSvg()}
          <div class="ml-3 min-w-0 flex-1">
            <p class="text-sm font-medium text-gray-900 truncate">${file.name}</p>
            <p class="text-xs text-gray-500">${this.formatFileSize(file.size)}</p>
          </div>
        </div>
        <button type="button" 
                class="ml-4 text-rose-500 hover:text-rose-600 flex-shrink-0"
                data-index="${index}"
                data-action="click->upload-modal#removeFile">
          ${this.trashIconSvg()}
        </button>
      </li>
    `
  }

  // File icon SVG
  fileIconSvg() {
    return `
      <svg class="h-5 w-5 text-indigo-500 flex-shrink-0" fill="currentColor" viewBox="0 0 20 20">
        <path fill-rule="evenodd" d="M4 4a2 2 0 012-2h4.586A2 2 0 0112 2.586L15.414 6A2 2 0 0116 7.414V16a2 2 0 01-2 2H6a2 2 0 01-2-2V4zm2 6a1 1 0 011-1h6a1 1 0 110 2H7a1 1 0 01-1-1zm1 3a1 1 0 100 2h6a1 1 0 100-2H7z" clip-rule="evenodd" />
      </svg>
    `
  }

  // Trash icon SVG
  trashIconSvg() {
    return `
      <svg class="h-5 w-5" fill="currentColor" viewBox="0 0 20 20">
        <path fill-rule="evenodd" d="M9 2a1 1 0 00-.894.553L7.382 4H4a1 1 0 000 2v10a2 2 0 002 2h8a2 2 0 002-2V6a1 1 0 100-2h-3.382l-.724-1.447A1 1 0 0011 2H9zM7 8a1 1 0 012 0v6a1 1 0 11-2 0V8zm5-1a1 1 0 00-1 1v6a1 1 0 102 0V8a1 1 0 00-1-1z" clip-rule="evenodd" />
      </svg>
    `
  }

  updateSubmitButton() {
    this.submitButtonTarget.disabled = this.selectedFiles.length === 0
  }

  formatFileSize(bytes) {
    if (bytes === 0) return '0 Bytes'
    const k = 1024
    const sizes = ['Bytes', 'KB', 'MB', 'GB']
    const i = Math.floor(Math.log(bytes) / Math.log(k))
    return Math.round(bytes / Math.pow(k, i) * 100) / 100 + ' ' + sizes[i]
  }
}
