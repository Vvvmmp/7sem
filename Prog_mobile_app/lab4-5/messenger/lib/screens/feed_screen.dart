import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../events/events_screen.dart';
import '../data/config_bloc.dart';
import '../data/posts_bloc.dart';
import '../data/models/post.dart';
import '../data/models/user_profile.dart';
import '../data/sample_data.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';
import '../widgets/feed_bottom_bar.dart';
import '../widgets/post_card.dart';
import '../widgets/story_avatar_row.dart';
import 'account_screen.dart';
import 'messages_screen.dart';
import 'post_detail_screen.dart';
import 'posts_screen.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> with TickerProviderStateMixin {
  late final _bell = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();
  late final _enter = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))..forward();
  bool _following = false;

  @override
  void dispose() {
    _bell.dispose();
    _enter.dispose();
    super.dispose();
  }

  Widget _tab(String label, bool active) => GestureDetector(
    onTap: () => setState(() => _following = label == 'Following'),
    child: AnimatedDefaultTextStyle(
      duration: const Duration(milliseconds: 300),
      style: active ? AppTextStyles.tabActive : AppTextStyles.tabInactive,
      child: Text(label),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final enter = _enter.drive(CurveTween(curve: Curves.easeOut));
    return Scaffold(
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 340,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.gradientTop, AppColors.gradientBottom],
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => _bell.forward(from: 0),
                        child: _NotificationPill(count: '3', bell: _bell),
                      ),
                      const SizedBox(width: 10),
                      GestureDetector(
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MessagesScreen())),
                        child: const _IconCircleButton(icon: Icons.chat_bubble_outline),
                      ),
                      const SizedBox(width: 10),
                      GestureDetector(
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PostsScreen())),
                        child: const _IconCircleButton(icon: Icons.storage_outlined),
                      ),
                      const SizedBox(width: 10),
                      GestureDetector(
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AccountScreen())),
                        child: const _IconCircleButton(icon: Icons.person_outline),
                      ),
                      const SizedBox(width: 10),
                      GestureDetector(
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EventsScreen())),
                        child: const _IconCircleButton(icon: Icons.rocket_launch_outlined),
                      ),
                      const Spacer(),
                      GestureDetector(
                        key: const Key('feedProfileAvatarButton'),
                        onTap: () {
                          Navigator.pushNamed(
                            context,
                            '/profile',
                            arguments: const UserProfile(
                              name: 'Darlene Beats',
                              handle: '@dw_beats',
                              avatarAsset: SampleData.profileAvatar,
                            ),
                          );
                        },
                        child: const CircleAvatar(radius: 28, backgroundImage: AssetImage(SampleData.profileAvatar)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      _tab('Discover', !_following),
                      const SizedBox(width: 20),
                      _tab('Following', _following),
                      const Spacer(),
                      Flexible(
                        child: BlocBuilder<PostsBloc, PostsState>(
                          builder: (_, state) => Text(
                            '${state.name} ♥ ${state.favs.length}',
                            style: AppTextStyles.subtextGray,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                StoryAvatarRow(stories: SampleData.stories),
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Text('Recently Post', style: AppTextStyles.sectionHeader),
                      const Spacer(),
                      const Icon(Icons.more_horiz, color: AppColors.textSecondary),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: FadeTransition(
                    opacity: enter,
                    child: SlideTransition(
                      position: enter.drive(Tween(begin: const Offset(0, 0.1), end: Offset.zero)),
                      child: Container(
                        width: double.infinity,
                        margin: const EdgeInsets.symmetric(horizontal: 16),
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: context.select((ConfigBloc b) => b.state.blockColor),
                          borderRadius: const BorderRadius.all(Radius.circular(28)),
                          boxShadow: const [
                            BoxShadow(color: AppColors.shadowColor, blurRadius: 16, offset: Offset(0, 4)),
                          ],
                        ),
                        child: ListView.builder(
                          padding: const EdgeInsets.only(top: 8, bottom: 130),
                          itemCount: SampleData.feedPosts.length,
                          itemBuilder: (_, index) => GestureDetector(
                            onTap: () => _openPost(context, SampleData.feedPosts[index]),
                            child: PostCard(post: SampleData.feedPosts[index]),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Positioned(left: 0, right: 0, bottom: 0, child: SafeArea(top: false, child: FeedBottomBar())),
        ],
      ),
    );
  }
}

Future<void> _openPost(BuildContext context, PostItem post) async {
  final liked = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => PostDetailScreen(post: post)));
  if (!context.mounted || liked == null) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(liked ? 'You liked ${post.username}\'s post' : 'No like for ${post.username}\'s post')),
  );
}

class _IconCircleButton extends StatelessWidget {
  const _IconCircleButton({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: const BoxDecoration(color: AppColors.iconCircleBg, shape: BoxShape.circle),
      child: Center(child: Icon(icon, size: 22, color: AppColors.textPrimary)),
    );
  }
}

class _NotificationPill extends StatelessWidget {
  const _NotificationPill({required this.count, required this.bell});

  final String count;
  final Animation<double> bell;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(color: AppColors.iconCircleBg, borderRadius: BorderRadius.circular(AppRadius.pill)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          RotationTransition(
            turns: Tween(begin: 0.12, end: 0.0).animate(CurvedAnimation(parent: bell, curve: Curves.elasticOut)),
            child: const Icon(Icons.notifications_none, size: 22, color: AppColors.textPrimary),
          ),
          const SizedBox(width: 8),
          TweenAnimationBuilder<int>(
            tween: IntTween(begin: 0, end: int.parse(count)),
            duration: const Duration(seconds: 1),
            builder: (_, v, _) => Text(
              '$v',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
