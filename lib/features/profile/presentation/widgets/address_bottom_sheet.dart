import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/overlay_address_field.dart';
import '../../data/models/create_address_request_model.dart';
import '../../domain/entities/delivery_address_entity.dart';
import '../../domain/enums/address_label.dart';
import '../cubit/address_cubit.dart';
import '../cubit/address_state.dart';

class AddressBottomSheet extends StatefulWidget {
  const AddressBottomSheet({super.key, this.existingAddress});

  final DeliveryAddressEntity? existingAddress;

  static Future<void> show(
    BuildContext context, {
    DeliveryAddressEntity? existingAddress,
  }) {
    final cubit = context.read<AddressCubit>();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => BlocProvider.value(
        value: cubit,
        child: AddressBottomSheet(existingAddress: existingAddress),
      ),
    );
  }

  @override
  State<AddressBottomSheet> createState() => _AddressBottomSheetState();
}

class _AddressBottomSheetState extends State<AddressBottomSheet> {
  late AddressLabel _selectedLabel;
  late final TextEditingController _addressLineCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _stateCtrl;
  bool _isDefault = false;

  bool get _isEditMode => widget.existingAddress != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingAddress;
    _selectedLabel = existing != null
        ? AddressLabelExtension.fromString(existing.label)
        : AddressLabel.home;
    _addressLineCtrl = TextEditingController(text: existing?.addressLine ?? '');
    _cityCtrl = TextEditingController(text: existing?.city ?? '');
    _stateCtrl = TextEditingController(text: existing?.state ?? '');
    _isDefault = existing?.isDefault ?? false;

    // In edit mode, validate the coordinates that will be submitted if the
    // user saves without picking a new suggestion. A new address has no
    // coordinates yet — saving is blocked until a suggestion is resolved.
    if (existing != null) {
      context.read<AddressCubit>().validateAddress(
        existing.latitude,
        existing.longitude,
      );
    }
  }

  @override
  void dispose() {
    _addressLineCtrl.dispose();
    _cityCtrl.dispose();
    _stateCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final cubit = context.read<AddressCubit>();
    final existing = widget.existingAddress;

    // Coordinates come from the freshly resolved suggestion, or the address
    // being edited. The save button is disabled until one of them exists —
    // an address is never saved with placeholder coordinates.
    final latitude = cubit.state.selectedLatitude ?? existing?.latitude;
    final longitude = cubit.state.selectedLongitude ?? existing?.longitude;
    if (latitude == null || longitude == null) return;

    final request = CreateAddressRequestModel(
      label: _selectedLabel.displayName,
      addressLine: _addressLineCtrl.text.trim(),
      city: _cityCtrl.text.trim().isEmpty ? 'Lagos' : _cityCtrl.text.trim(),
      state: _stateCtrl.text.trim().isEmpty ? 'Lagos' : _stateCtrl.text.trim(),
      latitude: latitude,
      longitude: longitude,
      isDefault: _isDefault,
    );

    if (_isEditMode) {
      cubit.updateAddress(existing!.id, request);
    } else {
      cubit.createAddress(request);
    }
  }

  void _onAddressState(BuildContext context, AddressState state) {
    if (state.resolvedAddressLine != null) {
      _addressLineCtrl.text = state.resolvedAddressLine!;
      _addressLineCtrl.selection = TextSelection.fromPosition(
        TextPosition(offset: _addressLineCtrl.text.length),
      );
    }
    if (state.resolvedCity != null) _cityCtrl.text = state.resolvedCity!;
    if (state.resolvedState != null) _stateCtrl.text = state.resolvedState!;
    if (state.addressResolveError != null) {
      AppSnackbar.show(
        context,
        message: state.addressResolveError!,
        type: AppSnackbarType.error,
      );
      context.read<AddressCubit>().consumeAddressResolveError();
    }
  }

  void _dismissSuggestions() {
    context.read<AddressCubit>().dismissSuggestions();
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<AddressCubit, AddressState>(
          listenWhen: (previous, current) =>
              previous.isSubmitting && !current.isSubmitting,
          listener: (context, state) {
            if (state.error == null) {
              Navigator.of(context).pop();
              AppSnackbar.show(
                context,
                message: _isEditMode
                    ? AppStrings.addressUpdated
                    : AppStrings.addressSaved,
                emoji: '',
                backgroundColor: AppColors.navy,
              );
            } else {
              AppSnackbar.show(
                context,
                message: state.error!,
                type: AppSnackbarType.error,
              );
            }
          },
        ),
        BlocListener<AddressCubit, AddressState>(
          listenWhen: (previous, current) =>
              previous.resolvedAddressLine != current.resolvedAddressLine ||
              previous.addressResolveError != current.addressResolveError,
          listener: _onAddressState,
        ),
      ],
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: _dismissSuggestions,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.divider,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _isEditMode
                        ? AppStrings.editAddress
                        : AppStrings.addAddress,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Divider(height: 1, color: AppColors.divider),
                  const SizedBox(height: 20),

                  // ── Label selector ──────────────────────────────────────────
                  const _FieldLabel(AppStrings.addressLabelSection),
                  const SizedBox(height: 8),
                  Row(
                    children: AddressLabel.values
                        .map(
                          (label) => _LabelChip(
                            label: label,
                            isSelected: _selectedLabel == label,
                            onTap: () => setState(() => _selectedLabel = label),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 20),

                  // ── Address line ────────────────────────────────────────────
                  const _FieldLabel(AppStrings.addressLine),
                  const SizedBox(height: 8),
                  BlocBuilder<AddressCubit, AddressState>(
                    builder: (context, state) => OverlayAddressField(
                      controller: _addressLineCtrl,
                      hint: AppStrings.hintAddressLine,
                      suggestions: state.addressSuggestions,
                      isSearching: state.isSearchingAddress,
                      isResolving: state.isValidatingAddress,
                      onChanged: (value) {
                        setState(() {});
                        context.read<AddressCubit>().onAddressLineChanged(
                          value,
                        );
                      },
                      onSuggestionTapped: (suggestion) {
                        context.read<AddressCubit>().selectAddressSuggestion(
                          suggestion,
                        );
                      },
                      onClear: () {
                        _addressLineCtrl.clear();
                        setState(() {});
                        context.read<AddressCubit>().onAddressLineChanged('');
                      },
                    ),
                  ),
                  BlocBuilder<AddressCubit, AddressState>(
                    builder: (context, state) =>
                        _ZoneValidationHint(state: state),
                  ),
                  const SizedBox(height: 20),

                  // ── City / State ────────────────────────────────────────────
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const _FieldLabel(AppStrings.labelCity),
                            const SizedBox(height: 8),
                            AppTextField(
                              controller: _cityCtrl,
                              hint: AppStrings.hintCity,
                              textInputAction: TextInputAction.next,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const _FieldLabel(AppStrings.labelState),
                            const SizedBox(height: 8),
                            AppTextField(
                              controller: _stateCtrl,
                              hint: AppStrings.hintState,
                              textInputAction: TextInputAction.done,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // ── Set as default ──────────────────────────────────────────
                  Row(
                    children: [
                      Switch(
                        value: _isDefault,
                        onChanged: (value) =>
                            setState(() => _isDefault = value),
                        activeThumbColor: AppColors.navy,
                      ),
                      const SizedBox(width: 4),
                      const Expanded(
                        child: Text(
                          AppStrings.setAsDefaultAddress,
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),

                  // ── Coordinates note ────────────────────────────────────────
                  const Text(
                    AppStrings.coordinatesAutoSet,
                    style: TextStyle(fontSize: 11, color: AppColors.textHint),
                  ),
                  const SizedBox(height: 24),

                  BlocBuilder<AddressCubit, AddressState>(
                    builder: (context, state) {
                      final hasText = _addressLineCtrl.text.trim().isNotEmpty;
                      final hasCoordinates =
                          (state.selectedLatitude != null &&
                              state.selectedLongitude != null) ||
                          _isEditMode;
                      final canSave = hasText && hasCoordinates;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AppButton(
                            label: AppStrings.saveAddress,
                            isLoading: state.isSubmitting,
                            backgroundColor: AppColors.navy,
                            onPressed: canSave && !state.isSubmitting
                                ? _submit
                                : null,
                          ),
                          if (hasText && !hasCoordinates) ...[
                            const SizedBox(height: 8),
                            const Text(
                              AppStrings.pleaseSelectFromSuggestions,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LabelChip extends StatelessWidget {
  const _LabelChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final AddressLabel label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.navy : AppColors.rscFieldSurfaceDark,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? AppColors.navy : AppColors.inputBorder,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label.emoji, style: const TextStyle(fontSize: 16)),
              const SizedBox(height: 2),
              Text(
                label.displayName,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? Colors.white : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: AppColors.textLabel,
        letterSpacing: 0.5,
      ),
    );
  }
}

// ── Zone validation hint ──────────────────────────────────────────────────────

class _ZoneValidationHint extends StatelessWidget {
  const _ZoneValidationHint({required this.state});

  final AddressState state;

  @override
  Widget build(BuildContext context) {
    if (state.isValidatingAddress) {
      return const Padding(
        padding: EdgeInsets.only(top: 8),
        child: Row(
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            ),
            SizedBox(width: 8),
            Text(
              AppStrings.checkingDeliveryAvailability,
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }

    if (state.deliveryZoneName != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(
          '${AppStrings.deliversToZone} ${state.deliveryZoneName}',
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.success,
          ),
        ),
      );
    }

    if (state.addressOutOfZone) {
      return const Padding(
        padding: EdgeInsets.only(top: 8),
        child: Text(
          AppStrings.dontDeliverHereShort,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.warning,
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}
