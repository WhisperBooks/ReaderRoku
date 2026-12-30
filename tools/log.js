// The Roku's log, on Windows, the Mac or Linux: npm run log -- ADDRESS
//
// Connects to the box's debug console (port 8085), shows what comes and adds it to
// reader.log (not in git). Goes on trying while the box is away. Ctrl+C ends it.
'use strict';
const net = require('net');
const fs = require('fs');

/** The box's address. */
let host = '';
/** Where the log is kept. */
let file = null;
/** The line of this program's own said last. */
let said = '';

/** Says a line of this program's own, once. */
function say(text) {
  if (text !== said) {
    said = text;
    console.log('[log] ' + text);
  }
}

/** Connects, and again two seconds after it ended. */
function connect() {
  const socket = net.connect(8085, host);
  socket.setTimeout(5000, () => socket.connecting && socket.destroy(new Error('no answer')));
  socket.on('connect', () => {
    socket.setTimeout(0);
    socket.setKeepAlive(true, 10000);
    // (said once it is clear that the box did not send us away)
    setTimeout(() => !socket.destroyed &&
      say('connected to ' + host + ' - also written to reader.log.'), 700);
  });
  socket.on('data', (bytes) => {
    if (bytes.toString('latin1').indexOf('Console connection is already in use') >= 0) {
      say('the Roku gives its log to ONE window, and another has it: close that one (Ctrl+C is not\n' +
        '      enough for a PowerShell line: close its window). This one goes on trying.');
      return;
    }
    process.stdout.write(bytes);
    file.write(bytes);
  });
  socket.on('error', (e) => say(e.code === 'ECONNREFUSED' ?
    'refused: is developer mode on, or another log window open?' : 'not reached: ' + e.message));
  socket.on('close', () => setTimeout(connect, 2000));
}

/** Shows a box's log from now on, until the program ends. */
exports.watch = (address) => {
  host = address;
  file = fs.createWriteStream('reader.log', {flags: 'a'});
  connect();
};

if (require.main === module) {
  // (the address kept by npm run roku, when none is given)
  const given = process.argv[2] || (fs.existsSync('.roku') ? fs.readFileSync('.roku', 'utf8').trim() : '');
  if (!/^[A-Za-z0-9.-]+$/.test(given)) {
    console.log('npm run log -- ADDRESS     (the Roku\'s, as its developer screen shows it)');
    process.exit(1);
  }
  exports.watch(given);
}
