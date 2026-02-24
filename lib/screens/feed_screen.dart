import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../state/app_controller.dart';
import '../ui/app_view_system.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final triggerOffset = _scrollController.position.maxScrollExtent - 320;
    if (_scrollController.position.pixels >= triggerOffset) {
      final controller = context.read<AppController>();
      controller.loadMoreFeed();
    }
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  Future<void> _confirmDeleteEvent(
    BuildContext context,
    AppController controller,
    String eventId,
  ) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF10243D),
          title: const Text('Excluir atividade'),
          content: const Text('Deseja excluir esta atividade do feed?'),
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
      await controller.deleteFeedEvent(eventId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFormatter = DateFormat('dd/MM HH:mm');
    final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
    final rawCacheWidth = (MediaQuery.sizeOf(context).width * devicePixelRatio).round();
    final imageCacheWidth = rawCacheWidth < 720 ? 720 : (rawCacheWidth > 1440 ? 1440 : rawCacheWidth);

    return Consumer<AppController>(
      builder: (context, controller, _) {
        if (controller.isLoadingFeed && controller.feed.isEmpty) {
          return const Padding(
            padding: EdgeInsets.fromLTRB(20, 24, 20, 0),
            child: AppStateView(
              title: 'Carregando feed',
              message: 'Buscando as atividades mais recentes...',
              icon: Icons.hourglass_top_rounded,
            ),
          );
        }

        if (controller.errorMessage != null && controller.feed.isEmpty) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
            child: AppStateView(
              title: 'Falha ao carregar feed',
              message: controller.errorMessage!,
              icon: Icons.error_outline,
              actionLabel: 'Tentar novamente',
              onAction: () => controller.loadFeed(reset: true),
            ),
          );
        }

        if (controller.feed.isEmpty) {
          return RefreshIndicator(
            onRefresh: () => controller.loadFeed(reset: true),
            child: ListView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              children: const [
                SizedBox(height: 90),
                _EmptyFeed(),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () => controller.loadFeed(reset: true),
          child: ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.only(bottom: 24),
            itemCount: controller.feed.length + 2,
            itemBuilder: (context, index) {
              if (index == 0) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                  child: Text(
                    'Atividades recentes',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                );
              }
              if (index == controller.feed.length + 1) {
                if (controller.isLoadingMoreFeed) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }

                if (!controller.hasMoreFeed) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: Text(
                        'Voce chegou ao fim do feed',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: const Color(0xFFA8BED6),
                            ),
                      ),
                    ),
                  );
                }

                return const SizedBox.shrink();
              }

              final event = controller.feed[index - 1];
              final date = DateTime.tryParse(event.createdAt);
              final resolvedAvatarUrl =
                  (event.userAvatarUrl != null && event.userAvatarUrl!.isNotEmpty)
                      ? event.userAvatarUrl
                      : (controller.user?.id == (event.userId ?? '')
                          ? controller.user?.avatarUrl
                          : null);
              final hasProofImage =
                  event.proofImageUrl != null && event.proofImageUrl!.startsWith('http');
              final hasBackgroundImage =
                  !hasProofImage && resolvedAvatarUrl != null && resolvedAvatarUrl.startsWith('http');
              final isMyEvent = controller.user?.id == (event.userId ?? '');

              return Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 10, 10),
                      child: Row(
                        children: [
                          _FeedAvatar(
                            userName: event.userName,
                            avatarUrl: resolvedAvatarUrl,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  event.userName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                  ),
                                ),
                                  Text(
                                    date == null ? '' : dateFormatter.format(date.toLocal()),
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                          color: const Color(0xFFA8BED6),
                                        ),
                                ),
                              ],
                            ),
                          ),
                          if (isMyEvent)
                            IconButton(
                              tooltip: 'Excluir atividade',
                              onPressed: () => _confirmDeleteEvent(
                                context,
                                controller,
                                event.id,
                              ),
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Color(0xFFFF8FA3),
                              ),
                            ),
                        ],
                      ),
                    ),
                      if (hasProofImage)
                        AspectRatio(
                          aspectRatio: 4 / 5,
                          child: Image.network(
                            event.proofImageUrl!,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            cacheWidth: imageCacheWidth,
                            filterQuality: FilterQuality.medium,
                            gaplessPlayback: true,
                          ),
                        )
                      else
                        Container(
                          width: double.infinity,
                          height: 232,
                          decoration: BoxDecoration(
                            image: hasBackgroundImage
                                ? DecorationImage(
                                    image: ResizeImage(
                                      NetworkImage(resolvedAvatarUrl),
                                      width: imageCacheWidth,
                                    ),
                                    fit: BoxFit.cover,
                                    filterQuality: FilterQuality.low,
                                  )
                                : null,
                            gradient: hasBackgroundImage
                                ? null
                                : const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Color(0xFF1A2B40),
                                      Color(0xFF0E1E31),
                                    ],
                                  ),
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  const Color(0xFF000000).withValues(alpha: hasBackgroundImage ? 0.14 : 0.06),
                                  const Color(0xFF000000).withValues(alpha: hasBackgroundImage ? 0.74 : 0.34),
                                ],
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: const Color(0xAA0C1726),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(color: const Color(0x336B89A9)),
                                    ),
                                    child: const Text(
                                      'Habito concluido',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFFE3EDF8),
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    event.userName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                          color: const Color(0xFFD1E0EF),
                                        ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    event.message,
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFFF4F8FC),
                                          height: 1.28,
                                          shadows: const [
                                            Shadow(
                                              color: Color(0x99000000),
                                              offset: Offset(0, 1),
                                              blurRadius: 6,
                                            ),
                                          ],
                                        ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    hasBackgroundImage
                                        ? 'Compartilhado sem foto de comprovacao'
                                        : 'Atualizacao sem foto de comprovacao',
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                          color: const Color(0xFFBFCFDE),
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              IconButton(
                                onPressed: () => controller.toggleLike(event.id),
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                icon: Icon(
                                  event.likedByMe ? Icons.favorite : Icons.favorite_border,
                                  color: event.likedByMe ? const Color(0xFFFB7185) : const Color(0xFFE2E8F0),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${event.likesCount} curtidas',
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                          if (hasProofImage &&
                              ((event.mood != null && event.mood!.isNotEmpty) ||
                                  event.energy != null))
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  if (event.mood != null && event.mood!.isNotEmpty)
                                    _FeedChip('Humor: ${event.mood}'),
                                  if (event.energy != null) _FeedChip('Energia: ${event.energy}/5'),
                                ],
                              ),
                            ),
                          if (hasProofImage) const SizedBox(height: 8),
                          if (hasProofImage)
                            Text(
                              event.message,
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    height: 1.35,
                                  ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _FeedChip extends StatelessWidget {
  const _FeedChip(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0x2E38BDF8),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }
}

class _FeedAvatar extends StatelessWidget {
  const _FeedAvatar({
    required this.userName,
    required this.avatarUrl,
  });

  final String userName;
  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    if (avatarUrl != null && avatarUrl!.isNotEmpty) {
      return CircleAvatar(
        radius: 22,
        foregroundImage: NetworkImage(avatarUrl!),
        backgroundColor: const Color(0x33F97316),
        child: Text(
          userName.isEmpty ? '?' : userName[0].toUpperCase(),
          style: const TextStyle(
            color: Color(0xFFF97316),
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
      );
    }

    return CircleAvatar(
      radius: 22,
      backgroundColor: const Color(0x33F97316),
      child: Text(
        userName.isEmpty ? '?' : userName[0].toUpperCase(),
        style: const TextStyle(
          color: Color(0xFFF97316),
          fontWeight: FontWeight.w800,
          fontSize: 20,
        ),
      ),
    );
  }
}

class _EmptyFeed extends StatelessWidget {
  const _EmptyFeed();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          const Icon(Icons.dynamic_feed, size: 46, color: Color(0xFF38BDF8)),
          const SizedBox(height: 10),
          Text(
            'Seu feed esta vazio',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            'Conclua habitos para aparecer por aqui.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: const Color(0xFFA8BED6),
                ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
