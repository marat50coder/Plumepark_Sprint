import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../core/audio.dart';
import '../core/meta.dart';
import '../core/storage.dart';
import '../core/theme.dart';
import '../core/widgets.dart';

class DailyTasksScreen extends StatefulWidget {
  const DailyTasksScreen({super.key});

  @override
  State<DailyTasksScreen> createState() => _DailyTasksScreenState();
}

class _DailyTasksScreenState extends State<DailyTasksScreen> {
  final store = GameStore.instance;

  @override
  void initState() {
    super.initState();
    store.ensureDaily();
  }

  @override
  Widget build(BuildContext context) {
    final tasks = activeDailyTasks();
    return InfoScaffold(
      title: 'Daily Tasks',
      icon: Icons.task_alt_rounded,
      trailing: CoinBadge(amount: store.coins),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Complete tasks before midnight to earn bonus coins. '
              'A fresh set arrives every day.',
              style: AppText.body.copyWith(fontSize: 13)),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.separated(
              itemCount: tasks.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) => _taskCard(tasks[i], i),
            ),
          ),
        ],
      ),
    );
  }

  Widget _taskCard(DailyTaskDef t, int i) {
    final progress = store.dailyMetric(t.metric);
    final done = progress >= t.target;
    final claimed = store.isDailyClaimed(t.id);
    return GlassPanel(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [AppColors.green, AppColors.greenDeep]),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(t.icon, color: Colors.white, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.label, style: AppText.heading.copyWith(fontSize: 17)),
                const SizedBox(height: 6),
                ProgressRow(value: progress / t.target),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text('${progress.clamp(0, t.target)} / ${t.target}',
                        style: AppText.body.copyWith(fontSize: 12)),
                    const Spacer(),
                    const Icon(Icons.eco, size: 14, color: AppColors.gold),
                    const SizedBox(width: 4),
                    Text('+${t.reward}',
                        style: const TextStyle(
                            fontFamily: 'Baloo2',
                            fontWeight: FontWeight.w700,
                            color: AppColors.goldDeep,
                            fontSize: 14)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _claimButton(t, done, claimed),
        ],
      ),
    ).animate().fadeIn(delay: (60 * i).ms).slideX(begin: 0.08, end: 0);
  }

  Widget _claimButton(DailyTaskDef t, bool done, bool claimed) {
    if (claimed) {
      return const Icon(Icons.check_circle_rounded,
          color: AppColors.green, size: 34);
    }
    return SquishButton(
      enabled: done,
      colors: done
          ? const [AppColors.gold, AppColors.goldDeep]
          : const [Color(0xFFBDB7A8), Color(0xFF9E9788)],
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      onTap: () {
        if (!done) return;
        store.addCoins(t.reward);
        store.claimDaily(t.id);
        Audio.instance.play(Sfx.mission);
        setState(() {});
      },
      child: Text(done ? 'Claim' : 'Locked',
          style: const TextStyle(
              fontFamily: 'Baloo2',
              fontWeight: FontWeight.w700,
              color: Colors.white,
              fontSize: 14)),
    );
  }
}
