// Packs the reader, installs it on the Roku and shows its log:
//   npm run roku -- ADDRESS      the first time; afterwards npm run roku alone
//
// The address is kept in .roku (not in git). THE PASSWORD is asked for once, not shown, and kept
// when the Roku has taken it: in the user's own folder (.readerroku-password), NEVER IN THE
// REPOSITORY, as plain text. ROKU_PASSWORD, where it is set, goes before it.
// Leave it running: Enter packs and installs again. Ctrl+C ends it.
'use strict';
const fs = require('fs');
const os = require('os');
const path = require('path');
const {spawnSync} = require('child_process');
const log = require('./log');

process.chdir(path.join(__dirname, '..'));

/** Where the password is kept. */
const KEPT = path.join(os.homedir(), '.readerroku-password');
/** The rokudev password. */
let password = process.env.ROKU_PASSWORD || (fs.existsSync(KEPT) ? fs.readFileSync(KEPT, 'utf8').trim() : '');
/** An install is under way. */
let busy = false;
/** Who gets the next line typed (null = Enter means "again"). */
let typed = null;
/** What was typed of it. */
let line = '';

/** Says a line of this program's own. */
function say(text) {
  console.log('[roku] ' + text);
}

/** The address given, or the one kept. */
function theAddress() {
  const given = process.argv[2] || (fs.existsSync('.roku') ? fs.readFileSync('.roku', 'utf8').trim() : '');
  if (!/^[A-Za-z0-9.-]+$/.test(given)) {
    say('npm run roku -- ADDRESS     (the Roku\'s, as its developer screen shows it)');
    process.exit(1);
  }
  fs.writeFileSync('.roku', given + '\n');
  return given;
}

/** Asks for the password; nothing of it is shown. */
function askPassword() {
  process.stdout.write('[roku] The rokudev password (it is not shown): ');
  return new Promise((resolve) => {
    typed = (text) => {
      process.stdout.write('\n');
      resolve(text);
    };
  });
}

/** Keeps the password the Roku took. */
function keepPassword() {
  if (process.env.ROKU_PASSWORD || (fs.existsSync(KEPT) && fs.readFileSync(KEPT, 'utf8').trim() === password)) {
    return;
  }
  try {
    fs.writeFileSync(KEPT, password + '\n', {mode: 0o600});
    say('the password is kept in ' + KEPT);
  } catch (e) {
    say('the password could not be kept: ' + e.message);
  }
}

/** Makes build/ReaderRoku.zip; false: the sources have errors, which are shown. */
function pack() {
  const bsc = path.join('node_modules', 'brighterscript', 'dist', 'cli.js');
  if (!fs.existsSync(bsc)) {
    say('run  npm install  once first');
    return false;
  }
  const made = spawnSync(process.execPath, [bsc, '--project', 'bsconfig.json'], {encoding: 'utf8'});
  if (made.status !== 0) {
    console.log(made.stdout + made.stderr);
    say('NOT packed: the errors are above');
    return false;
  }
  return true;
}

/** Packs and installs. */
async function install(host) {
  if (busy) {
    return;
  }
  busy = true;
  const version = (/build_version=(\d+)/.exec(fs.readFileSync('app/manifest', 'utf8')) || ['', '?'])[1];
  if (pack()) {
    for (;;) {
      if (!password) {
        password = await askPassword();
      }
      say('installing 1.0.' + version + ' on ' + host);
      // (each install has a log of its own)
      log.rotate();
      try {
        // (Roku's upload page, by the library the compiler brings with it)
        await require('roku-deploy').publish({
          host, password, outDir: 'build', outFile: 'ReaderRoku.zip', failOnCompileError: true, timeout: 60000
        });
        keepPassword();
        say('installed 1.0.' + version + '. Enter: pack and install again. Ctrl+C: end.');
      } catch (e) {
        const why = String(e && e.message || e).split('\n')[0];
        if (/unauthorized/i.test(why)) {
          say('the Roku did not take that password');
          password = '';
          continue;
        }
        say('NOT installed: ' + why + '. Enter: try again.');
      }
      break;
    }
  }
  busy = false;
}

/** The keyboard: a password unseen, Enter, Ctrl+C. */
function keyboard(host) {
  if (process.stdin.isTTY) {
    process.stdin.setRawMode(true);
  }
  process.stdin.setEncoding('utf8');
  process.stdin.on('data', (text) => {
    for (const c of text) {
      if (c === '\u0003') {
        process.exit(0);
      } else if (c === '\r' || c === '\n') {
        const done = typed;
        const said = line;
        typed = null;
        line = '';
        if (done) {
          done(said);
        } else if (c === '\r' || !process.stdin.isTTY) {
          void install(host);
        }
      } else if (typed) {
        line = c === '\b' || c === '\u007f' ? line.slice(0, -1) : line + c;
      }
    }
  });
}

const host = theAddress();
keyboard(host);
void install(host).then(() => log.watch(host));
