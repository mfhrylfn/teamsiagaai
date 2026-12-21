import 'dart:js_interop';
import 'dart:typed_data';

@JS('AkuBantuLiveAudio.start')
external JSPromise<JSBoolean> _jsStart(bool muted, JSFunction onChunk);

@JS('AkuBantuLiveAudio.setMuted')
external void _jsSetMuted(bool muted);

@JS('AkuBantuLiveAudio.playPcm24k')
external void _jsPlayPcm24k(JSUint8Array bytes);

@JS('AkuBantuLiveAudio.clearPlayback')
external void _jsClearPlayback();

@JS('AkuBantuLiveAudio.stop')
external void _jsStop();

@JS('AkuBantuLiveAudio.compressFrame')
external JSPromise<JSUint8Array> _jsCompressFrame(
  JSUint8Array bytes,
  int maxDim,
  double quality,
);

Future<bool> startWebLiveAudio({
  required bool muted,
  required void Function(Uint8List pcm16Chunk) onMicData,
}) async {
  try {
    final callback = ((JSUint8Array chunk) {
      onMicData(chunk.toDart);
    }).toJS;
    final ok = await _jsStart(muted, callback).toDart;
    return ok.toDart;
  } catch (_) {
    return false;
  }
}

void setWebLiveAudioMuted(bool muted) {
  try {
    _jsSetMuted(muted);
  } catch (_) {}
}

void playWebLiveAudioPcm24k(Uint8List pcm24kBytes) {
  try {
    _jsPlayPcm24k(pcm24kBytes.toJS);
  } catch (_) {}
}

void clearWebLiveAudioPlayback() {
  try {
    _jsClearPlayback();
  } catch (_) {}
}

void stopWebLiveAudio() {
  try {
    _jsStop();
  } catch (_) {}
}

Future<Uint8List> compressWebImageFrame(
  Uint8List bytes, {
  int maxDim = 768,
  double quality = 0.7,
}) async {
  try {
    final result = await _jsCompressFrame(bytes.toJS, maxDim, quality).toDart;
    final out = result.toDart;
    return out.isNotEmpty ? out : bytes;
  } catch (_) {
    return bytes;
  }
}
