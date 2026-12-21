import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:aku_bantu/models/first_aid_data.dart';
import 'package:aku_bantu/services/gemini_api_service.dart';
import 'package:aku_bantu/services/gemini_config_service.dart';
import 'package:aku_bantu/services/gemini_live_service.dart';

class _FakeWebSocketSink implements WebSocketSink {
  _FakeWebSocketSink(this._controller, this._onSend);

  final StreamController<dynamic> _controller;
  final void Function(String message) _onSend;

  @override
  void add(dynamic data) {
    if (data is String) {
      _onSend(data);
    }
    _controller.sink.add(data);
  }

  @override
  void addError(Object error, [StackTrace? stackTrace]) =>
      _controller.sink.addError(error, stackTrace);

  @override
  Future<dynamic> addStream(Stream<dynamic> stream) =>
      _controller.sink.addStream(stream);

  @override
  Future<dynamic> close([int? closeCode, String? closeReason]) =>
      _controller.sink.close();

  @override
  Future<dynamic> get done => _controller.sink.done;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeWebSocketChannel implements WebSocketChannel {
  _FakeWebSocketChannel();

  final StreamController<dynamic> incoming =
      StreamController<dynamic>.broadcast();
  final StreamController<dynamic> outgoing =
      StreamController<dynamic>.broadcast();
  final List<String> sentMessages = [];

  late final _FakeWebSocketSink _sink = _FakeWebSocketSink(
    outgoing,
    sentMessages.add,
  );

  void attachRecorder() {}

  @override
  int? get closeCode => null;

  @override
  String? get closeReason => null;

  @override
  String? get protocol => null;

  @override
  Future<void> get ready => Future<void>.value();

  @override
  WebSocketSink get sink => _sink;

  @override
  Stream<dynamic> get stream => incoming.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  Future<void> dispose() async {
    await incoming.close();
    await outgoing.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    GeminiConfigService.instance.resetForTest();
  });

  group('GeminiConfigService', () {
    test(
      'saves, exposes, supports custom baseUrl, and clears API key',
      () async {
        final config = GeminiConfigService.instance;
        expect(config.hasApiKey, isFalse);

        await config.saveApiKey(
          '  AIzaTestKey123  ',
          customBaseUrl: 'https://proxy.example.com/',
        );
        expect(config.hasApiKey, isTrue);
        expect(config.apiKey, 'AIzaTestKey123');
        expect(config.baseUrl, 'https://proxy.example.com');
        expect(
          config.interactionsEndpoint,
          'https://proxy.example.com/v1beta/interactions',
        );
        expect(
          config.buildLiveWebSocketUri().toString(),
          'wss://proxy.example.com/ws/google.ai.generativelanguage.v1beta.GenerativeService.BidiGenerateContent?key=AIzaTestKey123',
        );

        await config.clearApiKey();
        expect(config.hasApiKey, isFalse);
        expect(config.configuredNotifier.value, isFalse);
      },
    );
  });

  group('GeminiApiService', () {
    test(
      'extractOutputText skips thought steps and joins model_output text',
      () {
        final text = GeminiApiService.extractOutputText({
          'id': 'int_1',
          'status': 'completed',
          'steps': [
            {'type': 'thought', 'signature': 'abc'},
            {
              'type': 'model_output',
              'content': [
                {'type': 'text', 'text': '{"title":'},
                {'type': 'text', 'text': '"Test"}'},
              ],
            },
          ],
        });
        expect(text, '{"title":"Test"}');
      },
    );

    test('stripMarkdownJsonFence removes markdown code fences', () {
      const fenced = '```json\n{"ok": true}\n```';
      expect(GeminiApiService.stripMarkdownJsonFence(fenced), '{"ok": true}');
    });

    test('analyzeCondition uses fastModel (gemini-3.5-flash-lite) and parses response', () async {
      GeminiConfigService.instance.resetForTest(runtimeKey: 'test-api-key');

      late http.Request capturedRequest;
      final mockClient = MockClient((request) async {
        capturedRequest = request;
        final responsePayload = {
          'id': 'v1_test_1',
          'status': 'completed',
          'steps': [
            {'type': 'thought', 'signature': 'sig123'},
            {
              'type': 'model_output',
              'content': [
                {
                  'type': 'text',
                  'text': jsonEncode({
                    'category': 'Luka Bakar',
                    'title': 'Luka Bakar Ringan',
                    'triage': 'caution',
                    'summary': 'Kulit merah kena air panas.',
                    'live_caption': 'Siram air keran biasa 15 menit.',
                    'steps': [
                      {
                        'title': 'Aliri air biasa 15 menit.',
                        'detail': 'Jangan pakai air es.',
                        'duration_badge': '15 Menit',
                      },
                      {
                        'title': 'Tutup longgar pakai kassa.',
                        'detail': 'Jaga tetap bersih.',
                        'duration_badge': 'Segera',
                      },
                      {
                        'title': 'Pantau lepuhan.',
                        'detail': 'Ke dokter bila meluas.',
                        'duration_badge': 'Pantau',
                      },
                    ],
                    'do_not_list': [
                      'JANGAN oleskan odol atau mentega.',
                      'JANGAN pecahkan lepuhan kulit.',
                    ],
                  }),
                },
              ],
            },
          ],
        };
        return http.Response.bytes(
          utf8.encode(jsonEncode(responsePayload)),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = GeminiApiService(
        httpClient: mockClient,
        configService: GeminiConfigService.instance,
      );

      final imageBytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0]);
      final scenario = await service.analyzeCondition(
        text: 'Tangan kena air panas',
        imageBytes: imageBytes,
        capturedImagePath: '/tmp/burn.jpg',
      );

      expect(
        capturedRequest.url.toString(),
        GeminiConfigService.instance.interactionsEndpoint,
      );
      expect(capturedRequest.headers['x-goog-api-key'], 'test-api-key');

      final sentBody = jsonDecode(capturedRequest.body) as Map<String, dynamic>;
      expect(sentBody['model'], GeminiConfigService.fastModel);
      expect(sentBody['generation_config']['thinking_level'], 'minimal');
      expect(scenario.isAiGenerated, isTrue);
      expect(scenario.title, 'Luka Bakar Ringan');
      expect(scenario.triage, TriageLevel.caution);
      expect(scenario.capturedImagePath, '/tmp/burn.jpg');
    });

    test(
      'analyzeMedicine uses fastModel and falls back to accurateModel on 503',
      () async {
        GeminiConfigService.instance.resetForTest(runtimeKey: 'test-api-key');

        final requestedModels = <String>[];
        final mockClient = MockClient((request) async {
          final sentBody = jsonDecode(request.body) as Map<String, dynamic>;
          requestedModels.add(sentBody['model'] as String);

          if (requestedModels.length == 1) {
            return http.Response.bytes(
              utf8.encode(
                jsonEncode({
                  'error': {
                    'message': 'Model experiencing high demand.',
                    'code': 'service_unavailable',
                  },
                }),
              ),
              503,
            );
          }

          final responsePayload = {
            'id': 'v1_med_1',
            'status': 'completed',
            'steps': [
              {
                'type': 'model_output',
                'content': [
                  {
                    'type': 'text',
                    'text': jsonEncode({
                      'name': 'Amoxicillin 500mg',
                      'subtitle': 'Kaplet • Strip Kemasan',
                      'drug_class': 'keras',
                      'category_label': 'Obat Keras (Merah)',
                      'indication': 'Antibiotik infeksi bakteri.',
                      'dosage': 'Sesuai resep dokter dan wajib dihabiskan.',
                      'warning': 'Peringatan: Wajib resep dokter.',
                      'side_effects': 'Mual ringan atau ruam alergi.',
                      'confidence': 'AI 97%',
                    }),
                  },
                ],
              },
            ],
          };
          return http.Response.bytes(
            utf8.encode(jsonEncode(responsePayload)),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        });

        final service = GeminiApiService(
          httpClient: mockClient,
          configService: GeminiConfigService.instance,
        );

        final med = await service.analyzeMedicine(query: 'Amoxicillin 500mg');
        expect(requestedModels, [
          GeminiConfigService.fastModel,
          GeminiConfigService.accurateModel,
        ]);
        expect(med.name, 'Amoxicillin 500mg');
        expect(med.categoryLabel, 'Obat Keras (Merah)');
      },
    );

    test(
      'summarizeLiveCall uses fastModel and includes transcript and image type',
      () async {
        GeminiConfigService.instance.resetForTest(runtimeKey: 'test-api-key');

        late http.Request capturedRequest;
        final mockClient = MockClient((request) async {
          capturedRequest = request;
          final responsePayload = {
            'id': 'v1_live_sum',
            'status': 'completed',
            'steps': [
              {
                'type': 'model_output',
                'content': [
                  {
                    'type': 'text',
                    'text': jsonEncode({
                      'category': 'Tersedak',
                      'title': 'Tersedak Makanan',
                      'triage': 'emergency',
                      'summary': 'Korban tersedak bakso dan kesulitan bicara saat panggilan live.',
                      'live_caption': 'Lakukan 5 tepukan punggung.',
                      'steps': [
                        {
                          'title': 'Tepuk punggung 5 kali.',
                          'detail': 'Condongkan badan ke depan.',
                          'duration_badge': 'Segera',
                        },
                        {
                          'title': 'Tekan perut ke atas 5 kali.',
                          'detail': 'Kepal tangan di atas pusar.',
                          'duration_badge': '5x',
                        },
                        {
                          'title': 'Hubungi 112 bila belum keluar.',
                          'detail': 'Siapkan tindakan lanjut.',
                          'duration_badge': 'Darurat',
                        },
                      ],
                      'do_not_list': [
                        'JANGAN beri minum saat tersedak.',
                        'JANGAN korek mulut secara paksa.',
                      ],
                    }),
                  },
                ],
              },
            ],
          };
          return http.Response.bytes(
            utf8.encode(jsonEncode(responsePayload)),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        });

        final service = GeminiApiService(
          httpClient: mockClient,
          configService: GeminiConfigService.instance,
        );

        final scenario = await service.summarizeLiveCall(
          transcriptTurns: const [
            'Penolong: Adik saya tersedak bakso tidak bisa bicara',
            'AI: Tepuk punggungnya 5 kali di antara tulang belikat.',
          ],
          latestFrameBytes: Uint8List.fromList([0x89, 0x50, 0x4E, 0x47]),
        );

        final sentBody =
            jsonDecode(capturedRequest.body) as Map<String, dynamic>;
        expect(sentBody['model'], GeminiConfigService.fastModel);
        expect(sentBody['generation_config']['thinking_level'], 'low');
        expect(sentBody['input'][1]['mime_type'], 'image/png');
        final schema = sentBody['response_format']['schema'] as Map;
        expect(schema['properties']['steps'], isNot(contains('maxItems')));
        expect(
          schema['properties']['do_not_list'],
          isNot(contains('minItems')),
        );
        final inputText = sentBody['input'][0]['text'] as String;
        expect(inputText, contains('tersedak bakso'));
        expect(scenario.title, 'Tersedak Makanan');
        expect(scenario.triage, TriageLevel.emergency);
      },
    );

    test(
      'medicine sends image data and retries an unavailable model',
      () async {
        GeminiConfigService.instance.resetForTest(runtimeKey: 'test-api-key');
        final requests = <Map<String, dynamic>>[];
        final mockClient = MockClient((request) async {
          requests.add(jsonDecode(request.body) as Map<String, dynamic>);
          if (requests.length == 1) {
            return http.Response(
              jsonEncode({
                'error': {'message': 'Model not found'},
              }),
              404,
            );
          }
          return http.Response(
            jsonEncode({
              'status': 'completed',
              'steps': [
                {
                  'type': 'model_output',
                  'content': [
                    {
                      'type': 'text',
                      'text': jsonEncode({
                        'name': 'Obat contoh',
                        'drug_class': 'perlu_verifikasi',
                      }),
                    },
                  ],
                },
              ],
            }),
            200,
          );
        });
        final service = GeminiApiService(httpClient: mockClient);
        final image = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47]);

        final medicine = await service.analyzeMedicine(
          imageBytes: image,
          mimeType: 'image/png',
        );

        expect(requests.map((request) => request['model']), [
          GeminiConfigService.fastModel,
          GeminiConfigService.accurateModel,
        ]);
        expect(requests.first['input'][1]['mime_type'], 'image/png');
        expect(requests.first['input'][1]['data'], base64Encode(image));
        expect(medicine.name, 'Obat contoh');
      },
    );

    test(
      'medicine retries the fast model when fallback times out',
      () async {
        GeminiConfigService.instance.resetForTest(runtimeKey: 'test-api-key');
        final requests = <Map<String, dynamic>>[];
        final mockClient = MockClient((request) async {
          requests.add(jsonDecode(request.body) as Map<String, dynamic>);
          if (requests.length == 1) {
            return http.Response(
              jsonEncode({
                'error': {'message': 'High demand'},
              }),
              503,
            );
          }
          if (requests.length == 2) {
            throw TimeoutException('Request timed out');
          }
          return http.Response(
            jsonEncode({
              'status': 'completed',
              'steps': [
                {
                  'type': 'model_output',
                  'content': [
                    {
                      'type': 'text',
                      'text': jsonEncode({
                        'name': 'Obat contoh',
                        'drug_class': 'perlu_verifikasi',
                      }),
                    },
                  ],
                },
              ],
            }),
            200,
          );
        });
        final service = GeminiApiService(httpClient: mockClient);

        final medicine = await service.analyzeMedicine(query: 'Obat contoh');

        expect(requests.map((request) => request['model']), [
          GeminiConfigService.fastModel,
          GeminiConfigService.accurateModel,
          GeminiConfigService.fastModel,
        ]);
        expect(medicine.name, 'Obat contoh');
      },
    );

    test(
      'summary retries without image when both models are unavailable',
      () async {
        GeminiConfigService.instance.resetForTest(runtimeKey: 'test-api-key');
        final requests = <Map<String, dynamic>>[];
        final mockClient = MockClient((request) async {
          requests.add(jsonDecode(request.body) as Map<String, dynamic>);
          if (requests.length <= 3) {
            return http.Response(
              jsonEncode({
                'error': {'message': 'High demand'},
              }),
              503,
            );
          }
          return http.Response(
            jsonEncode({
              'status': 'completed',
              'steps': [
                {
                  'type': 'model_output',
                  'content': [
                    {
                      'type': 'text',
                      'text': jsonEncode({
                        'title': 'Ringkasan contoh',
                        'summary': 'Ringkasan dari transkrip.',
                      }),
                    },
                  ],
                },
              ],
            }),
            200,
          );
        });
        final service = GeminiApiService(httpClient: mockClient);
        final result = await service.summarizeLiveCall(
          transcriptTurns: const ['Penolong: Keluhan contoh.'],
          latestFrameBytes: Uint8List.fromList([0xFF, 0xD8, 0xFF]),
        );

        expect(requests.map((request) => request['model']), [
          GeminiConfigService.fastModel,
          GeminiConfigService.accurateModel,
          GeminiConfigService.fastModel,
          GeminiConfigService.fastModel,
        ]);
        expect(requests[0]['input'], hasLength(2));
        expect(requests[3]['input'], hasLength(1));
        expect(result.summary, contains('tanpa foto terakhir'));
      },
    );

    test(
      'summary retries without image when fallback model times out',
      () async {
        GeminiConfigService.instance.resetForTest(runtimeKey: 'test-api-key');
        final requests = <Map<String, dynamic>>[];
        final mockClient = MockClient((request) async {
          requests.add(jsonDecode(request.body) as Map<String, dynamic>);
          if (requests.length == 1 || requests.length == 3) {
            return http.Response(
              jsonEncode({
                'error': {'message': 'High demand'},
              }),
              503,
            );
          }
          if (requests.length == 2) {
            throw TimeoutException('Request timed out');
          }
          return http.Response(
            jsonEncode({
              'status': 'completed',
              'steps': [
                {
                  'type': 'model_output',
                  'content': [
                    {
                      'type': 'text',
                      'text': jsonEncode({
                        'title': 'Ringkasan contoh',
                        'summary': 'Ringkasan dari transkrip.',
                      }),
                    },
                  ],
                },
              ],
            }),
            200,
          );
        });
        final service = GeminiApiService(httpClient: mockClient);
        final result = await service.summarizeLiveCall(
          transcriptTurns: const ['Penolong: Keluhan contoh.'],
          latestFrameBytes: Uint8List.fromList([0xFF, 0xD8, 0xFF]),
        );

        expect(requests.map((request) => request['model']), [
          GeminiConfigService.fastModel,
          GeminiConfigService.accurateModel,
          GeminiConfigService.fastModel,
          GeminiConfigService.fastModel,
        ]);
        expect(requests[0]['input'], hasLength(2));
        expect(requests[3]['input'], hasLength(1));
        expect(result.summary, contains('tanpa foto terakhir'));
      },
    );

    test('invalid requests show the HTTP status without retrying', () async {
      GeminiConfigService.instance.resetForTest(runtimeKey: 'test-api-key');
      var requests = 0;
      final mockClient = MockClient((request) async {
        requests++;
        return http.Response(
          jsonEncode({
            'error': {'message': 'Invalid response schema'},
          }),
          400,
        );
      });
      final service = GeminiApiService(httpClient: mockClient);

      await expectLater(
        service.analyzeMedicine(query: 'Obat contoh'),
        throwsA(
          isA<GeminiApiException>().having(
            (error) => error.displayMessage,
            'displayMessage',
            contains('HTTP 400'),
          ),
        ),
      );
      expect(requests, 1);
    });

    test('throws GeminiApiException on HTTP error response', () async {
      GeminiConfigService.instance.resetForTest(runtimeKey: 'bad-key');

      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'error': {'message': 'API key not valid'},
          }),
          400,
        );
      });

      final service = GeminiApiService(
        httpClient: mockClient,
        configService: GeminiConfigService.instance,
      );

      expect(
        () => service.verifyApiKey('bad-key'),
        throwsA(
          isA<GeminiApiException>()
              .having((e) => e.statusCode, 'statusCode', 400)
              .having(
                (e) => e.message,
                'message',
                contains('API key not valid'),
              ),
        ),
      );
    });
  });

  group('GeminiLiveService', () {
    test('buildSetupPayload matches Gemini 4 Live BidiGenerateContentSetup', () {
      final setup = GeminiLiveService.buildSetupPayload();
      final body = setup['setup'] as Map<String, dynamic>;
      expect(body['model'], 'models/${GeminiConfigService.liveModel}');
      expect(body['generationConfig']['responseModalities'], ['AUDIO']);
      expect(
        body['generationConfig']['speechConfig']['voiceConfig']['prebuiltVoiceConfig']['voiceName'],
        'Kore',
      );
      expect(body['contextWindowCompression'], contains('slidingWindow'));
      expect(body['sessionResumption'], isA<Map>());
      expect(body['tools'], isNotEmpty);
      expect(body.containsKey('inputAudioTranscription'), isTrue);
      expect(body.containsKey('outputAudioTranscription'), isTrue);

      final resumed = GeminiLiveService.buildSetupPayload(
        resumptionHandle: 'handle-xyz-123',
      );
      expect(
        resumed['setup']['sessionResumption']['handle'],
        'handle-xyz-123',
      );
    });

    test(
      'emits error state (no simulation fallback) when API key is missing',
      () async {
        final live = GeminiLiveService(
          configService: GeminiConfigService.instance,
        );
        await live.connect();
        expect(
          live.currentSnapshot.connectionState,
          GeminiLiveConnectionState.error,
        );
        expect(
          live.currentSnapshot.aiCaption,
          contains('Gemini API Key belum diatur'),
        );
        await live.dispose();
      },
    );

    test(
      'streams setup, audio, video, transcriptions, and interruptions',
      () async {
        GeminiConfigService.instance.resetForTest(runtimeKey: 'live-key');
        final fakeChannel = _FakeWebSocketChannel()..attachRecorder();
        Uri? connectedUri;

        final live = GeminiLiveService(
          configService: GeminiConfigService.instance,
          webSocketConnector: (uri) {
            connectedUri = uri;
            return fakeChannel;
          },
        );

        final receivedAudio = <Uint8List>[];
        var interruptedCount = 0;
        final audioSub = live.audioOutputStream.listen(receivedAudio.add);
        final intSub = live.interruptionStream.listen(
          (_) => interruptedCount++,
        );

        await live.connect();
        expect(connectedUri.toString(), contains('key=live-key'));
        expect(fakeChannel.sentMessages.length, 1);

        fakeChannel.incoming.add(jsonEncode({'setupComplete': {}}));
        await Future<void>.delayed(Duration.zero);
        expect(live.isConnected, isTrue);

        final pcmMic = Uint8List.fromList([1, 2, 3, 4]);
        final jpegFrame = Uint8List.fromList([0xFF, 0xD8, 0xFF]);
        live.sendAudioChunk(pcmMic);
        live.sendVideoFrame(jpegFrame);
        live.sendText('Apakah ini bahaya?');
        await Future<void>.delayed(Duration.zero);

        expect(fakeChannel.sentMessages.length, 4);

        final pcmSpeaker = Uint8List.fromList([9, 8, 7, 6]);
        fakeChannel.incoming.add(
          jsonEncode({
            'serverContent': {
              'modelTurn': {
                'parts': [
                  {
                    'inlineData': {
                      'mimeType': 'audio/pcm;rate=24000',
                      'data': base64Encode(pcmSpeaker),
                    },
                  },
                ],
              },
              'outputTranscription': {
                'text': 'Segera hubungi 112 jika korban sesak napas.',
              },
              'turnComplete': true,
            },
          }),
        );
        await Future<void>.delayed(Duration.zero);

        expect(receivedAudio.length, 1);
        expect(receivedAudio.first, pcmSpeaker);
        expect(live.currentSnapshot.aiCaption, contains('Segera hubungi 112'));
        expect(live.currentSnapshot.detectedTriage, TriageLevel.emergency);
        expect(
          live.transcriptHistory,
          contains('AI: Segera hubungi 112 jika korban sesak napas.'),
        );

        fakeChannel.incoming.add(
          jsonEncode({
            'serverContent': {'interrupted': true},
          }),
        );
        await Future<void>.delayed(Duration.zero);
        expect(interruptedCount, 1);

        await audioSub.cancel();
        await intSub.cancel();
        await live.dispose();
        await fakeChannel.dispose();
      },
    );

    test(
      'auto-reconnects on goAway using sessionResumption handle and preserves transcript',
      () async {
        GeminiConfigService.instance.resetForTest(runtimeKey: 'live-key');
        final channels = <_FakeWebSocketChannel>[];

        final live = GeminiLiveService(
          configService: GeminiConfigService.instance,
          reconnectDelay: (_) async {},
          webSocketConnector: (_) {
            final ch = _FakeWebSocketChannel()..attachRecorder();
            channels.add(ch);
            return ch;
          },
        );

        await live.connect();
        expect(channels.length, 1);

        channels[0].incoming.add(jsonEncode({'setupComplete': {}}));
        channels[0].incoming.add(
          jsonEncode({
            'sessionResumptionUpdate': {
              'resumable': true,
              'newHandle': 'resume-token-42',
            },
          }),
        );
        await Future<void>.delayed(Duration.zero);

        live.sendText('Luka bakar ringan di jari.');
        channels[0].incoming.add(jsonEncode({'goAway': {}}));
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);

        expect(channels.length, 2);
        final secondSetup =
            jsonDecode(channels[1].sentMessages.first) as Map<String, dynamic>;
        expect(
          secondSetup['setup']['sessionResumption']['handle'],
          'resume-token-42',
        );
        expect(live.transcriptHistory, contains('Penolong: Luka bakar ringan di jari.'));

        channels[1].incoming.add(jsonEncode({'setupComplete': {}}));
        await Future<void>.delayed(Duration.zero);
        expect(live.isConnected, isTrue);

        await live.dispose();
        for (final ch in channels) {
          await ch.dispose();
        }
      },
    );

    test(
      'updates triage via report_triage tool call and ignores conditional 112 phrasing',
      () async {
        GeminiConfigService.instance.resetForTest(runtimeKey: 'live-key');
        final fakeChannel = _FakeWebSocketChannel()..attachRecorder();
        final live = GeminiLiveService(
          configService: GeminiConfigService.instance,
          webSocketConnector: (_) => fakeChannel,
        );

        await live.connect();
        fakeChannel.incoming.add(jsonEncode({'setupComplete': {}}));
        await Future<void>.delayed(Duration.zero);

        // Kalimat bersyarat tidak boleh memicu badge Darurat.
        fakeChannel.incoming.add(
          jsonEncode({
            'serverContent': {
              'outputTranscription': {
                'text': 'Kompres dingin dulu; kalau memburuk baru hubungi 112.',
              },
              'turnComplete': true,
            },
          }),
        );
        await Future<void>.delayed(Duration.zero);
        expect(live.currentSnapshot.detectedTriage, isNull);

        // Pemanggilan tool report_triage harus memperbarui badge triase.
        fakeChannel.incoming.add(
          jsonEncode({
            'toolCall': {
              'functionCalls': [
                {
                  'id': 'call-1',
                  'name': 'report_triage',
                  'args': {'level': 'caution', 'reason': 'Lepuh kecil'},
                },
              ],
            },
          }),
        );
        await Future<void>.delayed(Duration.zero);
        expect(live.currentSnapshot.detectedTriage, TriageLevel.caution);
        expect(
          jsonDecode(fakeChannel.sentMessages.last),
          contains('toolResponse'),
        );

        await live.dispose();
        await fakeChannel.dispose();
      },
    );
  });
}
