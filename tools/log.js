// The Roku's log, on Windows, the Mac or Linux: npm run log -- ADDRESS
//
// Connects to the box's debug console (port 8085), shows what comes and adds it to
// reader.log (not in git). Goes on trying while the box is away. Ctrl+C ends it.
'use strict';
const net = require('net');
const fs = require('fs');

const host = process.argv[2];
if (!host || !/^[A-Za-z0-9.-]+$/.test(host)) {
  console.log('npm run log -- ADDRESS     (the Roku\'s, as its developer screen shows it)');
  process.exit(1);
}
const file = fs.createWriteStream('reader.log', {flags: 'a'});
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
    say('connected to ' + host + ' - also written to reader.log. Start ReaderRoku now.');
  });
  socket.on('data', (bytes) => {
    process.stdout.write(bytes);
    file.write(bytes);
  });
  socket.on('error', (e) => say(e.code === 'ECONNREFUSED' ?
    'refused: is developer mode on, or another log window open?' : 'not reached: ' + e.message));
  socket.on('close', () => setTimeout(connect, 2000));
}

connect();
