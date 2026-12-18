// controllers/picture_controller.js
// 사진 파일 선택 시 미리보기, 삭제 체크 시 흐리게 표시
import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["image", "placeholder"]

  preview(event) {
    const file = event.target.files?.[0]
    if (!file || !this.hasImageTarget) return

    const reader = new FileReader()
    reader.onload = () => {
      this.imageTarget.src = reader.result
      this.imageTarget.hidden = false
      this.imageTarget.style.display = ""
      this.imageTarget.classList.remove("is-deleted")
      if (this.hasPlaceholderTarget) this.placeholderTarget.hidden = true
    }
    reader.readAsDataURL(file)
  }

  toggleDelete(event) {
    if (this.hasImageTarget) this.imageTarget.classList.toggle("is-deleted", event.target.checked)
  }
}
