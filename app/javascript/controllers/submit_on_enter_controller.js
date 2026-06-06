import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="submit-on-enter"
// Generic controller for submitting forms when Enter is pressed (without Shift)
export default class extends Controller {
  static targets = ["textarea"]

  // Handle Enter key submission
  handleKeydown(event) {
    // Submit form on Enter (but not Shift+Enter, which allows newlines)
    if (event.key === "Enter" && !event.shiftKey) {
      event.preventDefault()
      this.element.requestSubmit()
    }
  }
}
