import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="toggle"
export default class extends Controller {
  static targets = ["content", "icon"]

  connect() {
    // Start collapsed by default (if there's only one content target)
    if (this.contentTargets.length === 1) {
      this.contentTarget.classList.add("hidden")
    }
  }

  toggle() {
    // Toggle all content targets
    this.contentTargets.forEach(target => {
      target.classList.toggle("hidden")
    })
    
    // Rotate icon
    if (this.hasIconTarget) {
      this.iconTarget.classList.toggle("rotate-90")
    }
  }
}
