import { Controller } from "@hotwired/stimulus"

// Mobile sidebar toggle.
export default class extends Controller {
  static targets = ["menu"]

  toggle() {
    this.menuTarget.classList.toggle("hidden")
    this.menuTarget.classList.toggle("flex")
  }
}
