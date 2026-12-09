import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["window"]
  static values = { open: Boolean }

  connect() {
    if (this.openValue) this.open()

    this.element.dataset.modalReady = "true"
  }

  disconnect() {
    delete this.element.dataset.modalReady
  }

  open() {
    this.windowTarget.classList.remove("hidden")
  }

  close() {
    this.windowTarget.classList.add("hidden")
  }
}