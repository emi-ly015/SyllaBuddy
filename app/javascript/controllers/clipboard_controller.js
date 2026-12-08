import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["subject", "body"]

  copy() {
    navigator.clipboard.writeText(`${this.subjectTarget.value}\n\n${this.bodyTarget.value}`)
  }
}
