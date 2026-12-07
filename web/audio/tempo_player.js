// The web audio engine of the app, read by Flutter through
// `window.tempoPlayer`.
//
// An <audio> element changes tempo with its playback rate, which leaves a
// hole in the sound at every change (a long one in Safari). Here the song is
// decoded in memory and played by `tempo_stretch_processor.js`, which
// changes tempo without ever stopping.
window.tempoPlayer = (() => {
  const supported =
    typeof AudioContext !== 'undefined' && typeof AudioWorkletNode !== 'undefined';

  let context = null;
  let ready = null;
  let node = null;
  let volumeNode = null;
  let download = null;
  let loadId = 0;
  let frame = 0;
  let frames = 0;
  let wantsToPlay = false;
  let volume = 1;

  function ensureContext() {
    if (context === null) {
      context = new AudioContext();
      // Without it iOS treats the sound like a game's: muted by the silent
      // switch.
      if (navigator.audioSession) {
        navigator.audioSession.type = 'playback';
      }
    }
    return context;
  }

  function ensureNode() {
    ready ??= (async () => {
      const audio = ensureContext();
      const processor = new URL('audio/tempo_stretch_processor.js', document.baseURI);
      await audio.audioWorklet.addModule(processor);
      node = new AudioWorkletNode(audio, 'tempo-stretch', {
        numberOfInputs: 0,
        numberOfOutputs: 1,
        outputChannelCount: [2],
      });
      node.port.onmessage = (event) => onProcessorMessage(event.data);
      node.onprocessorerror = (event) => {
        console.error('Tempo stretch processor failed', event);
        player.onError?.('The audio processor stopped');
      };
      volumeNode = audio.createGain();
      volumeNode.gain.value = volume;
      node.connect(volumeNode).connect(audio.destination);
    })();
    // A failed start (offline, say) must not be remembered for ever.
    ready.catch(() => (ready = null));
    return ready;
  }

  function onProcessorMessage(message) {
    if (message.loadId !== loadId) {
      return;
    }
    if (message.type === 'position') {
      frame = message.frame;
      player.onPosition?.(player.position);
    } else if (message.type === 'ended') {
      frame = frames;
      wantsToPlay = false;
      player.onEnded?.();
    }
  }

  // Browsers only let sound start from a user gesture, and the song is ready
  // long after the tap that asked for it: every gesture wakes the context up,
  // so it is running by the time the song is.
  function wake() {
    if (!supported) {
      return;
    }
    const audio = ensureContext();
    if (audio.state !== 'running') {
      audio.resume().catch((error) => console.warn('Audio context did not resume', error));
    }
  }
  for (const gesture of ['pointerup', 'touchend', 'click', 'keydown']) {
    window.addEventListener(gesture, wake, { capture: true, passive: true });
  }
  // iOS interrupts the context when the app goes to the background.
  document.addEventListener('visibilitychange', () => {
    if (document.visibilityState === 'visible' && wantsToPlay) {
      wake();
    }
  });

  const player = {
    supported,
    onPosition: null,
    onEnded: null,
    onError: null,

    // Seconds into the song, in the song's own time.
    get position() {
      return context === null ? 0 : frame / context.sampleRate;
    },

    // Downloads and decodes the whole song. Resolves to its length in
    // seconds, or rejects with an `AbortError` when another song was asked
    // for in the meantime.
    async load(url) {
      const id = ++loadId;
      const superseded = () => new DOMException('Another song was loaded', 'AbortError');
      download?.abort();
      download = new AbortController();
      frame = 0;
      frames = 0;
      node?.port.postMessage({ type: 'unload' });

      const audio = ensureContext();
      const [response] = await Promise.all([
        fetch(url, { signal: download.signal }),
        ensureNode(),
      ]);
      if (!response.ok) {
        throw new Error(`GET ${url} failed (${response.status})`);
      }
      const encoded = await response.arrayBuffer();
      if (id !== loadId) {
        throw superseded();
      }
      const decoded = await audio.decodeAudioData(encoded);
      if (id !== loadId) {
        throw superseded();
      }
      const channels = [];
      for (let i = 0; i < Math.min(2, decoded.numberOfChannels); i++) {
        channels.push(decoded.getChannelData(i).slice());
      }
      frames = decoded.length;
      node.port.postMessage(
        { type: 'load', loadId: id, channels },
        channels.map((channel) => channel.buffer),
      );
      if (wantsToPlay) {
        node.port.postMessage({ type: 'play' });
      }
      console.info(`Song decoded: ${decoded.duration.toFixed(1)} s from ${url}`);
      return decoded.duration;
    },

    unload() {
      loadId++;
      download?.abort();
      wantsToPlay = false;
      frame = 0;
      frames = 0;
      node?.port.postMessage({ type: 'unload' });
    },

    play() {
      wantsToPlay = true;
      wake();
      node?.port.postMessage({ type: 'play' });
    },

    pause() {
      wantsToPlay = false;
      node?.port.postMessage({ type: 'pause' });
    },

    seek(seconds) {
      if (context === null) {
        return;
      }
      frame = Math.min(Math.max(0, Math.round(seconds * context.sampleRate)), frames);
      node?.port.postMessage({ type: 'seek', frame });
    },

    // How many times faster than recorded the song is played.
    setTempo(value) {
      node?.port.postMessage({ type: 'tempo', value });
    },

    setVolume(value) {
      volume = value;
      if (volumeNode !== null) {
        volumeNode.gain.value = value;
      }
    },
  };

  return player;
})();
