class KioskLogger {
  #entries = []
  #maxEntries = 500
  #storageKey = 'radix-kiosk-log'

  constructor() {
    this.#restore()
  }

  log(level, category, message) {
    const entry = {
      ts: new Date().toISOString(),
      level,
      category,
      message
    }
    this.#entries.push(entry)
    if (this.#entries.length > this.#maxEntries) {
      this.#entries = this.#entries.slice(-this.#maxEntries)
    }
    this.#flush()
  }

  error(category, message) { this.log('ERROR', category, message) }
  warn(category, message) { this.log('WARN', category, message) }
  info(category, message) { this.log('INFO', category, message) }

  getEntries() { return this.#entries }
  clear() { this.#entries = []; this.#flush() }

  download() {
    const blob = new Blob([this.#formatAsText()], { type: 'text/plain' })
    const url = URL.createObjectURL(blob)
    const a = document.createElement('a')
    a.href = url
    a.download = 'kiosk-log.txt'
    a.click()
    URL.revokeObjectURL(url)
  }

  #restore() {
    try {
      const stored = localStorage.getItem(this.#storageKey)
      if (stored) {
        this.#entries = JSON.parse(stored)
      }
    } catch (e) {
      this.#entries = []
    }
  }

  #flush() {
    try {
      localStorage.setItem(this.#storageKey, JSON.stringify(this.#entries))
    } catch (e) {
      // localStorage full or unavailable — silently drop
    }
  }

  #formatAsText() {
    return this.#entries.map(e =>
      `${e.ts}\t${e.level}\t${e.category}\t${e.message}`
    ).join('\n')
  }
}

const logger = new KioskLogger()

export const log = (l, c, m) => logger.log(l, c, m)
export const logError = (c, m) => logger.error(c, m)
export const logWarn = (c, m) => logger.warn(c, m)
export const logInfo = (c, m) => logger.info(c, m)
export const getLogEntries = () => logger.getEntries()
export const downloadLog = () => logger.download()
export const clearLog = () => logger.clear()
export default logger