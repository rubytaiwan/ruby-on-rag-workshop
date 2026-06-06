import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = {
    duration: { type: Number, default: 4000 }
  }

  connect() {
    // Show toast with slide-down animation
    this.element.classList.remove("translate-y-[-200%]", "opacity-0")
    this.element.classList.add("translate-y-0", "opacity-100")

    // Auto-hide after duration
    this.timeout = setTimeout(() => {
      this.hide()
    }, this.durationValue)
  }

  disconnect() {
    if (this.timeout) {
      clearTimeout(this.timeout)
    }
  }

  hide() {
    // Slide up and fade out
    this.element.classList.remove("translate-y-0", "opacity-100")
    this.element.classList.add("translate-y-[-200%]", "opacity-0")
    
    // Remove element after animation completes
    setTimeout(() => {
      this.element.remove()
    }, 300)
  }

  close() {
    if (this.timeout) {
      clearTimeout(this.timeout)
    }
    this.hide()
  }
}
