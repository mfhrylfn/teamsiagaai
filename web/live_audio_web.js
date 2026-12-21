(function () {
  const INPUT_RATE = 16000;
  const OUTPUT_RATE = 24000;

  let captureCtx = null;
  let playbackCtx = null;
  let mediaStream = null;
  let sourceNode = null;
  let workletNode = null;
  let scriptNode = null;
  let nextPlayTime = 0;
  let activeSources = [];
  let muted = false;

  function downsampleTo16kPcm16(floatSamples, inRate) {
    if (!floatSamples || floatSamples.length === 0) return null;
    const ratio = inRate / INPUT_RATE;
    const outLen = Math.max(1, Math.floor(floatSamples.length / ratio));
    const pcm = new Int16Array(outLen);
    for (let i = 0; i < outLen; i++) {
      const idx = Math.min(floatSamples.length - 1, Math.floor(i * ratio));
      const s = Math.max(-1, Math.min(1, floatSamples[idx]));
      pcm[i] = s < 0 ? s * 0x8000 : s * 0x7fff;
    }
    return new Uint8Array(pcm.buffer);
  }

  async function start(isMuted, onChunk) {
    stop();
    muted = !!isMuted;
    try {
      if (!navigator.mediaDevices || !navigator.mediaDevices.getUserMedia) {
        return false;
      }
      mediaStream = await navigator.mediaDevices.getUserMedia({
        audio: {
          channelCount: 1,
          echoCancellation: true,
          noiseSuppression: true,
          autoGainControl: true,
        },
        video: false,
      });

      const AudioCtx = window.AudioContext || window.webkitAudioContext;
      captureCtx = new AudioCtx();
      playbackCtx = new AudioCtx({ sampleRate: OUTPUT_RATE });
      if (captureCtx.state === 'suspended') await captureCtx.resume();
      if (playbackCtx.state === 'suspended') await playbackCtx.resume();

      sourceNode = captureCtx.createMediaStreamSource(mediaStream);
      const inRate = captureCtx.sampleRate || INPUT_RATE;

      if (captureCtx.audioWorklet) {
        const workletCode = `
          class AkuBantuMicProcessor extends AudioWorkletProcessor {
            constructor() {
              super();
              this._buf = [];
            }
            process(inputs) {
              const ch = inputs[0] && inputs[0][0];
              if (ch) {
                for (let i = 0; i < ch.length; i++) this._buf.push(ch[i]);
                if (this._buf.length >= 1600) {
                  this.port.postMessage(new Float32Array(this._buf));
                  this._buf = [];
                }
              }
              return true;
            }
          }
          registerProcessor('aku-bantu-mic', AkuBantuMicProcessor);
        `;
        const blob = new Blob([workletCode], { type: 'application/javascript' });
        const url = URL.createObjectURL(blob);
        try {
          await captureCtx.audioWorklet.addModule(url);
          workletNode = new AudioWorkletNode(captureCtx, 'aku-bantu-mic');
          workletNode.port.onmessage = (ev) => {
            if (muted) return;
            const bytes = downsampleTo16kPcm16(ev.data, inRate);
            if (bytes && onChunk) onChunk(bytes);
          };
          sourceNode.connect(workletNode);
          workletNode.connect(captureCtx.destination);
        } finally {
          URL.revokeObjectURL(url);
        }
      } else {
        scriptNode = captureCtx.createScriptProcessor(2048, 1, 1);
        scriptNode.onaudioprocess = (ev) => {
          if (muted) return;
          const bytes = downsampleTo16kPcm16(ev.inputBuffer.getChannelData(0), inRate);
          if (bytes && onChunk) onChunk(bytes);
        };
        sourceNode.connect(scriptNode);
        scriptNode.connect(captureCtx.destination);
      }

      nextPlayTime = playbackCtx.currentTime;
      return true;
    } catch (_) {
      stop();
      return false;
    }
  }

  function setMuted(isMuted) {
    muted = !!isMuted;
  }

  function playPcm24k(uint8Bytes) {
    if (!playbackCtx || !uint8Bytes || uint8Bytes.length < 2) return;
    if (playbackCtx.state === 'suspended') playbackCtx.resume();
    const sampleCount = Math.floor(uint8Bytes.length / 2);
    const view = new DataView(uint8Bytes.buffer, uint8Bytes.byteOffset, sampleCount * 2);
    const audioBuf = playbackCtx.createBuffer(1, sampleCount, OUTPUT_RATE);
    const ch = audioBuf.getChannelData(0);
    for (let i = 0; i < sampleCount; i++) {
      ch[i] = view.getInt16(i * 2, true) / 32768.0;
    }
    const src = playbackCtx.createBufferSource();
    src.buffer = audioBuf;
    src.connect(playbackCtx.destination);

    const now = playbackCtx.currentTime;
    if (nextPlayTime < now) nextPlayTime = now;
    src.start(nextPlayTime);
    nextPlayTime += audioBuf.duration;

    activeSources.push(src);
    src.onended = () => {
      activeSources = activeSources.filter((s) => s !== src);
    };
  }

  function clearPlayback() {
    for (const s of activeSources) {
      try { s.stop(); } catch (_) {}
    }
    activeSources = [];
    if (playbackCtx) nextPlayTime = playbackCtx.currentTime;
  }

  function stop() {
    clearPlayback();
    try { if (workletNode) workletNode.disconnect(); } catch (_) {}
    try { if (scriptNode) scriptNode.disconnect(); } catch (_) {}
    try { if (sourceNode) sourceNode.disconnect(); } catch (_) {}
    workletNode = null;
    scriptNode = null;
    sourceNode = null;
    if (mediaStream) {
      for (const track of mediaStream.getTracks()) track.stop();
      mediaStream = null;
    }
    if (captureCtx) { try { captureCtx.close(); } catch (_) {} captureCtx = null; }
    if (playbackCtx) { try { playbackCtx.close(); } catch (_) {} playbackCtx = null; }
  }

  async function compressFrame(uint8Bytes, maxDim, quality) {
    try {
      if (!uint8Bytes || uint8Bytes.length === 0) return uint8Bytes;
      const blob = new Blob([uint8Bytes], { type: 'image/jpeg' });
      const bmp = await createImageBitmap(blob);
      const longest = Math.max(bmp.width, bmp.height);
      const limit = maxDim > 0 ? maxDim : 768;
      const scale = longest > limit ? limit / longest : 1;
      const w = Math.max(1, Math.round(bmp.width * scale));
      const h = Math.max(1, Math.round(bmp.height * scale));
      const canvas = document.createElement('canvas');
      canvas.width = w;
      canvas.height = h;
      const ctx = canvas.getContext('2d');
      ctx.drawImage(bmp, 0, 0, w, h);
      bmp.close();
      const outBlob = await new Promise((resolve) =>
        canvas.toBlob(resolve, 'image/jpeg', quality || 0.7)
      );
      if (!outBlob) return uint8Bytes;
      return new Uint8Array(await outBlob.arrayBuffer());
    } catch (_) {
      return uint8Bytes;
    }
  }

  window.AkuBantuLiveAudio = { start, setMuted, playPcm24k, clearPlayback, stop, compressFrame };
})();
