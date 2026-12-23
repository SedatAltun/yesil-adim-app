import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../core/app_error.dart';
import '../core/formatters.dart';
import '../core/theme.dart';
import '../providers.dart';
import '../services/image_service.dart';
import '../services/report_service.dart';
import '../widgets/common.dart';

class NewReportScreen extends ConsumerStatefulWidget {
  const NewReportScreen({super.key});

  @override
  ConsumerState<NewReportScreen> createState() => _NewReportScreenState();
}

class _NewReportScreenState extends ConsumerState<NewReportScreen> {
  final _building = TextEditingController();
  final _floor = TextEditingController();
  final _room = TextEditingController();
  final _description = TextEditingController();

  final List<PickedPhoto> _photos = [];
  String? _category;
  bool _processing = false;
  bool _submitting = false;

  static const _maxPhotos = 3;

  @override
  void dispose() {
    _building.dispose();
    _floor.dispose();
    _room.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    if (_photos.length >= _maxPhotos || _processing) return;

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Fotoğraf ekle',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              _SheetOption(
                icon: Icons.photo_camera_outlined,
                title: 'Kamera ile çek',
                subtitle: 'Anlık fotoğraf çek',
                onTap: () => Navigator.pop(context, ImageSource.camera),
              ),
              const SizedBox(height: 10),
              _SheetOption(
                icon: Icons.photo_library_outlined,
                title: 'Galeriden seç',
                subtitle: 'Mevcut bir fotoğrafı kullan',
                onTap: () => Navigator.pop(context, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );

    if (source == null) return;

    setState(() => _processing = true);
    try {
      final photo = await ImageService.pick(source);
      if (photo == null) return;
      setState(() {
        if (_photos.length < _maxPhotos) _photos.add(photo);
      });
    } catch (error) {
      _showMessage(friendlyError(error));
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  Future<void> _submit() async {
    if (_submitting) return;

    if (_category == null) {
      _showMessage('Önce ihbar türünü seç.');
      return;
    }
    if (_building.text.trim().isEmpty) {
      _showMessage('Bina veya konum bilgisini gir.');
      return;
    }
    if (_photos.isEmpty) {
      _showMessage('En az bir fotoğraf ekle.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);

    try {
      await ReportService.createReport(
        category: _category!,
        building: _building.text,
        floor: _floor.text,
        room: _room.text,
        description: _description.text,
        photos: _photos.map((photo) => photo.bytes).toList(),
      );

      ref.invalidate(profileProvider);
      ref.invalidate(myStatsProvider);
      ref.invalidate(pointsHistoryProvider);
      await ref.read(feedProvider.notifier).refresh();

      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => _SuccessDialog(
          onDone: () => Navigator.of(dialogContext).pop(),
        ),
      );
      if (mounted) context.pop();
    } catch (error) {
      _showMessage(friendlyError(error));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: IconButton(
            onPressed: () => context.pop(),
            icon: const Icon(Icons.close_rounded),
          ),
        ),
        title: const Text('Yeni İhbar'),
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 130),
            children: [
              _SectionTitle(
                title: 'Ne bildiriyorsun?',
                subtitle: 'İhbar türünü seç, ekibimiz doğru birime yönlendirsin.',
              ),
              const SizedBox(height: 12),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.45,
                children: [
                  _CategoryCard(
                    icon: Icons.lightbulb_outline_rounded,
                    label: 'Aydınlatma',
                    hint: 'Açık kalan ışıklar',
                    color: AppColors.warning,
                    soft: AppColors.warningSoft,
                    selected: _category == 'light',
                    onTap: () => setState(() => _category = 'light'),
                  ),
                  _CategoryCard(
                    icon: Icons.water_drop_outlined,
                    label: 'Su',
                    hint: 'Akan musluk, kaçak',
                    color: AppColors.water,
                    soft: AppColors.waterSoft,
                    selected: _category == 'water',
                    onTap: () => setState(() => _category = 'water'),
                  ),
                  _CategoryCard(
                    icon: Icons.build_circle_outlined,
                    label: 'Teknik Arıza',
                    hint: 'Bozuk cihaz, ekipman',
                    color: AppColors.primary,
                    soft: AppColors.primarySoft,
                    selected: _category == 'technical',
                    onTap: () => setState(() => _category = 'technical'),
                  ),
                  _CategoryCard(
                    icon: Icons.eco_outlined,
                    label: 'Diğer',
                    hint: 'Farklı bir durum',
                    color: AppColors.brand,
                    soft: AppColors.brandSoft,
                    selected: _category == 'other',
                    onTap: () => setState(() => _category = 'other'),
                  ),
                ],
              ),
              const SizedBox(height: 26),
              _SectionTitle(
                title: 'Fotoğraf',
                subtitle:
                    'Sorunu net gösteren bir fotoğraf ekle. Yükleme öncesi otomatik sıkıştırılır.',
                trailing: '${_photos.length}/$_maxPhotos',
              ),
              const SizedBox(height: 12),
              _PhotoArea(
                photos: _photos,
                processing: _processing,
                maxPhotos: _maxPhotos,
                onPick: _pickPhoto,
                onRemove: (index) => setState(() => _photos.removeAt(index)),
              ),
              const SizedBox(height: 26),
              _SectionTitle(
                title: 'Konum',
                subtitle: 'İhbarın nerede olduğunu belirt.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _building,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  hintText: 'Bina / kampüs alanı *',
                  prefixIcon: Icon(Icons.apartment_rounded, size: 20),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _floor,
                      decoration: const InputDecoration(
                        hintText: 'Kat',
                        prefixIcon: Icon(Icons.layers_outlined, size: 20),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _room,
                      decoration: const InputDecoration(
                        hintText: 'Oda / bölüm',
                        prefixIcon: Icon(Icons.meeting_room_outlined, size: 20),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 26),
              _SectionTitle(
                title: 'Açıklama',
                subtitle: 'İsteğe bağlı. Kısa bir not ekleyebilirsin.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _description,
                maxLines: 4,
                maxLength: 400,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'Örn. 2. kattaki koridor lambası dün akşamdan beri açık.',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 4),
              const InfoBanner(
                icon: Icons.stars_rounded,
                text:
                    'İhbarın yayınlandığında +10 puan kazanırsın. Topluluk doğruladığında ekstra +15 puan daha eklenir.',
              ),
            ],
          ),
          if (_submitting)
            Container(
              color: AppColors.ink.withValues(alpha: 0.25),
              alignment: Alignment.center,
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 14),
                    Text(
                      'İhbarın gönderiliyor...',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Fotoğraflar sıkıştırılıp yükleniyor.',
                      style: TextStyle(fontSize: 11.5, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          12 + MediaQuery.paddingOf(context).bottom,
        ),
        child: FilledButton.icon(
          onPressed: _submitting ? null : _submit,
          icon: const Icon(Icons.send_rounded, size: 19),
          label: const Text('İhbarı Gönder'),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
            ),
            if (trailing != null)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  trailing!,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
          ],
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 3),
          Text(
            subtitle!,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.muted,
              height: 1.4,
            ),
          ),
        ],
      ],
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.icon,
    required this.label,
    required this.hint,
    required this.color,
    required this.soft,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String hint;
  final Color color;
  final Color soft;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: selected ? soft : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? color : AppColors.line,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: selected ? Colors.white : soft,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, size: 18, color: color),
                ),
                const Spacer(),
                if (selected)
                  Icon(Icons.check_circle_rounded, color: color, size: 18),
              ],
            ),
            const Spacer(),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              hint,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoArea extends StatelessWidget {
  const _PhotoArea({
    required this.photos,
    required this.processing,
    required this.maxPhotos,
    required this.onPick,
    required this.onRemove,
  });

  final List<PickedPhoto> photos;
  final bool processing;
  final int maxPhotos;
  final VoidCallback onPick;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    if (photos.isEmpty) {
      return GestureDetector(
        onTap: processing ? null : onPick,
        child: Container(
          height: 150,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.line, width: 1.4),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (processing)
                const SizedBox(
                  width: 30,
                  height: 30,
                  child: CircularProgressIndicator(strokeWidth: 2.4),
                )
              else
                Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(
                    color: AppColors.primarySoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.add_a_photo_outlined,
                    color: AppColors.primary,
                    size: 24,
                  ),
                ),
              const SizedBox(height: 10),
              Text(
                processing ? 'Fotoğraf hazırlanıyor...' : 'Fotoğraf çek veya seç',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              const Text(
                'JPG • otomatik KB sıkıştırma',
                style: TextStyle(fontSize: 10.5, color: AppColors.muted),
              ),
            ],
          ),
        ),
      );
    }

    return SizedBox(
      height: 118,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: photos.length + (photos.length < maxPhotos ? 1 : 0),
        separatorBuilder: (context, index) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          if (index >= photos.length) {
            return GestureDetector(
              onTap: processing ? null : onPick,
              child: Container(
                width: 104,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.line),
                ),
                child: processing
                    ? const Center(
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_rounded,
                            color: AppColors.primary,
                            size: 24,
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Ekle',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
              ),
            );
          }

          final photo = photos[index];
          return Stack(
            children: [
              Container(
                width: 104,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.line),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    Expanded(
                      child: Image.memory(
                        photo.bytes,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Container(
                      width: double.infinity,
                      color: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      alignment: Alignment.center,
                      child: Text(
                        fileSizeLabel(photo.sizeBytes),
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                top: 4,
                right: 4,
                child: GestureDetector(
                  onTap: () => onRemove(index),
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      color: Colors.white,
                      size: 14,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SheetOption extends StatelessWidget {
  const _SheetOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF6F9F7),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.primary, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.muted,
            ),
          ],
        ),
      ),
    );
  }
}

class _SuccessDialog extends StatelessWidget {
  const _SuccessDialog({required this.onDone});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 32),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.5, end: 1),
              duration: const Duration(milliseconds: 520),
              curve: Curves.elasticOut,
              builder: (context, value, child) =>
                  Transform.scale(scale: value, child: child),
              child: Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  gradient: AppColors.heroGradient,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.3),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: 46,
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'İhbarın alındı!',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            const Text(
              'İhbarın kampüs akışında yayınlandı ve tüm öğrencilere bildirim gitti. Topluluk doğruladıkça puan kazanacaksın.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: AppColors.muted,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(40),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.stars_rounded,
                    size: 17,
                    color: AppColors.primary,
                  ),
                  SizedBox(width: 6),
                  Text(
                    '+10 puan hesabına eklendi',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: onDone,
              child: const Text('Harika!'),
            ),
          ],
        ),
      ),
    );
  }
}
