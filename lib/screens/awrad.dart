import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../services/times.dart';
import '../state/app_state.dart';
import '../ui/theme.dart';
import 'reader.dart';

class AwradScreen extends StatefulWidget {
  const AwradScreen({super.key});
  @override
  State<AwradScreen> createState() => _AwradScreenState();
}

class _AwradScreenState extends State<AwradScreen> {
  String filter = 'all';

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final slots = filter == 'all' ? slotOrder : [filter];
    final extras = app.book.sections.where((s) => s.slot == null).toList();

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
              child: Text(
                'الأوراد',
                style: TextStyle(
                  fontFamily: fDisplay,
                  fontSize: 30,
                  color: c.ink,
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final k in ['all', ...slotOrder])
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: ChoiceChip(
                        label: Text(k == 'all' ? 'الكل' : app.book.slotName(k)),
                        selected: filter == k,
                        onSelected: (_) => setState(() => filter = k),
                        selectedColor: c.goldSoft,
                        side: BorderSide(color: c.line),
                        showCheckmark: false,
                      ),
                    ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList.list(
              children: [
                for (final k in slots) ...[
                  SecTitle('${app.book.slotName(k)} · ${slotHint[k]}'),
                  for (final s in app.book.bySlot(k))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: SectionTile(section: s),
                    ),
                ],
                if (filter == 'all') ...[
                  const SecTitle('من الكتاب'),
                  for (final s in extras)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: SectionTile(section: s),
                    ),
                ],
                const SizedBox(height: 24),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SectionTile extends StatelessWidget {
  final Section section;
  const SectionTile({super.key, required this.section});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final s = section;
    final pct = s.slot == null ? null : app.pct(s);
    final done = s.slot != null && app.isDone(s);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => openReader(context, s),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              if (pct != null)
                Ring(
                  value: pct,
                  size: 46,
                  color: done ? c.done : null,
                  child: done
                      ? Icon(Icons.check, size: 20, color: c.done)
                      : Text(
                          '${app.num((pct * 100).round())}٪',
                          style: const TextStyle(fontSize: 11),
                        ),
                )
              else
                const StarMark(size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.title,
                      style: const TextStyle(
                        fontFamily: fText,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        height: 1.5,
                      ),
                    ),
                    if (s.author != null)
                      Text(
                        s.author!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: c.muted, fontSize: 12),
                      ),
                    if (s.counters.isNotEmpty)
                      Text(
                        '${app.num(s.counters.length)} ذكرًا معدودًا',
                        style: TextStyle(color: c.gold, fontSize: 12),
                      ),
                  ],
                ),
              ),
              Icon(Icons.chevron_left, color: c.muted),
            ],
          ),
        ),
      ),
    );
  }
}
