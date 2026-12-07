// Plays a whole decoded song at any tempo without changing its pitch, and
// without ever stopping when the tempo changes.
//
// Time-stretching by overlap-add (WSOLA): the song is cut into short
// sequences that are played at their recorded speed, but picked from the
// source faster or slower than they are played. Each sequence starts at the
// spot, near where it should, that best continues the one before, and the two
// are cross-faded. A tempo change only moves where the next sequence is
// picked, so the output never has a hole.

const OVERLAP_SECONDS = 0.008;
const FADE_SECONDS = 0.005;
const POSITION_INTERVAL_SECONDS = 0.2;

// Slow tempos get long sequences and a wide search, fast ones short and
// narrow, linearly between these two tempos.
const SLOW_TEMPO = 0.5;
const FAST_TEMPO = 2;
const SLOW_SEQUENCE_SECONDS = 0.09;
const FAST_SEQUENCE_SECONDS = 0.04;
const SLOW_SEEK_SECONDS = 0.02;
const FAST_SEEK_SECONDS = 0.015;

function byTempo(tempo, slow, fast) {
  const t = Math.min(1, Math.max(0, (tempo - SLOW_TEMPO) / (FAST_TEMPO - SLOW_TEMPO)));
  return slow + (fast - slow) * t;
}

class TempoStretchProcessor extends AudioWorkletProcessor {
  constructor() {
    super();
    this.overlap = Math.round(sampleRate * OVERLAP_SECONDS);
    this.fadeStep = 1 / (sampleRate * FADE_SECONDS);
    this.positionInterval = Math.round(sampleRate * POSITION_INTERVAL_SECONDS);

    const longest = Math.ceil(sampleRate * SLOW_SEQUENCE_SECONDS) + 1;
    this.sequence = [new Float32Array(longest), new Float32Array(longest)];
    this.tail = [new Float32Array(this.overlap), new Float32Array(this.overlap)];
    this.tailMono = new Float32Array(this.overlap);

    this.tempo = 1;
    this.unload();
    this.port.onmessage = (event) => this.onMessage(event.data);
  }

  unload() {
    this.loadId = 0;
    this.left = null;
    this.right = null;
    this.length = 0;
    this.playing = false;
    this.reset(0);
  }

  // Restarts the stretching at `frame`: nothing is left to continue from.
  reset(frame) {
    this.nominal = frame;
    this.sequenceSource = frame;
    this.sequenceLength = 0;
    this.sequenceRead = 0;
    this.hasTail = false;
    this.gain = 0;
    this.sincePosition = 0;
  }

  onMessage(message) {
    switch (message.type) {
      case 'load':
        this.unload();
        this.loadId = message.loadId;
        this.left = message.channels[0];
        this.right = message.channels[1] ?? message.channels[0];
        this.length = this.left.length;
        break;
      case 'unload':
        this.unload();
        break;
      case 'play':
        this.playing = this.left !== null;
        break;
      case 'pause':
        this.playing = false;
        break;
      case 'seek':
        this.reset(Math.min(Math.max(0, Math.round(message.frame)), this.length));
        break;
      case 'tempo':
        if (message.value > 0 && Number.isFinite(message.value)) {
          this.tempo = message.value;
        }
        break;
    }
  }

  get frame() {
    return Math.min(this.sequenceSource + this.sequenceRead, this.length);
  }

  // Where, from `start`, the source best continues the tail of the previous
  // sequence. Compared in mono on every other sample: precise enough to
  // align the waves, and cheap enough for the audio thread.
  bestOffset(start, seek) {
    const { left, right, tailMono, overlap } = this;
    const last = Math.min(seek, this.length - start - overlap);
    let best = 0;
    let bestScore = -Infinity;
    for (let offset = 0; offset < last; offset++) {
      const base = start + offset;
      let correlation = 0;
      let energy = 0;
      for (let i = 0; i < overlap; i += 2) {
        const sample = left[base + i] + right[base + i];
        correlation += tailMono[i] * sample;
        energy += sample * sample;
      }
      const score = correlation / Math.sqrt(energy + 1e-9);
      if (score > bestScore) {
        bestScore = score;
        best = offset;
      }
    }
    return best;
  }

  // Prepares the next stretch of output. False at the end of the song.
  nextSequence() {
    const { overlap, length, tailMono } = this;
    const start = Math.floor(this.nominal);
    if (start >= length) {
      return false;
    }
    const tempo = this.tempo;
    const sequenceFrames = Math.round(
      sampleRate * byTempo(tempo, SLOW_SEQUENCE_SECONDS, FAST_SEQUENCE_SECONDS),
    );
    const seek = Math.round(
      sampleRate * byTempo(tempo, SLOW_SEEK_SECONDS, FAST_SEEK_SECONDS),
    );
    const source = start + (this.hasTail ? this.bestOffset(start, seek) : 0);
    const body = sequenceFrames - overlap;

    tailMono.fill(0);
    for (let channel = 0; channel < 2; channel++) {
      const from = channel === 0 ? this.left : this.right;
      const into = this.sequence[channel];
      const tail = this.tail[channel];
      for (let i = 0; i < body; i++) {
        const at = source + i;
        const sample = at < length ? from[at] : 0;
        into[i] = this.hasTail && i < overlap
          ? (tail[i] * (overlap - i) + sample * i) / overlap
          : sample;
      }
      for (let i = 0; i < overlap; i++) {
        const at = source + body + i;
        tail[i] = at < length ? from[at] : 0;
        tailMono[i] += tail[i];
      }
    }

    this.sequenceSource = source;
    this.sequenceLength = Math.min(body, length - source);
    this.sequenceRead = 0;
    this.hasTail = true;
    this.nominal += tempo * body;
    return this.sequenceLength > 0;
  }

  process(inputs, outputs) {
    const output = outputs[0];
    const outLeft = output[0];
    const outRight = output[1] ?? null;
    if (this.left === null) {
      return true;
    }
    const frames = outLeft.length;
    for (let i = 0; i < frames; i++) {
      if (this.playing) {
        this.gain = Math.min(1, this.gain + this.fadeStep);
      } else {
        this.gain = Math.max(0, this.gain - this.fadeStep);
        if (this.gain === 0) {
          break;
        }
      }
      if (this.sequenceRead >= this.sequenceLength && !this.nextSequence()) {
        this.playing = false;
        this.reset(this.length);
        this.port.postMessage({ type: 'ended', loadId: this.loadId });
        return true;
      }
      const left = this.sequence[0][this.sequenceRead];
      const right = this.sequence[1][this.sequenceRead];
      this.sequenceRead++;
      if (outRight === null) {
        outLeft[i] = (left + right) * 0.5 * this.gain;
      } else {
        outLeft[i] = left * this.gain;
        outRight[i] = right * this.gain;
      }
    }
    if (this.playing) {
      this.sincePosition += frames;
      if (this.sincePosition >= this.positionInterval) {
        this.sincePosition = 0;
        this.port.postMessage({
          type: 'position',
          loadId: this.loadId,
          frame: this.frame,
        });
      }
    }
    return true;
  }
}

registerProcessor('tempo-stretch', TempoStretchProcessor);
