import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models/app_models.dart';
import '../state/app_controller.dart';
import '../ui/app_view_system.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  T _safe<T>(T fallback, T Function() reader) {
    try {
      final value = reader();
      return value;
    } catch (_) {
      return fallback;
    }
  }

  String _formatReminderHour(int? hour) {
    if (hour == null || hour < 0 || hour > 23) {
      return 'Sem dados suficientes ainda';
    }
    final hh = hour.toString().padLeft(2, '0');
    return '$hh:00';
  }

  Future<void> _shareStreak(BuildContext context, AppController controller) async {
    final user = controller.user;
    if (user == null) return;
    final text =
        'Estou com streak de ${user.currentStreak} dia(s) no Rede Habit e nivel ${user.level}. '
        'Bora manter constancia.';
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Texto de streak copiado para compartilhar')),
      );
    }
  }

  Future<XFile?> _pickImageWithMiuiFallback(ImageSource source) async {
    final picker = ImagePicker();

    if (source == ImageSource.gallery) {
      try {
        final result = await FilePicker.platform.pickFiles(
          type: FileType.image,
          allowMultiple: false,
          withData: true,
        );
        final files = result?.files;
        final picked = (files != null && files.isNotEmpty) ? files.first : null;

        if (picked != null) {
          if (picked.path != null && picked.path!.isNotEmpty) {
            return XFile(
              picked.path!,
              name: picked.name,
              length: picked.size,
            );
          }

          if (picked.bytes != null) {
            return XFile.fromData(
              picked.bytes!,
              name: picked.name,
            );
          }
        }
      } catch (_) {
        // fallback
      }
    }

    final file = await picker.pickImage(source: source);
    if (file != null) {
      return file;
    }

    final lost = await picker.retrieveLostData();
    if (!lost.isEmpty && lost.files != null && lost.files!.isNotEmpty) {
      return lost.files!.first;
    }

    return null;
  }

  Future<ImageSource?> _chooseImageSource(BuildContext context) async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Modo compatibilidade MIUI: selecionando apenas pela galeria.'),
      ),
    );
    return ImageSource.gallery;
  }

  Future<void> _pickAndUploadAvatar(
    BuildContext context,
    AppController controller,
  ) async {
    if (controller.isLoading) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aguarde, ainda processando...')),
      );
      return;
    }

    final source = await _chooseImageSource(context);
    if (source == null) return;

    final file = await _pickImageWithMiuiFallback(source);
    if (file == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Selecao de foto cancelada')),
        );
      }
      return;
    }

    await controller.uploadAvatar(file);

    if (!context.mounted) return;
    if (controller.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(controller.errorMessage!)),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Foto de perfil atualizada')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppController>(
      builder: (context, controller, _) {
        final user = controller.user;
        final stats = controller.stats;

        final safeHabitsCount = _safe(0, () => stats?.habitsCount ?? 0);
        final safeWeeklyCompletions = _safe(0, () => stats?.weeklyCompletions ?? 0);
        final safeWeeklyGoalTarget = _safe(0, () => stats?.weeklyGoalTarget ?? 0);
        final safeWeeklyGoalProgress = _safe(0.0, () => stats?.weeklyGoalProgress ?? 0);
        final safeLastWeekCompletions = _safe(0, () => stats?.lastWeekCompletions ?? 0);
        final safeWeekDelta = _safe(0, () => stats?.weekDelta ?? 0);
        final safeReminderHour = _safe<int?>(null, () => stats?.reminderHour);
        final safeAchievements = _safe<List<AchievementModel>>(
          const <AchievementModel>[],
          () => stats?.achievements ?? const <AchievementModel>[],
        );
        final safeChallengeTop = _safe<List<ChallengeEntryModel>>(
          const <ChallengeEntryModel>[],
          () => stats?.challengeTop ?? const <ChallengeEntryModel>[],
        );

        if (user == null) {
          return const Center(child: Text('Usuario nao encontrado'));
        }

        return RefreshIndicator(
          onRefresh: controller.loadProfile,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = AppBreakpoints.useTwoColumns(constraints.maxWidth);

              final profileHeader = Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF161616),
                      Color(0xFF0F0F0F),
                    ],
                  ),
                  border: Border.all(color: const Color(0x333A3A3A)),
                ),
                child: Column(
                  children: [
                    Container(
                      height: 96,
                      decoration: const BoxDecoration(
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(22),
                          topRight: Radius.circular(22),
                        ),
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [
                            Color(0xFF1A1A1A),
                            Color(0xFF232323),
                          ],
                        ),
                      ),
                    ),
                    Transform.translate(
                      offset: const Offset(0, -40),
                      child: Column(
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              _Avatar(
                                userName: user.name,
                                avatarUrl: user.avatarUrl,
                                radius: 56,
                              ),
                              Positioned(
                                right: -2,
                                bottom: -2,
                                child: InkWell(
                                  onTap: () => _pickAndUploadAvatar(context, controller),
                                  borderRadius: BorderRadius.circular(999),
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF2A2A2A),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(color: const Color(0xFF111111), width: 2),
                                    ),
                                    child: const Icon(
                                      Icons.camera_alt_outlined,
                                      size: 16,
                                      color: Color(0xFFE0E0E0),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            user.name,
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            user.email,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: const Color(0xFFA8BED6),
                                ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _ProfileBadge(label: 'Nivel', value: '${user.level}'),
                              _ProfileBadge(label: 'XP', value: '${user.xp}'),
                              _ProfileBadge(label: 'Streak', value: '${user.currentStreak}'),
                              _ProfileBadge(label: 'Concluidos', value: '${user.totalHabitsCompleted}'),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );

              final performanceSection = Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0x80121212),
                  border: const Border(
                    left: BorderSide(color: Color(0x33444444), width: 4),
                    bottom: BorderSide(color: Color(0x333A3A3A), width: 1),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Painel de performance',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 10),
                    _InfoRow(label: 'Habitos ativos', value: '$safeHabitsCount'),
                    const SizedBox(height: 8),
                    _InfoRow(label: 'Conclusoes na semana', value: '$safeWeeklyCompletions'),
                    const SizedBox(height: 8),
                    _InfoRow(label: 'Meta semanal', value: '$safeWeeklyGoalTarget'),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: safeWeeklyGoalProgress.clamp(0, 1).toDouble(),
                        minHeight: 10,
                        backgroundColor: const Color(0x332E2E2E),
                        color: const Color(0xFF8F8F8F),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _ProfileTag('Semana passada: $safeLastWeekCompletions'),
                        _ProfileTag('Delta semanal: $safeWeekDelta'),
                      ],
                    ),
                  ],
                ),
              );

              final radarSection = Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0x80121212),
                  border: const Border(
                    left: BorderSide(color: Color(0x33444444), width: 4),
                    bottom: BorderSide(color: Color(0x333A3A3A), width: 1),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Radar pessoal',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Melhor horario de conclusao: ${_formatReminderHour(safeReminderHour)}',
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () => _shareStreak(context, controller),
                      icon: const Icon(Icons.ios_share_outlined),
                      label: const Text('Compartilhar streak'),
                    ),
                  ],
                ),
              );

              final achievementsSection = Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0x80121212),
                  border: const Border(
                    left: BorderSide(color: Color(0x33444444), width: 4),
                    bottom: BorderSide(color: Color(0x333A3A3A), width: 1),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Conquistas',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 10),
                    if (safeAchievements.isEmpty)
                      const Text('Sem conquistas ainda')
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: safeAchievements
                            .map((a) => _ProfileTag('${a.unlocked ? "Desbloqueado" : "Bloqueado"}: ${a.label}'))
                            .toList(),
                      ),
                  ],
                ),
              );

              final challengeSection = Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0x80121212),
                  border: const Border(
                    left: BorderSide(color: Color(0x33444444), width: 4),
                    bottom: BorderSide(color: Color(0x333A3A3A), width: 1),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Desafio da semana',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 10),
                    if (safeChallengeTop.isEmpty)
                      const Text('Sem ranking ainda nesta semana')
                    else
                      ...safeChallengeTop.take(5).map(
                            (entry) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: _InfoRow(
                                label: '#${entry.rank} ${entry.userName}',
                                value: '${entry.completions} concl.',
                              ),
                            ),
                          ),
                  ],
                ),
              );

              if (!isWide) {
                return ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                  children: [
                    profileHeader,
                    const SizedBox(height: 14),
                    performanceSection,
                    const SizedBox(height: 12),
                    radarSection,
                    const SizedBox(height: 12),
                    achievementsSection,
                    const SizedBox(height: 12),
                    challengeSection,
                  ],
                );
              }

              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                children: [
                  profileHeader,
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            performanceSection,
                            const SizedBox(height: 12),
                            achievementsSection,
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          children: [
                            radarSection,
                            const SizedBox(height: 12),
                            challengeSection,
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({
    required this.userName,
    required this.avatarUrl,
    this.radius = 56,
  });

  final String userName;
  final String? avatarUrl;
  final double radius;

  @override
  Widget build(BuildContext context) {
    if (avatarUrl != null && avatarUrl!.isNotEmpty) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: const Color(0x332A2A2A),
        backgroundImage: NetworkImage(avatarUrl!),
      );
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0x332A2A2A),
      child: Text(
        userName.isEmpty ? '?' : userName[0].toUpperCase(),
        style: const TextStyle(
          color: Color(0xFFD6D6D6),
          fontSize: 24,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ProfileBadge extends StatelessWidget {
  const _ProfileBadge({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0x33222222),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0x33444444)),
      ),
      child: Text('$label: $value'),
    );
  }
}

class _ProfileTag extends StatelessWidget {
  const _ProfileTag(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0x33222222),
        border: Border.all(color: const Color(0x33424242)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: const Color(0xFFA8BED6),
                ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}
