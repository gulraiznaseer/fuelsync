import { Controller } from "@hotwired/stimulus"

// Live "litres × rate = total" preview. Targets: litres, rate, output.
export default class extends Controller {
  static targets = ["litres", "rate", "output"]

  connect() { this.update() }

  update() {
    const litres = parseFloat(this.litresTarget.value) || 0
    const rate = parseFloat(this.rateTarget.value) || 0
    const total = Math.round(litres * rate * 100) / 100
    this.outputTarget.textContent = total.toLocaleString("en-PK", { minimumFractionDigits: 2, maximumFractionDigits: 2 })
  }
}
