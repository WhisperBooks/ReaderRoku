// The Roku's log, on Windows, the Mac or Linux: npm run log -- ADDRESS
//
// Connects to the box's debug console (port 8085), shows what comes and adds it to
// reader.log (not in git). Goes on trying while the box is away. Ctrl+C ends it.
//
// reader.log IS ALWAYS THE NEWEST: a new one is begun at each start of this, at each install
// (npm run roku's Enter) and at 1 MB. The nine before it are reader.1.log (the last) to
// reader.9.log; older ones go.
'use strict';
const net = require('net');
const fs = require('fs');

/** The box's address. */
let host = '';
/** Where the log is kept, open for writing (null = not yet), and how much is in it. */
let file = null;
let written = 0;
/** A log is no longer than this, and so many old ones are kept. */
const MOST_BYTES = 1048576;
const MOST_OLD = 9;
/** The line of this program's own said last. */
let said = '';

/** The name of an old log. */
function old(n) {
  return 'reader.' + n + '.log';
}

/** Begins a new reader.log; the one there, unless it is empty, becomes reader.1.log. */
exports.rotate = () => {
  if (file !== null) {
    fs.closeSync(file);
    file = null;
  }
  try {
    if (fs.existsSync('reader.log') && fs.statSync('reader.log').size > 0) {
      // (the ninth is written over by the eighth)
      for (let n = MOST_OLD - 1; n >= 1; n--) {
        if (fs.existsSync(old(n))) {
          fs.renameSync(old(n), old(n + 1));
        }
      }
      fs.renameSync('reader.log', old(1));
    }
  } catch (e) {
    // (open in another program, on Windows: written on, not lost)
    console.log('[log] the old log stays where it is: ' + e.message);
  }
  file = fs.openSync('reader.log', 'a');
  written = fs.fstatSync(file).size;
};

/** Writes what came; at a line's end, a log that is full makes room. */
function write(bytes) {
  if (file === null) {
    exports.rotate();
  }
  fs.writeSync(file, bytes);
  written += bytes.length;
  if (written >= MOST_BYTES && bytes[bytes.length - 1] === 10) {
    exports.rotate();
  }
}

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
    write(bytes);
  });
  socket.on('error', (e) => say(e.code === 'ECONNREFUSED' ?
    'refused: is developer mode on, or another log window open?' : 'not reached: ' + e.message));
  socket.on('close', () => setTimeout(connect, 2000));
}

/** Shows a box's log from now on, until the program ends. */
exports.watch = (address) => {
  host = address;
  if (file === null) {
    exports.rotate();
  }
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
