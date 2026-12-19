import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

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
  bool _authIsError = false;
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
      setState(() {
        _authMessage = 'Email dan password wajib diisi.';
        _authIsError = true;
      });
      return;
    }
    setState(() {
      _authBusy = true;
      _authMessage = null;
      _authIsError = false;
    });
    try {
      if (signUp) {
        await supabase.signUp(email, password);
        if (mounted) {
          setState(() {
            _authMessage =
                'Pendaftaran dikirim. Cek email bila konfirmasi diperlukan.';
            _authIsError = false;
          });
        }
      } else {
        await supabase.signIn(email, password);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _authMessage = e.toString();
          _authIsError = true;
        });
      }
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
    final matches = ref.watch(matchesProvider).value ?? const [];
    final venueCount = ref.watch(venuesProvider).value?.length ?? 0;
    final totalDistKm =
        matches.fold<double>(0, (a, m) => a + m.totalDistanceM) / 1000;
    final isSignedIn = supabase != null && supabase.isSignedIn;
    final displayName = isSignedIn
        ? (supabase.currentUser?.email?.split('@').first ?? 'Pemain Havfc')
        : 'Pemain Havfc';

    return Scaffold(
      appBar: AppBar(title: const Text('Profile & Sync')),
      body: HavPageBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            StaggerItem(
              index: 0,
              child: HavHeroCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: HavColors.background,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: HavColors.sage.withValues(alpha: 0.7),
                              width: 2,
                            ),
                          ),
                          child: Image.asset(
                            'assets/images/logo_mark.png',
                            height: 34,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                displayName,
                                style: const TextStyle(
                                  fontFamily: 'Plus Jakarta Sans',
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  color: HavColors.background,
                                  letterSpacing: -0.3,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 3),
                              Text(
                                isSignedIn
                                    ? (supabase.currentUser?.email ??
                                          'Terhubung ke cloud')
                                    : 'Mode offline-first lokal',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 12,
                                  color: HavColors.background.withValues(
                                    alpha: 0.74,
                                  ),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        HavHeroPill(
                          icon: isSignedIn
                              ? Icons.cloud_done_rounded
                              : Icons.cloud_off_rounded,
                          label: isSignedIn ? 'Online' : 'Lokal',
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const HavHeroDivider(),
                    const SizedBox(height: 12),
                    HavHeroStatRow(
                      stats: [
                        HavHeroStat(
                          label: 'Match',
                          value: '${matches.length}',
                        ),
                        HavHeroStat(label: 'Venue', value: '$venueCount'),
                        HavHeroStat(
                          label: 'Total Jarak',
                          value: '${totalDistKm.toStringAsFixed(1)} km',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            const StaggerItem(
              index: 1,
              child: SectionHeader('Akun'),
            ),
            StaggerItem(
              index: 2,
              child: HavCard(
                child: supabase == null
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const HavIconBadge(
                            icon: Icons.cloud_off_rounded,
                            size: 36,
                            iconSize: 18,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Supabase belum dikonfigurasi. Jalankan dengan:\n'
                              'flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...',
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        ],
                      )
                    : StreamBuilder(
                        stream: supabase.client.auth.onAuthStateChange,
                        builder: (context, _) {
                          if (supabase.isSignedIn) {
                            return Row(
                              children: [
                                HavIconBadge(
                                  icon: Icons.cloud_done_rounded,
                                  size: 40,
                                  iconSize: 20,
                                  iconColor: HavColors.positiveInk,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Masuk sebagai',
                                        style: theme.textTheme.labelSmall,
                                      ),
                                      Text(
                                        supabase.currentUser?.email ??
                                            supabase.userId,
                                        style: theme.textTheme.titleSmall,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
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
                              const SizedBox(height: 12),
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
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: BouncyTap(
                                      pressedScale: 0.97,
                                      child: FilledButton(
                                        onPressed: _authBusy
                                            ? null
                                            : () => _auth(signUp: false),
                                        child: const Text('Masuk'),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: BouncyTap(
                                      pressedScale: 0.97,
                                      child: OutlinedButton(
                                        onPressed: _authBusy
                                            ? null
                                            : () => _auth(signUp: true),
                                        child: const Text('Daftar'),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (_authMessage != null) ...[
                                const SizedBox(height: 12),
                                HavNoticeBanner(
                                  message: _authMessage!,
                                  isError: _authIsError,
                                ),
                              ],
                            ],
                          );
                        },
                      ),
              ),
            ),
            const SizedBox(height: 24),
            const StaggerItem(
              index: 3,
              child: SectionHeader('Sinkronisasi'),
            ),
            StaggerItem(
              index: 4,
              child: HavCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const HavIconBadge(
                          icon: Icons.sync_rounded,
                          size: 36,
                          iconSize: 18,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Match baru masuk antrean offline-first (pending_upload) dan diunggah saat sinkronisasi. File .FIT dikompres .gz ke Supabase Storage.',
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: BouncyTap(
                        pressedScale: 0.97,
                        child: FilledButton.icon(
                          onPressed: !isSignedIn
                              ? null
                              : () => ref
                                    .read(syncControllerProvider.notifier)
                                    .syncNow(),
                          icon: const Icon(Icons.sync_rounded),
                          label: const Text('Sinkronisasi Sekarang'),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    syncState.when(
                      loading: () => const Row(
                        children: [
                          SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: HavColors.ink,
                            ),
                          ),
                          SizedBox(width: 8),
                          Text('Menyinkronkan…'),
                        ],
                      ),
                      error: (e, _) =>
                          HavNoticeBanner(message: '$e', isError: true),
                      data: (report) => report == null
                          ? Text(
                              'Belum ada sinkronisasi pada sesi ini.',
                              style: theme.textTheme.bodySmall,
                            )
                          : HavNoticeBanner(
                              message:
                                  'Selesai: push ${report.pushed} • pull ${report.pulled}',
                            ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            const StaggerItem(
              index: 5,
              child: SectionHeader('Ambang Zona Pribadi'),
            ),
            StaggerItem(
              index: 6,
              child: HavCard(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: HavColors.sage,
                    inactiveTrackColor: HavColors.border,
                    thumbColor: HavColors.ink,
                    overlayColor: HavColors.sage.withValues(alpha: 0.2),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Ambang Sprint',
                            style: theme.textTheme.titleSmall,
                          ),
                          HavUnitNumber(
                            value: settings.sprintThresholdKmh.toStringAsFixed(
                              1,
                            ),
                            unit: 'km/h',
                            fontSize: 17,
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
                      const Divider(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Max HR', style: theme.textTheme.titleSmall),
                          HavUnitNumber(
                            value: '${settings.maxHr.round()}',
                            unit: 'bpm',
                            fontSize: 17,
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
                      const SizedBox(height: 4),
                      Text(
                        'Berlaku untuk import baru dan recompute split. Ubah split pada match lama untuk menghitung ulang dengan ambang ini.',
                        style: theme.textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            const StaggerItem(
              index: 7,
              child: SectionHeader('Data Lokal'),
            ),
            StaggerItem(
              index: 8,
              child: HavCard(
                child: Row(
                  children: [
                    const HavIconBadge(
                      icon: Icons.storage_rounded,
                      size: 36,
                      iconSize: 18,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tersimpan di perangkat',
                            style: theme.textTheme.titleSmall,
                          ),
                          Text(
                            'SQLite lokal siap dipakai offline',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontFeatures: const [
                                ui.FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const HavCountPill('v1.0.0'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
