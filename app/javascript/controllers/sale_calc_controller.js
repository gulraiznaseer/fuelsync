import { Controller } from "@hotwired/stimulus"

// Shows litres ⇄ amount preview from the selected nozzle's shift price.
// Targets: nozzle (select, options carry data-rate), litres, amount, output.
export default class extends Controller {
  static targets = ["nozzle", "litres", "amount", "output"]

  connect() { this.update() }

  update() {
    const option = this.nozzleTarget.selectedOptions[0]
    const rate = parseFloat(option?.dataset.rate) || 0
    const litres = parseFloat(this.hasLitresTarget ? this.litresTarget.value : "") || 0
    const amount = parseFloat(this.amountTarget.value) || 0
    const fmt = (n) => n.toLocaleString("en-PK", { minimumFractionDigits: 2, maximumFractionDigits: 2 })

    if (!rate) { this.outputTarget.textContent = ""; return }
    if (litres > 0) this.outputTarget.textContent = `${fmt(litres)} L × ${fmt(rate)} = Rs ${fmt(Math.round(litres * rate * 100) / 100)}`
    else if (amount > 0) this.outputTarget.textContent = `Rs ${fmt(amount)} ÷ ${fmt(rate)} = ${fmt(Math.round(amount / rate * 100) / 100)} L`
    else this.outputTarget.textContent = `Rate: Rs ${fmt(rate)} / L`
  }
}
