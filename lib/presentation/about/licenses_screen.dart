import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../shell.dart';
import '../theme.dart';
import '../widgets/blink.dart';

/// Every licence notice in the app, by package: Blink's own (registered in
/// `licenses.dart`) and the ones Flutter collects from dependencies.
/// Blink first, then A–Z.
Future<List<(String, List<LicenseEntry>)>> collectLicenses() async {
  final byPackage = <String, List<LicenseEntry>>{};
  await for (final entry in LicenseRegistry.licenses) {
    for (final p in entry.packages) {
      (byPackage[p] ??= []).add(entry);
    }
  }
  final names = byPackage.keys.toList()
    ..sort((a, b) {
      if (a == 'Blink') return -1;
      if (b == 'Blink') return 1;
      return a.toLowerCase().compareTo(b.toLowerCase());
    });
  return [for (final n in names) (n, byPackage[n]!)];
}

/// About › Open source licences, in Blink's own page style (the stock
/// Flutter licence page brings its own Material look).
class LicensesScreen extends StatefulWidget {
  const LicensesScreen({super.key, this.load = collectLicenses});

  final Future<List<(String, List<LicenseEntry>)>> Function() load;

  @override
  State<LicensesScreen> createState() => _LicensesScreenState();
}

class _LicensesScreenState extends State<LicensesScreen> {
  late final Future<List<(String, List<LicenseEntry>)>> _packages = widget
      .load();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return FutureBuilder(
      future: _packages,
      builder: (context, snap) {
        final packages = snap.data;
        return BlinkPage(
          title: 'Licences',
          back: true,
          children: [
            if (packages == null)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              BlinkList(
                children: [
                  for (final (name, entries) in packages)
                    BlinkListRow(
                      title: name,
                      subtitle: entries.length == 1
                          ? '1 licence'
                          : '${entries.length} licences',
                      trailing: Icon(
                        Icons.chevron_right,
                        size: 20,
                        color: t.text2,
                      ),
                      onTap: () => pushPage(
                        context,
                        LicenseDetailScreen(name: name, entries: entries),
                      ),
                    ),
                ],
              ),
          ],
        );
      },
    );
  }
}

/// One package's licence texts, a card each.
class LicenseDetailScreen extends StatelessWidget {
  const LicenseDetailScreen({
    super.key,
    required this.name,
    required this.entries,
  });

  final String name;
  final List<LicenseEntry> entries;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return BlinkPage(
      title: name,
      back: true,
      children: [
        for (final e in entries)
          BlinkCard(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: SelectionArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final p in e.paragraphs)
                    Padding(
                      padding: EdgeInsets.only(
                        top: 8,
                        left: p.indent == LicenseParagraph.centeredIndent
                            ? 0
                            : 12.0 * p.indent,
                      ),
                      child: SizedBox(
                        width: double.infinity,
                        child: Text(
                          p.text,
                          textAlign: p.indent == LicenseParagraph.centeredIndent
                              ? TextAlign.center
                              : TextAlign.start,
                          style: BlinkType.caption.copyWith(
                            height: 1.5,
                            color: t.text2,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
