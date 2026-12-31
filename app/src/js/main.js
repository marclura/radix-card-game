import { populateCharacters } from './core/Utils.js'
import Store, { resetStore } from './core/Store.js'
import SceneManager from './core/SceneManager.js'
import logger, { logInfo } from './core/Logger.js'
import { startWatchdog } from './core/PageWatchdog.js'

populateCharacters()

logInfo('system', 'page loaded')

startWatchdog()

// welcome, characterSelect, bet, gamePlay, winner

SceneManager.goToScene('welcome', false) // no title on first load