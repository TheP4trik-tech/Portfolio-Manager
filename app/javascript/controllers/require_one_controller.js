import { Controller } from "@hotwired/stimulus"

// Disables the submit button until at least one option is checked
export default class extends Controller {
  static targets = ["option", "submit"]

  connect() {
    this.update()
  }

  update() {
    this.submitTarget.disabled = !this.optionTargets.some((option) => option.checked)
  }
}
