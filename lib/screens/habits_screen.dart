import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models/app_models.dart';
import '../state/app_controller.dart';
import '../ui/app_view_system.dart';

class HabitsScreen extends StatefulWidget {
  const HabitsScreen({super.key});

  @override
  State<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends State<HabitsScreen> {
  String _selectedFilter = 'all';
  String _selectedSort = 'pending';

  static const _filters = <Map<String, String>>[
    {'id': 'all', 'label': 'Todos'},
    {'id': 'pending', 'label': 'Pendentes'},
    {'id': 'done', 'label': 'Feitos hoje'},
    {'id': 'water', 'label': 'Agua'},
    {'id': 'walk', 'label': 'Caminhada'},
    {'id': 'gym', 'label': 'Academia'},
    {'id': 'custom', 'label': 'Custom'},
  ];

  static const _sorts = <Map<String, String>>[
    {'id': 'pending', 'label': 'Pendentes primeiro'},
    {'id': 'streak', 'label': 'Maior sequencia'},
    {'id': 'completions', 'label': 'Mais concluidos'},
    {'id': 'name', 'label': 'Nome A-Z'},
  ];

  Future<void> _confirmDeleteHabit(
    BuildContext context,
    AppController controller,
    HabitModel habit,
  ) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF152133),
          title: const Text('Excluir habito'),
          content: Text('Deseja excluir "$habit.title"?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Excluir'),
            ),
          ],
        );
      },
    );

    if (shouldDelete == true) {
      await controller.deleteHabit(habit.id);
    }
  }

  bool _isDoneToday(HabitModel habit) {
    final raw = habit.lastCompletedDate;
    if (raw == null || raw.isEmpty) return false;
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return false;

    final now = DateTime.now();
    return parsed.year == now.year &&
        parsed.month == now.month &&
        parsed.day == now.day;
  }

  List<HabitModel> _applyFilter(List<HabitModel> habits) {
    switch (_selectedFilter) {
      case 'pending':
        return habits.where((habit) => !_isDoneToday(habit)).toList();
      case 'done':
        return habits.where(_isDoneToday).toList();
      case 'water':
      case 'walk':
      case 'gym':
      case 'custom':
        return habits
            .where(
              (habit) =>
                  (habit.kind == null ? 'custom' : habit.kind!.toLowerCase()) ==
                  _selectedFilter,
            )
            .toList();
      default:
        return habits;
    }
  }

  List<HabitModel> _applySort(List<HabitModel> habits) {
    final sorted = [...habits];

    switch (_selectedSort) {
      case 'streak':
        sorted.sort((a, b) => b.streak.compareTo(a.streak));
        return sorted;
      case 'completions':
        sorted.sort((a, b) => b.totalCompletions.compareTo(a.totalCompletions));
        return sorted;
      case 'name':
        sorted.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
        return sorted;
      case 'pending':
      default:
        sorted.sort((a, b) {
          final aDone = _isDoneToday(a);
          final bDone = _isDoneToday(b);
          if (aDone == bDone) {
            return b.streak.compareTo(a.streak);
          }
          return aDone ? 1 : -1;
        });
        return sorted;
    }
  }

  Future<Map<String, dynamic>?> _askMoodAndEnergy(BuildContext context) async {
    String selectedMood = 'focado';
    int selectedEnergy = 3;

    return showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF152133),
              title: const Text('Como foi essa conclusao?'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: selectedMood,
                    decoration: const InputDecoration(labelText: 'Humor'),
                    items: const [
                      DropdownMenuItem(value: 'focado', child: Text('Focado')),
                      DropdownMenuItem(value: 'motivado', child: Text('Motivado')),
                      DropdownMenuItem(value: 'feliz', child: Text('Feliz')),
                      DropdownMenuItem(value: 'neutro', child: Text('Neutro')),
                      DropdownMenuItem(value: 'cansado', child: Text('Cansado')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => selectedMood = value);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Text('Energia'),
                      Expanded(
                        child: Slider(
                          min: 1,
                          max: 5,
                          divisions: 4,
                          value: selectedEnergy.toDouble(),
                          label: '$selectedEnergy',
                          onChanged: (value) {
                            setState(() => selectedEnergy = value.round());
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop({
                    'mood': selectedMood,
                    'energy': selectedEnergy,
                  }),
                  child: const Text('Continuar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<XFile?> _pickProofImage(ImageSource source) async {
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
        // fallback para image_picker
      }
    }

      return picker.pickImage(source: source);
  }

  Future<void> _createTemplateHabit(
    BuildContext context,
    AppController controller, {
    required String title,
    required String kind,
    required double targetValue,
    required String unit,
  }) async {
    if (controller.isLoading) return;
    await controller.createHabit(
      title: title,
      kind: kind,
      targetValue: targetValue,
      unit: unit,
    );

    if (!context.mounted) return;
    if (controller.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(controller.errorMessage!)),
      );
      return;
    }

    setState(() {
      _selectedFilter = 'all';
      _selectedSort = 'pending';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Habito "$title" criado.')),
    );
  }

  Future<void> _completeHabitFlow(
    BuildContext context,
    AppController controller,
    HabitModel habit,
  ) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFF152133),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.check_circle_outline),
                title: const Text('Concluir sem foto'),
                onTap: () => Navigator.of(context).pop('no_photo'),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Concluir com foto da galeria'),
                onTap: () => Navigator.of(context).pop('gallery'),
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: const Text('Concluir tirando foto'),
                onTap: () => Navigator.of(context).pop('camera'),
              ),
            ],
          ),
        );
      },
    );

    if (choice == null) return;

    if (!context.mounted) return;
    final completionContext = await _askMoodAndEnergy(context);
    if (completionContext == null) return;
    final mood = completionContext['mood'] as String?;
    final energy = completionContext['energy'] as int?;

    if (choice == 'no_photo') {
      await controller.completeHabit(
        habit.id,
        mood: mood,
        energy: energy,
      );
      return;
    }

    final source = choice == 'camera' ? ImageSource.camera : ImageSource.gallery;
    final proofImage = await _pickProofImage(source);

    if (proofImage == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Selecao de foto cancelada')),
        );
      }
      return;
    }

    await controller.completeHabit(
      habit.id,
      proofImage: proofImage,
      mood: mood,
      energy: energy,
    );
  }

  String _kindLabel(String? kind) {
    switch (kind) {
      case 'water':
        return 'Agua';
      case 'walk':
        return 'Caminhada';
      case 'calories':
        return 'Calorias';
      case 'gym':
        return 'Academia';
      default:
        return 'Personalizado';
    }
  }

  IconData _kindIcon(String? kind) {
    switch (kind) {
      case 'water':
        return Icons.water_drop_outlined;
      case 'walk':
        return Icons.directions_walk;
      case 'calories':
        return Icons.local_fire_department_outlined;
      case 'gym':
        return Icons.fitness_center;
      default:
        return Icons.auto_awesome_outlined;
    }
  }

  Color _kindColor(String? kind) {
    switch (kind) {
      case 'water':
        return const Color(0xFF93A4B8);
      case 'walk':
        return const Color(0xFF9AA7B8);
      case 'calories':
        return const Color(0xFF8FA0B6);
      case 'gym':
        return const Color(0xFF9BA5B1);
      default:
        return const Color(0xFF96A3B3);
    }
  }

  String _defaultUnitForKind(String kind) {
    switch (kind) {
      case 'water':
        return 'L';
      case 'walk':
        return 'passos';
      case 'calories':
        return 'kcal';
      case 'gym':
        return 'series';
      default:
        return '';
    }
  }

  String _formatGoal(HabitModel habit) {
    if (habit.targetValue == null || habit.targetValue! <= 0) {
      return 'Sem meta numerica';
    }

    final value = habit.targetValue!;
    final asInt = value == value.roundToDouble();
    final formattedValue = asInt ? value.toInt().toString() : value.toStringAsFixed(1);
    final unit = (habit.unit == null || habit.unit!.trim().isEmpty) ? '' : ' ${habit.unit}';
    return '$formattedValue$unit por dia';
  }

  String _formatLastCompletedDate(HabitModel habit) {
    final raw = habit.lastCompletedDate;
    if (raw == null || raw.isEmpty) {
      return 'Ainda nao concluido';
    }
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) {
      return 'Ainda nao concluido';
    }
    final day = parsed.day.toString().padLeft(2, '0');
    final month = parsed.month.toString().padLeft(2, '0');
    return 'Ultima conclusao: $day/$month';
  }

  double _consistencyScore(HabitModel habit) {
    final score = (habit.streak * 0.14) + (habit.totalCompletions * 0.02);
    return score.clamp(0, 1).toDouble();
  }

  Future<void> _showCreateHabitDialog(
    BuildContext context,
    AppController controller,
  ) async {
    final titleController = TextEditingController();
    final goalController = TextEditingController();

    var selectedKind = 'water';

    await showDialog<void>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            final isCustom = selectedKind == 'custom';
            final suggestedUnit = _defaultUnitForKind(selectedKind);

            return AlertDialog(
              backgroundColor: const Color(0xFF152133),
              title: const Text('Novo habito com meta'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Nome do habito',
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: selectedKind,
                      decoration: const InputDecoration(labelText: 'Categoria'),
                      items: const [
                        DropdownMenuItem(value: 'water', child: Text('Agua')),
                        DropdownMenuItem(value: 'walk', child: Text('Caminhada')),
                        DropdownMenuItem(value: 'calories', child: Text('Calorias')),
                        DropdownMenuItem(value: 'gym', child: Text('Academia')),
                        DropdownMenuItem(value: 'custom', child: Text('Personalizado')),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => selectedKind = value);
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: goalController,
                      keyboardType: TextInputType.text,
                      decoration: InputDecoration(
                        labelText: 'Meta diaria (ex: 10 km)',
                        hintText: selectedKind == 'water'
                            ? 'Ex: 2.5 L'
                            : selectedKind == 'walk'
                                ? 'Ex: 10 km ou 7000 passos'
                                : selectedKind == 'calories'
                                    ? 'Ex: 450 kcal'
                                    : selectedKind == 'gym'
                                        ? 'Ex: 4 series ou 60 min'
                                        : 'Ex: 30 min',
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (!isCustom)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Unidade sugerida: $suggestedUnit',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: const Color(0xFFA8BED6),
                              ),
                        ),
                      ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: () async {
                    final title = titleController.text.trim();
                    if (title.isEmpty) return;

                    final rawGoal = goalController.text.trim();
                    if (rawGoal.isEmpty) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Preencha a meta diaria (ex: 10 km).')),
                        );
                      }
                      return;
                    }

                    final match = RegExp(r'^\s*([0-9]+(?:[.,][0-9]+)?)\s*(.*)$').firstMatch(rawGoal);
                    if (match == null) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Use formato numero + unidade. Ex: 10 km')),
                        );
                      }
                      return;
                    }

                    final numberPart = (match.group(1) ?? '').replaceAll(',', '.');
                    final parsedValue = double.tryParse(numberPart);
                    if (parsedValue == null || parsedValue <= 0) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Numero da meta invalido.')),
                        );
                      }
                      return;
                    }

                    final typedUnit = (match.group(2) ?? '').trim();
                    final defaultUnit = _defaultUnitForKind(selectedKind);
                    final unit = typedUnit.isNotEmpty
                        ? typedUnit
                        : (defaultUnit.isNotEmpty ? defaultUnit : null);

                    Navigator.of(context).pop();
                    await controller.createHabit(
                      title: title,
                      kind: selectedKind,
                      targetValue: parsedValue,
                      unit: unit,
                    );
                  },
                  child: const Text('Salvar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppController>(
      builder: (context, controller, _) {
        final doneTodayCount = controller.habits.where(_isDoneToday).length;
        final streakSum = controller.habits.fold<int>(0, (acc, h) => acc + h.streak);
        final bestStreak = controller.habits.isEmpty
            ? 0
            : controller.habits
                .map((habit) => habit.streak)
                .reduce((a, b) => a > b ? a : b);
        final filteredHabits = _applyFilter(controller.habits);
        final visibleHabits = _applySort(filteredHabits);
        final hasActiveFilter = _selectedFilter != 'all';

        return Scaffold(
          backgroundColor: Colors.transparent,
          body: RefreshIndicator(
            onRefresh: controller.loadHabits,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 90),
              children: [
                _HabitsHero(
                  habitsCount: controller.habits.length,
                  doneTodayCount: doneTodayCount,
                  bestStreak: bestStreak,
                  streakSum: streakSum,
                ),
                const SizedBox(height: 10),
                _QuickCreateStrip(
                  isLoading: controller.isLoading,
                  onCreate: (title, kind, targetValue, unit) {
                    return _createTemplateHabit(
                      context,
                      controller,
                      title: title,
                      kind: kind,
                      targetValue: targetValue,
                      unit: unit,
                    );
                  },
                ),
                const SizedBox(height: 10),
                _HabitsFilterRow(
                  filters: _filters,
                  selectedFilter: _selectedFilter,
                  onFilterChanged: (value) {
                    setState(() => _selectedFilter = value);
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _selectedSort,
                  decoration: const InputDecoration(
                    labelText: 'Ordenacao',
                  ),
                  items: _sorts
                      .map(
                        (item) => DropdownMenuItem<String>(
                          value: item['id'],
                          child: Text(item['label']!),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _selectedSort = value);
                  },
                ),
                const SizedBox(height: 10),
                if (visibleHabits.isEmpty)
                  _EmptyHabits(
                    hasActiveFilter: hasActiveFilter,
                    errorMessage: controller.errorMessage,
                    onRetry: () => controller.loadHabits(),
                  )
                else
                  ...visibleHabits.map((habit) {
                    final kind = (habit.kind == null || habit.kind!.trim().isEmpty)
                        ? 'custom'
                        : habit.kind!;
                    final accent = _kindColor(kind);
                    final doneToday = _isDoneToday(habit);
                    final consistency = _consistencyScore(habit);

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            width: 38,
                                            height: 38,
                                            decoration: BoxDecoration(
                                              borderRadius: BorderRadius.circular(10),
                                              border: Border.all(color: const Color(0x334A4A4A)),
                                            ),
                                            child: Icon(
                                              _kindIcon(kind),
                                              color: accent,
                                              size: 20,
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  habit.title,
                                                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                                        fontWeight: FontWeight.w700,
                                                      ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  _kindLabel(kind),
                                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                                        color: const Color(0xFFA8BED6),
                                                      ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                            decoration: BoxDecoration(
                                              borderRadius: BorderRadius.circular(999),
                                              border: Border.all(
                                                color: doneToday
                                                    ? const Color(0x665B8D78)
                                                    : const Color(0x664A4A4A),
                                              ),
                                            ),
                                            child: Text(
                                              doneToday ? 'Feito hoje' : 'Pendente',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      _GoalPill(
                                        label: 'Meta',
                                        value: _formatGoal(habit),
                                      ),
                                      const SizedBox(height: 4),
                                      _GoalPill(
                                        label: 'Status',
                                        value: _formatLastCompletedDate(habit),
                                      ),
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: [
                                          _MiniPill('Sequencia ${habit.streak}'),
                                          _MiniPill('Concluidos ${habit.totalCompletions}'),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Constancia',
                                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                                  color: const Color(0xFFA8BED6),
                                                ),
                                          ),
                                          const SizedBox(height: 6),
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(999),
                                            child: LinearProgressIndicator(
                                              value: consistency,
                                              minHeight: 7,
                                              backgroundColor: const Color(0x332E2E2E),
                                              color: const Color(0xFF8A8A8A),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          OutlinedButton.icon(
                                            onPressed: controller.isLoading
                                                ? null
                                                : () => _confirmDeleteHabit(context, controller, habit),
                                            icon: const Icon(Icons.delete_outline, size: 18),
                                            label: const Text('Excluir'),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: FilledButton.icon(
                                              onPressed: controller.isLoading || doneToday
                                                  ? null
                                                  : () => _completeHabitFlow(context, controller, habit),
                                              icon: Icon(
                                                doneToday ? Icons.check_circle : Icons.check_circle_outline,
                                                size: 18,
                                              ),
                                              label: Text(doneToday ? 'Concluido hoje' : 'Concluir hoje'),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Divider(
                            color: Color(0x332F2F2F),
                            height: 1,
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showCreateHabitDialog(context, controller),
            icon: const Icon(Icons.add),
            label: const Text('Novo habito'),
          ),
        );
      },
    );
  }
}

class _HabitsHero extends StatelessWidget {
  const _HabitsHero({
    required this.habitsCount,
    required this.doneTodayCount,
    required this.bestStreak,
    required this.streakSum,
  });

  final int habitsCount;
  final int doneTodayCount;
  final int bestStreak;
  final int streakSum;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 6, 2, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Seus habitos',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            'Planeje, execute e registre sua evolucao diaria.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: const Color(0xFFA8BED6),
                ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _HeroMetric(label: 'Ativos', value: '$habitsCount'),
              const SizedBox(width: 8),
              _HeroMetric(label: 'Feitos hoje', value: '$doneTodayCount'),
              const SizedBox(width: 8),
              _HeroMetric(label: 'Melhor streak', value: '$bestStreak'),
            ],
          ),
          const SizedBox(height: 8),
          _HeroMetric(
            label: 'Sequencia acumulada',
            value: '$streakSum',
            expand: false,
          ),
          const SizedBox(height: 10),
          const Divider(color: Color(0x332F2F2F), height: 1),
        ],
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({
    required this.label,
    required this.value,
    this.expand = true,
  });

  final String label;
  final String value;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final metric = Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );

    if (expand) {
      return Expanded(child: metric);
    }

    return metric;
  }
}

class _GoalPill extends StatelessWidget {
  const _GoalPill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          '$label: ',
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: Color(0xFFD0D0D0),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(color: Color(0xFFB9C1C9)),
          ),
        ),
      ],
    );
  }
}

class _MiniPill extends StatelessWidget {
  const _MiniPill(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: const Color(0xFFA8BED6),
            fontWeight: FontWeight.w600,
          ),
    );
  }
}

class _EmptyHabits extends StatelessWidget {
  const _EmptyHabits({
    required this.hasActiveFilter,
    required this.errorMessage,
    required this.onRetry,
  });

  final bool hasActiveFilter;
  final String? errorMessage;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (errorMessage != null && errorMessage!.trim().isNotEmpty) {
      return AppStateView(
        title: 'Falha ao carregar habitos',
        message: errorMessage!,
        icon: Icons.error_outline,
        actionLabel: 'Tentar novamente',
        onAction: onRetry,
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          const Icon(Icons.check_circle_outline, size: 44, color: Color(0xFF8FA0B6)),
          const SizedBox(height: 10),
          Text(
            hasActiveFilter ? 'Sem resultados para esse filtro' : 'Nenhum habito ainda',
            style: const TextStyle(fontWeight: FontWeight.w700),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            hasActiveFilter
                ? 'Troque o filtro ou crie um novo habito.'
                : 'Crie o primeiro habito para comecar seu progresso.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _HabitsFilterRow extends StatelessWidget {
  const _HabitsFilterRow({
    required this.filters,
    required this.selectedFilter,
    required this.onFilterChanged,
  });

  final List<Map<String, String>> filters;
  final String selectedFilter;
  final ValueChanged<String> onFilterChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final filter = filters[index];
          final id = filter['id']!;
          final selected = id == selectedFilter;
          return ChoiceChip(
            selected: selected,
            label: Text(filter['label']!),
            onSelected: (_) => onFilterChanged(id),
            selectedColor: const Color(0x222C2C2C),
            backgroundColor: const Color(0x14141414),
            side: BorderSide(
              color: selected ? const Color(0xAA6F6F6F) : const Color(0x33424242),
            ),
            labelStyle: TextStyle(
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          );
        },
      ),
    );
  }
}

class _QuickCreateStrip extends StatelessWidget {
  const _QuickCreateStrip({
    required this.onCreate,
    required this.isLoading,
  });

  final Future<void> Function(String, String, double, String) onCreate;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    const templates = <Map<String, dynamic>>[
      {'title': 'Beber agua', 'kind': 'water', 'targetValue': 2.5, 'unit': 'L', 'icon': Icons.water_drop_outlined},
      {'title': 'Caminhar', 'kind': 'walk', 'targetValue': 7000.0, 'unit': 'passos', 'icon': Icons.directions_walk},
      {'title': 'Treino', 'kind': 'gym', 'targetValue': 4.0, 'unit': 'series', 'icon': Icons.fitness_center},
      {'title': 'Leitura', 'kind': 'custom', 'targetValue': 20.0, 'unit': 'min', 'icon': Icons.menu_book_outlined},
    ];

    return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Criacao rapida',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 58,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: templates.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final template = templates[index];
                return OutlinedButton.icon(
                  onPressed: isLoading
                      ? null
                      : () async {
                          await onCreate(
                            template['title'] as String,
                            template['kind'] as String,
                            (template['targetValue'] as num).toDouble(),
                            template['unit'] as String,
                          );
                        },
                  icon: Icon(template['icon'] as IconData, size: 18),
                  label: Text(template['title'] as String),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          const Divider(color: Color(0x332F2F2F), height: 1),
        ],
      );
  }
}
