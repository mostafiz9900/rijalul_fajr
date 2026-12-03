import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../mosque/presentation/widgets/create_mosque_sheet.dart';
import '../../../mosque/providers/mosque_provider.dart';
import '../../providers/auth_provider.dart';

class ProfileSetupScreen extends ConsumerStatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  ConsumerState<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _searchController = TextEditingController();

  String? _selectedMosqueId;
  String _selectedGender = 'male';
  String _searchQuery = '';
  bool _prefilled = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _prefillIfNeeded() {
    if (_prefilled) return;
    _prefilled = true;

    final profile = ref.read(currentProfileProvider).asData?.value;
    final user = ref.read(currentUserProvider);

    final initialName = (profile?.name.isNotEmpty ?? false)
        ? profile!.name
        : (user?.userMetadata?['full_name'] as String?) ??
            (user?.userMetadata?['name'] as String?) ??
            '';
    final initialPhone = profile?.phone ?? user?.phone ?? '';

    _nameController.text = initialName;
    _phoneController.text = initialPhone;
    _selectedMosqueId = profile?.mosqueId;
    _selectedGender = profile?.gender ?? 'male';
  }

  Future<void> _saveProfile() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_selectedMosqueId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select or add your local mosque to continue.'),
        ),
      );
      return;
    }

    FocusScope.of(context).unfocus();

    await ref.read(authControllerProvider.notifier).completeProfileSetup(
          name: _nameController.text,
          phone: _phoneController.text,
          mosqueId: _selectedMosqueId!,
          gender: _selectedGender,
        );
  }

  Future<void> _openCreateMosqueSheet() async {
    final createdMosque = await CreateMosqueSheet.show(context);

    if (createdMosque != null && mounted) {
      setState(() {
        _selectedMosqueId = createdMosque.id;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${createdMosque.name} added and selected!'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    _prefillIfNeeded();

    ref.listen<AsyncValue<void>>(authControllerProvider, (_, next) {
      next.whenOrNull(
        error: (error, _) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text('Could not save profile: $error'),
                backgroundColor: AppColors.error,
              ),
            );
        },
      );
    });

    final mosquesAsync = ref.watch(mosquesProvider);
    final isSaving = ref.watch(authControllerProvider).isLoading;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.dawnCanvas,
      body: CustomScrollView(
        slivers: [
          // Deep Midnight Teal Header
          SliverToBoxAdapter(
            child: Container(
              padding: EdgeInsets.fromLTRB(
                24,
                MediaQuery.paddingOf(context).top + 20,
                20,
                32,
              ),
              decoration: const BoxDecoration(
                gradient: AppTheme.dawnHeaderGradient,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(28),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.warmGold.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppColors.warmGold.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.wb_twilight_rounded,
                              size: 16,
                              color: AppColors.warmGold,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Profile Setup',
                              style: textTheme.labelMedium?.copyWith(
                                color: AppColors.warmGold,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        onPressed: isSaving
                            ? null
                            : () => ref
                                .read(authControllerProvider.notifier)
                                .signOut(),
                        icon: const Icon(
                          Icons.logout_rounded,
                          size: 18,
                          color: Colors.white70,
                        ),
                        label: const Text(
                          'Sign out',
                          style: TextStyle(color: Colors.white70),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Welcome to Rijalul Fajr',
                    style: textTheme.headlineSmall?.copyWith(
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Tell us your name and pick your local mosque so brothers nearby can connect for Fajr.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: Colors.white.withValues(alpha: 0.78),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Form Content
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            sliver: SliverToBoxAdapter(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Card 1: Personal Details
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: AppTheme.softCardDecoration(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Your Details',
                            style: textTheme.titleMedium,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _nameController,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.next,
                            enabled: !isSaving,
                            decoration: const InputDecoration(
                              labelText: 'Full Name',
                              hintText: 'e.g., Abdullah Rahman',
                              prefixIcon: Icon(Icons.person_outline_rounded),
                            ),
                            validator: (value) {
                              if ((value?.trim() ?? '').isEmpty) {
                                return 'Please enter your name';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.done,
                            enabled: !isSaving,
                            decoration: const InputDecoration(
                              labelText: 'Phone Number (Optional)',
                              hintText: '+880 1XXX-XXXXXX',
                              helperText:
                                  'Editable anytime later in your profile settings.',
                              prefixIcon: Icon(Icons.phone_outlined),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Wake-up Circle Privacy',
                            style: textTheme.labelLarge?.copyWith(
                              color: AppColors.midnightTeal,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: ChoiceChip(
                                  label: const Center(child: Text('Brother')),
                                  selected: _selectedGender == 'male',
                                  onSelected: isSaving
                                      ? null
                                      : (_) => setState(
                                            () => _selectedGender = 'male',
                                          ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: ChoiceChip(
                                  label: const Center(child: Text('Sister')),
                                  selected: _selectedGender == 'female',
                                  onSelected: isSaving
                                      ? null
                                      : (_) => setState(
                                            () => _selectedGender = 'female',
                                          ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Ensures brothers only connect with brothers and sisters with sisters for wake-up calls.',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Card 2: Mosque Selection / Creation
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: AppTheme.softCardDecoration(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Your Local Mosque',
                                style: textTheme.titleMedium,
                              ),
                              TextButton.icon(
                                onPressed:
                                    isSaving ? null : _openCreateMosqueSheet,
                                icon: const Icon(
                                  Icons.add_location_alt_outlined,
                                  size: 18,
                                  color: AppColors.emerald,
                                ),
                                label: const Text(
                                  'Add Mosque',
                                  style: TextStyle(
                                    color: AppColors.emerald,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _searchController,
                            onChanged: (value) =>
                                setState(() => _searchQuery = value.trim()),
                            decoration: const InputDecoration(
                              hintText: 'Search by mosque name or area...',
                              prefixIcon: Icon(Icons.search_rounded),
                              isDense: true,
                            ),
                          ),
                          const SizedBox(height: 14),
                          mosquesAsync.when(
                            loading: () => const Padding(
                              padding: EdgeInsets.symmetric(vertical: 28),
                              child: Center(
                                child: CircularProgressIndicator(),
                              ),
                            ),
                            error: (error, _) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              child: Column(
                                children: [
                                  Text(
                                    'Unable to load mosques right now.',
                                    style: textTheme.bodyMedium,
                                  ),
                                  const SizedBox(height: 8),
                                  TextButton(
                                    onPressed: () =>
                                        ref.invalidate(mosquesProvider),
                                    child: const Text('Retry'),
                                  ),
                                ],
                              ),
                            ),
                            data: (mosques) {
                              final query = _searchQuery.toLowerCase();
                              final filtered = query.isEmpty
                                  ? mosques
                                  : mosques
                                      .where(
                                        (m) =>
                                            m.name
                                                .toLowerCase()
                                                .contains(query) ||
                                            m.area
                                                .toLowerCase()
                                                .contains(query),
                                      )
                                      .toList();

                              if (filtered.isEmpty) {
                                return Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 24,
                                    horizontal: 16,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.dawnCanvas,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Column(
                                    children: [
                                      const Icon(
                                        Icons.mosque_outlined,
                                        size: 32,
                                        color: AppColors.textMuted,
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        mosques.isEmpty
                                            ? 'No mosques listed yet.'
                                            : 'No mosques match "$_searchQuery".',
                                        textAlign: TextAlign.center,
                                        style: textTheme.bodyMedium,
                                      ),
                                      const SizedBox(height: 10),
                                      OutlinedButton.icon(
                                        onPressed: _openCreateMosqueSheet,
                                        icon: const Icon(Icons.add_rounded),
                                        label: const Text('Create New Mosque'),
                                      ),
                                    ],
                                  ),
                                );
                              }

                              return ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxHeight: 260),
                                child: ListView.separated(
                                  shrinkWrap: true,
                                  itemCount: filtered.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 10),
                                  itemBuilder: (context, index) {
                                    final mosque = filtered[index];
                                    final isSelected =
                                        mosque.id == _selectedMosqueId;

                                    return InkWell(
                                      borderRadius: BorderRadius.circular(14),
                                      onTap: isSaving
                                          ? null
                                          : () => setState(
                                                () => _selectedMosqueId =
                                                    mosque.id,
                                              ),
                                      child: AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 180),
                                        padding: const EdgeInsets.all(14),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? AppColors.emeraldSoft
                                                  .withValues(alpha: 0.45)
                                              : Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          border: Border.all(
                                            color: isSelected
                                                ? AppColors.emerald
                                                : AppColors.borderLight,
                                            width: isSelected ? 1.8 : 1,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 42,
                                              height: 42,
                                              decoration: BoxDecoration(
                                                color: isSelected
                                                    ? AppColors.emerald
                                                    : AppColors.dawnCanvas,
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              child: Icon(
                                                Icons.mosque_rounded,
                                                size: 22,
                                                color: isSelected
                                                    ? Colors.white
                                                    : AppColors.midnightTeal,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    mosque.name,
                                                    style: textTheme.titleSmall
                                                        ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    mosque.area,
                                                    style: textTheme.bodySmall
                                                        ?.copyWith(
                                                      color: AppColors
                                                          .textSecondary,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Icon(
                                              isSelected
                                                  ? Icons.check_circle_rounded
                                                  : Icons
                                                      .radio_button_unchecked_rounded,
                                              color: isSelected
                                                  ? AppColors.emerald
                                                  : AppColors.textMuted,
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Save Button
                    FilledButton(
                      onPressed: isSaving ? null : _saveProfile,
                      child: isSaving
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Save & Enter Rijalul Fajr'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
