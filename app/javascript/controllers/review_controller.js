import { Controller } from "@hotwired/stimulus"

// Shows a "review before saving" modal listing every filled field of the form.
// Usage: <form data-controller="review" data-action="submit->review#intercept">
export default class extends Controller {
  static values = { title: { type: String, default: "Please review before saving" } }

  intercept(event) {
    if (this.confirmed) return

    event.preventDefault()
    this.submitter = event.submitter
    this.open()
  }

  open() {
    this.dialog?.remove()
    this.dialog = document.createElement("dialog")
    this.dialog.className = "w-full max-w-md rounded-lg p-0 shadow-xl backdrop:bg-black/50"
    this.dialog.setAttribute("data-testid", "review-modal")
    this.dialog.innerHTML = `
      <div class="border-b px-5 py-4"><h2 class="text-base font-semibold"></h2></div>
      <dl class="max-h-[60vh] divide-y overflow-y-auto px-5"></dl>
      <div class="flex justify-end gap-3 border-t bg-gray-50 px-5 py-3">
        <button type="button" data-role="back" class="rounded-md px-4 py-2 text-sm text-gray-700 hover:bg-gray-100">Go back</button>
        <button type="button" data-role="confirm" class="rounded-md bg-sky-600 px-4 py-2 text-sm font-semibold text-white hover:bg-sky-500">Confirm &amp; save</button>
      </div>`
    this.dialog.querySelector("h2").textContent = this.titleValue
    const list = this.dialog.querySelector("dl")
    this.rows().forEach(([label, value]) => {
      const row = document.createElement("div")
      row.className = "flex justify-between gap-4 py-2 text-sm"
      const dt = document.createElement("dt")
      dt.className = "text-gray-500"
      dt.textContent = label
      const dd = document.createElement("dd")
      dd.className = "text-right font-medium"
      dd.textContent = value
      row.append(dt, dd)
      list.append(row)
    })
    this.dialog.querySelector("[data-role=back]").addEventListener("click", () => this.dialog.close())
    this.dialog.querySelector("[data-role=confirm]").addEventListener("click", () => this.confirm())
    document.body.append(this.dialog)
    this.dialog.showModal()
  }

  confirm() {
    this.confirmed = true
    this.dialog.close()
    this.element.requestSubmit(this.submitter)
  }

  rows() {
    const rows = []
    this.element.querySelectorAll("input, select, textarea").forEach((field) => {
      if (!field.name || field.disabled || ["hidden", "submit", "button"].includes(field.type)) return
      const label = this.element.querySelector(`label[for="${field.id}"]`)?.textContent?.trim() || field.name
      let value
      if (field.type === "checkbox") value = field.checked ? "Yes" : "No"
      else if (field.type === "password") value = field.value ? "••••••••" : ""
      else if (field.tagName === "SELECT") value = field.selectedOptions[0]?.textContent?.trim() || ""
      else value = field.value.trim()
      if (value !== "") rows.push([label, value])
    })
    return rows
  }
}
