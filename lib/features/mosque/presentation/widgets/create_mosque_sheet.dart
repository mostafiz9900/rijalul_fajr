import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/location_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../models/mosque_model.dart';
import '../../providers/mosque_provider.dart';

/// Reusable modal bottom sheet allowing users to create a new mosque using
/// their live device GPS coordinates via `geolocator`.
class CreateMosqueSheet extends ConsumerStatefulWidget {
  const CreateMosqueSheet({super.key});

  static Future<MosqueModel?> show(BuildContext context) {
    return showModalBottomSheet<MosqueModel>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.offWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const CreateMosqueSheet(),
    );
  }

  @override
  ConsumerState<CreateMosqueSheet> createState() => _CreateMosqueSheetState();
}

class _CreateMosqueSheetState extends ConsumerState<CreateMosqueSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _areaController = TextEditingController();

  double? _latitude;
  double? _longitude;
  bool _isLocating = false;
  bool _isSubmitting = false;
  String? _errorText;

  @override
  void dispose() {
    _nameController.dispose();
    _areaController.dispose();
    super.dispose();
  }

  Future<void> _detectCurrentLocation() async {
    setState(() {
      _isLocating = true;
      _errorText = null;
    });

    try {
      final position =
          await ref.read(locationServiceProvider).getCurrentPosition();
      if (!mounted) return;
      setState(() {
        _latitude = position.latitude;
        _longitude = position.longitude;
      });
    } on LocationException catch (e) {
      if (!mounted) return;
      setState(() => _errorText = e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorText = 'Could not detect GPS location: $e');
    } finally {
      if (mounted) {
        setState(() => _isLocating = false);
      }
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_latitude == null || _longitude == null) {
      setState(() {
        _errorText =
            'Tap "Use Current GPS Location" while at or near the mosque so 100 m Fajr check-ins work accurately.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });

    try {
      final mosque = await ref.read(mosqueRepositoryProvider).createMosque(
            name: _nameController.text,
            area: _areaController.text,
            latitude: _latitude!,
            longitude: _longitude!,
          );
      ref.invalidate(mosquesProvider);
      if (!mounted) return;
      Navigator.of(context).pop(mosque);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorText = 'Failed to create mosque: $e';
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(24, 16, 24, bottomInset + 24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderLight,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text('Add Your Local Mosque', style: textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                'Pin your mosque with GPS so neighbors can join and verify Fajr attendance.',
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                enabled: !_isSubmitting,
                decoration: const InputDecoration(
                  labelText: 'Mosque Name',
                  hintText: 'e.g., Masjid Al-Noor',
                  prefixIcon: Icon(Icons.mosque_outlined),
                ),
                validator: (v) =>
                    (v?.trim().isEmpty ?? true) ? 'Enter mosque name' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _areaController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                enabled: !_isSubmitting,
                decoration: const InputDecoration(
                  labelText: 'Area / Neighborhood',
                  hintText: 'e.g., Dhanmondi, Dhaka',
                  prefixIcon: Icon(Icons.location_city_outlined),
                ),
                validator: (v) => (v?.trim().isEmpty ?? true)
                    ? 'Enter area or neighborhood'
                    : null,
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: _isLocating || _isSubmitting
                    ? null
                    : _detectCurrentLocation,
                icon: _isLocating
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        _latitude != null
                            ? Icons.check_circle_rounded
                            : Icons.my_location_rounded,
                        color: _latitude != null
                            ? AppColors.emerald
                            : AppColors.midnightTeal,
                      ),
                label: Text(
                  _latitude != null
                      ? 'GPS Pinned (${_latitude!.toStringAsFixed(4)}, ${_longitude!.toStringAsFixed(4)})'
                      : 'Use Current GPS Location',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (_errorText != null) ...[
                const SizedBox(height: 10),
                Text(
                  _errorText!,
                  style: textTheme.bodySmall?.copyWith(color: AppColors.error),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _isSubmitting ? null : _submit,
                child: _isSubmitting
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Save Mosque'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
