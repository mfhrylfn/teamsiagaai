import 'package:flutter/material.dart';
import '../services/gemini_api_service.dart';
import '../services/gemini_config_service.dart';
import '../theme/app_theme.dart';
import 'app_feedback.dart';
import 'privacy_consent_sheet.dart';

/// Bottom sheet untuk mengatur dan menguji API Key Gemini pada perangkat.
Future<void> showGeminiSettingsSheet(BuildContext context) async {
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => const _GeminiSettingsSheet(),
  );
}

class _GeminiSettingsSheet extends StatefulWidget {
  const _GeminiSettingsSheet();

  @override
  State<_GeminiSettingsSheet> createState() => _GeminiSettingsSheetState();
}

class _GeminiSettingsSheetState extends State<_GeminiSettingsSheet> {
  late final TextEditingController _keyController;
  bool _obscureKey = true;
  bool _isVerifying = false;
  String? _statusMessage;
  bool _statusIsError = false;

  @override
  void initState() {
    super.initState();
    // Jangan prefill field dengan key tersimpan agar tidak terbaca lewat tombol mata.
    _keyController = TextEditingController();
  }

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  Future<void> _verifyAndSave() async {
    final candidate = _keyController.text.trim();
    final isUsingProxy = GeminiConfigService.instance.isUsingProxy;
    if (candidate.isEmpty && !isUsingProxy) {
      setState(() {
        _statusMessage = 'Masukkan Gemini API Key terlebih dahulu.';
        _statusIsError = true;
      });
      return;
    }

    setState(() {
      _isVerifying = true;
      _statusMessage = null;
      _statusIsError = false;
    });

    try {
      await GeminiApiService.instance.verifyApiKey(candidate);
      await GeminiConfigService.instance.saveApiKey(candidate);
      if (!mounted) return;
      setState(() {
        _isVerifying = false;
        _statusMessage =
            'API Key valid. Terhubung ke Gemini API (${GeminiConfigService.fastModel}).';
        _statusIsError = false;
      });
    } on GeminiApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isVerifying = false;
        _statusMessage = e.message;
        _statusIsError = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isVerifying = false;
        _statusMessage = 'Gagal memverifikasi key: $e';
        _statusIsError = true;
      });
    }
  }

  Future<void> _saveWithoutTest() async {
    final candidate = _keyController.text.trim();
    await GeminiConfigService.instance.saveApiKey(candidate);
    if (!mounted) return;
    Navigator.of(context).pop();
    showAppSnackBar(
      context,
      candidate.isEmpty
          ? 'API Key dihapus.'
          : 'Gemini API Key berhasil disimpan.',
      backgroundColor:
          candidate.isEmpty ? AppColors.secondaryText : AppColors.primaryBlue,
    );
  }

  @override
  Widget build(BuildContext context) {
    final config = GeminiConfigService.instance;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.pureWhite,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(36),
            topRight: Radius.circular(18),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: AppColors.softDivider,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: const BoxDecoration(
                        color: AppColors.primaryBlue,
                        borderRadius: AppSpacing.asymA,
                      ),
                      child: const Icon(
                        Icons.auto_awesome_rounded,
                        color: AppColors.pureWhite,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Integrasi Gemini AI',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              color: AppColors.primaryText,
                            ),
                          ),
                          Text(
                            config.hasApiKey
                                ? (config.maskedApiKey.isNotEmpty
                                      ? 'Status: Aktif (${config.maskedApiKey} • ${config.keySourceLabel})'
                                      : 'Status: Aktif (${config.keySourceLabel})')
                                : 'Status: Belum diatur',
                            style: TextStyle(
                              fontSize: 12.2,
                              fontWeight: FontWeight.w700,
                              color: config.hasApiKey
                                  ? AppColors.safeGreen
                                  : AppColors.cautionAmber,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.skyMist,
                    borderRadius: AppSpacing.asymB,
                    border: Border.all(
                      color: AppColors.primaryBlue.withValues(alpha: 0.25),
                    ),
                  ),
                  child: const Text(
                    'Model utama ${GeminiConfigService.fastModel} untuk triase, OCR Obat & Ringkasan (cadangan otomatis ${GeminiConfigService.accurateModel}), serta ${GeminiConfigService.liveModel} untuk Panggilan Darurat Live.',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryBlueDark,
                      height: 1.4,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  config.maskedApiKey.isNotEmpty
                      ? 'Ganti Gemini API Key (tersimpan: ${config.maskedApiKey})'
                      : 'Gemini API Key',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryBlueDark,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _keyController,
                  obscureText: _obscureKey,
                  autocorrect: false,
                  enableSuggestions: false,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryText,
                  ),
                  decoration: InputDecoration(
                    hintText: 'AIzaSy...',
                    hintStyle: const TextStyle(color: AppColors.tertiaryText),
                    prefixIcon: const Icon(
                      Icons.vpn_key_rounded,
                      color: AppColors.primaryBlue,
                    ),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureKey
                            ? Icons.visibility_rounded
                            : Icons.visibility_off_rounded,
                        color: AppColors.secondaryText,
                      ),
                      onPressed: () =>
                          setState(() => _obscureKey = !_obscureKey),
                    ),
                    filled: true,
                    fillColor: AppColors.lightSlateBg,
                    border: OutlineInputBorder(
                      borderRadius: AppSpacing.asymA,
                      borderSide: const BorderSide(color: AppColors.softDivider),
                    ),
                    focusedBorder: const OutlineInputBorder(
                      borderRadius: AppSpacing.asymA,
                      borderSide: BorderSide(
                        color: AppColors.primaryBlue,
                        width: 1.8,
                      ),
                    ),
                  ),
                ),
                if (_statusMessage != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: _statusIsError
                          ? AppColors.emergencyTint
                          : AppColors.safeTintSoft,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _statusIsError
                            ? AppColors.emergencyBorder
                            : AppColors.safeBorder,
                      ),
                    ),
                    child: Text(
                      _statusMessage!,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: _statusIsError
                            ? AppColors.emergencyRedDark
                            : AppColors.safeGreen,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: OutlinedButton(
                          onPressed: _isVerifying ? null : _saveWithoutTest,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primaryBlue,
                            side: const BorderSide(
                              color: AppColors.primaryBlue,
                              width: 1.6,
                            ),
                            shape: const RoundedRectangleBorder(
                              borderRadius: AppSpacing.asymB,
                            ),
                          ),
                          child: const Text(
                            'Simpan',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: SizedBox(
                        height: 50,
                        child: ElevatedButton.icon(
                          onPressed: _isVerifying ? null : _verifyAndSave,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryBlue,
                            foregroundColor: AppColors.pureWhite,
                            elevation: 0,
                            shape: const RoundedRectangleBorder(
                              borderRadius: AppSpacing.asymA,
                            ),
                          ),
                          icon: _isVerifying
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    color: AppColors.pureWhite,
                                    strokeWidth: 2.3,
                                  ),
                                )
                              : const Icon(Icons.verified_rounded, size: 19),
                          label: Text(
                            _isVerifying ? 'Menguji...' : 'Uji & Simpan',
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (config.hasApiKey) ...[
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _isVerifying
                        ? null
                        : () async {
                            _keyController.clear();
                            await _saveWithoutTest();
                          },
                    child: const Text(
                      'Hapus API Key Tersimpan',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.emergencyRed,
                      ),
                    ),
                  ),
                ],
                TextButton.icon(
                  onPressed: () => showPrivacyConsentDialog(context),
                  icon: const Icon(
                    Icons.privacy_tip_outlined,
                    size: 16,
                    color: AppColors.secondaryText,
                  ),
                  label: const Text(
                    'Privasi & Info Penggunaan Data',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.secondaryText,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
