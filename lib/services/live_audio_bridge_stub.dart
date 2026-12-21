import 'dart:typed_data';

Future<bool> startWebLiveAudio({
  required bool muted,
  required void Function(Uint8List pcm16Chunk) onMicData,
}) async =>
    false;

void setWebLiveAudioMuted(bool muted) {}

void playWebLiveAudioPcm24k(Uint8List pcm24kBytes) {}

void clearWebLiveAudioPlayback() {}

void stopWebLiveAudio() {}

Future<Uint8List> compressWebImageFrame(
  Uint8List bytes, {
  int maxDim = 768,
  double quality = 0.7,
}) async =>
    bytes;
