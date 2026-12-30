// primes.js COPIES: how many primes there are in 200 pieces of the numbers to 2,000,000.
const { Worker, isMainThread, parentPort } = require('node:worker_threads');

function primesIn(piece) {
  let found = 0;
  for (let n = piece * 10000; n < (piece + 1) * 10000; n++) {
    if (n < 2) continue;
    let d = 2;
    while (d * d <= n && n % d !== 0) d++;
    if (d * d > n) found++;
  }
  return found;
}

if (isMainThread) {
  let next = 0;
  let done = 0;
  let all = 0;
  for (let i = 0; i < Number(process.argv[2]); i++) {
    const worker = new Worker(__filename);
    worker.on('message', (found) => {
      all += found;
      done++;
      if (next < 200) worker.postMessage(next++);
      else worker.terminate();
      if (done === 200) console.log(all);
    });
    worker.postMessage(next++);
  }
} else {
  parentPort.on('message', (piece) => parentPort.postMessage(primesIn(piece)));
}
