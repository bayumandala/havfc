import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/palette.dart';
import '../../core/theme/widgets.dart';
import '../../providers.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _authMessage;
  bool _authBusy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _auth({required bool signUp}) async {
    final supabase = ref.read(supabaseProvider);
    if (supabase == null) return;
    final email = _email.text.trim();
    final password = _password.text;
    if (email.isEmpty || password.isEmpty) {
      setState(() => _authMessage = 'Email dan password wajib diisi.');
      return;
    }
    setState(() {
      _authBusy = true;
      _authMessage = null;
    });
    try {
      if (signUp) {
        await supabase.signUp(email, password);
        if (mounted) {
          setState(
            () => _authMessage =
                'Pendaftaran dikirim. Cek email bila konfirmasi diperlukan.',
          );
        }
      } else {
        await supabase.signIn(email, password);
      }
    } catch (e) {
      if (mounted) setState(() => _authMessage = e.toString());
    } finally {
      if (mounted) setState(() => _authBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = ref.watch(settingsProvider);
    final supabase = ref.watch(supabaseProvider);
    final syncState = ref.watch(syncControllerProvider);
    final matchCount = ref.watch(matchesProvider).value?.length ?? 0;
    final venueCount = ref.watch(venuesProvider).value?.length ?? 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile & Sync')),
      body: HavPageBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          children: [
            Center(
              child: Column(
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: HavColors.sage.withValues(alpha: 0.24),
                      shape: BoxShape.circle,
                    ),
                    child: Image.asset(
                      'assets/images/logo_mark.png',
                      height: 52,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text('Pemain Havfc', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.sports_soccer_outlined,
                        size: 16,
                        color: HavColors.inkSecondary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '$matchCount match',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(width: 16),
                      const Icon(
                        Icons.stadium_outlined,
                        size: 16,
                        color: HavColors.inkSecondary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '$venueCount venue',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const SectionHeader('Akun'),
            HavCard(
              child: supabase == null
                  ? Text(
                      'Supabase belum dikonfigurasi. Jalankan dengan:\n'
                      'flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...',
                      style: theme.textTheme.bodySmall,
                    )
                  : StreamBuilder(
                      stream: supabase.client.auth.onAuthStateChange,
                      builder: (context, _) {
                        if (supabase.isSignedIn) {
                          return Row(
                            children: [
                              const Icon(
                                Icons.cloud_done_outlined,
                                color: HavColors.sage,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Masuk sebagai',
                                      style: theme.textTheme.labelSmall,
                                    ),
                                    Text(
                                      supabase.currentUser?.email ??
                                          supabase.userId,
                                      style: theme.textTheme.titleSmall,
                                    ),
                                  ],
                                ),
                              ),
                              OutlinedButton(
                                onPressed: () async {
                                  await supabase.signOut();
                                  if (context.mounted) setState(() {});
                                },
                                child: const Text('Keluar'),
                              ),
                            ],
                          );
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Masuk untuk sinkronisasi data & file .FIT lintas perangkat (1 akun).',
                              style: theme.textTheme.bodySmall,
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _email,
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(
                                labelText: 'Email',
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _password,
                              obscureText: true,
                              decoration: const InputDecoration(
                                labelText: 'Password',
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: FilledButton(
                                    onPressed: _authBusy
                                        ? null
                                        : () => _auth(signUp: false),
                                    child: const Text('Masuk'),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: _authBusy
                                        ? null
                                        : () => _auth(signUp: true),
                                    child: const Text('Daftar'),
                                  ),
                                ),
                              ],
                            ),
                            if (_authMessage != null) ...[
                              const SizedBox(height: 10),
                              Text(
                                _authMessage!,
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ],
                        );
                      },
                    ),
            ),
            const SizedBox(height: 20),
            const SectionHeader('Sinkronisasi'),
            HavCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Match baru masuk antrean offline-first (pending_upload) dan diunggah saat sinkronisasi. File .FIT dikompres .gz ke Supabase Storage bucket "fit-files".',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: supabase == null || !supabase.isSignedIn
                          ? null
                          : () => ref
                                .read(syncControllerProvider.notifier)
                                .syncNow(),
                      icon: const Icon(Icons.sync),
                      label: const Text('Sinkronisasi Sekarang'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  syncState.when(
                    loading: () => const Row(
                      children: [
                        SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        SizedBox(width: 8),
                        Text('Menyinkronkan…'),
                      ],
                    ),
                    error: (e, _) => Text(
                      'Error: $e',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: HavColors.heatPeak,
                      ),
                    ),
                    data: (report) => Text(
                      report == null
                          ? 'Belum ada sinkronisasi pada sesi ini.'
                          : 'Selesai: push ${report.pushed} • pull ${report.pulled}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const SectionHeader('Ambang Zona Pribadi'),
            HavCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Ambang Sprint', style: theme.textTheme.bodyMedium),
                      Text(
                        '${settings.sprintThresholdKmh.toStringAsFixed(1)} km/h',
                        style: theme.textTheme.titleSmall,
                      ),
                    ],
                  ),
                  Slider(
                    value: settings.sprintThresholdKmh.clamp(18, 30),
                    min: 18,
                    max: 30,
                    divisions: 24,
                    onChanged: (v) => ref
                        .read(settingsProvider.notifier)
                        .setSprintThreshold(v),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Max HR', style: theme.textTheme.bodyMedium),
                      Text(
                        '${settings.maxHr.round()} bpm',
                        style: theme.textTheme.titleSmall,
                      ),
                    ],
                  ),
                  Slider(
                    value: settings.maxHr.clamp(150, 220),
                    min: 150,
                    max: 220,
                    divisions: 70,
                    onChanged: (v) =>
                        ref.read(settingsProvider.notifier).setMaxHr(v),
                  ),
                  Text(
                    'Berlaku untuk import baru dan recompute split. Ubah split pada match lama untuk menghitung ulang dengan ambang ini.',
                    style: theme.textTheme.labelSmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const SectionHeader('Data Lokal'),
            HavCard(
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Tersimpan di perangkat',
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  Text('v1.0.0', style: theme.textTheme.labelSmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
