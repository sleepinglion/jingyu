// app/javascript/controllers/tag_canvas_controller.js
import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
    static targets = ["canvas", "tags"]

    connect() {
        if (this.hasCanvasTarget) {
            this.start()
            // 테마(라이트/다크)가 정해지거나 바뀌면 단어 색을 다시 읽도록 재시작
            this.themeObserver = new MutationObserver(() => this.restart())
            this.themeObserver.observe(document.documentElement, { attributes: true, attributeFilter: ['data-bs-theme'] })
        } else {
            this.handleFailure()
        }
    }

    disconnect() {
        this.themeObserver?.disconnect()
        if (this.hasCanvasTarget) TagCanvas.Delete(this.canvasTarget.id)
    }

    start() {
        TagCanvas.Start(this.canvasTarget.id, this.tagsTarget.id, {
            outlineThickness: 1,
            maxSpeed: 0.05,
            textFont: null,
            textColour: null,
            weight: true,
            depth: 1,
            zoom: 0.85
        })
    }

    restart() {
        TagCanvas.Delete(this.canvasTarget.id)
        this.start()
    }

    handleFailure() {
        const container = this.element.querySelector('#myCanvasContainer')
        if (container) {
            container.style.display = 'none'
        }

        const tagsList = this.tagsTarget.querySelector('ul')
        if (tagsList) {
            Object.assign(tagsList.style, {
                margin: '0',
                padding: '0',
                listStyle: 'none'
            })

            tagsList.querySelectorAll('li').forEach(li => {
                Object.assign(li.style, {
                    float: 'left',
                    margin: '0 10px'
                })
            })
        }
    }
}
