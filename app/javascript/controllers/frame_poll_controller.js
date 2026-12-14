import { Controller } from "@hotwired/stimulus"

// Reloads the surrounding turbo frame until the server stops rendering this element
export default class extends Controller {
  connect() {
    this.timer = setInterval(() => this.reload(), 3000)
  }

  disconnect() {
    clearInterval(this.timer)
  }

  reload() {
    const frame = this.element.closest("turbo-frame")
    if (frame.src) {
      frame.reload()
    } else {
      frame.src = window.location.href
    }
  }
}
