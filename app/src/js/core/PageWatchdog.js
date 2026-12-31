class PageWatchdog {
  #interval = 10000
  #staleThreshold = 35000
  #timerId = null

  start() {
    window.onerror = () => { location.reload() }
    this.#poll()
  }

  async #poll() {
    try {
      const r = await fetch('/heartbeat.json')
      const data = await r.json()
      const age = Date.now() - data.ts
      if (age > this.#staleThreshold) { location.reload() }
    } catch (e) {
      // fetch failed — could be network blip, skip this cycle
    }
    this.#timerId = setTimeout(() => this.#poll(), this.#interval)
  }
}

const pageWatchdog = new PageWatchdog()

export const startWatchdog = () => pageWatchdog.start()
export default pageWatchdog