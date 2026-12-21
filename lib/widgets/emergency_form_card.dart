import 'package:flutter/material.dart';
import '../models/first_aid_data.dart';
import '../theme/app_theme.dart';

class EmergencyFormCard extends StatelessWidget {
  const EmergencyFormCard({
    super.key,
    required this.nameController,
    required this.locationController,
    required this.notesController,
    required this.selectedCondition,
    required this.selectedConsciousness,
    required this.isSubmitting,
    required this.onConditionChanged,
    required this.onConsciousnessChanged,
    required this.onCopy,
    required this.onSubmit,
  });

  final TextEditingController nameController;
  final TextEditingController locationController;
  final TextEditingController notesController;
  final String selectedCondition;
  final String selectedConsciousness;
  final bool isSubmitting;
  final ValueChanged<String> onConditionChanged;
  final ValueChanged<String> onConsciousnessChanged;
  final VoidCallback onCopy;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.pureWhite,
              borderRadius: AppSpacing.asymPanel,
              boxShadow: AppShadows.softCard,
              border: Border.all(color: AppColors.cyanBlue, width: 1.8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(right: 46),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Catatan Kondisi Cepat',
                        style: TextStyle(
                          fontSize: 18.5,
                          fontWeight: FontWeight.w900,
                          color: AppColors.deepBlue,
                          letterSpacing: -0.2,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Isi info singkat untuk dikirim ke 112 atau langsung tanya AI',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.cyanBlue,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const _FormLabel('Nama Korban / Pelapor'),
                const SizedBox(height: 6),
                TextField(
                  controller: nameController,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.deepBlue,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Mis: Budi Santoso',
                    prefixIcon: Icon(
                      Icons.person_outline_rounded,
                      color: AppColors.cyanBlue,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const _FormLabel('Lokasi / Alamat Kejadian'),
                const SizedBox(height: 6),
                TextField(
                  controller: locationController,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.deepBlue,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Mis: Jl. Merdeka No. 12, Jakarta',
                    prefixIcon: Icon(
                      Icons.location_on_outlined,
                      color: AppColors.cyanBlue,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const _FormLabel('Kondisi Utama / Gejala'),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  initialValue: selectedCondition,
                  isExpanded: true,
                  dropdownColor: AppColors.pureWhite,
                  iconEnabledColor: AppColors.cyanBlue,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.deepBlue,
                  ),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(
                      Icons.medical_services_outlined,
                      color: AppColors.cyanBlue,
                    ),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                  ),
                  items: FirstAidRepository.conditionOptions
                      .map(
                        (item) => DropdownMenuItem(
                          value: item,
                          child: Text(item, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) onConditionChanged(value);
                  },
                ),
                const SizedBox(height: 12),
                const _FormLabel('Kesadaran Korban'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: FirstAidRepository.consciousnessOptions.map((opt) {
                    final active = selectedConsciousness == opt;
                    return GestureDetector(
                      onTap: () => onConsciousnessChanged(opt),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color:
                              active ? AppColors.cyanBlue : AppColors.pureWhite,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: AppColors.cyanBlue,
                            width: 1.4,
                          ),
                        ),
                        child: Text(
                          opt,
                          style: TextStyle(
                            fontSize: 12.2,
                            fontWeight: FontWeight.w800,
                            color: active
                                ? AppColors.pureWhite
                                : AppColors.cyanBlue,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                const _FormLabel('Cerita Singkat / Alergi Obat'),
                const SizedBox(height: 6),
                TextField(
                  controller: notesController,
                  maxLines: 2,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.deepBlue,
                  ),
                  decoration: const InputDecoration(
                    hintText:
                        'Ceritakan kejadian singkat atau alergi obat kalau ada...',
                    prefixIcon: Icon(
                      Icons.notes_rounded,
                      color: AppColors.cyanBlue,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: OutlinedButton.icon(
                          onPressed: onCopy,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.deepBlue,
                            side: const BorderSide(
                              color: AppColors.cyanBlue,
                              width: 1.7,
                            ),
                            shape: const RoundedRectangleBorder(
                              borderRadius: AppSpacing.asymB,
                            ),
                          ),
                          icon: const Icon(Icons.copy_rounded, size: 18),
                          label: const Text(
                            'Salin',
                            overflow: TextOverflow.ellipsis,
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
                          onPressed: isSubmitting ? null : onSubmit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.deepBlue,
                            foregroundColor: AppColors.pureWhite,
                            elevation: 0,
                            shape: const RoundedRectangleBorder(
                              borderRadius: AppSpacing.asymA,
                            ),
                          ),
                          icon: isSubmitting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    color: AppColors.pureWhite,
                                    strokeWidth: 2.3,
                                  ),
                                )
                              : const Icon(
                                  Icons.assignment_turned_in_rounded,
                                  size: 19,
                                ),
                          label: Text(
                            isSubmitting
                                ? 'Menganalisis AI...'
                                : 'Lihat Panduan AI',
                            overflow: TextOverflow.ellipsis,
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
              ],
            ),
          ),
        ),
        Positioned(
          top: 0,
          right: 14,
          child: Material(
            color: AppColors.cyanBlue,
            shape: const CircleBorder(),
            elevation: 5,
            shadowColor: AppColors.cyanBlue.withValues(alpha: 0.40),
            child: InkWell(
              onTap: onCopy,
              customBorder: const CircleBorder(),
              child: const SizedBox(
                width: 44,
                height: 44,
                child: Icon(
                  Icons.share_rounded,
                  color: AppColors.pureWhite,
                  size: 20,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FormLabel extends StatelessWidget {
  const _FormLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w800,
        color: AppColors.deepBlue,
      ),
    );
  }
}
