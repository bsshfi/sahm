import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'core.dart';
import 'theme.dart';

/// تنبيه التحديث من ملف app-config.json على الموقع (بدون أي معرّف للجهاز):
/// android.minBuild → تحديث إجباري، android.latestBuild → تنبيه «فيه تحديث»
class Remote {
  static const url = 'https://sahm.wamdarc.com/app-config.json';
  static const apk = 'https://github.com/bsshfi/sahm/releases/download/android-test/sahm-test.apk';
  static const store = 'https://play.google.com/store/apps/details?id=com.wamdarc.sahm';
  /// نسخة المتجر: Google Play يتكفّل بالتحديثات، وإعداداتها في قسم play
  static const isPlay = String.fromEnvironment('STORE') == 'play';
  static int _shownFor = 0;

  static Future<void> check(BuildContext context, {bool manual = false}) async {
    void say(String m) {
      if (manual && context.mounted) toast(context, m);
    }

    if (manual) say(app.L('upChecking'));
    try {
      final r = await http.get(Uri.parse('$url?t=${DateTime.now().millisecondsSinceEpoch}')).timeout(const Duration(seconds: 8));
      if (r.statusCode != 200) return say(app.L('upOffline'));
      final cfg = Map<String, dynamic>.from(jsonDecode(utf8.decode(r.bodyBytes)) as Map);
      final a = Map<String, dynamic>.from((cfg[isPlay ? 'play' : 'android'] as Map?) ?? {});
      final build = int.tryParse((await PackageInfo.fromPlatform()).buildNumber) ?? 0;
      final minB = (a['minBuild'] as num?)?.toInt() ?? 0, latest = (a['latestBuild'] as num?)?.toInt() ?? 0;
      if (!context.mounted) return;
      if (minB > build) {
        _show(context, a, force: true);
      } else if (latest > build) {
        if (!manual && _shownFor == latest) return;
        _shownFor = latest;
        _show(context, a, force: false);
      } else {
        say('${app.L('upLatest')} $appVersion');
      }
    } catch (_) {
      say(app.L('upOffline'));
    }
  }

  static void _show(BuildContext context, Map<String, dynamic> a, {required bool force}) {
    final link = isPlay ? store : (a['url'] ?? apk).toString();
    final p = pal(context);
    showDialog(
      context: context,
      barrierDismissible: !force,
      builder: (ctx) => PopScope(
        canPop: !force,
        child: Directionality(
          textDirection: app.en ? TextDirection.ltr : TextDirection.rtl,
          child: AlertDialog(
            backgroundColor: p.sheet,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
            title: Text((a['title'] ?? (app.en ? 'New update 🎉' : 'فيه تحديث جديد 🎉')).toString(), textAlign: TextAlign.center, style: ts(19, w: FontWeight.w800, c: p.fg)),
            content: Text((a['message'] ?? 'فيه نسخة أحدث من سهم | SAHM ✨').toString(), textAlign: TextAlign.center, style: ts(16, c: p.fg, h: 1.6)),
            actionsAlignment: MainAxisAlignment.center,
            actions: [
              Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                LinkBtn(app.en ? 'Update now' : 'حدّث الآن', primary: true, onTap: () => launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication)),
                if (!force) TextButton(onPressed: () => Navigator.pop(ctx), child: Text(app.L('updLater'), style: ts(16, c: p.dim))),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}
