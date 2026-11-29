import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// عناصر واجهة مشتركة
class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(4, 18, 4, 8),
        child: Row(children: [
          Expanded(
              child: Text(text,
                  style: context.tt.titleSmall?.copyWith(color: context.cs.primary, fontWeight: FontWeight.w700))),
          ?trailing,
        ]),
      );
}

class Tile extends StatelessWidget {
  final IconData? icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  const Tile({super.key, this.icon, required this.title, this.subtitle, this.trailing, this.onTap});
  @override
  Widget build(BuildContext context) => ListTile(
        leading: icon == null ? null : Icon(icon, color: context.cs.primary),
        title: Text(title),
        subtitle: subtitle == null ? null : Text(subtitle!, style: TextStyle(color: context.cs.onSurfaceVariant, fontSize: 12.5)),
        trailing: trailing,
        onTap: onTap,
      );
}

/// كارت فيه مجموعة عناصر مفصولة بخطوط
class Group extends StatelessWidget {
  final List<Widget> children;
  const Group(this.children, {super.key});
  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, indent: 16, endIndent: 16, color: context.cs.outlineVariant.withValues(alpha: 0.4)),
            children[i],
          ]
        ]),
      );
}

/// رقم داخل نجمة ثمانية (زخرفة إسلامية بسيطة)
class StarNumber extends StatelessWidget {
  final String text;
  final double size;
  const StarNumber(this.text, {super.key, this.size = 38});
  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: Stack(alignment: Alignment.center, children: [
          Transform.rotate(
              angle: 0.785,
              child: Container(
                  width: size * 0.7,
                  height: size * 0.7,
                  decoration: BoxDecoration(border: Border.all(color: context.gold, width: 1.3), borderRadius: BorderRadius.circular(5)))),
          Container(
              width: size * 0.7,
              height: size * 0.7,
              decoration: BoxDecoration(border: Border.all(color: context.gold, width: 1.3), borderRadius: BorderRadius.circular(5))),
          Text(text, style: TextStyle(fontSize: size * 0.3, color: context.cs.primary, fontWeight: FontWeight.w700)),
        ]),
      );
}

void toast(BuildContext context, String msg) =>
    ScaffoldMessenger.of(context)..hideCurrentSnackBar()..showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));

Future<T?> sheet<T>(BuildContext context, Widget child) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => child,
    );
