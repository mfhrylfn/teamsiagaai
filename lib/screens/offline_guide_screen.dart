import 'package:flutter/material.dart';
import '../models/first_aid_data.dart';
import '../theme/app_theme.dart';
import '../widgets/organic_waves.dart';
import 'triage_result_screen.dart';

/// Layar Panduan Pertolongan Offline (100% tersedia tanpa internet).
/// Menggantikan fitur "Panduan Cepat Populer" dengan gaya kartu asimetris solid.
class OfflineGuideScreen extends StatefulWidget {
  const OfflineGuideScreen({super.key});

  @override
  State<OfflineGuideScreen> createState() => _OfflineGuideScreenState();
}

class _OfflineGuideScreenState extends State<OfflineGuideScreen> {
  String _selectedCategory = 'Semua';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<FirstAidScenario> get _filteredGuides {
    return FirstAidRepository.offlineGuides.where((item) {
      final matchesCategory = _selectedCategory == 'Semua' ||
          item.offlineTag == _selectedCategory;
      final q = _searchQuery.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          item.title.toLowerCase().contains(q) ||
          item.category.toLowerCase().contains(q) ||
          item.summary.toLowerCase().contains(q);
      return matchesCategory && matchesQuery;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final guides = _filteredGuides;

    return Scaffold(
      backgroundColor: AppColors.skyMist,
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header Wave Solid Teal dengan Search Bar Asimetris Overlapping (ala gambar 2)
                  Stack(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 28),
                        child: ClipPath(
                          clipper: const HeaderWaveClipper(waveDepth: 34),
                          child: Container(
                            width: double.infinity,
                            color: AppColors.primaryTeal,
                            child: CustomPaint(
                              painter: const OrganicHeaderDecorationPainter(),
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  16,
                                  topPadding + 10,
                                  20,
                                  68,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        InkWell(
                                          onTap: () =>
                                              Navigator.of(context).pop(),
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          child: Container(
                                            width: 44,
                                            height: 44,
                                            decoration: const BoxDecoration(
                                              color: AppColors.pureWhite,
                                              borderRadius: BorderRadius.only(
                                                topLeft: Radius.circular(18),
                                                topRight: Radius.circular(8),
                                                bottomLeft: Radius.circular(8),
                                                bottomRight:
                                                    Radius.circular(18),
                                              ),
                                            ),
                                            child: const Icon(
                                              Icons.arrow_back_ios_new_rounded,
                                              color: AppColors.primaryTeal,
                                              size: 18,
                                            ),
                                          ),
                                        ),
                                        // Pill Badge TANPA INTERNET
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 7,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.pureWhite,
                                            borderRadius:
                                                BorderRadius.circular(999),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black
                                                    .withValues(alpha: 0.12),
                                                blurRadius: 10,
                                                offset: const Offset(0, 4),
                                              ),
                                            ],
                                          ),
                                          child: const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.offline_pin_rounded,
                                                size: 16,
                                                color: AppColors.safeGreen,
                                              ),
                                              SizedBox(width: 5),
                                              Text(
                                                'TANPA INTERNET',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w900,
                                                  color: AppColors.primaryText,
                                                  letterSpacing: 0.4,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 18),
                                    const Text(
                                      'Panduan Pertolongan\nCepat',
                                      style: TextStyle(
                                        fontSize: 25,
                                        fontWeight: FontWeight.w900,
                                        color: AppColors.pureWhite,
                                        height: 1.15,
                                        letterSpacing: -0.5,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '6 panduan darurat siap pakai dengan bahasa yang gampang diikuti.',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.white
                                            .withValues(alpha: 0.92),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Search Bar Card Asimetris menumpuk di lekukan gelombang
                      Positioned(
                        left: AppSpacing.screenPadding,
                        right: AppSpacing.screenPadding,
                        bottom: 0,
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.pureWhite,
                            borderRadius: AppSpacing.asymA,
                            boxShadow: AppShadows.softCard,
                            border: Border.all(
                              color: AppColors.primaryTeal
                                  .withValues(alpha: 0.22),
                              width: 1.4,
                            ),
                          ),
                          child: TextField(
                            controller: _searchController,
                            onChanged: (value) =>
                                setState(() => _searchQuery = value),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryText,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Cari luka bakar, tersedak, CPR...',
                              hintStyle: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: AppColors.tertiaryText,
                              ),
                              prefixIcon: const Icon(
                                Icons.search_rounded,
                                color: AppColors.primaryTeal,
                              ),
                              suffixIcon: _searchQuery.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        color: AppColors.secondaryText,
                                      ),
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() => _searchQuery = '');
                                      },
                                    )
                                  : null,
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 15,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  // Filter Kategori Solid Pills
                  SizedBox(
                    height: 44,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.screenPadding,
                      ),
                      itemCount: FirstAidRepository.offlineCategories.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final category =
                            FirstAidRepository.offlineCategories[index];
                        final active = category == _selectedCategory;
                        return GestureDetector(
                          onTap: () =>
                              setState(() => _selectedCategory = category),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: active
                                  ? AppColors.primaryBlue
                                  : AppColors.pureWhite,
                              borderRadius: index.isEven
                                  ? const BorderRadius.only(
                                      topLeft: Radius.circular(18),
                                      topRight: Radius.circular(6),
                                      bottomLeft: Radius.circular(8),
                                      bottomRight: Radius.circular(18),
                                    )
                                  : const BorderRadius.only(
                                      topLeft: Radius.circular(6),
                                      topRight: Radius.circular(18),
                                      bottomLeft: Radius.circular(18),
                                      bottomRight: Radius.circular(8),
                                    ),
                              border: Border.all(
                                color: active
                                    ? AppColors.primaryBlue
                                    : AppColors.softDivider,
                                width: 1.4,
                              ),
                              boxShadow: active
                                  ? [
                                      BoxShadow(
                                        color: AppColors.primaryBlue
                                            .withValues(alpha: 0.25),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Text(
                              category,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: active
                                    ? AppColors.pureWhite
                                    : AppColors.secondaryText,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Daftar Kartu Solid Asimetris (ala gambar referensi 2 — solid tiles di dalam white card rhythm)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenPadding,
                    ),
                    child: guides.isEmpty
                        ? Container(
                            padding: const EdgeInsets.all(28),
                            decoration: BoxDecoration(
                              color: AppColors.pureWhite,
                              borderRadius: AppSpacing.asymPanel,
                              boxShadow: AppShadows.softCard,
                            ),
                            child: const Column(
                              children: [
                                Icon(
                                  Icons.search_off_rounded,
                                  size: 44,
                                  color: AppColors.tertiaryText,
                                ),
                                SizedBox(height: 10),
                                Text(
                                  'Panduan tidak ditemukan',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primaryText,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Coba kata kunci lain atau pilih kategori Semua.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: AppColors.secondaryText,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.pureWhite,
                              borderRadius: AppSpacing.asymPanel,
                              boxShadow: AppShadows.softCard,
                            ),
                            child: Column(
                              children: List.generate(guides.length, (index) {
                                final guide = guides[index];
                                return Padding(
                                  padding: EdgeInsets.only(
                                    bottom: index == guides.length - 1 ? 0 : 12,
                                  ),
                                  child: _SolidOfflineGuideCard(
                                    scenario: guide,
                                    isAlt: index.isOdd,
                                    onTap: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => TriageResultScreen(
                                            scenario: guide,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                );
                              }),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),

          // Solid Bottom Wave Bar (ala gambar referensi 1)
          ClipPath(
            clipper: const BottomWaveClipper(archHeight: 16),
            child: Container(
              width: double.infinity,
              color: AppColors.primaryBlue,
              padding: EdgeInsets.fromLTRB(
                AppSpacing.screenPadding,
                22,
                AppSpacing.screenPadding,
                bottomPadding > 0 ? bottomPadding + 10 : 14,
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Kondisi Mengancam Jiwa?',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.pureWhite,
                          ),
                        ),
                        Text(
                          'Hubungi 112 segera tanpa menunggu.',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFFE0F2FE),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    onPressed: () => showEmergencyCallSheet(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.emergencyRed,
                      foregroundColor: AppColors.pureWhite,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppSpacing.asymA,
                      ),
                    ),
                    icon: const Icon(Icons.call_rounded, size: 18),
                    label: const Text(
                      '112',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SolidOfflineGuideCard extends StatelessWidget {
  const _SolidOfflineGuideCard({
    required this.scenario,
    required this.isAlt,
    required this.onTap,
  });

  final FirstAidScenario scenario;
  final bool isAlt;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = isAlt ? AppSpacing.asymB : AppSpacing.asymA;

    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(
            color: scenario.solidColor,
            borderRadius: radius,
            boxShadow: [
              BoxShadow(
                color: scenario.solidColor.withValues(alpha: 0.28),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: CustomPaint(
              painter: SolidCardDecorationPainter(alignLeft: isAlt),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                    child: Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: AppColors.pureWhite,
                            borderRadius: BorderRadius.only(
                              topLeft: Radius.circular(isAlt ? 8 : 20),
                              topRight: Radius.circular(isAlt ? 20 : 8),
                              bottomLeft: Radius.circular(isAlt ? 20 : 8),
                              bottomRight: Radius.circular(isAlt ? 8 : 20),
                            ),
                          ),
                          child: Icon(
                            scenario.icon,
                            color: scenario.solidColor,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      scenario.offlineTag.toUpperCase(),
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white
                                            .withValues(alpha: 0.88),
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.black.withValues(alpha: 0.18),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      '${scenario.steps.length} Langkah',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.pureWhite,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                scenario.title,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.pureWhite,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                scenario.summary,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.2,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white.withValues(alpha: 0.90),
                                  height: 1.32,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          width: 34,
                          height: 34,
                          decoration: const BoxDecoration(
                            color: AppColors.pureWhite,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            size: 18,
                            color: scenario.solidColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
