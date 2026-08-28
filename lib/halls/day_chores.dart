import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../yard/chirps.dart';
import '../yard/honors.dart';
import '../yard/coop_book.dart';
import '../yard/tint.dart';
import '../yard/chips.dart';

class DayChores extends StatefulWidget {
  const DayChores({super.key});

  @override
  State<DayChores> createState() => _DayChoresState();
}

class _DayChoresState extends State<DayChores> {
  final store = CoopBook.shared;

  @override
  void initState() {
    super.initState();
    store.ensureDaily();
  }

  @override
  Widget build(BuildContext context) {
    final tasks = activeDailyTasks();
    return HallFrame(
      title: 'Daily Tasks',
      icon: Icons.task_alt_rounded,
      trailing: SeedChip(amount: store.coins),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Complete tasks before midnight to earn bonus coins. '
              'A fresh set arrives every day.',
              style: YardType.body.copyWith(fontSize: 13)),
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
    return FrostCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [YardTint.green, YardTint.greenDeep]),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(t.icon, color: Colors.white, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.label, style: YardType.heading.copyWith(fontSize: 17)),
                const SizedBox(height: 6),
                MeterRow(value: progress / t.target),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text('${progress.clamp(0, t.target)} / ${t.target}',
                        style: YardType.body.copyWith(fontSize: 12)),
                    const Spacer(),
                    const Icon(Icons.eco, size: 14, color: YardTint.gold),
                    const SizedBox(width: 4),
                    Text('+${t.reward}',
                        style: const TextStyle(
                            fontFamily: 'Baloo2',
                            fontWeight: FontWeight.w700,
                            color: YardTint.goldDeep,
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
          color: YardTint.green, size: 34);
    }
    return PressPill(
      enabled: done,
      colors: done
          ? const [YardTint.gold, YardTint.goldDeep]
          : const [Color(0xFFBDB7A8), Color(0xFF9E9788)],
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      onTap: () {
        if (!done) return;
        store.addCoins(t.reward);
        store.claimDaily(t.id);
        Chirps.shared.play(Chirp.mission);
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
