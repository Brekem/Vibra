import 'package:flutter/material.dart';

import '../services/app_prefs.dart';
import 'app_theme.dart';
import 'disclaimer.dart';
import 'home_screen.dart';
import 'widgets/headphones_prompt.dart';

/// Primera ejecución: aviso obligatorio y recomendación de audífonos.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.prefs});

  final AppPrefs prefs;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pages = PageController();
  bool _understood = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _accept() async {
    await widget.prefs.acceptDisclaimer();
    await _pages.nextPage(duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
  }

  void _finish() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, _, _) => const HomeScreen(),
        transitionsBuilder: (_, anim, _, child) => FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: PageView(
          controller: _pages,
          physics: const NeverScrollableScrollPhysics(),
          children: [_disclaimerPage(), _headphonesPage()],
        ),
      ),
    );
  }

  Widget _disclaimerPage() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
            children: [
              const _Logo(),
              const SizedBox(height: 22),
              const Text(
                'Antes de empezar',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.text),
              ),
              const SizedBox(height: 6),
              const Text(
                'Lee este aviso importante.',
                style: TextStyle(fontSize: 15, color: AppColors.muted),
              ),
              const SizedBox(height: 22),
              const DisclaimerList(),
            ],
          ),
        ),
        Material(
          color: Colors.white,
          shape: const Border(top: BorderSide(color: AppColors.border)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 24, 20),
            child: Column(
              children: [
                CheckboxListTile(
                  value: _understood,
                  onChanged: (v) => setState(() => _understood = v ?? false),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                  activeColor: AppColors.green,
                  title: const Text(
                    'He leído y entiendo este aviso',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                FilledButton(
                  onPressed: _understood ? _accept : null,
                  child: const Text('Aceptar y continuar'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _headphonesPage() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
      child: Column(
        children: [
          const Spacer(),
          const HeadphonesBadge(size: 140),
          const SizedBox(height: 36),
          const Text(
            'Ponte tus audífonos',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: AppColors.text),
          ),
          const SizedBox(height: 14),
          const Text(
            'Las frecuencias se escuchan mucho mejor con audífonos, y las de ondas '
            'cerebrales (binaurales) solo funcionan con ellos: cada oído recibe un tono distinto.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, height: 1.45, color: AppColors.muted),
          ),
          const SizedBox(height: 22),
          const _Tip(icon: Icons.volume_down_rounded, text: 'Empieza siempre con el volumen bajo.'),
          const _Tip(icon: Icons.timer_outlined, text: 'Usa el temporizador para sesiones cortas.'),
          const _Tip(
            icon: Icons.notifications_active_outlined,
            text: 'Sigue sonando en segundo plano; detenlo desde la notificación.',
          ),
          const Spacer(),
          FilledButton.icon(
            onPressed: _finish,
            icon: const Icon(Icons.headphones_rounded),
            label: const Text('Empezar'),
          ),
        ],
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: const LinearGradient(colors: [AppColors.green, AppColors.greenDark]),
          ),
          child: const Icon(Icons.graphic_eq_rounded, color: Colors.white),
        ),
        const SizedBox(width: 12),
        const Text(
          'Frequency Library',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.text),
        ),
      ],
    );
  }
}

class _Tip extends StatelessWidget {
  const _Tip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, color: AppColors.green),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: const TextStyle(fontSize: 15, color: AppColors.text)),
          ),
        ],
      ),
    );
  }
}
