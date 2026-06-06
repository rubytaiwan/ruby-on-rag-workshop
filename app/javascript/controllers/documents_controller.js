import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="documents"
export default class extends Controller {
  static targets = ["selectAll", "checkbox", "reindexForm"]

  connect() {
    console.log("Documents controller connected")
  }

  // Toggle all checkboxes
  toggleAll(event) {
    const checked = event.target.checked
    this.checkboxTargets.forEach(checkbox => {
      checkbox.checked = checked
    })
  }

  // Handle reindex form submission
  submitReindex(event) {
    const checkedBoxes = this.checkboxTargets.filter(cb => cb.checked)
    
    if (checkedBoxes.length === 0) {
      event.preventDefault()
      alert('Please select at least one document to reindex.')
      return false
    }
    
    // Add selected document IDs to the form
    checkedBoxes.forEach(cb => {
      const input = document.createElement('input')
      input.type = 'hidden'
      input.name = 'document_ids[]'
      input.value = cb.value
      this.reindexFormTarget.appendChild(input)
    })
  }

  // Clear checkboxes after successful submission
  clearSelection(event) {
    if (event.detail.success) {
      this.checkboxTargets.forEach(cb => cb.checked = false)
      if (this.hasSelectAllTarget) {
        this.selectAllTarget.checked = false
      }
    }
  }
}
