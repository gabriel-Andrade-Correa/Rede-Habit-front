import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../state/app_controller.dart';
import '../ui/app_view_system.dart';

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppController>(
      builder: (context, controller, _) {
        final plan = controller.plan30;
        final duel = controller.weeklyDuel;
        final candidates = controller.duelCandidates;

        return RefreshIndicator(
          onRefresh: controller.loadInsights,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = AppBreakpoints.useTwoColumns(constraints.maxWidth);

              final missionsSection = _SectionBlock(
                title: 'Missoes de hoje',
                child: controller.todayMissions.isEmpty
                    ? const Text('Sem missoes disponiveis no momento')
                    : Column(
                        children: controller.todayMissions
                            .map(
                              (m) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _MissionTile(
                                  title: m.title,
                                  description: m.description,
                                  progress: m.progress,
                                  target: m.target,
                                  completed: m.completed,
                                ),
                              ),
                            )
                            .toList(),
                      ),
              );

              final planSection = _SectionBlock(
                title: 'Plano de 30 dias',
                child: plan == null
                    ? const Text('Carregando plano...')
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _InfoRow(label: 'Ciclo', value: '#${plan.cycleNumber}'),
                          const SizedBox(height: 6),
                          _InfoRow(label: 'Dia do ciclo', value: '${plan.cycleDay}/30'),
                          const SizedBox(height: 6),
                          _InfoRow(
                            label: 'Concluidos no ciclo',
                            value: '${plan.completionsInCycle}/${plan.target}',
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: plan.progress.clamp(0, 1),
                              minHeight: 10,
                              backgroundColor: const Color(0x332E2E2E),
                              color: const Color(0xFF8E8E8E),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: plan.checkpoints
                                .map((c) => _Tag('Semana ${c.week}: ${c.completions}'))
                                .toList(),
                          ),
                        ],
                      ),
              );

              final duelSection = _SectionBlock(
                title: 'Duelo semanal 1x1',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (candidates.isNotEmpty)
                      DropdownButtonFormField<String>(
                        initialValue: controller.selectedDuelOpponentId,
                        decoration: const InputDecoration(labelText: 'Escolha oponente'),
                        items: candidates
                            .map(
                              (c) => DropdownMenuItem<String>(
                                value: c.userId,
                                child: Text(c.userName),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value == null) return;
                          controller.loadWeeklyDuel(opponentId: value);
                        },
                      )
                    else
                      const Text('Sem candidatos de duelo no momento'),
                    const SizedBox(height: 10),
                    if (duel == null)
                      const Text('Duelo indisponivel')
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _InfoRow(label: 'Voce', value: '${duel.me.completions} concl.'),
                          const SizedBox(height: 6),
                          _InfoRow(
                            label: duel.opponent.userName,
                            value: '${duel.opponent.completions} concl.',
                          ),
                          const SizedBox(height: 6),
                          _InfoRow(label: 'Dias restantes', value: '${duel.daysLeft}'),
                          const SizedBox(height: 6),
                          Text(
                            duel.leader == 'me'
                                ? 'Voce esta na frente'
                                : duel.leader == 'opponent'
                                    ? '${duel.opponent.userName} esta na frente'
                                    : 'Empate no momento',
                          ),
                        ],
                      ),
                  ],
                ),
              );

              final journeySection = _SectionBlock(
                title: 'Jornada do dia',
                child: controller.journey.isEmpty
                    ? const Text('Sem registros recentes')
                    : Column(
                        children: controller.journey
                            .take(12)
                            .map(
                              (entry) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _JourneyEntryTile(
                                  title: entry.habitTitle,
                                  message: entry.message,
                                  mood: entry.mood,
                                  energy: entry.energy,
                                  createdAt: entry.createdAt,
                                  imageUrl: entry.proofImageUrl,
                                ),
                              ),
                            )
                            .toList(),
                      ),
              );

              if (!isWide) {
                return ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                  children: [
                    missionsSection,
                    const SizedBox(height: 12),
                    planSection,
                    const SizedBox(height: 12),
                    duelSection,
                    const SizedBox(height: 12),
                    journeySection,
                  ],
                );
              }

              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            missionsSection,
                            const SizedBox(height: 12),
                            duelSection,
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          children: [
                            planSection,
                            const SizedBox(height: 12),
                            journeySection,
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

class _SectionBlock extends StatelessWidget {
  const _SectionBlock({
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0x80121212),
        border: const Border(
          left: BorderSide(color: Color(0x33444444), width: 4),
          bottom: BorderSide(color: Color(0x333A3A3A), width: 1),
        ),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _MissionTile extends StatelessWidget {
  const _MissionTile({
    required this.title,
    required this.description,
    required this.progress,
    required this.target,
    required this.completed,
  });

  final String title;
  final String description;
  final int progress;
  final int target;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    final ratio = target > 0 ? (progress / target).clamp(0.0, 1.0).toDouble() : 0.0;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0x66181818),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x333A3A3A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              Text(completed ? 'Concluida' : '$progress/$target'),
            ],
          ),
          const SizedBox(height: 4),
          Text(description),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              backgroundColor: const Color(0x332E2E2E),
              color: completed ? const Color(0xFF8F8F8F) : const Color(0xFF7A7A7A),
            ),
          ),
        ],
      ),
    );
  }
}

class _JourneyEntryTile extends StatelessWidget {
  const _JourneyEntryTile({
    required this.title,
    required this.message,
    required this.mood,
    required this.energy,
    required this.createdAt,
    required this.imageUrl,
  });

  final String title;
  final String message;
  final String? mood;
  final int? energy;
  final String createdAt;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final date = DateTime.tryParse(createdAt);
    return Container(
      decoration: BoxDecoration(
        color: const Color(0x66181818),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x333A3A3A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (imageUrl != null && imageUrl!.isNotEmpty)
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
              child: AspectRatio(
                aspectRatio: 16 / 10,
                child: Image.network(
                  imageUrl!,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(message),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (mood != null && mood!.isNotEmpty) _Tag('Humor: $mood'),
                    if (energy != null) _Tag('Energia: $energy/5'),
                    if (date != null) _Tag(DateFormat('dd/MM HH:mm').format(date.toLocal())),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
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
        Expanded(child: Text(label)),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0x331F1F1F),
        border: Border.all(color: const Color(0x33424242)),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(text),
    );
  }
}
