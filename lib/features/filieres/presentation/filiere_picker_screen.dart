import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/filieres.dart';
import '../../../core/state/student_controller.dart';
import '../../../core/theme/veilloo_theme.dart';
import 'filiere_change_confirm_screen.dart';

/// Écran de choix de filière.
/// - [onboarding] = true : première configuration après inscription.
/// - [onboarding] = false : modification depuis le profil.
class FilierePickerScreen extends StatefulWidget {
  const FilierePickerScreen({super.key, this.onboarding = false});

  final bool onboarding;

  @override
  State<FilierePickerScreen> createState() => _FilierePickerScreenState();
}

class _FilierePickerScreenState extends State<FilierePickerScreen> {
  late String? _selected = StudentController.instance.filiereId;
  bool _busy = false;
  String? _error;

  Future<void> _confirm() async {
    final id = _selected;
    if (id == null) return;
    HapticFeedback.selectionClick();
    final student = StudentController.instance;

    if (widget.onboarding) {
      setState(() {
        _busy = true;
        _error = null;
      });
      final err = await student.completeOnboarding(id);
      if (!mounted) return;
      setState(() => _busy = false);
      if (err != null) {
        setState(() => _error = err);
      }
      return;
    }

    final current = student.filiere;
    final next = filiereById(id);
    if (current == null || next == null) return;
    if (current.id == next.id) {
      Navigator.of(context).pop(false);
      return;
    }

    final confirmed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => FiliereChangeConfirmScreen(
          oldFiliere: current,
          newFiliere: next,
        ),
      ),
    );
    if (confirmed == true && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final student = StudentController.instance;
    final selectedFiliere = filiereById(_selected);
    final canChange = widget.onboarding || student.canChangeFiliere;
    final nextDate = student.nextFiliereChangeDate;
    final dateLabel = nextDate != null
        ? DateFormat('d MMMM yyyy', 'fr_FR').format(nextDate)
        : null;

    return Scaffold(
      appBar: widget.onboarding
          ? AppBar(
              backgroundColor: Colors.transparent,
              actions: [
                TextButton(
                  onPressed: _busy ? null : () => student.logout(),
                  child: const Text('Déconnexion'),
                ),
              ],
            )
          : AppBar(title: const Text('Changer de filière')),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!canChange && dateLabel != null) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Prochain changement possible le $dateLabel.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ] else if (selectedFiliere != null) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Sélection : ${selectedFiliere.name}',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
            if (_error != null) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            FilledButton(
              onPressed: (!canChange || _selected == null || _busy)
                  ? null
                  : _confirm,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              child: _busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      widget.onboarding ? 'Commencer' : 'Continuer',
                    ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          Text(
            widget.onboarding
                ? 'Choisis ta filière'
                : 'Quelle est ta filière ?',
            style: theme.textTheme.headlineMedium?.copyWith(fontSize: 28),
          ),
          const SizedBox(height: 8),
          Text(
            'Ton fil d\'actualité, tes catégories et tes notifications '
            's\'adaptent automatiquement à ce choix.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          for (final domain in filiereDomains) ...[
            _DomainHeader(domain: domain),
            const SizedBox(height: 10),
            for (final f in filieresOfDomain(domain.id))
              _FiliereTile(
                filiere: f,
                selected: _selected == f.id,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _selected = f.id);
                },
              ),
            const SizedBox(height: 22),
          ],
        ],
      ),
    );
  }
}

class _DomainHeader extends StatelessWidget {
  const _DomainHeader({required this.domain});

  final FiliereDomain domain;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(domain.icon,
            size: 18, color: VeillooColors.orangeText(theme.brightness)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            domain.name.toUpperCase(),
            style: theme.textTheme.labelMedium?.copyWith(
              color: VeillooColors.orangeText(theme.brightness),
              letterSpacing: 1.1,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Text(
          '${filieresOfDomain(domain.id).length}',
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.outline,
          ),
        ),
      ],
    );
  }
}

class _FiliereTile extends StatelessWidget {
  const _FiliereTile({
    required this.filiere,
    required this.selected,
    required this.onTap,
  });

  final Filiere filiere;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: selected
                ? VeillooColors.primary.withValues(alpha: 0.08)
                : theme.colorScheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? VeillooColors.primary
                  : theme.colorScheme.outlineVariant,
              width: selected ? 1.8 : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      filiere.name,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      filiere.description,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: selected
                    ? VeillooColors.primary
                    : theme.colorScheme.outline,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
