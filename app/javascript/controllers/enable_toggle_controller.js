// controllers/enable_toggle_controller.js
// 관리자 목록의 보임/숨김 스위치: 변경 즉시 fetch(PATCH)로 enable 값을 저장한다.
import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "label"]
  static values = { url: String, onText: String, offText: String }

  async toggle() {
    const input = this.inputTarget
    const enable = input.checked
    input.disabled = true

    try {
      const response = await fetch(this.urlValue, {
        method: "PATCH",
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
          "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]')?.content
        },
        credentials: "same-origin",
        body: JSON.stringify({ enable })
      })
      if (!response.ok) throw new Error(`HTTP ${response.status}`)

      const data = await response.json()
      input.checked = data.enable
      this.render(data.enable)
    } catch (error) {
      input.checked = !enable
      this.render(!enable)
      alert("변경하지 못했습니다. 다시 시도해 주세요.")
    } finally {
      input.disabled = false
    }
  }

  render(enable) {
    this.labelTarget.textContent = enable ? this.onTextValue : this.offTextValue
  }
}
