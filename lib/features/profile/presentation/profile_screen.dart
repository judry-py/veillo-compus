import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/state/student_controller.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/theme/veilloo_theme.dart';
import '../../filieres/presentation/filiere_picker_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _busy = false;

  Future<void> _openFiliereChange() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => const FilierePickerScreen(onboarding: false),
      ),
    );
    if (changed == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Filière mise à jour. Ton fil a été actualisé.'),
        ),
      );
    }
  }

  Future<void> _confirmLogout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Se déconnecter ?'),
        content: const Text(
          'Tu ne recevras plus de notifications jusqu\'à ta prochaine connexion.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Déconnexion'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await StudentController.instance.logout();
    }
  }

  Future<void> _confirmDeleteAccount() async {
    final passwordController = TextEditingController();
    String? error;
    bool deleting = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Supprimer mon compte'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Ton profil et ton compte seront définitivement supprimés. '
                'Cette action est irréversible.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Mot de passe (confirmation)',
                  prefixIcon: Icon(Icons.lock_outline),
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: 10),
                Text(
                  error!,
                  style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                        color: Theme.of(ctx).colorScheme.error,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: deleting ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Annuler'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(ctx).colorScheme.error,
                foregroundColor: Theme.of(ctx).colorScheme.onError,
              ),
              onPressed: deleting
                  ? null
                  : () async {
                      setDialogState(() {
                        deleting = true;
                        error = null;
                      });
                      final err = await StudentController.instance
                          .deleteAccount(
                        currentPassword: passwordController.text,
                      );
                      if (!ctx.mounted) return;
                      if (err != null) {
                        setDialogState(() {
                          deleting = false;
                          error = err;
                        });
                      } else {
                        Navigator.of(ctx).pop();
                      }
                    },
              child: deleting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Supprimer'),
            ),
          ],
        ),
      ),
    );
    passwordController.dispose();
  }

  void _showAbout() {
    showAboutDialog(
      context: context,
      applicationName: 'Veillo Campus',
      applicationVersion: '1.0.0',
      applicationLegalese:
          'Veille informationnelle pour les étudiants en Centrafrique (fuseau Africa/Bangui).',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: Listenable.merge([
        StudentController.instance,
        ThemeController.instance,
      ]),
      builder: (context, _) {
        final student = StudentController.instance;
        final filiere = student.filiere;
        final domain = student.domain;
        final canChange = student.canChangeFiliere;
        final nextDate = student.nextFiliereChangeDate;
        final nextDateLabel = nextDate != null
            ? DateFormat('d MMMM yyyy', 'fr_FR').format(nextDate)
            : null;

        return Scaffold(
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                Text(
                  'Profil',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 16),

                // --- Carte identité ---
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: VeillooColors.primary,
                          foregroundColor: VeillooColors.onPrimary,
                          child: Text(
                            student.initials,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: VeillooColors.onPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                student.name.isEmpty
                                    ? 'Étudiant'
                                    : student.name,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                student.email,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // --- Filière & changement ---
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Filière actuelle',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          filiere?.name ?? 'Non définie',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (domain != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            'Domaine : ${domain.name}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: VeillooColors.secondaryText,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        OutlinedButton.icon(
                          onPressed:
                              (_busy || !canChange) ? null : _openFiliereChange,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                          ),
                          icon: const Icon(Icons.swap_horiz_rounded),
                          label: Text(
                            canChange
                                ? 'Changer de filière'
                                : 'Changement possible le $nextDateLabel',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // --- Notifications ---
                Card(
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: const Text('Digest quotidien'),
                        subtitle: const Text(
                          'L\'essentiel du jour à 08h07 (heure de Bangui)',
                        ),
                        value: student.digestEnabled,
                        onChanged: (v) => student.setDigest(v),
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        title: const Text('Alertes importantes'),
                        subtitle: const Text(
                          'Actualités urgentes ou majeures de ton domaine',
                        ),
                        value: student.alertsEnabled,
                        onChanged: (v) => student.setAlerts(v),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // --- Apparence & À propos ---
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.brightness_6_outlined),
                        title: const Text('Thème sombre'),
                        trailing: Switch(
                          value: ThemeController.instance.themeMode ==
                              ThemeMode.dark,
                          onChanged: (dark) =>
                              ThemeController.instance.setThemeMode(
                            dark ? ThemeMode.dark : ThemeMode.light,
                          ),
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.info_outline),
                        title: const Text('À propos'),
                        subtitle: const Text('Veillo Campus · v1.0.0'),
                        onTap: _showAbout,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // --- Déconnexion & Suppression ---
                OutlinedButton.icon(
                  onPressed: _busy ? null : _confirmLogout,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  icon: const Icon(Icons.logout),
                  label: const Text('Se déconnecter'),
                ),
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: _busy
                      ? null
                      : () async {
                          setState(() => _busy = true);
                          await _confirmDeleteAccount();
                          if (mounted) setState(() => _busy = false);
                        },
                  style: TextButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    foregroundColor: theme.colorScheme.error,
                  ),
                  icon: const Icon(Icons.delete_forever_outlined),
                  label: const Text('Supprimer mon compte'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
